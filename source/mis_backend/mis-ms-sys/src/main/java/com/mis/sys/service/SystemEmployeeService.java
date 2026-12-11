package com.mis.sys.service;

import com.mis.common.base.PageResult;
import com.mis.sys.dto.EmployeeQueryPageDTO;
import com.mis.sys.dto.EmployeeUpsertDTO;
import com.mis.sys.dto.QualificationBatchUpsertDTO;
import com.mis.sys.vo.EmployeeVO;
import com.mis.sys.vo.QualificationVO;

import java.util.List;

/**
 * 员工管理（HIS 口径：listPage / getById / employeeUpsert / deleteById + 资格证书）
 */
public interface SystemEmployeeService {

    PageResult<EmployeeVO> page(EmployeeQueryPageDTO dto);

    EmployeeVO detail(Long id);

    EmployeeVO upsert(EmployeeUpsertDTO dto);

    void deleteById(Long id);

    /** 某员工的资格证书列表 */
    List<QualificationVO> qualificationList(Long employeeId);

    /** 批量保存资格证书（新增 + 更新，事务内） */
    void qualificationBatchUpsert(QualificationBatchUpsertDTO dto);

    void qualificationDelete(Long id);
}
