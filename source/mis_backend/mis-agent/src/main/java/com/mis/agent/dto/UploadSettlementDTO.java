package com.mis.agent.dto;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import lombok.Data;

import java.math.BigDecimal;
import java.util.List;

/**
 * 2304 结算信息上传报文（字段与 HIS 报盘口径一致，逐字段接收其 payload）
 */
@Data
@JsonIgnoreProperties(ignoreUnknown = true)
public class UploadSettlementDTO {

    private String msgType;
    private String tradeNo;
    private String fixMedinsCode;
    private String fixMedinsName;
    private String settlementNo;
    private String sendTime;

    private Patient patient;
    private Visit visit;
    private Fees fees;
    private Fund fund;
    private List<Item> items;

    /**
     * 诊断列表（主诊断 diagType=1 必须在第一位，其余为其他诊断）。
     *
     * <p>DRG 分组的第一事实是主诊断 + 其他诊断的 CC/MCC 级别，清单不带这组字段，
     * 医保端就只能按项目结算，永远不会产生病组结果。
     */
    private List<Diag> diags;

    /**
     * 手术操作列表（operSeq=1 为主手术）。
     *
     * <p>手术类 MDC 的入组完全靠手术编码命中集合，缺这组字段等于把外科病例全判进内科组。
     */
    private List<Oper> opers;

    @Data
    @JsonIgnoreProperties(ignoreUnknown = true)
    public static class Patient {
        private String patientNo;
        private String patientName;
        private String gender;
        private String age;
        private String idCard;
        private String insuranceNo;
        private String insuranceType;
    }

    @Data
    @JsonIgnoreProperties(ignoreUnknown = true)
    public static class Visit {
        private String billNo;
        private String encounterType;
        private String visitType;
        private String deptName;
        private String doctorName;
        private String diagnosisCode;
        private String diagnosisName;
    }

    @Data
    @JsonIgnoreProperties(ignoreUnknown = true)
    public static class Fees {
        private BigDecimal total;
        private BigDecimal drug;
        private BigDecimal inspection;
        private BigDecimal laboratory;
        private BigDecimal treatment;
        private BigDecimal material;
        private BigDecimal other;
    }

    @Data
    @JsonIgnoreProperties(ignoreUnknown = true)
    public static class Fund {
        private BigDecimal coverageRatio;
        private BigDecimal insurancePay;
        private BigDecimal personalPay;
        private BigDecimal selfPay;
    }

    @Data
    @JsonIgnoreProperties(ignoreUnknown = true)
    public static class Item {
        private Integer itemType;
        private String itemTypeName;
        private String itemCode;
        private String itemName;
        private String specification;
        private String unit;
        private BigDecimal quantity;
        private BigDecimal price;
        private BigDecimal amount;
        private BigDecimal discount;
        /** 目录类别（甲/乙/自费） */
        private Integer catalogType;
        private BigDecimal pool;
        private BigDecimal self;
    }

    @Data
    @JsonIgnoreProperties(ignoreUnknown = true)
    public static class Diag {
        /** 诊断类型（1-主诊断 2-其他诊断 3-院内感染 4-并发症） */
        private String diagType;
        private String diagCode;
        private String diagName;
        /** 入院病情（1-有 2-临床未确定 3-情况不明 4-无） */
        private String admitCondition;
    }

    @Data
    @JsonIgnoreProperties(ignoreUnknown = true)
    public static class Oper {
        /** 手术序号（1-主手术） */
        private Integer operSeq;
        private String operCode;
        private String operName;
        /** 手术日期（yyyy-MM-dd） */
        private String operDate;
        private String operLevel;
    }
}
