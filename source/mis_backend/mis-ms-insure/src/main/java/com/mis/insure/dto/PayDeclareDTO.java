package com.mis.insure.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

import java.math.BigDecimal;

/**
 * 参保缴费申报（单位/个人申报当月缴费，到账后才有资格划入个人账户）
 */
@Data
public class PayDeclareDTO {

    @NotBlank(message = "身份证号不能为空")
    private String idCard;

    /** 缴费月份（yyyy-MM），不传取当前月 */
    private String payMonth;

    /** 缴费基数，不传取参保档案里登记的基数 */
    private BigDecimal payBase;

    /** 缴费类型（1-单位缴 2-个人缴 3-财政补助 4-补缴） */
    private Integer payType;

    /** 参保单位编码 */
    private String groupCode;
}
