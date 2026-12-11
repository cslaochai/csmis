package com.mis.domain.service;

/**
 * 结算清单质控状态回写。
 * <p>清单实现位于 mis-ms-settle，基金监管的清单质控（mis-ms-supervise）只需回写质控状态；
 * 为避免 mis-ms-settle 与 mis-ms-supervise 互相依赖，仅把这一条窄接口放到共享层。
 */
public interface SettleListCheckWriter {

    /** 回写质控状态（清单质控完成后调用） */
    void updateCheckStatus(Long billId, Integer checkStatus);
}
