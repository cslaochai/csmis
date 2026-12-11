package com.mis.insure.service;

import com.mis.common.base.PageResult;
import com.mis.insure.dto.PersonQueryDTO;
import com.mis.insure.dto.PersonSaveDTO;
import com.mis.insure.dto.PersonStatusDTO;
import com.mis.insure.vo.InsuredPersonVO;

public interface InsuredPersonService {

    /**
     * 参保查询（按身份证/医保卡号/姓名）
     */
    InsuredPersonVO query(PersonQueryDTO queryDTO);

    /**
     * 管理端分页（keyword 匹配姓名/身份证/医保卡号；insuranceType 为空表示不限险种）
     */
    PageResult<InsuredPersonVO> page(String keyword, String insuranceType, int pageNum, int pageSize);

    /**
     * 新增/同步参保人（按身份证幂等）
     */
    InsuredPersonVO save(PersonSaveDTO saveDTO);

    /**
     * 参保状态变更（停保 / 恢复）
     */
    InsuredPersonVO changeStatus(PersonStatusDTO statusDTO);
}
