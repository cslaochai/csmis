package com.mis.insure.vo;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.fasterxml.jackson.databind.annotation.JsonSerialize;
import com.fasterxml.jackson.databind.ser.std.ToStringSerializer;
import lombok.Data;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * 参保缴费记录（申报 → 到账 → 划入个人账户）
 */
@Data
public class PayRecordVO implements Serializable {

    @JsonSerialize(using = ToStringSerializer.class)
    private Long id;
    /** 来源单号：PAY-身份证-缴费月份 */
    private String sourceNo;
    private String idCard;
    private String personName;
    private String groupCode;
    private String payYear;
    private String payMonth;
    private String payLevelCode;
    private BigDecimal payBase;
    private BigDecimal payAmount;
    /** 应划入个人账户金额（基数 × 8%） */
    private BigDecimal accountAmount;
    private Integer payType;
    private Integer payStatus;
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime payTime;
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime createTime;
    /** 该笔缴费是否已生成划入流水 */
    private Boolean accrued;
}
