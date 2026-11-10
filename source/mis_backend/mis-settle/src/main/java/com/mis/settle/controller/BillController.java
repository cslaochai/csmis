package com.mis.settle.controller;

import com.mis.common.base.PageVO;
import com.mis.common.base.Result;
import com.mis.settle.dto.BillQueryDTO;
import com.mis.common.dto.IdDTO;
import com.mis.settle.service.SettleService;
import com.mis.settle.vo.BillVO;
import com.mis.settle.vo.SettleResultVO;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

/**
 * 结算单管理
 */
@RestController
@RequestMapping("/bill")
@RequiredArgsConstructor
public class BillController {

    private final SettleService settleService;

    @GetMapping("/listPage")
    public Result<PageVO<BillVO>> listPage(BillQueryDTO query) {
        return Result.success(settleService.billPage(query));
    }

    @GetMapping("/getDetailById")
    public Result<BillVO> detail(@RequestParam Long id) {
        return Result.success(settleService.billDetail(id));
    }

    @PostMapping("/reverse")
    public Result<SettleResultVO> reverse(@RequestBody IdDTO dto) {
        return Result.success(settleService.reverse(dto.getId()));
    }
}
