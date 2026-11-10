package com.mis.insure.service;

import com.mis.common.base.PageVO;
import com.mis.insure.dto.FilingQueryDTO;
import com.mis.insure.dto.FilingUpsertDTO;
import com.mis.common.vo.ActionVO;
import com.mis.insure.vo.FilingVO;

/**
 * 异地就医备案
 */
public interface FilingService {

    PageVO<FilingVO> filingPage(FilingQueryDTO query);

    ActionVO upsert(FilingUpsertDTO dto);

    ActionVO revoke(Long id);
}
