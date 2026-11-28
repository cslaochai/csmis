package com.mis.insure.controller;

import com.mis.common.base.PageResult;
import com.mis.common.base.Result;
import com.mis.insure.dto.PersonQueryDTO;
import com.mis.insure.dto.PersonSaveDTO;
import com.mis.insure.dto.PersonStatusDTO;
import com.mis.insure.service.InsuredPersonService;
import com.mis.insure.vo.InsuredPersonVO;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.*;

/**
 * 参保人查询 / 管理
 */
@RestController
@RequestMapping("/insure")
public class InsuredPersonController {

    private final InsuredPersonService personService;

    public InsuredPersonController(InsuredPersonService personService) {
        this.personService = personService;
    }

    /** 参保查询（身份证 / 医保卡号 / 姓名） */
    @PostMapping("/person/query")
    public Result<InsuredPersonVO> query(@RequestBody PersonQueryDTO dto) {
        return Result.success(personService.query(dto));
    }

    /** 管理端分页 */
    @GetMapping("/person/listPage")
    public Result<PageResult<InsuredPersonVO>> listPage(@RequestParam(required = false) String keyword,
                                                        @RequestParam(required = false) String insuranceType,
                                                        @RequestParam(defaultValue = "1") int pageNum,
                                                        @RequestParam(defaultValue = "10") int pageSize) {
        return Result.success(personService.page(keyword, insuranceType, pageNum, pageSize));
    }

    /** 新增/同步参保人 */
    @PostMapping("/person/save")
    public Result<InsuredPersonVO> save(@RequestBody @Valid PersonSaveDTO dto) {
        return Result.success(personService.save(dto));
    }

    /** 参保状态变更（停保 / 恢复） */
    @PostMapping("/person/status")
    public Result<InsuredPersonVO> changeStatus(@RequestBody @Valid PersonStatusDTO dto) {
        return Result.success(personService.changeStatus(dto));
    }
}
