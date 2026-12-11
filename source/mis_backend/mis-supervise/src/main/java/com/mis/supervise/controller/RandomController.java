package com.mis.supervise.controller;

import com.mis.common.base.PageVO;
import com.mis.common.base.Result;
import com.mis.supervise.dto.RandomResultHandleDTO;
import com.mis.supervise.dto.RandomResultQueryDTO;
import com.mis.supervise.dto.RandomTaskQueryDTO;
import com.mis.supervise.dto.RandomTaskUpsertDTO;
import com.mis.supervise.service.RandomService;
import com.mis.common.vo.ActionVO;
import com.mis.supervise.vo.RandomResultVO;
import com.mis.supervise.vo.RandomTaskVO;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

/**
 * 双随机一公开
 */
@RestController
@RequestMapping("/supervise/random")
@RequiredArgsConstructor
public class RandomController {

    private final RandomService randomService;

    @GetMapping("/task/listPage")
    public Result<PageVO<RandomTaskVO>> pageTask(@Valid RandomTaskQueryDTO q) {
        return Result.success(randomService.pageTask(q));
    }

    @PostMapping("/task/upsert")
    public Result<ActionVO> upsertTask(@RequestBody @Valid RandomTaskUpsertDTO dto) {
        return Result.success(randomService.upsertTask(dto));
    }

    /** 随机抽取检查对象与检查人员 */
    @PostMapping("/task/draw")
    public Result<ActionVO> draw(@RequestBody Map<String, Object> body) {
        Long taskId = Long.valueOf(String.valueOf(body.get("taskId")));
        return Result.success(randomService.draw(taskId));
    }

    /** 抽查结果公开 */
    @PostMapping("/task/publish")
    public Result<ActionVO> publish(@RequestBody Map<String, Object> body) {
        Long taskId = Long.valueOf(String.valueOf(body.get("taskId")));
        return Result.success(randomService.publish(taskId));
    }

    @GetMapping("/result/listPage")
    public Result<PageVO<RandomResultVO>> pageResult(@Valid RandomResultQueryDTO q) {
        return Result.success(randomService.pageResult(q));
    }

    @PostMapping("/result/handle")
    public Result<ActionVO> handleResult(@RequestBody @Valid RandomResultHandleDTO dto) {
        return Result.success(randomService.handleResult(dto));
    }
}
