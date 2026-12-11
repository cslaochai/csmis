package com.mis.sys.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.mis.common.base.PageResult;
import com.mis.common.exception.BusinessException;
import com.mis.common.config.LoginUser;
import com.mis.common.config.UserContext;
import com.mis.sys.dto.EmployeeQueryPageDTO;
import com.mis.sys.dto.EmployeeUpsertDTO;
import com.mis.sys.dto.PostItemDTO;
import com.mis.sys.dto.QualificationBatchUpsertDTO;
import com.mis.sys.entity.SysDepartment;
import com.mis.sys.entity.SysEmployee;
import com.mis.sys.entity.SysEmployeePost;
import com.mis.sys.entity.SysEmployeeQualification;
import com.mis.sys.mapper.SysDepartmentMapper;
import com.mis.sys.mapper.SysEmployeeMapper;
import com.mis.sys.mapper.SysEmployeePostMapper;
import com.mis.sys.mapper.SysEmployeeQualificationMapper;
import com.mis.sys.service.SystemEmployeeService;
import com.mis.sys.service.SystemPostService;
import com.mis.sys.vo.EmployeeVO;
import com.mis.sys.vo.PostVO;
import com.mis.sys.vo.QualificationVO;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.BeanUtils;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Objects;
import java.util.stream.Collectors;

/**
 * 员工管理实现（HIS 口径）
 */
@Service
@RequiredArgsConstructor
public class SystemEmployeeServiceImpl implements SystemEmployeeService {

    private final SysEmployeeMapper employeeMapper;
    private final SysEmployeePostMapper employeePostMapper;
    private final SysEmployeeQualificationMapper qualificationMapper;
    private final SysDepartmentMapper departmentMapper;
    private final SystemPostService postService;

    @Override
    public PageResult<EmployeeVO> page(EmployeeQueryPageDTO dto) {
        Page<SysEmployee> page = employeeMapper.selectPage(new Page<>(dto.getPage(), dto.getSize()),
                new LambdaQueryWrapper<SysEmployee>()
                        .like(dto.getEmpName() != null && !dto.getEmpName().isEmpty(),
                                SysEmployee::getEmpName, dto.getEmpName())
                        .eq(dto.getStatus() != null, SysEmployee::getStatus, dto.getStatus())
                        .orderByDesc(SysEmployee::getCreateTime));

        List<EmployeeVO> vos = page.getRecords().stream().map(this::toListVO).collect(Collectors.toList());
        return PageResult.of(page.getTotal(), page.getCurrent(), page.getSize(), page.getPages(), vos);
    }

