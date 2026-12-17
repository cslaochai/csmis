package com.mis.domain.vo;

import lombok.Data;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;

/**
 * 单张结算清单的质控摘要：4101 报盘关口同步质控后回给医院端的结论。
 *
 * <p>只带摘要与命中前若干条，不把全量命中明细塞进国标回执——明细已在
 * {@code mif_quality_result} 落库，由基金监管端「清单质控」页面按单号查。
 */
@Data
public class QualityCheckSummary {

    /** 是否真正执行了质控（无结算单号 / 平台未落单 / 无费用明细 / 无启用规则时为 false） */
    private boolean checked;

    /** 未执行质控的原因，checked=false 时有值 */
    private String reason;

    /** 命中条数 */
    private int hitCount;

    /** 严重级命中条数（severity=3） */
    private int seriousCount;

    /** 涉及金额合计 */
    private BigDecimal involveAmount = BigDecimal.ZERO;

    /** 建议扣减金额合计 */
    private BigDecimal deductAmount = BigDecimal.ZERO;

    /** 命中摘要（最多前 20 条，按严重级倒序） */
    private List<Hit> hits = new ArrayList<>();

    /** 质控命中的回执摘要 */
    @Data
    public static class Hit {
        /** 规则编码（与院内规则库可对齐） */
        private String ruleCode;
        private String ruleName;
        /** 严重程度（1-提示 2-警示 3-严重） */
        private Integer severity;
        /** 命中字段（如「单价」「数量」「医保编码」） */
        private String fieldName;
        private String itemName;
        private String ybCode;
        /** 命中说明（给医院端整改用） */
        private String qualityDesc;
        private BigDecimal involveAmount;
        private BigDecimal deductAmount;
    }
}
