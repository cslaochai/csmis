package com.mis.insure.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDate;

/**
 * 人员增减变更（增员/减员/恢复/终止/信息变更）入参
 */
@Data
public class ChangeApplyDTO implements Serializable {

    @NotBlank(message = "身份证号不能为空")
    private String idCard;
    /** 姓名（增员时必填，可在保人员变更时可省） */
    private String personName;
    /** 变更类型：参保/续保（增员）、停保（减员）、恢复、终止、信息变更 */
    @NotBlank(message = "变更类型不能为空")
    private String changeType;
    private String changeReason;
    /** 生效日期（缺省当天） */
    private LocalDate effectiveDate;

    /** 增员用：险种（2-职工 3-居民） */
    private String insuranceType;
    /** 增员/信息变更用：参保单位 */
    private String unitName;
    /** 增员/信息变更用：缴费基数 */
    private BigDecimal payBase;
    /** 信息变更用 */
    private String phone;
    private String address;
}
