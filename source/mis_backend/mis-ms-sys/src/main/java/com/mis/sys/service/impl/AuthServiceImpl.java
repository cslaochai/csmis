package com.mis.sys.service.impl;

import com.mis.sys.entity.SysDepartment;
import com.mis.sys.entity.SysEmployee;
import com.mis.sys.entity.SysEmployeePost;
import com.mis.sys.entity.SysMenu;
import com.mis.sys.entity.SysRole;
import com.mis.sys.entity.SysRoleMenu;
import com.mis.sys.entity.SysUser;
import com.mis.sys.mapper.SysDepartmentMapper;
import com.mis.sys.mapper.SysEmployeeMapper;
import com.mis.sys.mapper.SysEmployeePostMapper;
import com.mis.sys.mapper.SysMenuMapper;
import com.mis.sys.mapper.SysRoleMapper;
import com.mis.sys.mapper.SysRoleMenuMapper;
import com.mis.sys.mapper.SysUserMapper;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.mis.common.exception.BusinessException;
import com.mis.common.config.JwtUtils;
import com.mis.common.config.LoginUser;
import com.mis.sys.config.PasswordCipherService;
import com.mis.common.config.UserContext;
import com.mis.sys.dto.ChangePasswordDTO;
import com.mis.sys.dto.LoginRequestDTO;
import com.mis.sys.service.AuthService;
import com.mis.sys.vo.LoginVO;
import com.mis.sys.vo.MenuVO;
import com.mis.sys.vo.PublicKeyVO;
import com.mis.sys.vo.UserInfoVO;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.BeanUtils;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Objects;
import java.util.stream.Collectors;

/**
 * 认证实现（轻量版：BCrypt + JWT，无 Spring Security）
 */
@Service
@RequiredArgsConstructor
public class AuthServiceImpl implements AuthService {

    private final SysUserMapper userMapper;
    private final SysEmployeeMapper employeeMapper;
    private final SysEmployeePostMapper employeePostMapper;
    private final SysRoleMapper roleMapper;
    private final SysDepartmentMapper departmentMapper;
    private final SysMenuMapper menuMapper;
    private final SysRoleMenuMapper roleMenuMapper;
    private final PasswordEncoder passwordEncoder;
    private final JwtUtils jwtUtils;
    private final PasswordCipherService passwordCipherService;

    @Override
    public PublicKeyVO publicKey() {
        PublicKeyVO vo = new PublicKeyVO();
        vo.setKeyId(passwordCipherService.getKeyId());
        vo.setPublicKey(passwordCipherService.getPublicKeyHex());
        return vo;
    }

    @Override
    public LoginVO login(LoginRequestDTO dto, HttpServletRequest request) {
        // 口令传输加密：前端用 /auth/publicKey 下发的 SM2 公钥加密，这里还原成明文再进 BCrypt 校验
        String rawPassword = passwordCipherService.decrypt(dto.getPassword());
        SysUser user = userMapper.selectOne(new LambdaQueryWrapper<SysUser>()
                .eq(SysUser::getUserName, dto.getUsername())
                .last("LIMIT 1"));
        if (user == null || !passwordEncoder.matches(rawPassword, user.getPassword())) {
            throw new BusinessException("用户名或密码错误");
        }
        if (user.getStatus() != null && user.getStatus() == 0) {
            throw new BusinessException("账号已停用，请联系管理员");
        }
        if (user.getStatus() != null && user.getStatus() == 2) {
            throw new BusinessException("账号已锁定，请联系管理员");
        }

        // 岗位 = 角色 × 科室：取该员工主岗位（is_primary=1），无主岗位则取第一条
        SysEmployeePost post = resolvePrimaryPost(user.getEmpId());
        if (post == null) {
            throw new BusinessException("账号未配置岗位（角色×科室），请联系管理员在岗位管理中配置");
        }
        SysRole role = roleMapper.selectById(post.getRoleId());
        if (role == null || (role.getStatus() != null && role.getStatus() == 0)) {
            throw new BusinessException("岗位角色不可用，请联系管理员");
        }
        SysDepartment dept = departmentMapper.selectById(post.getDeptId());

        String token = jwtUtils.generateToken(user.getId(), user.getUserName(), role.getRoleCode(),
                dept == null ? null : dept.getId(), dept == null ? null : dept.getDeptName());

        // 记录登录习惯
        SysUser update = new SysUser();
        update.setId(user.getId());
        update.setLastLoginTime(LocalDateTime.now());
        update.setLastLoginIp(clientIp(request));
        update.setLoginCount(user.getLoginCount() == null ? 1 : user.getLoginCount() + 1);
        userMapper.updateById(update);

        LoginVO vo = new LoginVO();
        vo.setToken(token);
        vo.setUserId(user.getId());
        vo.setUsername(user.getUserName());
        vo.setRealName(user.getRealName());
        vo.setRoleCode(role.getRoleCode());
        vo.setRoleName(role.getRoleName());
        vo.setDeptId(dept == null ? null : dept.getId());
        vo.setDeptName(dept == null ? null : dept.getDeptName());
        return vo;
    }

