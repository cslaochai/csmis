package com.mis.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.mis.common.base.PageVO;
import com.mis.common.exception.BusinessException;
import com.mis.dto.BizPageParam;
import com.mis.entity.MisRecon;
import com.mis.entity.MisSettleList;
import com.mis.entity.MisSettlement;
import com.mis.mapper.MisReconMapper;
import com.mis.mapper.MisSettleListMapper;
import com.mis.mapper.MisSettlementMapper;
import com.mis.service.ReconService;
import com.mis.service.SettleListService;
import com.mis.vo.ActionVO;
import com.mis.vo.ReconDetailVO;
import com.mis.vo.ReconVO;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.BeanUtils;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.YearMonth;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/**
 * 清算对账：平台台账（中心侧）vs 机构结算清单（医院侧），先对总账，不平再对明细账。
 */
@Service
@RequiredArgsConstructor
public class ReconServiceImpl implements ReconService {

    private final MisReconMapper reconMapper;
    private final MisSettlementMapper settlementMapper;
    private final MisSettleListMapper settleListMapper;
    private final SettleListService settleListService;

    @Override
    public PageVO<ReconVO> reconPage(BizPageParam q) {
        Page<MisRecon> page = new Page<>(q.getPage(), q.getSize());
        LambdaQueryWrapper<MisRecon> w = new LambdaQueryWrapper<>();
        w.orderByDesc(MisRecon::getPeriod);
        Page<MisRecon> res = reconMapper.selectPage(page, w);
        List<ReconVO> vos = new ArrayList<>();
        for (MisRecon r : res.getRecords()) {
            ReconVO vo = new ReconVO();
            BeanUtils.copyProperties(r, vo);
            // 列表页展示机构侧笔数/差异笔数（不改库，只做展示口径）
            List<ReconDetailVO> rows = rows(load(r.getPeriod()));
            vo.setListCount((int) rows.stream().filter(x -> x.getListPay() != null).count());
            vo.setDiffCount((int) rows.stream().filter(x -> !"一致".equals(x.getMatchStatus())).count());
            vos.add(vo);
        }
        return PageVO.of(vos, res.getTotal());
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public ActionVO doReconcile(String period) {
        YearMonth ym = parse(period);
        Data data = load(period);
        List<ReconDetailVO> rows = rows(data);

        BigDecimal ledgerFund = sum(rows.stream().map(ReconDetailVO::getLedgerPay).filter(v -> v != null)
                .collect(Collectors.toList()));
        BigDecimal listFund = sum(rows.stream().map(ReconDetailVO::getListPay).filter(v -> v != null)
                .collect(Collectors.toList()));
        BigDecimal ledgerTotal = sum(data.ledger.stream().map(MisSettlement::getTotalAmount)
                .filter(v -> v != null).collect(Collectors.toList()));
        BigDecimal diff = ledgerFund.subtract(listFund).setScale(2, java.math.RoundingMode.HALF_UP);
        long diffCount = rows.stream().filter(x -> !"一致".equals(x.getMatchStatus())).count();

        MisRecon r = reconMapper.selectOne(new LambdaQueryWrapper<MisRecon>()
                .eq(MisRecon::getPeriod, period).last("limit 1"));
        if (r == null) {
            r = new MisRecon();
            r.setPeriod(period);
        }
        r.setBillCount((int) rows.stream().filter(x -> x.getLedgerPay() != null).count());
        r.setSettleAmount(ledgerTotal);
        r.setInsurancePay(ledgerFund);
        r.setReceivedFromFund(listFund);
        r.setDiff(diff);
        r.setStatus(diff.signum() == 0 && diffCount == 0 ? "已对账" : "存在差异");
        if (r.getId() == null) {
            reconMapper.insert(r);
        } else {
            reconMapper.updateById(r);
        }

        if ("已对账".equals(r.getStatus())) {
            return ActionVO.ok();
        }
        return ActionVO.fail(period + " 对账不平：平台台账 " + ledgerFund + "，机构清单 " + listFund
                + "，差异 " + diff + "，差异笔数 " + diffCount + "。请点「对明细账」核实后确认");
    }

    @Override
    public List<ReconDetailVO> detail(String period) {
        return rows(load(period));
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public ActionVO confirmDiff(String period, String remark) {
        MisRecon r = reconMapper.selectOne(new LambdaQueryWrapper<MisRecon>()
                .eq(MisRecon::getPeriod, period).last("limit 1"));
        if (r == null) {
            return ActionVO.fail("账期不存在，请先执行对账");
        }
        if ("已对账".equals(r.getStatus())) {
            return ActionVO.fail("该账期已对账");
        }
        r.setStatus("已对账");
        r.setUpdateTime(LocalDateTime.now());
        reconMapper.updateById(r);
        if (remark != null && !remark.isBlank()) {
            // 差异说明落到备注（mis_recon 无 remark 列，借用 diff 只存数值，这里以日志留痕）
            org.slf4j.LoggerFactory.getLogger(ReconServiceImpl.class)
                    .info("[对账差异确认] {} 差异 {}：{}", period, r.getDiff(), remark);
        }
        return ActionVO.ok();
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public ActionVO backfillLists(String period) {
        Data data = load(period);
        int n = 0;
        for (MisSettlement s : data.ledger) {
            String no = s.getSettlementNo() == null ? s.getTradeNo() : s.getSettlementNo();
            if (no == null || no.isBlank()) {
                continue;
            }
            Long exists = settleListMapper.selectCount(new LambdaQueryWrapper<MisSettleList>()
                    .eq(MisSettleList::getListNo, no));
            if (exists != null && exists > 0) {
                continue;
            }
            if (settleListService.ensureFromSettlement(s) != null) {
                n++;
            }
        }
        return ActionVO.matched(n);
    }

    // ================= internal =================

    /** 一次性加载账期的两侧数据 */
    private Data load(String period) {
        YearMonth ym = parse(period);
        LocalDate start = ym.atDay(1);
        LocalDate end = ym.atEndOfMonth();
        Data d = new Data();
        d.ledger = settlementMapper.selectList(new LambdaQueryWrapper<MisSettlement>()
                .eq(MisSettlement::getStatus, 1)
                .between(MisSettlement::getBillDate, start, end)
                .orderByAsc(MisSettlement::getId));
        d.lists = settleListMapper.selectList(new LambdaQueryWrapper<MisSettleList>()
                .ne(MisSettleList::getCheckStatus, 3)
                .ge(MisSettleList::getUploadTime, start.atStartOfDay())
                .lt(MisSettleList::getUploadTime, end.plusDays(1).atStartOfDay())
                .orderByAsc(MisSettleList::getId));
        return d;
    }

    /** 逐笔比对：清单号 ↔ 平台受理流水号 */
    private List<ReconDetailVO> rows(Data data) {
        Map<String, ReconDetailVO> map = new LinkedHashMap<>();
        for (MisSettlement s : data.ledger) {
            String no = s.getSettlementNo() == null ? s.getTradeNo() : s.getSettlementNo();
            ReconDetailVO vo = new ReconDetailVO();
            vo.setListNo(no);
            vo.setBillNo(s.getBillNo());
            vo.setPatientName(s.getPatientName());
            vo.setEncounterType(s.getEncounterType());
            vo.setLedgerPay(s.getPoolConfirm() == null ? s.getInsurancePay() : s.getPoolConfirm());
            map.put(no, vo);
        }
        for (MisSettleList l : data.lists) {
            ReconDetailVO vo = map.get(l.getListNo());
            if (vo == null) {
                vo = new ReconDetailVO();
                vo.setListNo(l.getListNo());
                vo.setBillNo(l.getBillNo());
                vo.setPatientName(l.getPatientName());
                vo.setEncounterType(l.getEncounterType());
                map.put(l.getListNo(), vo);
            }
            vo.setListPay(l.getInsurancePay());
        }
        List<ReconDetailVO> rows = new ArrayList<>();
        for (ReconDetailVO vo : map.values()) {
            BigDecimal lp = vo.getListPay();
            BigDecimal lg = vo.getLedgerPay();
            if (lg == null) {
                vo.setMatchStatus("仅机构有清单");
                vo.setDiff(lp == null ? BigDecimal.ZERO : lp.setScale(2, java.math.RoundingMode.HALF_UP));
            } else if (lp == null) {
                vo.setMatchStatus("仅平台有台账");
                vo.setDiff(lg.setScale(2, java.math.RoundingMode.HALF_UP).negate());
            } else {
                BigDecimal d = lg.subtract(lp).setScale(2, java.math.RoundingMode.HALF_UP);
                vo.setDiff(d);
                vo.setMatchStatus(d.abs().compareTo(new BigDecimal("0.01")) < 0 ? "一致" : "金额不一致");
            }
            rows.add(vo);
        }
        return rows;
    }

    private BigDecimal sum(List<BigDecimal> list) {
        return list.stream().reduce(BigDecimal.ZERO, BigDecimal::add).setScale(2, java.math.RoundingMode.HALF_UP);
    }

    private YearMonth parse(String period) {
        try {
            return YearMonth.parse(period);
        } catch (Exception e) {
            throw new BusinessException("账期格式应为 yyyy-MM：" + period);
        }
    }

    private static class Data {
        List<MisSettlement> ledger = new ArrayList<>();
        List<MisSettleList> lists = new ArrayList<>();
    }
}
