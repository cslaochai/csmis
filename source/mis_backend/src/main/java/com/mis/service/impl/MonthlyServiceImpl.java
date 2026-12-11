package com.mis.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.mis.common.base.PageResult;
import com.mis.common.exception.BusinessException;
import com.mis.config.MisProperties;
import com.mis.engine.PolicyEngine;
import com.mis.entity.MisAllocation;
import com.mis.entity.MisDailyAlloc;
import com.mis.entity.MisMonthly;
import com.mis.entity.MisMonthlyDeduct;
import com.mis.entity.MisRecon;
import com.mis.entity.MisSettlement;
import com.mis.mapper.JinbAllocationMapper;
import com.mis.mapper.MisDailyAllocMapper;
import com.mis.mapper.MisMonthlyDeductMapper;
import com.mis.mapper.MisMonthlyMapper;
import com.mis.mapper.MisReconMapper;
import com.mis.mapper.MisSettlementMapper;
import com.mis.service.MonthlyService;
import com.mis.vo.AllocationVO;
import com.mis.vo.MonthlyDeductVO;
import com.mis.vo.MonthlyResultVO;
import com.mis.vo.MonthlyVO;
import org.springframework.beans.BeanUtils;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.YearMonth;
import java.util.List;
import java.util.stream.Collectors;
import com.mis.service.impl.TodoServiceImpl;

/**
 * 月度结算（申报 → 审核 → 拨付 → 年终清算）
 *
 * <p>口径对齐《基本医保基金即时结算经办规程》与国家医保平台：
 * <ol>
 *   <li>申报前必须完成账期对账（不平不得申报）；</li>
 *   <li>申报金额取平台台账（mis_settlement）的平台核定统筹，且只取当月有效台账；</li>
 *   <li>审核扣款 = 智能审核拒付 + 费用审核驳回扣款（mis_monthly_deduct 全量汇总）；</li>
 *   <li>月应付 = 申报统筹 × 月拨付比例 − 审核扣款 − 已日拨付 − 质量保证金；</li>
 *   <li>年终清算返还质量保证金 + 未按月拨付的余量。</li>
 * </ol>
 */
@Service
public class MonthlyServiceImpl implements MonthlyService {

    private final MisMonthlyMapper monthlyMapper;
    private final MisMonthlyDeductMapper deductMapper;
    private final JinbAllocationMapper allocationMapper;
    private final MisSettlementMapper settlementMapper;
    private final MisReconMapper reconMapper;
    private final MisDailyAllocMapper dailyMapper;
    private final PolicyEngine policyEngine;
    private final MisProperties properties;

