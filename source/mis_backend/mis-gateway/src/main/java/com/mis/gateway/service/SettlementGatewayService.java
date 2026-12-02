package com.mis.gateway.service;

import com.mis.common.base.PageVO;
import com.mis.gateway.dto.CancelSettlementDTO;
import com.mis.gateway.dto.UploadSettlementDTO;
import com.mis.gateway.vo.DayBillItemVO;
import com.mis.gateway.vo.ReceiptVO;
import com.mis.settle.vo.SettlementVO;

import java.util.List;
import java.util.Map;

/**
 * 医保前置网关的「医疗保障基金结算清单」域（国标 41xx）。
 *
 * <p>编号口径（依据《定点医药机构接口规范（基线版）V1.2.02》表 1）：
 * <ul>
 *   <li>4101 结算清单信息上传（4101A 为同一交易的分期编号，两号并存）</li>
 *   <li>4102 结算清单状态修改 —— 机构撤回已提交清单走这里，不叫「撤销」</li>
 *   <li>4103 结算清单详细信息查询</li>
 *   <li>4104 结算清单质控结果查询</li>
 *   <li>4105 结算清单数量统计查询</li>
 * </ul>
 * 2 字头留给实时结算：2206/2207/2208 门诊、2303/2304/2305 住院。
 */
public interface SettlementGatewayService {

    /** 4101 结算清单上传：校验、独立落库、独立核定，返回回执 */
    ReceiptVO receive4101(UploadSettlementDTO dto, String rawPayload);

    /** 4101 上传原文入口：解析失败按前置机口径回 infcode=-1 */
    ReceiptVO receive4101Raw(String body);

    /** 4102 结算清单状态修改（撤回）：把已提交清单置回「已结算」，冲正平台侧结算单 */
    ReceiptVO modify4102(CancelSettlementDTO dto, String rawPayload);

    /** 4102 原文入口 */
    ReceiptVO modify4102Raw(String body);

    /** 4103 结算清单详细信息查询：按 list_no / bill_no / 身份证查清单及明细 */
    Map<String, Object> query4103(String body);

    /** 4104 结算清单质控结果查询：按 bill_no / list_no 查质控问题明细 */
    Map<String, Object> quality4104(String body);

    /** 4105 结算清单数量统计查询：按上传日期区间与质控状态统计 */
    Map<String, Object> count4105(String body);

    /** 拉取账期内“对方账”（仅有效未撤销） */
    List<DayBillItemVO> dayBill(String billDate);

    /** 管理端：平台侧结算单分页（可按患者姓名/结算单号/账单号/交易流水/定点机构过滤） */
    PageVO<SettlementVO> settlementPage(String month, Integer status, String patientName,
                                        String settlementNo, String billNo, String tradeNo,
                                        String fixMedinsCode, int pageNum, int pageSize);

    /** 管理端：平台侧结算单明细（含 4101 原始报文） */
    SettlementVO getById(Long id);
}
