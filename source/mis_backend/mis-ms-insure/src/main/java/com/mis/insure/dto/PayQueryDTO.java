package com.mis.insure.dto;

import com.mis.common.dto.BizPageParam;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 参保缴费记录查询
 */
@Data
@EqualsAndHashCode(callSuper = true)
public class PayQueryDTO extends BizPageParam {

    /** 缴费月份 yyyy-MM */
    private String payMonth;
    /** 状态（1-已到账 2-待到账 3-已退费） */
    private Integer payStatus;
    /** 身份证号精确查询 */
    private String idCard;
}