    public MonthlyServiceImpl(MisMonthlyMapper monthlyMapper,
                              MisMonthlyDeductMapper deductMapper,
                              JinbAllocationMapper allocationMapper,
                              MisSettlementMapper settlementMapper,
                              MisReconMapper reconMapper,
                              MisDailyAllocMapper dailyMapper,
                              PolicyEngine policyEngine,
                              MisProperties properties) {
        this.monthlyMapper = monthlyMapper;
        this.deductMapper = deductMapper;
        this.allocationMapper = allocationMapper;
        this.settlementMapper = settlementMapper;
        this.reconMapper = reconMapper;
        this.dailyMapper = dailyMapper;
        this.policyEngine = policyEngine;
        this.properties = properties;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public MonthlyResultVO declare(String month) {
        YearMonth ym = YearMonth.parse(month);
        LocalDate start = ym.atDay(1);
        LocalDate end = ym.atEndOfMonth();

        // 申报前置：当月必须已完成对账，且无未处理差异
        requireReconciled(month);

        List<MisSettlement> settlements = validSettlements(start, end);
        int count = settlements.size();
        BigDecimal declareAmount = settlements.stream()
                .map(s -> s.getPoolConfirm() == null ? nz(s.getInsurancePay()) : s.getPoolConfirm())
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        declareAmount = scale(declareAmount);

        MisMonthly m = requireByMonth(month);
        if (m == null) {
            m = new MisMonthly();
            m.setMonth(month);
            m.setFixMedinsCode(properties.getMedins().getCode());
            m.setStatus(1);
            m.setDeductAmount(BigDecimal.ZERO);
            m.setReserveAmount(BigDecimal.ZERO);
            m.setPayableAmount(BigDecimal.ZERO);
            m.setAllocatedAmount(BigDecimal.ZERO);
        }
        if (m.getStatus() != null && m.getStatus() >= 2) {
            throw new BusinessException(month + " 已完成审核/拨付，不能重新申报");
        }
        m.setDeclareCount(count);
        m.setDeclareAmount(declareAmount);
        m.setDeclareTime(LocalDateTime.now());
        m.setStatus(1);
        if (m.getId() == null) {
            monthlyMapper.insert(m);
        } else {
            monthlyMapper.updateById(m);
        }
        // 申报 → 审核节点待办（幂等）
        TodoServiceImpl.pushTodo("mis_monthly",
                "月度结算待审核：" + month + " 申报 " + count + " 笔 / " + declareAmount.setScale(2, RoundingMode.HALF_UP),
                "mis_monthly", m.getId(), month, "审核员B", 3L, 1);
        return result(month);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public MonthlyResultVO audit(String month) {
        MisMonthly m = requireByMonth(month);
        if (m == null) {
            throw new BusinessException(month + " 尚未申报，请先申报");
        }
        if (m.getStatus() == null || m.getStatus() != 1) {
            throw new BusinessException(month + " 当前状态为「" + statusDesc(m.getStatus()) + "」，不能重复审核");
        }

        YearMonth ym = YearMonth.parse(month);
        List<MisSettlement> settlements = validSettlements(ym.atDay(1), ym.atEndOfMonth());

        // 智能审核拒付按次重算（费用审核扣款 type=2 保留，不在这里覆盖）
        deductMapper.delete(new LambdaQueryWrapper<MisMonthlyDeduct>()
                .eq(MisMonthlyDeduct::getMonth, month)
                .eq(MisMonthlyDeduct::getDeductType, 1));

        BigDecimal ratio = properties.getAudit().getRefuseRatio();
        for (MisSettlement s : settlements) {
            String checkNo = s.getSettlementNo() == null ? s.getTradeNo() : s.getSettlementNo();
            if (!policyEngine.isViolation(checkNo)) {
                continue;
            }
            BigDecimal amount = scale(nz(s.getInsurancePay()).multiply(ratio));
            if (amount.signum() <= 0) {
                continue;
            }
            MisMonthlyDeduct d = new MisMonthlyDeduct();
            d.setMonth(month);
            d.setTradeNo(s.getTradeNo());
            d.setSettlementNo(s.getSettlementNo());
            d.setDeductType(1);
            d.setDeductAmount(amount);
            d.setReason("智能审核命中规则（模拟超限价/不合理诊疗），按规则拒付");
            deductMapper.insert(d);
        }

        BigDecimal deductAmount = totalDeduct(month);
        BigDecimal dailyAmount = dailyAllocated(month);
        BigDecimal declare = nz(m.getDeclareAmount());

        // 质量保证金按申报统筹预留；月应付按拨付比例计算后再扣审核扣款与已日拨付
        BigDecimal reserve = scale(declare.multiply(properties.getAudit().getReserveRatio()));
        BigDecimal payable = scale(declare.multiply(properties.getAudit().getMonthlyRatio())
                .subtract(deductAmount).subtract(dailyAmount).subtract(reserve));
        if (payable.signum() < 0) {
            payable = BigDecimal.ZERO.setScale(2);
        }

        m.setDeductAmount(deductAmount);
        m.setReserveAmount(reserve);
        m.setPayableAmount(payable);
        m.setStatus(2);
        m.setAuditTime(LocalDateTime.now());
        monthlyMapper.updateById(m);

        TodoServiceImpl.closeTodo("mis_monthly", m.getId(), "月度审核完成");
        TodoServiceImpl.pushTodo("mis_monthly",
                "月度拨付待执行：" + month + " 应付 " + payable,
                "mis_monthly", m.getId(), month, "基金财务", 4L, 1);
        return result(month);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public MonthlyResultVO allocate(String month) {
        MisMonthly m = requireByMonth(month);
        if (m == null) {
            throw new BusinessException(month + " 尚未申报，请先申报");
        }
        if (m.getStatus() == null || m.getStatus() != 2) {
            throw new BusinessException(month + " 当前状态为「" + statusDesc(m.getStatus()) + "」，请先审核再拨付");
        }
        BigDecimal payable = nz(m.getPayableAmount());
        if (payable.signum() > 0) {
            MisAllocation a = new MisAllocation();
            a.setMonth(month);
            a.setAllocNo("YBB" + month.replace("-", "") + "01");
            a.setAllocType(1);
            a.setAmount(payable);
            a.setRemark("月度结算基金拨付（申报×月拨付比例 − 审核扣款 − 已日拨付 − 质保金）");
            allocationMapper.insert(a);
        }
        m.setAllocatedAmount(payable);
        m.setStatus(3);
        m.setAllocateTime(LocalDateTime.now());
        monthlyMapper.updateById(m);

        TodoServiceImpl.closeTodo("mis_monthly", m.getId(), "月度拨付完成");
        return result(month);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public MonthlyResultVO yearSettle(String month) {
        MisMonthly m = requireByMonth(month);
        if (m == null) {
            throw new BusinessException(month + " 尚未申报，请先申报");
        }
        if (m.getStatus() == null || m.getStatus() != 3) {
            throw new BusinessException(month + " 当前状态为「" + statusDesc(m.getStatus()) + "」，需先完成月度拨付");
        }
        // 年度清算：质保金（考核合格全额返还）+ 未按月拨付的余量
        BigDecimal reserve = nz(m.getReserveAmount());
        BigDecimal unallocated = scale(nz(m.getDeclareAmount())
                .multiply(BigDecimal.ONE.subtract(properties.getAudit().getMonthlyRatio())));
        BigDecimal settleAmount = scale(reserve.add(unallocated));
        if (settleAmount.signum() > 0) {
            MisAllocation a = new MisAllocation();
            a.setMonth(month);
            a.setAllocNo("YBN" + month.replace("-", "") + "01");
            a.setAllocType(2);
            a.setAmount(settleAmount);
            a.setRemark("年终清算：质保金 " + reserve + " + 月度余量 " + unallocated + "（年度考核合格）");
            allocationMapper.insert(a);
            m.setAllocatedAmount(scale(nz(m.getAllocatedAmount()).add(settleAmount)));
        }
        m.setStatus(4);
        m.setSettleTime(LocalDateTime.now());
        monthlyMapper.updateById(m);
        return result(month);
    }

    @Override
    public MonthlyResultVO result(String month) {
        MisMonthly m = requireByMonth(month);
        if (m == null) {
            throw new BusinessException(month + " 尚未申报");
        }
        List<MisMonthlyDeduct> deducts = deductMapper.selectList(new LambdaQueryWrapper<MisMonthlyDeduct>()
                .eq(MisMonthlyDeduct::getMonth, month)
                .orderByAsc(MisMonthlyDeduct::getId));
        List<MisAllocation> allocations = allocationMapper.selectList(new LambdaQueryWrapper<MisAllocation>()
                .eq(MisAllocation::getMonth, month)
                .orderByAsc(MisAllocation::getId));

        MonthlyResultVO vo = new MonthlyResultVO();
        vo.setMonth(month);
        vo.setStatus(m.getStatus());
        vo.setStatusDesc(statusDesc(m.getStatus()));
        vo.setFixMedinsCode(m.getFixMedinsCode());
        vo.setDeclareCount(m.getDeclareCount());
        vo.setDeclareAmount(nz(m.getDeclareAmount()));
        vo.setDeductAmount(nz(m.getDeductAmount()));
        vo.setReserveAmount(nz(m.getReserveAmount()));
        vo.setPayableAmount(nz(m.getPayableAmount()));
        vo.setAllocatedAmount(nz(m.getAllocatedAmount()));
        vo.setDailyAllocAmount(dailyAllocated(month));
        vo.setMonthlyRatio(properties.getAudit().getMonthlyRatio());
        vo.setUnallocatedAmount(scale(nz(m.getDeclareAmount())
                .multiply(BigDecimal.ONE.subtract(properties.getAudit().getMonthlyRatio()))));
        vo.setDeducts(deducts.stream().map(d -> {
            MonthlyDeductVO dv = new MonthlyDeductVO();
            BeanUtils.copyProperties(d, dv);
            return dv;
        }).collect(Collectors.toList()));
        vo.setAllocations(allocations.stream().map(a -> {
            AllocationVO av = new AllocationVO();
            BeanUtils.copyProperties(a, av);
            return av;
        }).collect(Collectors.toList()));
        return vo;
    }

    @Override
    public PageResult<MonthlyVO> page(int pageNum, int pageSize) {
        Page<MisMonthly> page = monthlyMapper.selectPage(new Page<>(pageNum, pageSize),
                new LambdaQueryWrapper<MisMonthly>().orderByDesc(MisMonthly::getMonth));
        List<MonthlyVO> vos = page.getRecords().stream().map(m -> {
            MonthlyVO vo = new MonthlyVO();
            BeanUtils.copyProperties(m, vo);
            return vo;
        }).collect(Collectors.toList());
        return PageResult.of(page.getTotal(), pageNum, pageSize, page.getPages(), vos);
    }

    // ===== internal =====

    /** 申报前置：当月必须已对账，且不存在未处理差异 */
    private void requireReconciled(String month) {
        MisRecon r = reconMapper.selectOne(new LambdaQueryWrapper<MisRecon>()
                .eq(MisRecon::getPeriod, month).last("limit 1"));
        if (r == null) {
            throw new BusinessException(month + " 尚未对账，请先在【清算对账】完成账期对账再申报");
        }
        if (!"已对账".equals(r.getStatus())) {
            throw new BusinessException(month + " 对账状态为「" + r.getStatus() + "」，请先对平账期（差异需核实后确认）");
        }
    }

    private List<MisSettlement> validSettlements(LocalDate start, LocalDate end) {
        return settlementMapper.selectList(new LambdaQueryWrapper<MisSettlement>()
                .eq(MisSettlement::getStatus, 1)
                .between(MisSettlement::getBillDate, start, end)
                .orderByAsc(MisSettlement::getId));
    }

    /** 当月全部扣款：智能审核拒付(1) + 费用审核扣款(2) */
    private BigDecimal totalDeduct(String month) {
        List<MisMonthlyDeduct> all = deductMapper.selectList(new LambdaQueryWrapper<MisMonthlyDeduct>()
                .eq(MisMonthlyDeduct::getMonth, month));
        return scale(all.stream().map(d -> nz(d.getDeductAmount()))
                .reduce(BigDecimal.ZERO, BigDecimal::add));
    }

    /** 当月已日拨付金额（即时结算改革：先按日拨付，月结算时扣减） */
    private BigDecimal dailyAllocated(String month) {
        List<MisDailyAlloc> list = dailyMapper.selectList(new LambdaQueryWrapper<MisDailyAlloc>()
                .likeRight(MisDailyAlloc::getBizDate, month));
        return scale(list.stream().map(d -> nz(d.getPayAmount()))
                .reduce(BigDecimal.ZERO, BigDecimal::add));
    }

    private MisMonthly requireByMonth(String month) {
        return monthlyMapper.selectOne(new LambdaQueryWrapper<MisMonthly>()
                .eq(MisMonthly::getMonth, month).last("limit 1"));
    }

    private String statusDesc(Integer status) {
        if (status == null) {
            return "未知";
        }
        return switch (status) {
            case 1 -> "已申报";
            case 2 -> "已审核";
            case 3 -> "已拨付";
            case 4 -> "已清算";
            default -> "未知";
        };
    }

    private BigDecimal nz(BigDecimal v) {
        return v == null ? BigDecimal.ZERO : v;
    }

    private BigDecimal scale(BigDecimal v) {
        return v.setScale(2, RoundingMode.HALF_UP);
    }
}
