package com.mis.insure.controller;

import com.mis.common.base.PageVO;
import com.mis.common.base.Result;
import com.mis.common.vo.ActionVO;
import com.mis.insure.dto.PayDeclareDTO;
import com.mis.insure.dto.PayQueryDTO;
import com.mis.insure.service.PayService;
import com.mis.insure.vo.PayRecordVO;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * 参保缴费（申报 → 到账），到账后才能划入个人账户。
 */
@RestController
@RequestMapping("/insure/pay")
@RequiredArgsConstructor
public class PayController {

    private final PayService payService;

    /** 缴费记录分页（含「是否已划入个账」标记） */
    @GetMapping("/listPage")
    public Result<PageVO<PayRecordVO>> listPage(@Valid PayQueryDTO q) {
        return Result.success(payService.page(q));
    }

    /** 单位/个人申报当月缴费 */
    @PostMapping("/declare")
    public Result<ActionVO> declare(@RequestBody @Valid PayDeclareDTO dto) {
        return Result.success(payService.declare(dto));
    }

    /** 缴费到账确认 */
    @PostMapping("/receive")
    public Result<ActionVO> receive(@RequestParam String idCard,
                                    @RequestParam(required = false) String payMonth) {
        return Result.success(payService.receive(idCard, payMonth));
    }

    /** 申报并立即到账（仿真/联调用） */
    @PostMapping("/declareAndReceive")
    public Result<ActionVO> declareAndReceive(@RequestBody @Valid PayDeclareDTO dto) {
        return Result.success(payService.declareAndReceive(dto));
    }
}
