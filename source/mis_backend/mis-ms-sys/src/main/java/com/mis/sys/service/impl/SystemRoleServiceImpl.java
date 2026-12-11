package com.mis.sys.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.mis.common.base.PageResult;
import com.mis.common.exception.BusinessException;
import com.mis.common.config.LoginUser;
import com.mis.common.config.UserContext;
import com.mis.sys.dto.RoleMenuSaveDTO;
import com.mis.sys.dto.RoleUpsertDTO;
import com.mis.sys.entity.SysRole;
import com.mis.sys.entity.SysRoleMenu;
import com.mis.sys.mapper.SysRoleMapper;
import com.mis.sys.mapper.SysRoleMenuMapper;
import com.mis.sys.service.SystemRoleService;
import com.mis.sys.vo.RoleListVO;
import com.mis.sys.vo.RoleVO;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.BeanUtils;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;
import java.util.stream.Collectors;

/**
 * 角色管理实现（授权 = 整单替换 sys_role_menu）
 */
@Service
@RequiredArgsConstructor
public class SystemRoleServiceImpl implements SystemRoleService {

    private final SysRoleMapper roleMapper;
    private final SysRoleMenuMapper roleMenuMapper;

    @Override
    public PageResult<RoleListVO> page(String keyword, long pageNum, long pageSize) {
        Page<SysRole> page = roleMapper.selectPage(new Page<>(pageNum, pageSize),
                new LambdaQueryWrapper<SysRole>()
                        .and(keyword != null && !keyword.isEmpty(), w -> w
                                .like(SysRole::getRoleName, keyword)
                                .or()
                                .like(SysRole::getRoleCode, keyword))
                        .orderByAsc(SysRole::getSortOrder)
                        .orderByAsc(SysRole::getId));
        List<RoleListVO> vos = page.getRecords().stream().map(this::toListVO).collect(Collectors.toList());
        return PageResult.of(page.getTotal(), page.getCurrent(), page.getSize(), page.getPages(), vos);
    }

    @Override
    public List<RoleListVO> selectList() {
        return roleMapper.selectList(new LambdaQueryWrapper<SysRole>()
                        .eq(SysRole::getStatus, 1)
                        .orderByAsc(SysRole::getSortOrder))
                .stream().map(this::toListVO).collect(Collectors.toList());
    }

    private RoleListVO toListVO(SysRole role) {
        RoleListVO vo = new RoleListVO();
        BeanUtils.copyProperties(role, vo);
        return vo;
    }

    @Override
    public RoleVO getDetailById(Long roleId, Long id) {
        Long rid = roleId != null ? roleId : id;
        if (rid == null) {
            throw new BusinessException("角色ID不能为空");
        }
        return getDetailById(rid);
    }

    @Override
    public RoleVO getDetailById(Long id) {
        SysRole role = roleMapper.selectById(id);
        if (role == null) {
            throw new BusinessException("角色不存在");
        }
        return toDetailVO(role, menuIdsOfRole(id));
    }

    private RoleVO toDetailVO(SysRole role, List<Long> menuIds) {
        RoleVO vo = new RoleVO();
        BeanUtils.copyProperties(role, vo);
        vo.setMenuIds(menuIds);
        return vo;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public RoleVO upsert(RoleUpsertDTO dto) {
        SysRole role = new SysRole();
        BeanUtils.copyProperties(dto, role);
        String operator = operatorName();

        if (dto.getId() == null) {
            // HIS 口径：新增时角色编码缺省自动生成 ROLE_ + 递增序号
            if (dto.getRoleCode() == null || dto.getRoleCode().isEmpty()) {
                dto.setRoleCode(generateRoleCode());
                role.setRoleCode(dto.getRoleCode());
            }
            Long exist = roleMapper.selectCount(new LambdaQueryWrapper<SysRole>()
                    .eq(SysRole::getRoleCode, dto.getRoleCode()));
            if (exist != null && exist > 0) {
                throw new BusinessException("角色编码已存在");
            }
            role.setCreateBy(operator);
            roleMapper.insert(role);
        } else {
            if (roleMapper.selectById(dto.getId()) == null) {
                throw new BusinessException("角色不存在");
            }
            role.setUpdateBy(operator);
            roleMapper.updateById(role);
        }

        // 授权整单替换：本表无 del_flag，先物理删再插
        if (dto.getMenuIds() != null) {
            roleMenuMapper.delete(new LambdaQueryWrapper<SysRoleMenu>().eq(SysRoleMenu::getRoleId, role.getId()));
            insertRoleMenus(role.getId(), dto.getMenuIds());
        }
        return toDetailVO(role, dto.getMenuIds());
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void deleteById(Long id) {
        SysRole role = roleMapper.selectById(id);
        if (role == null) {
            throw new BusinessException("角色不存在");
        }
        roleMapper.deleteById(id);
        roleMenuMapper.delete(new LambdaQueryWrapper<SysRoleMenu>().eq(SysRoleMenu::getRoleId, id));
    }

    @Override
    public List<String> getMenuIds(Long roleId) {
        return menuIdsOfRole(roleId).stream().map(String::valueOf).collect(Collectors.toList());
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void saveRoleMenu(RoleMenuSaveDTO dto) {
        SysRole role = roleMapper.selectById(dto.getRoleId());
        if (role == null) {
            throw new BusinessException("角色不存在");
        }
        roleMenuMapper.delete(new LambdaQueryWrapper<SysRoleMenu>().eq(SysRoleMenu::getRoleId, dto.getRoleId()));
        insertRoleMenus(dto.getRoleId(), dto.getMenuIds());
    }

    private String generateRoleCode() {
        long max = roleMapper.selectCount(new LambdaQueryWrapper<>());
        String code;
        do {
            code = "ROLE_" + String.format("%03d", ++max);
        } while (roleMapper.selectCount(new LambdaQueryWrapper<SysRole>()
                .eq(SysRole::getRoleCode, code)) > 0);
        return code;
    }

    private List<Long> menuIdsOfRole(Long roleId) {
        return roleMenuMapper.selectList(new LambdaQueryWrapper<SysRoleMenu>()
                        .eq(SysRoleMenu::getRoleId, roleId))
                .stream().map(SysRoleMenu::getMenuId).collect(Collectors.toList());
    }

    private void insertRoleMenus(Long roleId, List<Long> menuIds) {
        for (Long menuId : menuIds == null ? new ArrayList<Long>() : menuIds) {
            SysRoleMenu rm = new SysRoleMenu();
            rm.setRoleId(roleId);
            rm.setMenuId(menuId);
            rm.setCreateBy(operatorName());
            roleMenuMapper.insert(rm);
        }
    }

    private String operatorName() {
        LoginUser loginUser = UserContext.get();
        return loginUser == null ? "system" : loginUser.getUsername();
    }
}
