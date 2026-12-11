package com.mis.sys.controller;

import com.mis.common.base.PageVO;
import com.mis.common.base.Result;
import com.mis.sys.dto.TodoHandleDTO;
import com.mis.sys.dto.TodoQueryDTO;
import com.mis.sys.service.TodoService;
import com.mis.common.vo.ActionVO;
import com.mis.sys.vo.TodoVO;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

/**
 * 待办任务中心
 */
@RestController
@RequestMapping("/system/todo")
public class TodoController {

    private final TodoService todoService;

    public TodoController(TodoService todoService) {
        this.todoService = todoService;
    }

    @GetMapping("/listPage")
    public Result<PageVO<TodoVO>> listPage(@Valid TodoQueryDTO q) {
        return Result.success(todoService.page(q));
    }

    @GetMapping("/count")
    public Result<Map<String, Long>> count() {
        return Result.success(todoService.countByStatus());
    }

    @PostMapping("/handle")
    public Result<ActionVO> handle(@RequestBody @Valid TodoHandleDTO dto) {
        return Result.success(todoService.handle(dto));
    }
}
