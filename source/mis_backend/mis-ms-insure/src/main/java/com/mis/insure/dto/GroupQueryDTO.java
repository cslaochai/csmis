package com.mis.insure.dto;

import com.mis.common.dto.BizPageParam;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 参保单位查询（keyword 匹配单位编码/名称/联系人）
 */
@Data
@EqualsAndHashCode(callSuper = true)
public class GroupQueryDTO extends BizPageParam {

    /** 类型（1-机关事业 2-企业 3-个体户 4-居民） */
    private Integer groupType;
    /** 状态（1-正常 2-停保 3-注销） */
    private Integer status;
    /** 所属统筹区 */
    private String region;
}
