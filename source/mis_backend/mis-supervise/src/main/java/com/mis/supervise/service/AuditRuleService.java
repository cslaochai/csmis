package com.mis.supervise.service;

import com.mis.common.base.PageVO;
import com.mis.supervise.dto.RuleQueryDTO;
import com.mis.supervise.dto.RuleStatusDTO;
import com.mis.supervise.dto.RuleUpsertDTO;
import com.mis.common.vo.ActionVO;
import com.mis.supervise.vo.AuditRuleVO;

import java.util.List;

/**
 * 监管规则
 */
public interface AuditRuleService {

    PageVO<AuditRuleVO> rulePage(RuleQueryDTO query);

    ActionVO upsert(RuleUpsertDTO dto);

    ActionVO changeStatus(RuleStatusDTO dto);

    List<AuditRuleVO> enabledRules();
}
