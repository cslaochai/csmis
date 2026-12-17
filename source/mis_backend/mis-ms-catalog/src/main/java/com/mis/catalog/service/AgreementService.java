package com.mis.catalog.service;

import com.mis.common.base.PageVO;
import com.mis.catalog.dto.AgreementQueryDTO;
import com.mis.catalog.dto.AgreementStatusDTO;
import com.mis.catalog.dto.AgreementUpsertDTO;
import com.mis.common.vo.ActionVO;
import com.mis.catalog.vo.AgreementAssessVO;
import com.mis.catalog.vo.AgreementVO;

import java.util.List;

public interface AgreementService {

    PageVO<AgreementVO> page(AgreementQueryDTO q);

    /** 定点机构下拉（异地就医备案选就医医院用）：按编码/名称模糊匹配，只返回 hospitals */
    List<AgreementVO> medinsOptions(String keyword, Integer limit);

    ActionVO upsert(AgreementUpsertDTO dto);

    ActionVO changeStatus(AgreementStatusDTO dto);

    /** 年度考核明细：分数按机构业务数据实时计算，不支持手工填分 */
    AgreementAssessVO assessDetail(String medinsCode, String year);

    /** 出具年度考核结论：重算并落 mis_agreement_assess，同时回写协议年度考核分 */
    ActionVO assessRun(Long agreementId, String year);
}
