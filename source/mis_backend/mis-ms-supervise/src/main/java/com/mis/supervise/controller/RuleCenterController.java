package com.mis.supervise.controller;

import com.mis.common.base.PageVO;
import com.mis.common.base.Result;
import com.mis.supervise.dto.RuleCenterQueryDTO;
import com.mis.supervise.service.RuleCenterService;
import com.mis.supervise.vo.RuleCenterVO;
import com.mis.supervise.vo.RuleSourceStatVO;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/**
 * 基金监管 - 规则中心（稽核/事前事中/质控/反欺诈四类配置统一视图）
 */
@RestController
@RequestMapping("/supervise/rule-center")
@RequiredArgsConstructor
public class RuleCenterController {

    private final RuleCenterService ruleCenterService;

    @GetMapping("/listPage")
    public Result<PageVO<RuleCenterVO>> listPage(RuleCenterQueryDTO query) {
        return Result.success(ruleCenterService.ruleCenterPage(query));
    }

    @GetMapping("/summary")
    public Result<List<RuleSourceStatVO>> summary() {
        return Result.success(ruleCenterService.summary());
    }
}
