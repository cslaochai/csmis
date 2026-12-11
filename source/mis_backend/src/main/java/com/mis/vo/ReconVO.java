package com.mis.vo;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.fasterxml.jackson.databind.annotation.JsonSerialize;
import com.fasterxml.jackson.databind.ser.std.ToStringSerializer;
import lombok.Data;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * 清算对账出参：月度账期对账列表行。
 */
@Data
public class ReconVO implements Serializable {

    @JsonSerialize(using = ToStringSerializer.class)
    private Long id;
    /** 清算账期（yyyy-MM） */
    private String period;
    private Integer billCount;
    /** 机构侧清单笔数 */
    private Integer listCount;
    private BigDecimal settleAmount;
    /** 平台台账统筹合计（中心侧） */
    private BigDecimal insurancePay;
    /** 机构清单统筹合计（医院侧） */
    private BigDecimal receivedFromFund;
    private BigDecimal diff;
    /** 差异笔数（仅一方有 / 金额不一致） */
    private Integer diffCount;
    /** 状态（待对账/已对账/存在差异） */
    private String status;
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime createTime;
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime updateTime;
}
