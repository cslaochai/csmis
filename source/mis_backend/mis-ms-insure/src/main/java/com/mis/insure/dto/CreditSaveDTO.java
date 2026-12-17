package com.mis.insure.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.Data;

/**
 * 统一社会信用代码库维护（新增/修改同接口，带 id 为修改）
 */
@Data
public class CreditSaveDTO {

    private Long id;

    /** 统一社会信用代码，18 位 */
    @NotBlank(message = "统一社会信用代码不能为空")
    @Size(min = 18, max = 18, message = "统一社会信用代码为 18 位")
    private String socialCreditCode;

    @NotBlank(message = "单位名称不能为空")
    private String groupName;

    /** 类型（1-机关事业 2-企业 3-个体户 4-居民） */
    private Integer groupType;

    private String legalPerson;
    private String address;
    /** 所属统筹区 */
    private String region;
    private String remark;
}
