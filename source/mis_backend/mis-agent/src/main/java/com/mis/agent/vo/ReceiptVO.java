package com.mis.agent.vo;

import lombok.Data;

import java.math.BigDecimal;

/**
 * 医保端报文回执（HIS 端读取 replyPayload 的字段来源）
 */
@Data
public class ReceiptVO {

    /** 0=成功，-1=失败（沿用 HIS mock 前置机口径） */
    private Integer infcode;
    private String warnMsg;
    private String errMsg;
    private String msgType;
    private String tradeNo;
    private String receiptNo;
    private String settlementNo;
    private String replyTime;
    /** 平台核定统筹（2304 有值） */
    private BigDecimal poolConfirm;
    /**
     * DRG 入组编码（4101 回执带；0000 = 未入组，歧义组返回该 ADRG 编码）
     *
     * <p>医院端拿它跟本院预判的组码比对，出「入组一致率」；不一致就是编码/清单问题，查得出来。
     */
    private String drgCode;
    private String drgName;
    /** 医保端实际使用的分组器版本（如 chs-drg-2.0），医院端据此对齐用哪个版本做预判 */
    private String grouperVersion;
    /** 权重（统筹区下发值） */
    private BigDecimal weight;
    /** 费率（元/权重） */
    private BigDecimal rate;
    /** 机构系数 */
    private BigDecimal coefficient;
    /** 病组支付标准 = 权重 × 费率 × 系数 */
    private BigDecimal standardAmount;
    /** 基金应拨付金额（病组标准 − 患者个人负担；低倍率按实际、高倍率封顶） */
    private BigDecimal payAmount;
    /** 医院盈亏（病组标准 − 实际发生费用） */
    private BigDecimal profitLoss;
    /** 分组依据（主诊断 → MDC → ADRG → DRG，含 CC/MCC 提示） */
    private String groupNote;
    /** 结算口径说明（正常倍率 / 低倍率按实际 / 高倍率封顶待特例单议） */
    private String settleNote;
    private String note;
}
