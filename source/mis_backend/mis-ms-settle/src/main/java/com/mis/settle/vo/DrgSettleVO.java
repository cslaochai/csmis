package com.mis.settle.vo;

import lombok.Data;

import java.math.BigDecimal;

/**
 * 医保端 DRG 分组结算结果（4101 回执与结算台共用）。
 *
 * <p>金额口径（三段式，别混）：
 * <li>{@code standardAmount} 病组支付标准 = 权重 × 费率 × 机构系数，是该病组允许的医疗总费用；</li>
 * <li>{@code payAmount} 基金应拨付 = 病组标准 − 患者个人负担（个人负担取实时结算事实，不由本端重算）；</li>
 * <li>{@code profitLoss} 医院盈亏 = 病组标准 − 实际发生费用（正数结余，负数超支）。</li>
 */
@Data
public class DrgSettleVO {

    private String settleNo;
    /** 是否成功入组（歧义组与未入组都是 false） */
    private Boolean grouped;
    /** 是否为官方歧义组（结果码合法，但无权重、无金额） */
    private Boolean ambiguous;
    private String drgCode;
    private String drgName;
    private String mdcCode;
    private String grouperVersion;
    private BigDecimal weight;
    private BigDecimal rate;
    private BigDecimal coefficient;
    private BigDecimal standardAmount;
    private BigDecimal actualAmount;
    private BigDecimal payAmount;
    private BigDecimal profitLoss;
    /** 状态（0-待入组 1-已入组 2-已结算 3-已调整） */
    private String status;
    /** 分组依据（主诊断 → MDC → ADRG → DRG，含 CC/MCC 提示） */
    private String ruleNote;
    /** 结算口径说明（正常倍率 / 低倍率按实际 / 高倍率封顶待特例单议） */
    private String settleNote;
    /** 规则来源（OFFICIAL/INFERRED/LOCAL） */
    private String ruleSource;
}