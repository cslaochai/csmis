package com.mis.insure.service;

import com.mis.common.base.PageVO;
import com.mis.common.vo.ActionVO;
import com.mis.insure.dto.ChangeApplyDTO;
import com.mis.insure.dto.ChangeQueryDTO;
import com.mis.insure.dto.CreditQueryDTO;
import com.mis.insure.dto.CreditSaveDTO;
import com.mis.insure.dto.GroupQueryDTO;
import com.mis.insure.dto.GroupSaveDTO;
import com.mis.insure.dto.PayBaseDeclareDTO;
import com.mis.insure.dto.PayBaseQueryDTO;
import com.mis.insure.entity.MisCreditRegistry;
import com.mis.insure.entity.MisInsureChange;
import com.mis.insure.entity.MisInsureGroup;
import com.mis.insure.entity.MisPayBase;
import com.mis.insure.vo.GroupCreditVO;
import com.mis.insure.vo.InsuredPersonVO;

/**
 * 参保登记闭环：单位参保登记 → 人员增减变更 → 缴费基数申报。
 *
 * <p>三块共用一条主线：单位是参保关系的挂靠主体，人员的增减必须落在已登记的单位上，
 * 基数申报只统计该单位在保职工（险种 2）的缴费基数合计，审核通过后把单位统一基数写回参保档案。
 * 每一次人员状态变化都会写一条 {@code mis_insure_change} 台账，可追溯到经办人和生效日期。
 */
public interface InsureRegisterService {

    /** 单位参保登记分页 */
    PageVO<MisInsureGroup> groupPage(GroupQueryDTO q);

    /** 按统一社会信用代码查企业信息（名称、法人、地址、统筹区由信用代码带出，不手工填） */
    GroupCreditVO creditLookup(String socialCreditCode);

    /** 统一社会信用代码库分页（登记时的名称/类型/法人/地址/统筹区来源，可维护） */
    PageVO<MisCreditRegistry> creditPage(CreditQueryDTO q);

    /** 信用代码库新增/修改（带 id 为修改） */
    ActionVO creditSave(CreditSaveDTO dto);

    /** 信用代码库删除（已登记单位的代码不允许删除） */
    ActionVO creditDelete(Long id);

    /** 单位登记/变更（同一个接口，带 id 为变更） */
    ActionVO groupSave(GroupSaveDTO dto);

    /** 单位状态切换（1-正常 2-停保 3-注销），停保时同步中止单位下在保人员 */
    ActionVO groupStatus(Long id, Integer status);

    /** 按参保库回填单位参保人数 */
    ActionVO groupRefreshCount(Long id);

    /** 人员增减变更台账分页 */
    PageVO<MisInsureChange> changePage(ChangeQueryDTO q);

    /** 办理人员增减变更（增员/减员/恢复/终止/信息变更） */
    ActionVO changeApply(ChangeApplyDTO dto);

    /** 按身份证带出参保人现有档案，用于增减变更表单回显（姓名/单位/状态不手工填） */
    InsuredPersonVO personBrief(String idCard);

    /** 缴费基数申报分页 */
    PageVO<MisPayBase> payBasePage(PayBaseQueryDTO q);

    /** 按单位申报某年度缴费基数 */
    ActionVO payBaseDeclare(PayBaseDeclareDTO dto);

    /** 基数申报审核通过，并把单位统一基数写回参保档案 */
    ActionVO payBaseAudit(Long id);
}
