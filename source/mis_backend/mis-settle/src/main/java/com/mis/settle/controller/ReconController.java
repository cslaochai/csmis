package com.mis.settle.controller;

import com.mis.common.base.PageVO;
import com.mis.common.base.Result;
import com.mis.common.dto.BizPageParam;
import com.mis.common.dto.PeriodDTO;
import com.mis.settle.service.ReconService;
import com.mis.common.vo.ActionVO;
import com.mis.settle.vo.ReconVO;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

/**
 * 清算对账
 */
@RestController
@RequestMapping("/recon")
@RequiredArgsConstructor
public class ReconController {

    private final ReconService reconService;

    @GetMapping("/listPage")
    public Result<PageVO<ReconVO>> listPage(BizPageParam query) {
        return Result.success(reconService.reconPage(query));
    }

    @PostMapping("/doReconcile")
    public Result<ActionVO> doReconcile(@RequestBody PeriodDTO dto) {
        return Result.success(reconService.doReconcile(dto.getPeriod()));
    }
}
