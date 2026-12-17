package com.mis.domain.service;

/**
 * 结算清单质控状态回写。
 * <p>清单实现位于 mis-ms-settle，基金监管的清单质控（mis-ms-supervise）只需回写质控状态；
 * 为避免 mis-ms-settle 与 mis-ms-supervise 互相依赖，仅把这一条窄接口放到共享层。
 */
public interface SettleListCheckWriter {

    /** 回写质控状态（清单质控完成后调用，按采集账单 bill_id 定位） */
    void updateCheckStatus(Long billId, Integer checkStatus);

    /**
     * 回写质控状态（按结算清单号定位）。
     * <p>4101 报盘路径落下的清单行没有 bill_id（清单直接从结算单生成，不经过采集账单），
     * 按 bill_id 回写会静默匹配不到任何行，质控结论就只剩回执里那一份。这条路径必须走清单号。
     */
    void updateCheckStatusByListNo(String listNo, Integer checkStatus);
}
