package com.mis.vo;

import lombok.Data;

import java.io.Serializable;
import java.math.BigDecimal;

/**
 * 对明细账（3202）：逐笔比对平台台账与机构清单
 */
@Data
public class ReconDetailVO implements Serializable {

    /** 清单号（平台受理流水号） */
    private String listNo;
    private String billNo;
    private String patientName;
    private String encounterType;
    /** 机构清单申报统筹 */
    private BigDecimal listPay;
    /** 平台台账核定统筹 */
    private BigDecimal ledgerPay;
    /** 差额（平台 − 机构） */
    private BigDecimal diff;
    /** 比对结果：一致 / 金额不一致 / 仅平台有台账 / 仅机构有清单 */
    private String matchStatus;
}
