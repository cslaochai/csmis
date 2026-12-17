package com.mis.insure.service;

import com.mis.common.base.PageResult;
import com.mis.insure.dto.PersonQueryDTO;
import com.mis.insure.dto.PersonSaveDTO;
import com.mis.insure.dto.PersonStatusDTO;
import com.mis.insure.vo.InsuredPersonStatsVO;
import com.mis.insure.vo.InsuredPersonVO;

public interface InsuredPersonService {

    /**
     * 参保查询（按身份证/医保卡号/姓名）
     */
    InsuredPersonVO query(PersonQueryDTO queryDTO);

    /**
     * 管理端分页（keyword 匹配姓名/身份证/医保卡号/人员编号/参保单位；
     * insuranceType / personType / personStatus 为空表示不限）
     */
    PageResult<InsuredPersonVO> page(String keyword, String insuranceType, String personType,
                                     Integer personStatus, int pageNum, int pageSize);

    /**
     * 参保概况（人数、险种结构、个账余额合计、本月划入）
     */
    InsuredPersonStatsVO stats();

    /**
     * 新增/同步参保人（按身份证幂等）
     */
    InsuredPersonVO save(PersonSaveDTO saveDTO);

    /**
     * 参保状态变更（停保 / 恢复）
     */
    InsuredPersonVO changeStatus(PersonStatusDTO statusDTO);
}
