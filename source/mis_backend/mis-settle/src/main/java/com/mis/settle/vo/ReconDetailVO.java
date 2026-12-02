package com.mis.settle.vo;

import com.fasterxml.jackson.annotation.JsonFormat;
import lombok.Data;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * 对账明细行：平台台账 vs 机构结算清单，逐笔配对结果。
 * <p>配对口径：账单号作为自然键；清单号与平台受理流水只在缺账单号时兜底。
 */
@Data
public class ReconDetailVO implements Serializable {

    /** 账单号（HIS 账单号，两侧共用的自然键） */
    private String billNo;
    /** 平台受理流水号（3201 应答带回，供机构核销） */
    private String settlementNo;
    /** 机构清单号 */
    private String listNo;

    private String medinsCode;
    private String patientName;
    private String insuranceType;
    private String encounterType;

    /** 台账申报统筹 */
    private BigDecimal ledgerPay;
    /** 清单申报统筹 */
    private BigDecimal listPay;
    /** 平台核定统筹 */
    private BigDecimal poolPay;
    /** 台账申报 - 清单申报（≠0 才是真差异） */
    private BigDecimal diff;

    /** 一致 / 金额不一致 / 缺清单 / 仅清单 / 台账已撤销 */
    private String matchStatus;
    /** 账期归属（本期 / 跨期补报） */
    private String periodTag;

    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime listUploadTime;
}
