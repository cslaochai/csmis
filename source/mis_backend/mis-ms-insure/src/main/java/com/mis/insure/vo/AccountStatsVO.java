package com.mis.insure.vo;

import lombok.Data;

import java.io.Serializable;
import java.math.BigDecimal;

/**
 * 个人账户总览：余额规模、本月流入流出、今日变动笔数
 */
@Data
public class AccountStatsVO implements Serializable {

    /** 参保人个人账户余额合计 */
    private BigDecimal balanceSum;
    /** 账户人数（有账户余额的职工） */
    private Long accountCount;
    /** 本月划入合计 */
    private BigDecimal monthIn;
    /** 本月支出合计（划扣/支取/转移，取正数） */
    private BigDecimal monthOut;
    /** 今日流水笔数 */
    private Long todayCount;
    /** 流水总笔数 */
    private Long txnCount;
}
