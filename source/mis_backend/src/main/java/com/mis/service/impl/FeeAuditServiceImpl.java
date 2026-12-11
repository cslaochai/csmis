package com.mis.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.mis.common.base.PageVO;
import com.mis.dto.AuditFlowDTO;
import com.mis.dto.AuditQueryDTO;
import com.mis.entity.MisBill;
import com.mis.entity.MisFeeAudit;
import com.mis.entity.MisMonthlyDeduct;
import com.mis.entity.MisSettleList;
import com.mis.mapper.MisBillMapper;
import com.mis.mapper.MisFeeAuditMapper;
import com.mis.mapper.MisMonthlyDeductMapper;
import com.mis.mapper.MisSettleListMapper;
import com.mis.service.FeeAuditService;
import com.mis.vo.ActionVO;
import com.mis.vo.FeeAuditVO;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.BeanUtils;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.time.YearMonth;
import java.util.List;
import java.util.stream.Collectors;
import com.mis.service.impl.TodoServiceImpl;

@Service
@RequiredArgsConstructor
public class FeeAuditServiceImpl implements FeeAuditService {

    private final MisFeeAuditMapper auditMapper;
    private final MisBillMapper billMapper;
    private final MisSettleListMapper listMapper;
    private final MisMonthlyDeductMapper deductMapper;

