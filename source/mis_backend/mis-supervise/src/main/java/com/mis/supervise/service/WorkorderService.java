package com.mis.supervise.service;

import com.mis.common.base.PageVO;
import com.mis.supervise.dto.WorkorderQueryDTO;
import com.mis.supervise.vo.WorkorderVO;

/**
 * 监管工单聚合（疑点/线索/事前事中/质控结果统一视图）
 */
public interface WorkorderService {

    /**
     * 聚合分页查询四类监管待办
     */
    PageVO<WorkorderVO> workorderPage(WorkorderQueryDTO q);
}