    @Override
    public EmployeeVO detail(Long id) {
        SysEmployee emp = employeeMapper.selectById(id);
        if (emp == null) {
            throw new BusinessException("员工不存在");
        }
        EmployeeVO vo = toVO(emp);
        // 详情明文：编辑回显原样写回，避免把打码值洗进库
        vo.setPosts(postsOfEmployee(id));
        return vo;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public EmployeeVO upsert(EmployeeUpsertDTO dto) {
        String operator = operatorName();
        SysEmployee emp = new SysEmployee();
        BeanUtils.copyProperties(dto, emp);
        // 工号不可由前端提交（HIS 口径：系统自动生成）
        emp.setEmpCode(null);

        if (dto.getId() == null) {
            emp.setEmpCode(generateEmpCode());
            emp.setCreateBy(operator);
            employeeMapper.insert(emp);
        } else {
            SysEmployee exist = employeeMapper.selectById(dto.getId());
            if (exist == null) {
                throw new BusinessException("员工不存在");
            }
            emp.setId(dto.getId());
            emp.setUpdateBy(operator);
            employeeMapper.updateById(emp);
        }

        // 主岗位科室回写 dept_id / dept_name 快照（HIS：员工主科室 = 人事主科室）
        Long primaryDeptId = primaryDeptId(dto.getPosts());
        if (primaryDeptId != null) {
            SysEmployee deptUpdate = new SysEmployee();
            deptUpdate.setId(emp.getId());
            deptUpdate.setDeptId(primaryDeptId);
            deptUpdate.setDeptName(deptNameOf(primaryDeptId));
            employeeMapper.updateById(deptUpdate);
        }

        // 岗位整单替换（posts 为 null 表示未提交不处理）
        if (dto.getPosts() != null) {
            postService.replacePostsOfEmployee(emp.getId(), dto.getPosts(), operator);
        }
        return toVO(employeeMapper.selectById(emp.getId()));
    }

    @Override
    public void deleteById(Long id) {
        SysEmployee emp = employeeMapper.selectById(id);
        if (emp == null) {
            throw new BusinessException("员工不存在");
        }
        employeeMapper.deleteById(id);
    }

    @Override
    public List<QualificationVO> qualificationList(Long employeeId) {
        return qualificationMapper.selectList(new LambdaQueryWrapper<SysEmployeeQualification>()
                        .eq(SysEmployeeQualification::getEmployeeId, employeeId)
                        .orderByAsc(SysEmployeeQualification::getId))
                .stream().map(q -> {
                    QualificationVO vo = new QualificationVO();
                    BeanUtils.copyProperties(q, vo);
                    return vo;
                }).collect(Collectors.toList());
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void qualificationBatchUpsert(QualificationBatchUpsertDTO dto) {
        String operator = operatorName();
        if (dto.getItems() == null || dto.getItems().isEmpty()) {
            return;
        }
        for (QualificationBatchUpsertDTO.QualificationItemDTO item : dto.getItems()) {
            SysEmployeeQualification row = new SysEmployeeQualification();
            row.setEmployeeId(dto.getEmployeeId());
            row.setCertType(item.getCertType());
            row.setCertNo(item.getCertNo());
            row.setIssueOrg(item.getIssueOrg());
            row.setIssueDate(item.getIssueDate() == null || item.getIssueDate().isEmpty()
                    ? null : LocalDate.parse(item.getIssueDate()));
            row.setValidUntil(item.getValidUntil() == null || item.getValidUntil().isEmpty()
                    ? null : LocalDate.parse(item.getValidUntil()));
            row.setRemark(item.getRemark());
            if (item.getId() == null) {
                row.setCreateBy(operator);
                qualificationMapper.insert(row);
            } else {
                row.setId(item.getId());
                row.setUpdateBy(operator);
                qualificationMapper.updateById(row);
            }
        }
    }

    @Override
    public void qualificationDelete(Long id) {
        SysEmployeeQualification row = qualificationMapper.selectById(id);
        if (row == null) {
            throw new BusinessException("证书不存在");
        }
        qualificationMapper.deleteById(id);
    }

    // ------------------------------------------------------------ 内部工具

    /** 列表出参：身份证打码（前4后4，中间星号），详情接口不走这里 */
    private EmployeeVO toListVO(SysEmployee emp) {
        EmployeeVO vo = toVO(emp);
        if (vo.getIdCard() != null && vo.getIdCard().length() >= 8) {
            String id = vo.getIdCard();
            vo.setIdCard(id.substring(0, 4) + "**********" + id.substring(id.length() - 4));
        } else {
            vo.setIdCard(null);
        }
        return vo;
    }

    private EmployeeVO toVO(SysEmployee emp) {
        EmployeeVO vo = new EmployeeVO();
        BeanUtils.copyProperties(emp, vo);
        vo.setDeptNames(deptNamesOf(emp.getId()));
        return vo;
    }

    /** 执业科室（所有岗位科室名） */
    private List<String> deptNamesOf(Long employeeId) {
        if (employeeId == null) {
            return new ArrayList<>();
        }
        return employeePostMapper.selectList(new LambdaQueryWrapper<SysEmployeePost>()
                        .eq(SysEmployeePost::getEmployeeId, employeeId))
                .stream()
                .map(SysEmployeePost::getDeptId)
                .filter(Objects::nonNull)
                .distinct()
                .map(this::deptNameOf)
                .filter(Objects::nonNull)
                .collect(Collectors.toList());
    }

    private List<PostVO> postsOfEmployee(Long employeeId) {
        return postService.postsOfEmployee(employeeId);
    }

    private Long primaryDeptId(List<PostItemDTO> posts) {
        if (posts == null || posts.isEmpty()) {
            return null;
        }
        return posts.stream()
                .filter(p -> p.getDeptId() != null && Objects.equals(p.getIsPrimary(), 1))
                .map(PostItemDTO::getDeptId)
                .findFirst()
                .orElse(posts.stream()
                        .map(PostItemDTO::getDeptId)
                        .filter(Objects::nonNull)
                        .findFirst()
                        .orElse(null));
    }

    private String deptNameOf(Long deptId) {
        if (deptId == null) return null;
        SysDepartment dept = departmentMapper.selectById(deptId);
        return dept == null ? null : dept.getDeptName();
    }

    private String generateEmpCode() {
        long max = employeeMapper.selectCount(new LambdaQueryWrapper<>());
        String code;
        do {
            code = "EMP" + String.format("%04d", ++max);
        } while (employeeMapper.selectCount(new LambdaQueryWrapper<SysEmployee>()
                .eq(SysEmployee::getEmpCode, code)) > 0);
        return code;
    }

    private String operatorName() {
        LoginUser loginUser = UserContext.get();
        return loginUser == null ? "system" : loginUser.getUsername();
    }
}
