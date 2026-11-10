package com.mis.supervise.service;

import com.mis.common.base.PageVO;
import com.mis.supervise.dto.KnowledgeQueryDTO;
import com.mis.supervise.dto.KnowledgeUpsertDTO;
import com.mis.common.vo.ActionVO;
import com.mis.supervise.vo.KnowledgeVO;

public interface KnowledgeService {

    PageVO<KnowledgeVO> page(KnowledgeQueryDTO q);

    ActionVO upsert(KnowledgeUpsertDTO dto);

    ActionVO changeStatus(Long id, Integer status);

    KnowledgeVO detail(Long id);
}
