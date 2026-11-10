package com.mis.catalog.service;

import com.mis.common.base.PageVO;
import com.mis.catalog.dto.AgreementQueryDTO;
import com.mis.catalog.dto.AgreementStatusDTO;
import com.mis.catalog.dto.AgreementUpsertDTO;
import com.mis.common.vo.ActionVO;
import com.mis.catalog.vo.AgreementVO;

public interface AgreementService {

    PageVO<AgreementVO> page(AgreementQueryDTO q);

    ActionVO upsert(AgreementUpsertDTO dto);

    ActionVO changeStatus(AgreementStatusDTO dto);

    ActionVO assess(Long id, Integer score);
}
