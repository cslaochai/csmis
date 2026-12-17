package com.mis.insure.dto;

import com.mis.common.dto.BizPageParam;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 参保变更台账查询
 */
@Data
@EqualsAndHashCode(callSuper = true)
public class ChangeQueryDTO extends BizPageParam {

    /** 变更类型（参保/续保/停保/恢复/终止/信息变更） */
    private String changeType;
    /** 身份证精确查询 */
    private String idCard;
    /** 生效日期起止 yyyy-MM-dd */
    private String beginDate;
    private String endDate;
}
