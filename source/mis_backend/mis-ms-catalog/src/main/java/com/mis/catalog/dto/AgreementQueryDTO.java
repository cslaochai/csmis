package com.mis.catalog.dto;

import com.mis.common.dto.BizPageParam;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 定点协议分页查询
 */
@Data
@EqualsAndHashCode(callSuper = true)
public class AgreementQueryDTO extends BizPageParam {

    private Integer medinsType;
    private Integer agreementStatus;
}
