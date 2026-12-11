package com.mis.supervise.dto;

import com.mis.common.dto.BizPageParam;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 费用审核分页查询
 */
@Data
@EqualsAndHashCode(callSuper = true)
public class AuditQueryDTO extends BizPageParam {

    private String payClass;
    private String status;
}
