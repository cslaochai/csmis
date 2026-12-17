package com.mis.insure.dto;

import com.mis.common.dto.BizPageParam;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 统一社会信用代码库查询（keyword 匹配信用代码/单位名称/法人）
 */
@Data
@EqualsAndHashCode(callSuper = true)
public class CreditQueryDTO extends BizPageParam {

    /** 类型（1-机关事业 2-企业 3-个体户 4-居民） */
    private Integer groupType;
    /** 所属统筹区 */
    private String region;
    /** 数据来源（省信用代码库 / 医保登记回灌 / 手工维护） */
    private String source;
}
