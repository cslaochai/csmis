package com.mis.insure.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

import java.io.Serializable;

/**
 * 单位参保登记入参（有 id 为变更，无 id 为登记新增）
 */
@Data
public class GroupSaveDTO implements Serializable {

    private Long id;
    /** 单位编码由系统按 G+序号 生成，不接受前端传值 */
    private String groupCode;
    @NotBlank(message = "单位名称不能为空")
    private String groupName;
    /** 类型（1-机关事业 2-企业 3-个体户 4-居民） */
    private Integer groupType;
    private String socialCreditCode;
    /** 法定代表人（信用代码带出） */
    private String legalPerson;
    /** 注册地址（信用代码带出） */
    private String address;
    private String contactName;
    private String contactPhone;
    private String region;
}

