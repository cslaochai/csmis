package com.mis.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.mis.common.base.PageVO;
import com.mis.config.MisProperties;
import com.mis.dto.SettleListQueryDTO;
import com.mis.entity.MisBill;
import com.mis.entity.MisFeeItem;
import com.mis.entity.MisSettleList;
import com.mis.entity.MisSettlement;
import com.mis.mapper.MisSettleListMapper;
import com.mis.service.SettleListService;
import com.mis.vo.ActionVO;
import com.mis.vo.SettleListVO;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.BeanUtils;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.concurrent.atomic.AtomicLong;

import com.mis.service.impl.TodoServiceImpl;

/**
 * 结算清单服务实现
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class SettleListServiceImpl implements SettleListService {

    private final MisSettleListMapper listMapper;
    private final MisProperties properties;

    private static final AtomicLong SEQ = new AtomicLong(System.currentTimeMillis() % 100000);

    @Override
    public PageVO<SettleListVO> page(SettleListQueryDTO q) {
        LambdaQueryWrapper<MisSettleList> w = new LambdaQueryWrapper<>();
        if (StringUtils.hasText(q.getListNo())) {
            w.like(MisSettleList::getListNo, q.getListNo().trim());
        }
        if (StringUtils.hasText(q.getBillNo())) {
            w.like(MisSettleList::getBillNo, q.getBillNo().trim());
        }
        if (StringUtils.hasText(q.getMedinsCode())) {
            w.eq(MisSettleList::getMedinsCode, q.getMedinsCode());
        }
        if (StringUtils.hasText(q.getPatientName())) {
            w.like(MisSettleList::getPatientName, q.getPatientName());
        }
        if (StringUtils.hasText(q.getInsuranceType())) {
            w.eq(MisSettleList::getInsuranceType, q.getInsuranceType());
        }
        if (StringUtils.hasText(q.getEncounterType())) {
            w.eq(MisSettleList::getEncounterType, q.getEncounterType());
        }
        if (q.getCheckStatus() != null) {
            w.eq(MisSettleList::getCheckStatus, q.getCheckStatus());
        }
        if (StringUtils.hasText(q.getUploadBatchNo())) {
            w.eq(MisSettleList::getUploadBatchNo, q.getUploadBatchNo());
        }
        if (StringUtils.hasText(q.getKeyword())) {
            String k = q.getKeyword();
            w.and(x -> x.like(MisSettleList::getListNo, k)
                    .or().like(MisSettleList::getBillNo, k)
                    .or().like(MisSettleList::getPatientName, k));
        }
        w.orderByDesc(MisSettleList::getId);

        IPage<MisSettleList> pg = listMapper.selectPage(new Page<>(q.getPage(), q.getSize()), w);
        List<SettleListVO> list = pg.getRecords().stream().map(this::toVO).toList();
        return PageVO.of(list, pg.getTotal());
    }

    @Override
    public String generate(MisBill bill, List<MisFeeItem> items) {
        if (bill == null || bill.getId() == null) {
            return null;
        }
        // 幂等：同一结算单已有未作废清单则跳过
        Long exists = listMapper.selectCount(new LambdaQueryWrapper<MisSettleList>()
                .eq(MisSettleList::getBillId, bill.getId())
                .ne(MisSettleList::getCheckStatus, 3));
        if (exists != null && exists > 0) {
            return null;
        }

        MisSettleList l = new MisSettleList();
        l.setListNo("QL" + LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyyMMdd"))
                + String.format("%06d", SEQ.incrementAndGet()));
        l.setBillId(bill.getId());
        l.setBillNo(bill.getBillNo());
        l.setMedinsCode(properties.getMedins().getCode());
        l.setMedinsName(properties.getMedins().getName());
        l.setPatientName(bill.getPatientName());
        l.setIdCardMask(bill.getIdCardMask());
        l.setInsuranceType(bill.getInsuranceType());
        l.setEncounterType(bill.getSettleType());
        l.setItemCount(items == null ? 0 : items.size());
        l.setTotalAmount(bill.getTotalAmount() == null ? BigDecimal.ZERO : bill.getTotalAmount());
        l.setInsurancePay(bill.getInsurancePay() == null ? BigDecimal.ZERO : bill.getInsurancePay());
        l.setListVersion("1.0");
        l.setUploadBatchNo(batchNo());
        l.setCheckStatus(0);
        l.setUploadTime(LocalDateTime.now());
        listMapper.insert(l);
        return l.getListNo();
    }

    @Override
    public ActionVO voidList(Long billId, String reason) {
        if (billId == null) {
            return ActionVO.fail("结算单ID不能为空");
        }
        MisSettleList l = listMapper.selectOne(new LambdaQueryWrapper<MisSettleList>()
                .eq(MisSettleList::getBillId, billId)
                .ne(MisSettleList::getCheckStatus, 3)
                .orderByDesc(MisSettleList::getId)
                .last("limit 1"));
        if (l == null) {
            return ActionVO.fail("未找到该结算单的有效清单");
        }
        l.setCheckStatus(3);
        listMapper.updateById(l);
        return ActionVO.ok();
    }

    @Override
    public void updateCheckStatus(Long billId, Integer checkStatus) {
        if (billId == null || checkStatus == null) {
            return;
        }
        MisSettleList l = listMapper.selectOne(new LambdaQueryWrapper<MisSettleList>()
                .eq(MisSettleList::getBillId, billId)
                .ne(MisSettleList::getCheckStatus, 3)
                .orderByDesc(MisSettleList::getId)
                .last("limit 1"));
        if (l != null) {
            l.setCheckStatus(checkStatus);
            listMapper.updateById(l);
        }
    }

    @Override
    public MisSettleList activeByBill(Long billId) {
        if (billId == null) {
            return null;
        }
        return listMapper.selectOne(new LambdaQueryWrapper<MisSettleList>()
                .eq(MisSettleList::getBillId, billId)
                .ne(MisSettleList::getCheckStatus, 3)
                .orderByDesc(MisSettleList::getId)
                .last("limit 1"));
    }

    @Override
    public ActionVO check(Long id, Integer checkStatus, String reason) {
        if (id == null) {
            return ActionVO.fail("清单ID不能为空");
        }
        if (checkStatus == null || (checkStatus != 1 && checkStatus != 2)) {
            return ActionVO.fail("质控结论只能是 1-通过 / 2-退回整改");
        }
        MisSettleList l = listMapper.selectById(id);
        if (l == null) {
            return ActionVO.fail("结算清单不存在");
        }
        if (l.getCheckStatus() != null && l.getCheckStatus() == 3) {
            return ActionVO.fail("清单已作废，不能质控");
        }
        l.setCheckStatus(checkStatus);
        listMapper.updateById(l);

        if (checkStatus == 1) {
            TodoServiceImpl.closeTodo("mis_settle_list", l.getId(), "清单质控通过");
        } else {
            // 退回整改：关闭原待质控，重新派给经办科室改单
            TodoServiceImpl.closeTodo("mis_settle_list", l.getId(), "清单退回整改");
            TodoServiceImpl.pushTodo("mis_settle_list_rect",
                    "清单退回整改：" + l.getListNo() + (reason == null || reason.isBlank() ? "" : " " + reason),
                    "mis_settle_list", l.getId(), l.getListNo(), "经办员A", 2L, 1);
        }
        return ActionVO.ok();
    }

    @Override
    public MisSettleList ensureFromSettlement(com.mis.entity.MisSettlement s) {
        if (s == null || s.getSettlementNo() == null || s.getSettlementNo().isBlank()) {
            return null;
        }
        MisSettleList exist = listMapper.selectOne(new LambdaQueryWrapper<MisSettleList>()
                .eq(MisSettleList::getListNo, s.getSettlementNo())
                .orderByDesc(MisSettleList::getId)
                .last("limit 1"));
        if (exist != null) {
            // 撤销后重报：原清单已作废的，恢复为待质控并按新台账刷新金额
            if (exist.getCheckStatus() != null && exist.getCheckStatus() == 3) {
                exist.setCheckStatus(0);
                exist.setUploadTime(LocalDateTime.now());
                exist.setUploadBatchNo("YB" + LocalDate.now().format(DateTimeFormatter.ofPattern("yyyyMMdd")));
                exist.setInsurancePay(s.getPoolConfirm() == null
                        ? (s.getInsurancePay() == null ? BigDecimal.ZERO : s.getInsurancePay())
                        : s.getPoolConfirm());
                listMapper.updateById(exist);
            }
            return exist;
        }
        MisSettleList l = new MisSettleList();
        // 2304 报盘的清单号就是平台受理流水，保证对账两侧按同一主键比对
        l.setListNo(s.getSettlementNo());
        l.setBillNo(s.getBillNo());
        l.setMedinsCode(s.getFixMedinsCode() == null ? properties.getMedins().getCode() : s.getFixMedinsCode());
        l.setMedinsName(properties.getMedins().getName());
        l.setPatientName(s.getPatientName());
        l.setIdCardMask(mask(s.getIdCard()));
        l.setInsuranceType(s.getInsuranceType());
        l.setEncounterType(s.getEncounterType());
        l.setItemCount(0);
        l.setTotalAmount(s.getTotalAmount() == null ? BigDecimal.ZERO : s.getTotalAmount());
        l.setInsurancePay(s.getPoolConfirm() == null
                ? (s.getInsurancePay() == null ? BigDecimal.ZERO : s.getInsurancePay())
                : s.getPoolConfirm());
        l.setListVersion("1.0");
        l.setUploadBatchNo("YB" + LocalDate.now().format(DateTimeFormatter.ofPattern("yyyyMMdd")));
        l.setCheckStatus(0);
        l.setUploadTime(LocalDateTime.now());
        listMapper.insert(l);
        return l;
    }

    @Override
    public void voidBySettlementNo(String settlementNo, String reason) {
        if (settlementNo == null || settlementNo.isBlank()) {
            return;
        }
        MisSettleList l = listMapper.selectOne(new LambdaQueryWrapper<MisSettleList>()
                .eq(MisSettleList::getListNo, settlementNo)
                .orderByDesc(MisSettleList::getId)
                .last("limit 1"));
        if (l == null) {
            return;
        }
        l.setCheckStatus(3);
        listMapper.updateById(l);
        TodoServiceImpl.closeTodo("mis_settle_list", l.getId(), reason == null ? "报盘撤销，清单作废" : reason);
    }

    private String mask(String idCard) {
        if (idCard == null || idCard.length() < 8) {
            return idCard;
        }
        return idCard.substring(0, 4) + "**********" + idCard.substring(idCard.length() - 4);
    }

    @Override
    public SettleListVO detail(Long id) {
        MisSettleList l = listMapper.selectById(id);
        return l == null ? null : toVO(l);
    }

    /** 上传批次号：按天分组，同一天的清单归入同一批次 */
    private String batchNo() {
        return "PC" + LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyyMMdd"));
    }

    private SettleListVO toVO(MisSettleList e) {
        SettleListVO vo = new SettleListVO();
        BeanUtils.copyProperties(e, vo);
        return vo;
    }
}
