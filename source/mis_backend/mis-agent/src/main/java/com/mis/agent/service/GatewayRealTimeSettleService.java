package com.mis.agent.service;

import com.mis.agent.dto.GatewayRealTimeSettleDTO;
import com.mis.agent.vo.GatewaySettleVO;

/**
 * 网关实时结算（HIS 收费窗口直调，区别于 4101 事后报盘）。
 *
 * <ul>
 *   <li>2206 门诊预结算 / 2303 住院预结算：只算 splits 不落库</li>
 *   <li>2207 门诊结算 / 2304 住院结算：幂等落 mis_settlement、扣参保人个账、出医保结算单号</li>
 * </ul>
 *
 * <p>门诊与住院共用同一套费用分解引擎，差别只在报文编号与台账口径；编号由调用方传入，
 * 保证 mis_message 台账里记的就是实际收到的交易号。
 */
public interface GatewayRealTimeSettleService {

    /** 2206 门诊预结算 */
    GatewaySettleVO preSettle(GatewayRealTimeSettleDTO dto);

    /** 预结算，指定报文编号（2303 住院预结算用） */
    GatewaySettleVO preSettle(GatewayRealTimeSettleDTO dto, String msgType);

    /** 2207 门诊结算 */
    GatewaySettleVO formalSettle(GatewayRealTimeSettleDTO dto);

    /** 正式结算，指定报文编号（2304 住院结算用） */
    GatewaySettleVO formalSettle(GatewayRealTimeSettleDTO dto, String msgType);

    /** 原文入口：解包国标 data 节点后绑定 DTO，指定报文编号（2206/2303 预结算） */
    GatewaySettleVO preSettle(String body, String msgType);

    /** 原文入口：解包国标 data 节点后绑定 DTO，指定报文编号（2207/2304 正式结算） */
    GatewaySettleVO formalSettle(String body, String msgType);

    /** 2208 门诊结算撤销 / 2305 住院结算撤销：按原 tradeNo 冲正，个账原额退回 */
    java.util.Map<String, Object> cancelRealtime(String body, String msgType);
}
