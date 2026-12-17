package com.mis.insure.service;

import com.mis.common.vo.ActionVO;
import com.mis.insure.dto.PayDeclareDTO;
import com.mis.insure.dto.PayQueryDTO;
import com.mis.common.base.PageVO;
import com.mis.insure.vo.PayRecordVO;

/**
 * 参保缴费：申报（待到账） → 到账确认。到账后的记录才允许划入个人账户。
 *
 * <p>来源单号统一按 {@code PAY-<身份证>-<缴费月份>} 生成，同一个人同一个月只会有一条，
 * 重复申报会被挡掉，划入流水也用这个单号做幂等键。
 */
public interface PayService {

    /** 缴费记录分页（含「是否已划入个账」标记） */
    PageVO<PayRecordVO> page(PayQueryDTO q);

    /** 单位/个人申报当月缴费，落一条「待到账」记录 */
    ActionVO declare(PayDeclareDTO dto);

    /** 缴费到账确认（基金到账）：待到账 → 已到账 */
    ActionVO receive(String idCard, String payMonth);

    /** 申报并立即到账，供仿真与联调一步到位 */
    ActionVO declareAndReceive(PayDeclareDTO dto);
}
