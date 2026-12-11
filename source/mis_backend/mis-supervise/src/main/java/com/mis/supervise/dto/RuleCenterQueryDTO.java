package com.mis.supervise.dto;

import com.mis.common.dto.BizPageParam;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 规则中心聚合分页查询
 */
@Data
@EqualsAndHashCode(callSuper = true)
public class RuleCenterQueryDTO extends BizPageParam {

    /** 来源类型 1-稽核规则 2-事前事中 3-质控规则 4-反欺诈模型；空=全部 */
    private Integer sourceType;

    /** 状态 1-启用 0-停用 */
    private Integer status;

    /** 风险等级 1-3 */
    private Integer riskLevel;
}
