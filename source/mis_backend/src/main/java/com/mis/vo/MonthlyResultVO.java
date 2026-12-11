package com.mis.vo;

import lombok.Data;

import java.io.Serializable;
import java.math.BigDecimal;
import java.util.List;

/**
 * 月度结算结果（申报→审核→拨付→清算 全量口径，即“应收 vs 实收”）
 */
@Data
public class MonthlyResultVO implements Serializable {

    private String month;
    private Integer status;
    private String statusDesc;
    private String fixMedinsCode;

    private Integer declareCount;
    /** 申报统筹（应收） */
    private BigDecimal declareAmount;
    /** 审核扣款/拒付 */
    private BigDecimal deductAmount;
    /** 质量保证金预留 */
    private BigDecimal reserveAmount;
    /** 本月应拨付 */
    private BigDecimal payableAmount;
    /** 实际已拨付 */
    private BigDecimal allocatedAmount;
    /** 本月已日拨付（月结算时扣减） */
    private BigDecimal dailyAllocAmount;
    /** 月拨付比例 */
    private BigDecimal monthlyRatio;
    /** 未按月拨付、纳入年度清算的余量 */
    private BigDecimal unallocatedAmount;

    private List<MonthlyDeductVO> deducts;
    private List<AllocationVO> allocations;
}
