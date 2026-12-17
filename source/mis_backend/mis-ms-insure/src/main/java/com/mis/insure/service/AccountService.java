package com.mis.insure.service;

import com.mis.common.base.PageVO;
import com.mis.insure.dto.AccountOpDTO;
import com.mis.insure.dto.AccountTxnQueryDTO;
import com.mis.insure.vo.AccountInfoVO;
import com.mis.insure.vo.AccountTxnVO;
import com.mis.common.vo.ActionVO;

import java.math.BigDecimal;
import java.util.List;

public interface AccountService {

    PageVO<AccountTxnVO> page(AccountTxnQueryDTO q);

    /** 个人账户总览：余额合计、本月流入流出、今日笔数 */
    com.mis.insure.vo.AccountStatsVO stats();

    /** 个人账户查询（余额 + 累计划入/支出 + 明细） */
    AccountInfoVO info(String idCard);

    /** 一次性支取（清退）或转移出 */
    ActionVO operate(AccountOpDTO dto);

    /**
     * 从参保缴费记录划入个人账户。
     * <p>缴费记录（mis_insure_pay_record）是个人账户资金的唯一来源：
     * 职工医保按缴费基数的固定比例划入，居民医保不划入。
     * <p>已划入过的缴费记录不重复入账（按缴费记录 source_no 幂等）。
     *
     * @param idCard         身份证号
     * @param payRecordIds  待划入的缴费记录ID，为空表示划入该人全部未划入记录
     */
    ActionVO accrueFromPayRecord(String idCard, List<Long> payRecordIds);

    /**
     * 批量划入：对指定月份范围的所有参保缴费记录生成个人账户划入流水。
     *
     * @param payMonth 缴费月份 yyyy-MM，为空表示全部未划入记录
     */
    ActionVO accrueBatch(String payMonth);

    /**
     * 个人账户直接划入（经办手工补划 / 年终清算划入 / 演示环境按笔模拟缴费到账）。
     * <p>只对正常参保的职工医保账户生效，居民医保无个人账户。
     *
     * @param idCard 身份证号
     * @param amount 划入金额（必须大于 0）
     * @param reason 划入事由
     */
    ActionVO credit(String idCard, BigDecimal amount, String reason);
}
