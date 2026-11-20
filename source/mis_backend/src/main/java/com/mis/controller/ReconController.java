package com.mis.controller;

import com.mis.common.base.PageVO;
import com.mis.common.base.Result;
import com.mis.dto.BizPageParam;
import com.mis.dto.PeriodDTO;
import com.mis.service.ReconService;
import com.mis.vo.ActionVO;
import com.mis.vo.ReconDetailVO;
import com.mis.vo.ReconVO;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * 清算对账（对总账 / 对明细账）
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

    /** 对明细账：逐笔比对 */
    @GetMapping("/detail")
    public Result<List<ReconDetailVO>> detail(@RequestParam String period) {
        return Result.success(reconService.detail(period));
    }

    /** 差异核实完毕，确认账期 */
    @PostMapping("/confirmDiff")
    public Result<ActionVO> confirmDiff(@RequestParam String period,
                                       @RequestParam(required = false) String remark) {
        return Result.success(reconService.confirmDiff(period, remark));
    }

    /** 按平台台账补建缺失清单（机构补传 4101A） */
    @PostMapping("/backfillLists")
    public Result<ActionVO> backfillLists(@RequestBody PeriodDTO dto) {
        return Result.success(reconService.backfillLists(dto.getPeriod()));
    }
}
