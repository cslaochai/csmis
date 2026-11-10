package com.mis.catalog.dto;

import com.mis.common.dto.BizPageParam;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 三大目录分页查询
 */
@Data
@EqualsAndHashCode(callSuper = true)
public class CatalogQueryDTO extends BizPageParam {

    private String category;
    private String payClass;
}
