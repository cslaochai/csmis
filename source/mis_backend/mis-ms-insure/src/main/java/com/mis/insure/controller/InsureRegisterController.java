package com.mis.insure.controller;

import com.mis.common.base.PageVO;
import com.mis.common.base.Result;
import com.mis.common.vo.ActionVO;
import com.mis.insure.dto.ChangeApplyDTO;
import com.mis.insure.dto.ChangeQueryDTO;
import com.mis.insure.dto.CreditQueryDTO;
import com.mis.insure.dto.CreditSaveDTO;
import com.mis.insure.dto.GroupQueryDTO;
import com.mis.insure.dto.GroupSaveDTO;
import com.mis.insure.dto.PayBaseDeclareDTO;
import com.mis.insure.dto.PayBaseQueryDTO;
import com.mis.insure.entity.MisCreditRegistry;
import com.mis.insure.entity.MisInsureChange;
import com.mis.insure.entity.MisInsureGroup;
import com.mis.insure.entity.MisPayBase;
import com.mis.insure.service.InsureRegisterService;
import com.mis.insure.vo.GroupCreditVO;
import com.mis.insure.vo.InsuredPersonVO;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * 参保登记闭环：单位参保登记 / 人员增减变更 / 缴费基数申报。
 */
@RestController
@RequestMapping("/insure")
@RequiredArgsConstructor
public class InsureRegisterController {

    private final InsureRegisterService registerService;

    // ------------------------------ 单位参保登记

    @GetMapping("/group/listPage")
    public Result<PageVO<MisInsureGroup>> groupPage(@Valid GroupQueryDTO q) {
        return Result.success(registerService.groupPage(q));
    }

    /** 按统一社会信用代码查企业信息（名称/法人/地址/统筹区均由此带出） */
    @GetMapping("/group/creditLookup")
    public Result<GroupCreditVO> creditLookup(@RequestParam String code) {
        return Result.success(registerService.creditLookup(code));
    }

    @PostMapping("/group/save")
    public Result<ActionVO> groupSave(@RequestBody @Valid GroupSaveDTO dto) {
        return Result.success(registerService.groupSave(dto));
    }

    /** 单位状态：1-正常 2-停保 3-注销（停保/注销会同步中止单位下在保人员） */
    @PostMapping("/group/status")
    public Result<ActionVO> groupStatus(@RequestParam Long id, @RequestParam Integer status) {
        return Result.success(registerService.groupStatus(id, status));
    }

    /** 按参保库回填单位参保人数（不传 id 回填全部） */
    @PostMapping("/group/refreshCount")
    public Result<ActionVO> groupRefreshCount(@RequestParam(required = false) Long id) {
        return Result.success(registerService.groupRefreshCount(id));
    }

    // ------------------------------ 统一社会信用代码库（单位名称/法人的维护入口）

    @GetMapping("/credit/listPage")
    public Result<PageVO<MisCreditRegistry>> creditPage(@Valid CreditQueryDTO q) {
        return Result.success(registerService.creditPage(q));
    }

    @PostMapping("/credit/save")
    public Result<ActionVO> creditSave(@RequestBody @Valid CreditSaveDTO dto) {
        return Result.success(registerService.creditSave(dto));
    }

    @DeleteMapping("/credit/{id}")
    public Result<ActionVO> creditDelete(@PathVariable Long id) {
        return Result.success(registerService.creditDelete(id));
    }

    // ------------------------------ 人员增减变更

    @GetMapping("/change/listPage")
    public Result<PageVO<MisInsureChange>> changePage(@Valid ChangeQueryDTO q) {
        return Result.success(registerService.changePage(q));
    }

    @PostMapping("/change/apply")
    public Result<ActionVO> changeApply(@RequestBody @Valid ChangeApplyDTO dto) {
        return Result.success(registerService.changeApply(dto));
    }

    /** 按身份证带出参保人现有档案（增减变更表单回显） */
    @GetMapping("/change/personBrief")
    public Result<InsuredPersonVO> personBrief(@RequestParam String idCard) {
        return Result.success(registerService.personBrief(idCard));
    }

    // ------------------------------ 缴费基数申报

    @GetMapping("/payBase/listPage")
    public Result<PageVO<MisPayBase>> payBasePage(@Valid PayBaseQueryDTO q) {
        return Result.success(registerService.payBasePage(q));
    }

    @PostMapping("/payBase/declare")
    public Result<ActionVO> payBaseDeclare(@RequestBody @Valid PayBaseDeclareDTO dto) {
        return Result.success(registerService.payBaseDeclare(dto));
    }

    @PostMapping("/payBase/audit")
    public Result<ActionVO> payBaseAudit(@RequestParam Long id) {
        return Result.success(registerService.payBaseAudit(id));
    }
}
