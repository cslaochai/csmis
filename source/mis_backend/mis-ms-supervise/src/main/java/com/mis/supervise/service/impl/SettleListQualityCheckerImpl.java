package com.mis.supervise.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.mis.domain.entity.MisBill;
import com.mis.domain.entity.MisFeeItem;
import com.mis.domain.mapper.MisBillMapper;
import com.mis.domain.mapper.MisFeeItemMapper;
import com.mis.domain.service.SettleListCheckWriter;
import com.mis.domain.service.SettleListQualityChecker;
import com.mis.domain.vo.QualityCheckSummary;
import com.mis.supervise.engine.QualityEngine;
import com.mis.supervise.engine.QualityHitWriter;
import com.mis.supervise.entity.MifQualityRule;
import com.mis.supervise.mapper.MifQualityRuleMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

import java.math.BigDecimal;
import java.util.List;
import java.util.stream.Collectors;

/**
 * 结算清单单张质控：4101 报盘受理后由 mis-agent 同步调用，把「事中审核」落到上传关口。
 *
 * <p>与 {@code QualityService#check()} 的批量质控共用 {@link QualityEngine} 与 {@link QualityHitWriter}，
 * 判重口径一致：同一清单重复上传不会重复留痕，医院整改后重报按新命中补记。
 */
@Service
@Slf4j
@RequiredArgsConstructor
public class SettleListQualityCheckerImpl implements SettleListQualityChecker {

    /** 回执里最多带回的命中条数（全量明细已落 mif_quality_result） */
    private static final int RECEIPT_HIT_LIMIT = 20;

    /** 费用明细归属类型：2-结算单（与 QualityServiceImpl#loadItemsByBill 同口径） */
    private static final int OWNER_TYPE_BILL = 2;

    private final MisBillMapper billMapper;
    private final MisFeeItemMapper feeItemMapper;
    private final MifQualityRuleMapper ruleMapper;
    private final QualityEngine qualityEngine;
    private final QualityHitWriter hitWriter;
    private final SettleListCheckWriter settleListCheckWriter;

    @Override
    public QualityCheckSummary checkByBillNo(String billNo, String settlementNo) {
        QualityCheckSummary summary = new QualityCheckSummary();
        if (!StringUtils.hasText(billNo)) {
            summary.setReason("清单报文未带结算单号（visit.billNo），跳过清单质控");
            return summary;
        }
        MisBill bill = billMapper.selectOne(new LambdaQueryWrapper<MisBill>()
                .eq(MisBill::getBillNo, billNo).last("limit 1"));
        if (bill == null) {
            summary.setReason("结算单 " + billNo + " 尚未在本平台落单，暂无可质控费用明细");
            return summary;
        }
        List<MisFeeItem> items = feeItemMapper.selectList(new LambdaQueryWrapper<MisFeeItem>()
                .eq(MisFeeItem::getOwnerType, OWNER_TYPE_BILL)
                .eq(MisFeeItem::getOwnerId, bill.getId()));
        if (items.isEmpty()) {
            summary.setReason("结算单 " + billNo + " 无费用明细，跳过清单质控");
            return summary;
        }
        List<MifQualityRule> rules = ruleMapper.selectList(new LambdaQueryWrapper<MifQualityRule>()
                .eq(MifQualityRule::getStatus, 1));
        if (rules.isEmpty()) {
            summary.setReason("无启用的清单质控规则");
            return summary;
        }

        QualityEngine.Ctx ctx = qualityEngine.loadContext();
        List<QualityEngine.Hit> hits = qualityEngine.check(bill, items, rules, ctx);

        BigDecimal involve = BigDecimal.ZERO;
        BigDecimal deduct = BigDecimal.ZERO;
        int serious = 0;
        for (QualityEngine.Hit h : hits) {
            hitWriter.save(h);
            involve = involve.add(h.getInvolveAmount() == null ? BigDecimal.ZERO : h.getInvolveAmount());
            deduct = deduct.add(h.getDeductAmount() == null ? BigDecimal.ZERO : h.getDeductAmount());
            if (h.getSeverity() != null && h.getSeverity() == 3) {
                serious++;
            }
        }

        summary.setChecked(true);
        summary.setHitCount(hits.size());
        summary.setSeriousCount(serious);
        summary.setInvolveAmount(involve);
        summary.setDeductAmount(deduct);
        summary.setHits(hits.stream()
                .sorted((a, b) -> Integer.compare(severityOf(b), severityOf(a)))
                .limit(RECEIPT_HIT_LIMIT)
                .map(this::toBrief)
                .collect(Collectors.toList()));

        // 清单质控状态回写：有命中 → 2-质控异常；无命中 → 1-通过
        // 按结算清单号回写而不是 bill_id：4101 落下的清单行不挂采集账单，bill_id 为空，
        // 按 id 回写会静默更新 0 行，界面永远显示「未质控」。
        settleListCheckWriter.updateCheckStatusByListNo(settlementNo, hits.isEmpty() ? 1 : 2);

        log.info("[4101 质控] 清单 {} / 结算单 {} 命中 {} 条（严重 {} 条），涉及 {} 元，建议扣减 {} 元",
                settlementNo, billNo, hits.size(), serious, involve, deduct);
        return summary;
    }

    private int severityOf(QualityEngine.Hit h) {
        return h.getSeverity() == null ? 0 : h.getSeverity();
    }

    private QualityCheckSummary.Hit toBrief(QualityEngine.Hit h) {
        QualityCheckSummary.Hit b = new QualityCheckSummary.Hit();
        b.setRuleCode(h.getRuleCode());
        b.setRuleName(h.getRuleName());
        b.setSeverity(h.getSeverity());
        b.setFieldName(h.getFieldName());
        b.setItemName(h.getItemName());
        b.setYbCode(h.getYbCode());
        b.setQualityDesc(h.getQualityDesc());
        b.setInvolveAmount(h.getInvolveAmount());
        b.setDeductAmount(h.getDeductAmount());
        return b;
    }
}
