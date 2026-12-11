package com.mis.insure.controller;

import com.mis.common.base.PageVO;
import com.mis.common.base.Result;
import com.mis.insure.dto.FilingQueryDTO;
import com.mis.insure.dto.FilingUpsertDTO;
import com.mis.insure.dto.FilingAuditDTO;
import com.mis.common.dto.IdDTO;
import com.mis.insure.service.FilingService;
import com.mis.common.vo.ActionVO;
import com.mis.insure.vo.FilingVO;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

/**
 * 异地就医备案
 */
@RestController
@RequestMapping("/filing")
@RequiredArgsConstructor
public class FilingController {

    private final FilingService filingService;

    @GetMapping("/listPage")
    public Result<PageVO<FilingVO>> listPage(FilingQueryDTO query) {
        return Result.success(filingService.filingPage(query));
    }

    @PostMapping("/upsert")
    public Result<ActionVO> upsert(@RequestBody FilingUpsertDTO dto) {
        return Result.success(filingService.upsert(dto));
    }

    @PostMapping("/revoke")
    public Result<ActionVO> revoke(@RequestBody IdDTO dto) {
        return Result.success(filingService.revoke(dto.getId()));
    }

    @PostMapping("/audit")
    public Result<ActionVO> audit(@RequestBody FilingAuditDTO dto) {
        return Result.success(filingService.audit(dto.getId(), dto.isApprove()));
    }
}
