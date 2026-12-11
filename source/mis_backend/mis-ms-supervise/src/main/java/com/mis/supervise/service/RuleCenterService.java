package com.mis.supervise.service;

import com.mis.common.base.PageVO;
import com.mis.supervise.dto.RuleCenterQueryDTO;
import com.mis.supervise.vo.RuleCenterVO;
import com.mis.supervise.vo.RuleSourceStatVO;

import java.util.List;

/**
 * 规则中心（四类规则/模型配置统一视图，只读聚合）
 */
public interface RuleCenterService {

    /**
     * 聚合分页
     */
    PageVO<RuleCenterVO> ruleCenterPage(RuleCenterQueryDTO q);

    /**
     * 各来源总量与启用量统计
     */
    List<RuleSourceStatVO> summary();
}
