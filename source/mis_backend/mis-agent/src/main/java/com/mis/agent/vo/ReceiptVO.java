package com.mis.agent.vo;

import com.mis.domain.vo.QualityCheckSummary;
import lombok.Data;

import java.math.BigDecimal;
import java.util.List;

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
    /** 清单质控是否执行（4101 受理后同步跑，无明细/无规则时为 false） */
    private Boolean qualityChecked;
    /** 清单质控说明：未执行原因 / 命中摘要 / 无命中 */
    private String qualityNote;
    /** 质控命中条数 */
    private Integer qualityHitCount;
    /** 严重级命中条数（severity=3），>0 表示该清单存在明确违规，需整改后重报或接受扣减 */
    private Integer qualitySeriousCount;
    /** 命中涉及金额合计 */
    private BigDecimal qualityInvolveAmount;
    /** 建议扣减金额合计 */
    private BigDecimal qualityDeductAmount;
    /** 命中摘要（最多前 20 条，按严重级倒序；全量明细在医保端「清单质控」可查） */
    private List<QualityCheckSummary.Hit> qualityHits;
    private String note;
}
