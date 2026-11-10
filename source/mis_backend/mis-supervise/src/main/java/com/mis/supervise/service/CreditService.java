package com.mis.supervise.service;

import com.mis.common.base.PageVO;
import com.mis.supervise.dto.CreditQueryDTO;
import com.mis.supervise.dto.CreditScoreDTO;
import com.mis.supervise.dto.CreditUpsertDTO;
import com.mis.common.vo.ActionVO;
import com.mis.supervise.vo.CreditVO;

public interface CreditService {

    PageVO<CreditVO> page(CreditQueryDTO q);

    ActionVO upsert(CreditUpsertDTO dto);

    /** 记分 / 评价：更新评分、等级、违规次数、奖惩类型 */
    ActionVO record(CreditScoreDTO dto);
}
