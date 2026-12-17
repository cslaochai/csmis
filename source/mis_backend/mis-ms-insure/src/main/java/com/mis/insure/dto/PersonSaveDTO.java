package com.mis.insure.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDate;

/**
 * 参保人新增/同步入参（管理端，也用于把 HIS 患者同步成参保人）
 */
@Data
public class PersonSaveDTO {

    @NotBlank(message = "身份证号不能为空")
    private String idCard;
    private String insuranceNo;
    @NotBlank(message = "姓名不能为空")
    private String name;
    private String gender;
    /** 出生日期（缺省时按身份证推算） */
    private LocalDate birthDate;
    /** 险种（2-城镇职工医保 3-城乡居民医保） */
    private String insuranceType;
    /** 人员类别（11-在职职工 12-退休人员 13-灵活就业 31-居民成年 32-居民学生 33-居民儿童） */
    private String personType;
    private Integer personStatus;
    /** 停保/恢复原因（变更/停保时留痕） */
    private String statusRemark;
    /** 首次参保日期（缺省取当天） */
    private LocalDate insuredDate;
    /** 参保单位 / 学校 / 社区 */
    private String unitName;
    /** 缴费基数 */
    private BigDecimal payBase;
    /** 累计缴费月数 */
    private Integer payMonths;
    /** 待遇享受状态（1-正常享受 0-暂停享受） */
    private Integer treatStatus;
    private String phone;
    private String address;
    private BigDecimal accountBalance;
    private String region;
}
