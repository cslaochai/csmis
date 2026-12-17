package com.mis.insure.vo;

import lombok.Data;

import java.io.Serializable;

/**
 * 统一社会信用代码查得的企业信息（对接省信用代码库的返回结构）
 */
@Data
public class GroupCreditVO implements Serializable {

    /** 是否查得企业信息 */
    private boolean found;
    /** 提示：未查得 / 已登记 */
    private String tip;
    private String socialCreditCode;
    private String groupName;
    /** 类型（1-机关事业 2-企业 3-个体户 4-居民） */
    private Integer groupType;
    /** 法定代表人 */
    private String legalPerson;
    private String address;
    /** 所属统筹区（按注册地落到区县） */
    private String region;
    /** 是否已在医保登记，以及已登记的单位编码 */
    private Boolean registered;
    private String groupCode;
}
