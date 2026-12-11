package com.mis.catalog.controller;

import com.mis.common.base.PageVO;
import com.mis.common.base.Result;
import com.mis.catalog.dto.AgreementQueryDTO;
import com.mis.catalog.dto.AgreementStatusDTO;
import com.mis.catalog.dto.AgreementUpsertDTO;
import com.mis.catalog.service.AgreementService;
import com.mis.common.vo.ActionVO;
import com.mis.catalog.vo.AgreementVO;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * 定点医药机构协议管理
 */
@RestController
@RequestMapping("/agreement")
@RequiredArgsConstructor
public class AgreementController {

    private final AgreementService agreementService;

    @GetMapping("/listPage")
    public Result<PageVO<AgreementVO>> listPage(AgreementQueryDTO query) {
        return Result.success(agreementService.page(query));
    }

    /** 定点医疗机构下拉（异地就医备案选“就医医院”用） */
    @GetMapping("/medinsOptions")
    public Result<List<AgreementVO>> medinsOptions(@RequestParam(required = false) String keyword,
                                                   @RequestParam(required = false) Integer limit) {
        return Result.success(agreementService.medinsOptions(keyword, limit));
    }

    @PostMapping("/upsert")
    public Result<ActionVO> upsert(@RequestBody @Valid AgreementUpsertDTO dto) {
        return Result.success(agreementService.upsert(dto));
    }

    @PostMapping("/status")
    public Result<ActionVO> status(@RequestBody @Valid AgreementStatusDTO dto) {
        return Result.success(agreementService.changeStatus(dto));
    }

    @PostMapping("/assess")
    public Result<ActionVO> assess(@RequestParam Long id, @RequestParam Integer score) {
        return Result.success(agreementService.assess(id, score));
    }
}
