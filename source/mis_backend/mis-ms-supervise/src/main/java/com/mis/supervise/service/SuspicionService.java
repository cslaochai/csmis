package com.mis.supervise.service;

import com.mis.common.base.PageVO;
import com.mis.supervise.dto.SuspicionHandleDTO;
import com.mis.supervise.dto.SuspicionQueryDTO;
import com.mis.common.vo.ActionVO;
import com.mis.supervise.vo.SuspicionVO;

/**
 * 疑点稽核
 */
public interface SuspicionService {

    PageVO<SuspicionVO> suspicionPage(SuspicionQueryDTO query);

    /** 一键稽核：按启用规则扫描结算数据并幂等落库，返回本次新增疑点数 */
    ActionVO runAudit();

    SuspicionVO getDetail(Long id);

    /** 确认违规（并自动生成追回单） */
    ActionVO confirm(SuspicionHandleDTO dto);

    /** 排除疑点 */
    ActionVO exclude(SuspicionHandleDTO dto);
}
