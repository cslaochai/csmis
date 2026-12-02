package com.mis.settle.controller;

import com.mis.common.base.PageVO;
import com.mis.common.base.Result;
import com.mis.common.dto.BizPageParam;
import com.mis.common.dto.PeriodDTO;
import com.mis.settle.service.ReconService;
import com.mis.common.vo.ActionVO;
import com.mis.settle.vo.ReconDetailVO;
import com.mis.settle.vo.ReconVO;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * 结算对账（申报前置校验，3201 对总账 / 3202 对明细账）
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

    /** 对明细账：逐笔配对结果（3202 口径） */
    @GetMapping("/detail")
    public Result<List<ReconDetailVO>> detail(@RequestParam String period) {
        return Result.success(reconService.detail(period));
    }

    /** 差异确认：核实结论落库后账期才置为已对账 */
    @PostMapping("/confirmDiff")
    public Result<ActionVO> confirmDiff(@RequestParam String period,
                                        @RequestParam(required = false) String remark) {
        return Result.success(reconService.confirmDiff(period, remark));
    }

    /** 催报清单：台账有、清单无的单据，只提示不代造 */
    @GetMapping("/missingLists")
    public Result<List<ReconDetailVO>> missingLists(@RequestParam String period) {
        return Result.success(reconService.missingLists(period));
    }
}
