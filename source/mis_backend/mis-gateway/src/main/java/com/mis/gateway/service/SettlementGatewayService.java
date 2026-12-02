package com.mis.gateway.service;

import com.mis.common.base.PageVO;
import com.mis.gateway.dto.CancelSettlementDTO;
import com.mis.gateway.dto.UploadSettlementDTO;
import com.mis.gateway.vo.DayBillItemVO;
import com.mis.gateway.vo.ReceiptVO;
import com.mis.settle.vo.SettlementVO;

import java.util.List;

/**
 * 医保前置网关：4101 结算清单上传 / 4103 清单撤销 / 日对账。
 *
 * <p>编号按国标：4101 医疗保障基金结算清单上传、4103 撤销；2 字头留给实时结算
 * （2206 门诊预结算、2207 门诊结算、2208 撤销、2301 住院明细、2303 住院预结算、2304 住院结算）。
 */
public interface SettlementGatewayService {

    /** 4101 结算清单上传：校验、独立落库、独立核定，返回回执 */
    ReceiptVO receive4101(UploadSettlementDTO dto, String rawPayload);

    /** 4101 上传原文入口：解析失败按前置机口径回 infcode=-1 */
    ReceiptVO receive4101Raw(String body);

    /** 4103 结算清单撤销：冲正平台侧结算单 */
    ReceiptVO receive4103(CancelSettlementDTO dto, String rawPayload);

    /** 4103 撤销原文入口：解析失败按前置机口径回 infcode=-1 */
    ReceiptVO receive4103Raw(String body);

    /** 拉取账期内“对方账”（仅有效未撤销） */
    List<DayBillItemVO> dayBill(String billDate);

    /** 管理端：平台侧结算单分页（可按患者姓名/结算单号/账单号/交易流水/定点机构过滤） */
    PageVO<SettlementVO> settlementPage(String month, Integer status, String patientName,
                                        String settlementNo, String billNo, String tradeNo,
                                        String fixMedinsCode, int pageNum, int pageSize);

    /** 管理端：平台侧结算单明细（含 4101 原始报文） */
    SettlementVO getById(Long id);
}
