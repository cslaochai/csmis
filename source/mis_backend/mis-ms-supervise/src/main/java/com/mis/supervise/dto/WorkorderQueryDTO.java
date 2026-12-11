package com.mis.supervise.dto;

import com.mis.common.dto.BizPageParam;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 监管工单聚合分页查询
 */
@Data
@EqualsAndHashCode(callSuper = true)
public class WorkorderQueryDTO extends BizPageParam {

    /** 来源类型 1-稽核疑点 2-欺诈线索 3-事前事中 4-清单质控 */
    private Integer sourceType;

    /** 归一状态 pending/confirmed/excluded/transferred/done */
    private String statusKey;

    /** 风险等级(1-4) */
    private Integer riskLevel;
}
