package com.mis.settle.service;

import com.mis.common.base.PageVO;
import com.mis.common.dto.BizPageParam;
import com.mis.common.vo.ActionVO;
import com.mis.settle.vo.ReconVO;

/**
 * 清算对账
 */
public interface ReconService {

    PageVO<ReconVO> reconPage(BizPageParam query);

    ActionVO doReconcile(String period);
}
