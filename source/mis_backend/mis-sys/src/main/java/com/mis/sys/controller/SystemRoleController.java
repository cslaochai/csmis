package com.mis.sys.controller;

import com.mis.common.base.PageResult;
import com.mis.common.base.Result;
import com.mis.common.dto.IdDTO;
import com.mis.sys.dto.RoleListPageDTO;
import com.mis.sys.dto.RoleMenuSaveDTO;
import com.mis.sys.dto.RoleUpsertDTO;
import com.mis.sys.service.SystemRoleService;
import com.mis.sys.vo.RoleListVO;
import com.mis.sys.vo.RoleVO;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * 角色管理（含菜单授权；兼容 HIS 契约：POST listPage/selectList/roleUpsert/saveRoleMenu，GET getById/getMenuIds）
 */
@RestController
@RequestMapping("/system/role")
@RequiredArgsConstructor
public class SystemRoleController {

    private final SystemRoleService roleService;

    @GetMapping("/listPage")
    public Result<PageResult<RoleListVO>> listPage(@RequestParam(required = false) String keyword,
                                                   @RequestParam(defaultValue = "1") long pageNum,
                                                   @RequestParam(defaultValue = "10") long pageSize) {
        return Result.success(roleService.page(keyword, pageNum, pageSize));
    }

    @PostMapping("/listPage")
    public Result<PageResult<RoleListVO>> listPagePost(@RequestBody RoleListPageDTO dto) {
        return Result.success(roleService.page(dto.getRoleName(), dto.getPage(), dto.getSize()));
    }

    @GetMapping("/selectList")
    public Result<List<RoleListVO>> selectList() {
        return Result.success(roleService.selectList());
    }

    @PostMapping("/selectList")
    public Result<List<RoleListVO>> selectListPost() {
        return Result.success(roleService.selectList());
    }

    @GetMapping("/getDetailById")
    public Result<RoleVO> getDetailById(@RequestParam Long id) {
        return Result.success(roleService.getDetailById(id));
    }

    @GetMapping("/getById")
    public Result<RoleVO> getById(@RequestParam(required = false) Long roleId,
                                  @RequestParam(required = false) Long id) {
        return Result.success(roleService.getDetailById(roleId, id));
    }

    @GetMapping("/getMenuIds")
    public Result<List<String>> getMenuIds(@RequestParam Long roleId) {
        return Result.success(roleService.getMenuIds(roleId));
    }

    @PostMapping("/upsert")
    public Result<RoleVO> upsert(@Valid @RequestBody RoleUpsertDTO dto) {
        return Result.success(dto.getId() == null ? "新增成功" : "修改成功", roleService.upsert(dto));
    }

    @PostMapping("/roleUpsert")
    public Result<RoleVO> roleUpsert(@Valid @RequestBody RoleUpsertDTO dto) {
        return Result.success(dto.getId() == null ? "新增成功" : "修改成功", roleService.upsert(dto));
    }

    @PostMapping("/saveRoleMenu")
    public Result<Void> saveRoleMenu(@Valid @RequestBody RoleMenuSaveDTO dto) {
        roleService.saveRoleMenu(dto);
        return Result.success("菜单权限保存成功", null);
    }

    @PostMapping("/deleteById")
    public Result<Void> deleteById(@RequestBody IdDTO dto) {
        roleService.deleteById(dto.getId());
        return Result.success("删除成功", null);
    }

    @DeleteMapping("/deleteById")
    public Result<Void> deleteByIdParam(@RequestParam(required = false) Long roleId) {
        roleService.deleteById(roleId);
        return Result.success("删除成功", null);
    }
}