    @Override
    public PageVO<FeeAuditVO> auditPage(AuditQueryDTO q) {
        Page<MisFeeAudit> page = new Page<>(q.getPage(), q.getSize());
        LambdaQueryWrapper<MisFeeAudit> w = new LambdaQueryWrapper<>();
        if (hasText(q.getKeyword())) {
            String kw = q.getKeyword().trim();
            w.and(x -> x.like(MisFeeAudit::getBillNo, kw)
                    .or().like(MisFeeAudit::getPatientName, kw)
                    .or().like(MisFeeAudit::getItemName, kw));
        }
        if (hasText(q.getPayClass())) {
            w.eq(MisFeeAudit::getPayClass, q.getPayClass());
        }
        if (hasText(q.getStatus())) {
            w.eq(MisFeeAudit::getStatus, q.getStatus());
        }
        w.orderByDesc(MisFeeAudit::getId);
        Page<MisFeeAudit> res = auditMapper.selectPage(page, w);
        List<FeeAuditVO> vos = res.getRecords().stream().map(a -> {
            FeeAuditVO vo = new FeeAuditVO();
            BeanUtils.copyProperties(a, vo);
            return vo;
        }).collect(Collectors.toList());
        return PageVO.of(vos, res.getTotal());
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public ActionVO pass(Long id) {
        return changeStatus(id, "已通过");
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public ActionVO reject(Long id) {
        return changeStatus(id, "已驳回");
    }

    private ActionVO changeStatus(Long id, String status) {
        MisFeeAudit a = auditMapper.selectById(id);
        if (a == null) {
            return ActionVO.fail("审核任务不存在");
        }
        if (!"待审核".equals(a.getStatus())) {
            return ActionVO.fail("该任务已审核，不可重复操作");
        }
        a.setStatus(status);
        a.setUpdateTime(LocalDateTime.now());
        auditMapper.updateById(a);

        // 审核结论落到钱上：驳回 → 生成当月扣款（月结算时扣减）；通过 → 撤销已有扣款
        if ("已驳回".equals(status)) {
            applyDeduction(a);
        } else {
            revokeDeduction(a);
        }
        // 审核办结 → 关闭对应待办
        TodoServiceImpl.closeTodo("mis_fee_audit", a.getId(), "费用审核已" + status);
        return ActionVO.ok();
    }

    @Override
    public ActionVO appeal(AuditFlowDTO dto) {
        MisFeeAudit a = auditMapper.selectById(dto.getId());
        if (a == null) {
            return ActionVO.fail("审核任务不存在");
        }
        if (!"已驳回".equals(a.getStatus())) {
            return ActionVO.fail("仅被驳回的审核任务可提起申诉");
        }
        a.setAppealReason(dto.getAppealReason());
        a.setStatus("已申诉");
        auditMapper.updateById(a);
        return ActionVO.ok();
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public ActionVO review(AuditFlowDTO dto) {
        MisFeeAudit a = auditMapper.selectById(dto.getId());
        if (a == null) {
            return ActionVO.fail("审核任务不存在");
        }
        if (!"已申诉".equals(a.getStatus())) {
            return ActionVO.fail("仅申诉中的审核任务可复审");
        }
        if (!"复审通过".equals(dto.getReviewResult()) && !"复审维持".equals(dto.getReviewResult())) {
            return ActionVO.fail("复审结论必须是 复审通过 / 复审维持");
        }
        a.setReviewResult(dto.getReviewResult());
        a.setReviewOpinion(dto.getReviewOpinion());
        a.setStatus(dto.getReviewResult());
        a.setUpdateTime(LocalDateTime.now());
        auditMapper.updateById(a);

        // 申诉成功 → 撤销扣款；维持原判 → 确保扣款存在
        if ("复审通过".equals(dto.getReviewResult())) {
            revokeDeduction(a);
            TodoServiceImpl.closeTodo("mis_fee_audit", a.getId(), "申诉复审通过，扣款撤销");
        } else {
            applyDeduction(a);
            TodoServiceImpl.closeTodo("mis_fee_audit", a.getId(), "申诉复审维持原扣款");
        }
        return ActionVO.ok();
    }

    @Override
    public ActionVO confer(AuditFlowDTO dto) {
        MisFeeAudit a = auditMapper.selectById(dto.getId());
        if (a == null) {
            return ActionVO.fail("审核任务不存在");
        }
        if (!"已申诉".equals(a.getStatus()) && !"复审通过".equals(a.getStatus()) && !"复审维持".equals(a.getStatus())) {
            return ActionVO.fail("仅申诉中或已复审的任务可合议");
        }
        a.setConferOpinion(dto.getConferOpinion());
        a.setStatus("已合议");
        auditMapper.updateById(a);
        return ActionVO.ok();
    }

    /** 审核驳回 → 生成月度扣款明细（真实口径：扣款不在审核单上体现，在月结算时统一扣减） */
    private void applyDeduction(MisFeeAudit a) {
        MisBill bill = a.getBillId() == null ? null : billMapper.selectById(a.getBillId());
        MisSettleList list = bill == null ? null : listMapper.selectOne(new LambdaQueryWrapper<MisSettleList>()
                .eq(MisSettleList::getBillId, bill.getId())
                .ne(MisSettleList::getCheckStatus, 3)
                .orderByDesc(MisSettleList::getId)
                .last("limit 1"));
        String settlementNo = list != null ? list.getListNo() : (bill != null ? bill.getBillNo() : a.getBillNo());
        String month = bill != null && bill.getSettleTime() != null
                ? YearMonth.from(bill.getSettleTime()).toString()
                : YearMonth.now().toString();
        BigDecimal amount = bill != null && bill.getInsurancePay() != null
                ? bill.getInsurancePay()
                : (a.getAmount() == null ? BigDecimal.ZERO : a.getAmount());
        // 按该结算单的实际报销比例折算违规明细对应的基金支付，避免整单拒付
        if (bill != null && bill.getTotalAmount() != null && bill.getTotalAmount().signum() > 0
                && a.getAmount() != null && a.getAmount().signum() > 0) {
            BigDecimal payRatio = bill.getInsurancePay() == null
                    ? BigDecimal.ZERO
                    : bill.getInsurancePay().divide(bill.getTotalAmount(), 4, java.math.RoundingMode.HALF_UP);
            BigDecimal converted = a.getAmount().multiply(payRatio).setScale(2, java.math.RoundingMode.HALF_UP);
            if (converted.signum() > 0 && converted.compareTo(amount) < 0) {
                amount = converted;
            }
        }
        if (amount.signum() <= 0 || settlementNo == null) {
            return;
        }
        Long exists = deductMapper.selectCount(new LambdaQueryWrapper<MisMonthlyDeduct>()
                .eq(MisMonthlyDeduct::getMonth, month)
                .eq(MisMonthlyDeduct::getSettlementNo, settlementNo)
                .eq(MisMonthlyDeduct::getDeductType, 2));
        if (exists != null && exists > 0) {
            return;
        }
        MisMonthlyDeduct d = new MisMonthlyDeduct();
        d.setMonth(month);
        d.setTradeNo(a.getBillNo());
        d.setSettlementNo(settlementNo);
        d.setDeductType(2);
        d.setDeductAmount(amount.setScale(2, java.math.RoundingMode.HALF_UP));
        String reason = "费用审核驳回：" + (a.getReason() == null || a.getReason().isBlank() ? "人工复核不通过" : a.getReason());
        d.setReason(reason.length() > 255 ? reason.substring(0, 255) : reason);
        deductMapper.insert(d);
    }

    /** 复审通过 / 审核通过 → 撤销该笔扣款（申诉成功不扣钱） */
    private void revokeDeduction(MisFeeAudit a) {
        MisBill bill = a.getBillId() == null ? null : billMapper.selectById(a.getBillId());
        MisSettleList list = bill == null ? null : listMapper.selectOne(new LambdaQueryWrapper<MisSettleList>()
                .eq(MisSettleList::getBillId, bill.getId())
                .ne(MisSettleList::getCheckStatus, 3)
                .orderByDesc(MisSettleList::getId)
                .last("limit 1"));
        String settlementNo = list != null ? list.getListNo() : (bill != null ? bill.getBillNo() : a.getBillNo());
        String month = bill != null && bill.getSettleTime() != null
                ? YearMonth.from(bill.getSettleTime()).toString()
                : YearMonth.now().toString();
        deductMapper.delete(new LambdaQueryWrapper<MisMonthlyDeduct>()
                .eq(MisMonthlyDeduct::getMonth, month)
                .eq(MisMonthlyDeduct::getSettlementNo, settlementNo)
                .eq(MisMonthlyDeduct::getDeductType, 2));
    }

    private static boolean hasText(String s) {
        return s != null && !s.trim().isEmpty();
    }
}
