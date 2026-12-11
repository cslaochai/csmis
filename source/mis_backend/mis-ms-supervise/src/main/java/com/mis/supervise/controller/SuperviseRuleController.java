package com.mis.supervise.controller;

import com.mis.common.base.PageVO;
import com.mis.common.base.Result;
import com.mis.supervise.dto.RuleQueryDTO;
import com.mis.supervise.dto.RuleStatusDTO;
import com.mis.supervise.dto.RuleUpsertDTO;
import com.mis.supervise.service.AuditRuleService;
import com.mis.common.vo.ActionVO;
import com.mis.supervise.vo.AuditRuleVO;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * 基金监管 - 规则配置
 */
@RestController
@RequestMapping("/supervise/rule")
@RequiredArgsConstructor
public class SuperviseRuleController {

    private final AuditRuleService auditRuleService;

    @GetMapping("/listPage")
    public Result<PageVO<AuditRuleVO>> listPage(RuleQueryDTO query) {
        return Result.success(auditRuleService.rulePage(query));
    }

    @PostMapping("/upsert")
    public Result<ActionVO> upsert(@RequestBody @Valid RuleUpsertDTO dto) {
        return Result.success(auditRuleService.upsert(dto));
    }

    @PostMapping("/status")
    public Result<ActionVO> status(@RequestBody @Valid RuleStatusDTO dto) {
        return Result.success(auditRuleService.changeStatus(dto));
    }

    @GetMapping("/selectList")
    public Result<List<AuditRuleVO>> selectList() {
        return Result.success(auditRuleService.enabledRules());
    }
}
