package com.mis.supervise.service;

import com.mis.common.base.PageVO;
import com.mis.supervise.dto.RecoverHandleDTO;
import com.mis.supervise.dto.RecoverQueryDTO;
import com.mis.common.vo.ActionVO;
import com.mis.supervise.vo.RecoverVO;

/**
 * 违规追回
 */
public interface RecoverService {

    PageVO<RecoverVO> recoverPage(RecoverQueryDTO query);

    RecoverVO getDetail(Long id);

    /** 确认追回：待追回 → 已追回 */
    ActionVO doRecover(RecoverHandleDTO dto);

    /** 核销：待追回 → 已核销 */
    ActionVO writeOff(RecoverHandleDTO dto);
}
