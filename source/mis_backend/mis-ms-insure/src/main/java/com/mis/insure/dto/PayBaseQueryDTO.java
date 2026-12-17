package com.mis.insure.dto;

import com.mis.common.dto.BizPageParam;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 缴费基数申报查询
 */
@Data
@EqualsAndHashCode(callSuper = true)
public class PayBaseQueryDTO extends BizPageParam {

    /** 申报年度 */
    private String payYear;
    /** 状态（0-待申报 1-已申报 2-已审核 3-已缴费） */
    private Integer status;
}
