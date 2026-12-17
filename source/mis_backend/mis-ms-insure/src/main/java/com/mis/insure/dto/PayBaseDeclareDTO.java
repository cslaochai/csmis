package com.mis.insure.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

import java.io.Serializable;

/**
 * 缴费基数申报入参（按单位、按年度申报，基数合计取单位在保职工当前基数之和）
 */
@Data
public class PayBaseDeclareDTO implements Serializable {

    @NotBlank(message = "单位编码不能为空")
    private String groupCode;
    /** 申报年度，缺省当年 */
    private String payYear;
}
