package com.mis.insure.dto;

import com.mis.common.dto.BizPageParam;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 异地就医备案分页查询
 */
@Data
@EqualsAndHashCode(callSuper = true)
public class FilingQueryDTO extends BizPageParam {

    /** 状态码值（0-审核中 1-已备案 2-已失效 3-已撤销 4-已驳回） */
    private Integer status;
}