    @Override
    public UserInfoVO info() {
        LoginUser loginUser = requireLogin();
        SysUser user = userMapper.selectById(loginUser.getUserId());
        if (user == null) {
            throw new BusinessException(401, "登录已失效");
        }

        UserInfoVO vo = new UserInfoVO();
        vo.setUserId(user.getId());
        vo.setUsername(user.getUserName());
        vo.setRealName(user.getRealName());
        vo.setEmpId(user.getEmpId());
        vo.setAvatar(user.getAvatar());
        vo.setRoleCode(loginUser.getRoleCode());
        vo.setDeptId(loginUser.getDeptId());
        vo.setDeptName(loginUser.getDeptName());

        // 员工姓名
        SysEmployee emp = user.getEmpId() == null ? null : employeeMapper.selectById(user.getEmpId());
        if (emp != null) {
            vo.setEmpName(emp.getEmpName());
            if (vo.getDeptName() == null) {
                vo.setDeptName(emp.getDeptName());
            }
        }

        // 全部角色（按员工岗位）
        List<SysRole> roles = rolesOfEmployee(user.getEmpId());
        vo.setRoleCodes(roles.stream().map(SysRole::getRoleCode).collect(Collectors.toList()));
        vo.setRoleNames(roles.stream().map(SysRole::getRoleName).collect(Collectors.toList()));
        String roleName = roles.stream()
                .filter(r -> Objects.equals(r.getRoleCode(), loginUser.getRoleCode()))
                .map(SysRole::getRoleName)
                .findFirst().orElse(null);
        vo.setRoleName(roleName);

        // 当前角色权限码（菜单 permission 集合）
        vo.setPermissions(permissionsOfRole(loginUser.getRoleCode()));
        return vo;
    }

    @Override
    public List<MenuVO> menus() {
        LoginUser loginUser = requireLogin();
        List<Long> menuIds = roleMenuMapper.selectList(new LambdaQueryWrapper<SysRoleMenu>()
                        .eq(SysRoleMenu::getRoleId, roleIdOfCode(loginUser.getRoleCode())))
                .stream().map(SysRoleMenu::getMenuId).collect(Collectors.toList());
        if (menuIds.isEmpty()) {
            return new ArrayList<>();
        }
        List<MenuVO> menus = menuMapper.selectBatchIds(menuIds).stream()
                .filter(m -> m.getMenuType() != null && m.getMenuType() <= 2)
                .filter(m -> m.getStatus() == null || m.getStatus() == 1)
                .filter(m -> m.getIsVisible() == null || m.getIsVisible() == 1)
                .sorted(Comparator.comparing(m -> m.getSortOrder() == null ? 0 : m.getSortOrder()))
                .map(this::toMenuVO)
                .collect(Collectors.toList());
        return buildTree(menus);
    }

    @Override
    public void logout() {
        // 无状态 token 方案：前端清 token 即登出，服务端无事可做（后续可接黑名单）
        UserContext.clear();
    }

    @Override
    public void changePassword(ChangePasswordDTO dto) {
        LoginUser loginUser = requireLogin();
        SysUser user = userMapper.selectById(loginUser.getUserId());
        if (user == null) {
            throw new BusinessException(401, "登录已失效");
        }
        // 口令传输加密：旧/新口令均先 SM2 解密还原，再走原有校验
        String oldPassword = passwordCipherService.decrypt(dto.getOldPassword());
        String newPassword = passwordCipherService.decrypt(dto.getNewPassword());
        if (!passwordEncoder.matches(oldPassword, user.getPassword())) {
            throw new BusinessException("旧密码错误");
        }
        SysUser update = new SysUser();
        update.setId(user.getId());
        update.setPassword(passwordEncoder.encode(newPassword));
        update.setPasswordUpdateTime(LocalDateTime.now());
        userMapper.updateById(update);
    }

