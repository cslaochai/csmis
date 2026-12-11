package com.mis.settle.vo;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.fasterxml.jackson.databind.annotation.JsonSerialize;
import com.fasterxml.jackson.databind.ser.std.ToStringSerializer;
import lombok.Data;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * 结算对账出参：月度账期对账列表行。
 */
@Data
public class ReconVO implements Serializable {

    @JsonSerialize(using = ToStringSerializer.class)
    private Long id;
    /** 清算账期（yyyy-MM） */
    private String period;
    /** 平台台账笔数 */
    private Integer billCount;
    /** 机构清单笔数 */
    private Integer listCount;
    /** 对账差异笔数 */
    private Integer diffCount;
    private BigDecimal settleAmount;
    /** 平台核定统筹 */
    private BigDecimal poolAmount;
    /** 机构申报统筹（台账申报口径） */
    private BigDecimal insurancePay;
    /** 基金实际到账 */
    private BigDecimal receivedFromFund;
    /** 核定 - 申报 差额（正常业务差异，非对账差异） */
    private BigDecimal diff;
    /** 状态（待对账/存在差异/已对账） */
    private String status;
    /** 差异核实结论 */
    private String remark;
    private String confirmBy;
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime confirmTime;
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime createTime;
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime updateTime;
}
