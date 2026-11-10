package com.mis.supervise.controller;

import com.mis.common.base.PageVO;
import com.mis.common.base.Result;
import com.mis.supervise.dto.TraceCodeQueryDTO;
import com.mis.supervise.dto.TraceCodeUpsertDTO;
import com.mis.supervise.dto.TraceLogQueryDTO;
import com.mis.supervise.dto.TraceVerifyDTO;
import com.mis.supervise.service.TraceService;
import com.mis.common.vo.ActionVO;
import com.mis.supervise.vo.TraceCodeVO;
import com.mis.supervise.vo.TraceLogVO;
import com.mis.supervise.vo.TraceStatsVO;
import com.mis.supervise.vo.TraceVerifyVO;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

/**
 * 药品追溯码监管
 */
@RestController
@RequestMapping("/supervise/trace")
@RequiredArgsConstructor
public class TraceController {

    private final TraceService traceService;

    @GetMapping("/code/listPage")
    public Result<PageVO<TraceCodeVO>> pageCode(@Valid TraceCodeQueryDTO q) {
        return Result.success(traceService.pageCode(q));
    }

    /** 登记追溯码（单条或批量） */
    @PostMapping("/code/register")
    public Result<ActionVO> register(@RequestBody TraceCodeUpsertDTO dto) {
        return Result.success(traceService.register(dto));
    }

    /** 单码核验 */
    @PostMapping("/verify")
    public Result<TraceVerifyVO> verify(@RequestBody @Valid TraceVerifyDTO dto) {
        return Result.success(traceService.verify(dto));
    }

    /** 结算单追溯码批量核验 */
    @PostMapping("/verifyBill")
    public Result<ActionVO> verifyBill(@RequestBody Map<String, String> body) {
        return Result.success(traceService.verifyBill(body.get("billNo")));
    }

    @GetMapping("/log/listPage")
    public Result<PageVO<TraceLogVO>> pageLog(@Valid TraceLogQueryDTO q) {
        return Result.success(traceService.pageLog(q));
    }

    @GetMapping("/stats")
    public Result<TraceStatsVO> stats() {
        return Result.success(traceService.stats());
    }
}
