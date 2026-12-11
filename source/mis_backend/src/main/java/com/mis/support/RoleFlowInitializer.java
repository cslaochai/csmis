package com.mis.support;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.mis.entity.SysEmployee;
import com.mis.entity.SysEmployeePost;
import com.mis.entity.SysRole;
import com.mis.entity.SysRoleMenu;
import com.mis.entity.SysUser;
import com.mis.mapper.SysEmployeeMapper;
import com.mis.mapper.SysEmployeePostMapper;
import com.mis.mapper.SysRoleMapper;
import com.mis.mapper.SysRoleMenuMapper;
import com.mis.mapper.SysUserMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.List;

/**
 * 角色菜单按“业务主线”重组（一次性升级脚本，幂等）。
 *
 * <p>真实厂商交付时也是这个套路：菜单树不变，按岗位/角色下发不同节点，
 * 经办、审核、财务各看各的那一段，避免所有人面对同一张 44 页的“功能清单”。
 *
 * <p>触发条件：角色「基金财务」已存在但没有任何菜单授权时执行一次；
 * 执行后该角色有授权，后续启动不再覆盖人工调整。
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class RoleFlowInitializer implements ApplicationRunner {

    private final SysRoleMapper roleMapper;
    private final SysRoleMenuMapper roleMenuMapper;
    private final SysEmployeeMapper employeeMapper;
    private final SysEmployeePostMapper postMapper;
    private final SysUserMapper userMapper;
    private final PasswordEncoder passwordEncoder;

    /** 经办员：综合看板 → 参保 → 结算审核/对账/个人报销 → 定点目录 → 财务结算拨付 */
    private static final List<Long> OPERATOR_MENUS = List.of(
            1004L, 400L, 1L, 8L,
            1000L, 300L, 301L, 31L, 32L, 6L,
            2L, 310L, 311L, 312L, 150L, 23L, 24L, 7L, 11L,
            1001L, 320L, 321L, 10L, 5L, 151L,
            1002L, 330L, 25L, 26L);

    /** 审核员：结算审核 + 监管全域（监管分组沿用 210-215）；33 为进销存上传监测 */
    private static final List<Long> AUDITOR_MENUS = List.of(
            2L, 13L, 310L, 150L, 23L, 4L,
            210L, 211L, 212L, 213L, 214L, 215L,
            131L, 132L, 133L, 134L, 135L, 136L, 137L, 138L, 139L,
            140L, 141L, 142L, 143L, 144L, 145L,
            33L);

    /** 基金财务：对账 → 申报 → 拨付 → 清算，只读结算单/清单，避免误操作业务单据 */
    private static final List<Long> FINANCE_MENUS = List.of(
            1004L, 400L, 1L, 8L,
            2L, 310L, 311L, 330L, 150L, 23L, 7L, 25L, 26L);

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void run(ApplicationArguments args) {
        SysRole finance = ensureFinanceRole();
        // 账号/岗位独立幂等，不受“是否已重组”影响
        ensureFinanceEmployeeAndPost(finance);
        ensureDemoUser(finance);

        Long assigned = roleMenuMapper.selectCount(new LambdaQueryWrapper<SysRoleMenu>()
                .eq(SysRoleMenu::getRoleId, finance.getId()));
        if (assigned != null && assigned > 0) {
            // 已按流程切分过，尊重后续人工配置，不再覆盖
            return;
        }

        reorganize("MSS_OPERATOR", OPERATOR_MENUS);
        reorganize("MSS_AUDITOR", AUDITOR_MENUS);
        reorganize("MSS_FINANCE", FINANCE_MENUS);

        log.info("[角色菜单] 已按业务主线重组：经办员 {} 项、审核员 {} 项、基金财务 {} 项",
                OPERATOR_MENUS.size(), AUDITOR_MENUS.size(), FINANCE_MENUS.size());
    }

    private SysRole ensureFinanceRole() {
        SysRole exist = roleMapper.selectOne(new LambdaQueryWrapper<SysRole>()
                .eq(SysRole::getRoleCode, "MSS_FINANCE").last("limit 1"));
        if (exist != null) {
            return exist;
        }
        SysRole r = new SysRole();
        r.setRoleCode("MSS_FINANCE");
        r.setRoleName("基金财务");
        r.setRoleType(1);
        r.setDataScope(3);
        r.setSortOrder(4);
        r.setStatus(1);
        roleMapper.insert(r);
        log.info("[角色菜单] 新建角色「基金财务」id={}", r.getId());
        return r;
    }

    private void reorganize(String roleCode, List<Long> menuIds) {
        SysRole role = roleMapper.selectOne(new LambdaQueryWrapper<SysRole>()
                .eq(SysRole::getRoleCode, roleCode).last("limit 1"));
        if (role == null) {
            return;
        }
        roleMenuMapper.delete(new LambdaQueryWrapper<SysRoleMenu>()
                .eq(SysRoleMenu::getRoleId, role.getId()));
        for (Long menuId : menuIds) {
            SysRoleMenu rm = new SysRoleMenu();
            rm.setRoleId(role.getId());
            rm.setMenuId(menuId);
            roleMenuMapper.insert(rm);
        }
    }

    private void ensureFinanceEmployeeAndPost(SysRole finance) {
        SysEmployee emp = employeeMapper.selectOne(new LambdaQueryWrapper<SysEmployee>()
                .eq(SysEmployee::getEmpCode, "CW001").last("limit 1"));
        if (emp == null) {
            emp = new SysEmployee();
            emp.setEmpCode("CW001");
            emp.setEmpName("基金财务员");
            emp.setEmpType(4);
            emp.setGender(2);
            emp.setHireDate(LocalDate.now());
            emp.setPhone("13800000004");
            emp.setDeptId(4L);
            emp.setDeptName("基金财务科");
            emp.setTitle("中级");
            emp.setPosition("基金财务");
            emp.setStatus(1);
            employeeMapper.insert(emp);
        }
        SysEmployeePost post = postMapper.selectOne(new LambdaQueryWrapper<SysEmployeePost>()
                .eq(SysEmployeePost::getEmployeeId, emp.getId())
                .eq(SysEmployeePost::getRoleId, finance.getId())
                .last("limit 1"));
        if (post == null) {
            post = new SysEmployeePost();
            post.setEmployeeId(emp.getId());
            post.setRoleId(finance.getId());
            post.setDeptId(4L);
            post.setIsPrimary(1);
            post.setEffectiveDate(LocalDate.now());
            postMapper.insert(post);
        }
    }

    /** 演示账号：让“财务视角”能直接登录看对账/月度/拨付 */
    private void ensureDemoUser(SysRole finance) {
        SysUser exist = userMapper.selectOne(new LambdaQueryWrapper<SysUser>()
                .eq(SysUser::getUserName, "finance").last("limit 1"));
        if (exist != null) {
            return;
        }
        SysEmployee emp = employeeMapper.selectOne(new LambdaQueryWrapper<SysEmployee>()
                .eq(SysEmployee::getEmpCode, "CW001").last("limit 1"));
        SysUser u = new SysUser();
        u.setUserName("finance");
        u.setPassword(passwordEncoder.encode("123456"));
        u.setRealName("基金财务员");
        u.setEmpId(emp == null ? null : emp.getId());
        u.setUserType(1);
        u.setStatus(1);
        u.setDelFlag(0);
        u.setRemark("演示账号：基金财务（对账/月度/拨付）");
        userMapper.insert(u);
        log.info("[角色菜单] 已创建演示账号 finance（基金财务）");
    }
}
