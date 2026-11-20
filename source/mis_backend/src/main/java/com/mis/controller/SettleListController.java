package com.mis.controller;

import com.mis.common.base.PageVO;
import com.mis.common.base.Result;
import com.mis.dto.SettleListQueryDTO;
import com.mis.service.SettleListService;
import com.mis.vo.ActionVO;
import com.mis.vo.SettleListVO;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * 结算清单（报送主表）
 */
@RestController
@RequestMapping("/settle/list")
@RequiredArgsConstructor
public class SettleListController {

    private final SettleListService settleListService;

    @GetMapping("/listPage")
    public Result<PageVO<SettleListVO>> listPage(@Valid SettleListQueryDTO q) {
        return Result.success(settleListService.page(q));
    }

    @GetMapping("/detail/{id}")
    public Result<SettleListVO> detail(@PathVariable Long id) {
        return Result.success(settleListService.detail(id));
    }

    /** 清单质控回写（对应 4104）：1-通过 2-退回整改 */
    @PostMapping("/check")
    public Result<ActionVO> check(@RequestParam Long id,
                                  @RequestParam Integer checkStatus,
                                  @RequestParam(required = false) String reason) {
        return Result.success(settleListService.check(id, checkStatus, reason));
    }
}
