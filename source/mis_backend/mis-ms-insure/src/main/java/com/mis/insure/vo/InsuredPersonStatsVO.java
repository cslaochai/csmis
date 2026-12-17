package com.mis.insure.vo;

import lombok.Data;

import java.io.Serializable;
import java.math.BigDecimal;

/**
 * 参保概况：参保人管理页顶部统计条。
 */
@Data
public class InsuredPersonStatsVO implements Serializable {

    /** 参保人数 */
    private long total;
    /** 正常参保 */
    private long active;
    /** 停保 */
    private long suspended;
    /** 城镇职工 */
    private long employee;
    /** 城乡居民 */
    private long resident;
    /** 个人账户余额合计 */
    private BigDecimal balanceSum = BigDecimal.ZERO;
    /** 本月个账划入合计 */
    private BigDecimal monthIn = BigDecimal.ZERO;
}
