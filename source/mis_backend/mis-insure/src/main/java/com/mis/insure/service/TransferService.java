package com.mis.insure.service;

import com.mis.common.base.PageVO;
import com.mis.insure.dto.TransferHandleDTO;
import com.mis.insure.dto.TransferQueryDTO;
import com.mis.insure.dto.TransferUpsertDTO;
import com.mis.common.vo.ActionVO;
import com.mis.insure.vo.TransferVO;

public interface TransferService {

    PageVO<TransferVO> page(TransferQueryDTO q);

    /** 发起转移接续申请 */
    ActionVO upsert(TransferUpsertDTO dto);

    /**
     * 转移处置：
     * 2-受理；3-转出；4-转入；5-完成转移（结转个人账户余额与缴费年限）。
     */
    ActionVO handle(TransferHandleDTO dto);
}