    // ------------------------------------------------------------ 内部工具

    private LoginUser requireLogin() {
        LoginUser loginUser = UserContext.get();
        if (loginUser == null || loginUser.getUserId() == null) {
            throw new BusinessException(401, "未登录");
        }
        return loginUser;
    }

    /**
     * 取员工主岗位（is_primary=1），无主岗位则取第一条（按 id 升序）
     */
    private SysEmployeePost resolvePrimaryPost(Long employeeId) {
        if (employeeId == null) {
            return null;
        }
        List<SysEmployeePost> posts = employeePostMapper.selectList(new LambdaQueryWrapper<SysEmployeePost>()
                .eq(SysEmployeePost::getEmployeeId, employeeId)
                .orderByAsc(SysEmployeePost::getId));
        return posts.stream()
                .filter(p -> Objects.equals(p.getIsPrimary(), 1))
                .findFirst()
                .orElse(posts.isEmpty() ? null : posts.get(0));
    }

    private List<SysRole> rolesOfEmployee(Long employeeId) {
        if (employeeId == null) {
            return new ArrayList<>();
        }
        List<Long> roleIds = employeePostMapper.selectList(new LambdaQueryWrapper<SysEmployeePost>()
                        .eq(SysEmployeePost::getEmployeeId, employeeId))
                .stream().map(SysEmployeePost::getRoleId).distinct().collect(Collectors.toList());
        if (roleIds.isEmpty()) {
            return new ArrayList<>();
        }
        return roleMapper.selectBatchIds(roleIds);
    }

    private Long roleIdOfCode(String roleCode) {
        SysRole role = roleMapper.selectOne(new LambdaQueryWrapper<SysRole>()
                .eq(SysRole::getRoleCode, roleCode).last("LIMIT 1"));
        return role == null ? null : role.getId();
    }

    private List<String> permissionsOfRole(String roleCode) {
        Long roleId = roleIdOfCode(roleCode);
        if (roleId == null) {
            return new ArrayList<>();
        }
        List<Long> menuIds = roleMenuMapper.selectList(new LambdaQueryWrapper<SysRoleMenu>()
                        .eq(SysRoleMenu::getRoleId, roleId))
                .stream().map(SysRoleMenu::getMenuId).collect(Collectors.toList());
        if (menuIds.isEmpty()) {
            return new ArrayList<>();
        }
        return menuMapper.selectBatchIds(menuIds).stream()
                .map(SysMenu::getPermission)
                .filter(p -> p != null && !p.isEmpty())
                .distinct()
                .collect(Collectors.toList());
    }

    private MenuVO toMenuVO(SysMenu m) {
        MenuVO vo = new MenuVO();
        BeanUtils.copyProperties(m, vo);
        return vo;
    }

    private List<MenuVO> buildTree(List<MenuVO> menus) {
        List<MenuVO> tree = new ArrayList<>();
        for (MenuVO m : menus) {
            if (m.getParentId() == null || m.getParentId() == 0) {
                tree.add(m);
            }
        }
        for (MenuVO root : tree) {
            fillChildren(root, menus);
        }
        return tree;
    }

    private void fillChildren(MenuVO parent, List<MenuVO> menus) {
        List<MenuVO> children = menus.stream()
                .filter(m -> Objects.equals(m.getParentId(), parent.getId()))
                .sorted(Comparator.comparing(m -> m.getSortOrder() == null ? 0 : m.getSortOrder()))
                .collect(Collectors.toList());
        parent.setChildren(children);
        for (MenuVO child : children) {
            fillChildren(child, menus);
        }
    }

    private String clientIp(HttpServletRequest request) {
        String ip = request.getHeader("X-Forwarded-For");
        if (ip == null || ip.isEmpty() || "unknown".equalsIgnoreCase(ip)) {
            ip = request.getHeader("X-Real-IP");
        }
        if (ip == null || ip.isEmpty() || "unknown".equalsIgnoreCase(ip)) {
            ip = request.getRemoteAddr();
        }
        if (ip != null && ip.contains(",")) {
            ip = ip.substring(0, ip.indexOf(",")).trim();
        }
        return ip;
    }
}
