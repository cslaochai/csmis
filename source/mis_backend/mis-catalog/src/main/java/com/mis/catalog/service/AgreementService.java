package com.mis.catalog.service;

import com.mis.common.base.PageVO;
import com.mis.catalog.dto.AgreementQueryDTO;
import com.mis.catalog.dto.AgreementStatusDTO;
import com.mis.catalog.dto.AgreementUpsertDTO;
import com.mis.common.vo.ActionVO;
import com.mis.catalog.vo.AgreementVO;

import java.util.List;

public interface AgreementService {

    PageVO<AgreementVO> page(AgreementQueryDTO q);

    /** 定点机构下拉（异地就医备案选就医医院用）：按编码/名称模糊匹配，只返回 hospitals */
    List<AgreementVO> medinsOptions(String keyword, Integer limit);

    ActionVO upsert(AgreementUpsertDTO dto);

    ActionVO changeStatus(AgreementStatusDTO dto);

    ActionVO assess(Long id, Integer score);
}
