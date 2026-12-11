package com.mis.supervise.controller;

import com.mis.common.base.PageVO;
import com.mis.common.base.Result;
import com.mis.supervise.dto.WorkorderQueryDTO;
import com.mis.supervise.service.WorkorderService;
import com.mis.supervise.vo.WorkorderVO;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * 基金监管 - 监管工单（疑点/线索/事前事中/质控统一视图）
 */
@RestController
@RequestMapping("/supervise/workorder")
@RequiredArgsConstructor
public class WorkorderController {

    private final WorkorderService workorderService;

    @GetMapping("/listPage")
    public Result<PageVO<WorkorderVO>> listPage(WorkorderQueryDTO query) {
        return Result.success(workorderService.workorderPage(query));
    }
}
