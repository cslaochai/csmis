package com.mis.domain.service;

import com.mis.domain.vo.QualityCheckSummary;

/**
 * 结算清单质控（单张）。
 *
 * <p>4101「结算清单上传」受理后由 mis-agent 同步调用，把「事中审核」落到上传关口；
 * 实现位于 mis-ms-supervise，接口放共享层，避免 mis-agent 直接依赖基金监管模块。
 */
public interface SettleListQualityChecker {

    /**
     * 按结算单号对该张清单执行质控并留痕。
     *
     * @param billNo       结算单号（清单报文里的 visit.billNo），为空则跳过
     * @param settlementNo 结算清单号（仅用于日志追溯）
     * @return 质控摘要；未执行时 checked=false 且带 reason
     */
    QualityCheckSummary checkByBillNo(String billNo, String settlementNo);
}
