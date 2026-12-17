package com.mis.insure.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.mis.common.base.PageVO;
import com.mis.common.config.UserContext;
import com.mis.common.vo.ActionVO;
import com.mis.domain.entity.MisInsuredPerson;
import com.mis.domain.mapper.MisInsuredPersonMapper;
import com.mis.insure.dto.ChangeApplyDTO;
import com.mis.insure.dto.ChangeQueryDTO;
import com.mis.insure.dto.CreditQueryDTO;
import com.mis.insure.dto.CreditSaveDTO;
import com.mis.insure.dto.GroupQueryDTO;
import com.mis.insure.dto.GroupSaveDTO;
import com.mis.insure.dto.PayBaseDeclareDTO;
import com.mis.insure.dto.PayBaseQueryDTO;
import com.mis.insure.dto.PersonSaveDTO;
import com.mis.insure.entity.MisCreditRegistry;
import com.mis.insure.entity.MisInsureChange;
import com.mis.insure.entity.MisInsureGroup;
import com.mis.insure.entity.MisPayBase;
import com.mis.insure.mapper.MisCreditRegistryMapper;
import com.mis.insure.mapper.MisInsureChangeMapper;
import com.mis.insure.mapper.MisInsureGroupMapper;
import com.mis.insure.mapper.MisPayBaseMapper;
import com.mis.insure.service.InsureRegisterService;
import com.mis.insure.service.InsuredPersonService;
import com.mis.insure.support.CreditRegistry;
import com.mis.insure.vo.GroupCreditVO;
import com.mis.insure.vo.InsuredPersonVO;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;

/**
 * 参保登记闭环实现。
 */
@Service
@RequiredArgsConstructor
public class InsureRegisterServiceImpl implements InsureRegisterService {

    private static final String STAFF = "2";
    private static final BigDecimal TOTAL_RATE = new BigDecimal("0.10");

    private final MisInsureGroupMapper groupMapper;
    private final MisCreditRegistryMapper creditMapper;
    private final MisInsureChangeMapper changeMapper;
    private final MisPayBaseMapper payBaseMapper;
    private final MisInsuredPersonMapper personMapper;
    private final InsuredPersonService personService;

    // ------------------------------------------------------------------ 单位参保登记

    @Override
    public PageVO<MisInsureGroup> groupPage(GroupQueryDTO q) {
        Page<MisInsureGroup> page = new Page<>(q.getPage(), q.getSize());
        LambdaQueryWrapper<MisInsureGroup> w = new LambdaQueryWrapper<>();
        if (StringUtils.hasText(q.getKeyword())) {
            String k = q.getKeyword();
            w.and(x -> x.like(MisInsureGroup::getGroupName, k)
                    .or().like(MisInsureGroup::getGroupCode, k)
                    .or().like(MisInsureGroup::getSocialCreditCode, k)
                    .or().like(MisInsureGroup::getContactName, k));
        }
        if (q.getGroupType() != null) {
            w.eq(MisInsureGroup::getGroupType, q.getGroupType());
        }
        if (q.getStatus() != null) {
            w.eq(MisInsureGroup::getStatus, q.getStatus());
        }
        if (StringUtils.hasText(q.getRegion())) {
            w.eq(MisInsureGroup::getRegion, q.getRegion());
        }
        w.orderByDesc(MisInsureGroup::getInsuredCount).orderByAsc(MisInsureGroup::getGroupCode);
        Page<MisInsureGroup> res = groupMapper.selectPage(page, w);
        return PageVO.of(res.getRecords(), res.getTotal());
    }

    @Override
    public GroupCreditVO creditLookup(String socialCreditCode) {
        GroupCreditVO vo = new GroupCreditVO();
        String code = socialCreditCode == null ? "" : socialCreditCode.trim().toUpperCase();
        vo.setSocialCreditCode(code);
        if (code.length() != 18) {
            vo.setFound(false);
            vo.setTip("统一社会信用代码为 18 位，请核对后重试");
            return vo;
        }
        // 已在医保登记过的单位，直接回显档案，避免重复建档
        MisInsureGroup exists = groupMapper.selectOne(new LambdaQueryWrapper<MisInsureGroup>()
                .eq(MisInsureGroup::getSocialCreditCode, code).last("limit 1"));
        if (exists != null) {
            vo.setFound(true);
            vo.setRegistered(true);
            vo.setTip("该单位已在医保登记（" + exists.getGroupCode() + "），可直接办理人员增减");
            fill(vo, exists.getGroupName(), exists.getGroupType(), exists.getLegalPerson(),
                    exists.getAddress(), exists.getRegion(), exists.getGroupCode());
            return vo;
        }
        // 信用代码库（经纬维护的库表），其次退回内置镜像
        MisCreditRegistry lib = creditMapper.selectOne(new LambdaQueryWrapper<MisCreditRegistry>()
                .eq(MisCreditRegistry::getSocialCreditCode, code).last("limit 1"));
        if (lib != null) {
            vo.setFound(true);
            vo.setRegistered(false);
            vo.setTip("信用代码库匹配成功（" + lib.getSource() + "），可直接登记为单位参保");
            fill(vo, lib.getGroupName(), lib.getGroupType(), lib.getLegalPerson(), lib.getAddress(),
                    lib.getRegion(), null);
            return vo;
        }
        String[] row = CreditRegistry.lookup(code);
        if (row == null) {
            vo.setFound(false);
            vo.setRegistered(false);
            vo.setTip("信用代码库未查得该单位，请先到市场监管部门核对登记信息");
            return vo;
        }
        vo.setFound(true);
        vo.setRegistered(false);
        vo.setTip("信用代码库匹配成功，可直接登记为单位参保");
        fill(vo, row[0], Integer.valueOf(row[1]), row[2], row[3], row[4], null);
        return vo;
    }

    private void fill(GroupCreditVO vo, String name, Integer type, String legal, String address,
                      String region, String groupCode) {
        vo.setGroupName(name);
        vo.setGroupType(type);
        vo.setLegalPerson(legal);
        vo.setAddress(address);
        vo.setRegion(region);
        vo.setGroupCode(groupCode);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public ActionVO groupSave(GroupSaveDTO dto) {
        String name = dto.getGroupName() == null ? "" : dto.getGroupName().trim();
        String credit = dto.getSocialCreditCode() == null ? "" : dto.getSocialCreditCode().trim().toUpperCase();
        // 单位名称不允许手工编造：必须由统一社会信用代码带出
        if (!StringUtils.hasText(credit)) {
            return ActionVO.fail("请先按统一社会信用代码查询单位信息，名称不能手工填写");
        }
        MisCreditRegistry cred = creditMapper.selectOne(new LambdaQueryWrapper<MisCreditRegistry>()
                .eq(MisCreditRegistry::getSocialCreditCode, credit).last("limit 1"));
        String[] lib = CreditRegistry.lookup(credit);
        String officialName = cred != null ? cred.getGroupName() : (lib != null ? lib[0] : null);
        MisInsureGroup existingByCode = groupMapper.selectOne(new LambdaQueryWrapper<MisInsureGroup>()
                .eq(MisInsureGroup::getSocialCreditCode, credit).last("limit 1"));
        if (officialName != null && StringUtils.hasText(name) && !officialName.equals(name)) {
            return ActionVO.fail("单位名称与信用代码库不一致，应按查询结果登记为「" + officialName + "」");
        }
        if (!StringUtils.hasText(name) && officialName != null) {
            name = officialName;
        }
        if (!StringUtils.hasText(name)) {
            return ActionVO.fail("单位名称为空，请按信用代码查询后再登记");
        }
        if (dto.getId() == null) {
            if (existingByCode != null) {
                return ActionVO.fail("该信用代码已登记（" + existingByCode.getGroupCode() + "），请勿重复登记");
            }
            MisInsureGroup g = new MisInsureGroup();
            g.setGroupName(name);
            g.setGroupCode(nextGroupCode());
            g.setSocialCreditCode(credit);
            g.setGroupType(dto.getGroupType() != null ? dto.getGroupType()
                    : (cred != null && cred.getGroupType() != null ? cred.getGroupType()
                    : (lib != null ? Integer.valueOf(lib[1]) : 2)));
            g.setLegalPerson(StringUtils.hasText(dto.getLegalPerson()) ? dto.getLegalPerson()
                    : (cred != null ? cred.getLegalPerson() : (lib != null ? lib[2] : null)));
            g.setAddress(StringUtils.hasText(dto.getAddress()) ? dto.getAddress()
                    : (cred != null ? cred.getAddress() : (lib != null ? lib[3] : null)));
            g.setContactName(dto.getContactName());
            g.setContactPhone(dto.getContactPhone());
            g.setRegion(StringUtils.hasText(dto.getRegion()) ? dto.getRegion()
                    : (cred != null && StringUtils.hasText(cred.getRegion()) ? cred.getRegion()
                    : (lib != null ? lib[4] : "长沙市本级")));
            g.setStatus(1);
            g.setInsuredCount((int) liveMemberCount(name));
            groupMapper.insert(g);
            // 登记成功即把核定信息收档进信用代码库，保证后续查询口径一致
            saveRegistryFromGroup(g);
            return ActionVO.ok().message("单位登记成功，医保单位编码 " + g.getGroupCode());
        }
        MisInsureGroup g = groupMapper.selectById(dto.getId());
        if (g == null) {
            return ActionVO.fail("单位不存在");
        }
        String before = g.getGroupName() + "/" + nv(g.getLegalPerson()) + "/" + nv(g.getRegion())
                + "/" + nv(g.getContactName()) + "/" + nv(g.getContactPhone());
        g.setGroupName(name);
        g.setSocialCreditCode(credit);
        if (dto.getGroupType() != null) {
            g.setGroupType(dto.getGroupType());
        }
        if (StringUtils.hasText(dto.getLegalPerson())) {
            g.setLegalPerson(dto.getLegalPerson());
        }
        if (StringUtils.hasText(dto.getAddress())) {
            g.setAddress(dto.getAddress());
        }
        g.setContactName(dto.getContactName());
        g.setContactPhone(dto.getContactPhone());
        if (StringUtils.hasText(dto.getRegion())) {
            g.setRegion(dto.getRegion());
        }
        g.setInsuredCount((int) liveMemberCount(name));
        groupMapper.updateById(g);
        // 单位信息维护同样落台账，便于稽核追溯
        writeChange("GROUP-" + g.getGroupCode(), g.getGroupName(), "单位信息变更",
                before, name + "/" + nv(g.getLegalPerson()) + "/" + nv(g.getRegion())
                        + "/" + nv(g.getContactName()) + "/" + nv(g.getContactPhone()),
                "单位信息维护", LocalDate.now());
        return ActionVO.ok().message("单位信息已更新");
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public ActionVO groupStatus(Long id, Integer status) {
        MisInsureGroup g = groupMapper.selectById(id);
        if (g == null) {
            return ActionVO.fail("单位不存在");
        }
        g.setStatus(status);
        groupMapper.updateById(g);
        // 单位停保/注销：单位下在保职工一并中止参保，并留一条单位级变更台账
        int affected = 0;
        if (status != null && status != 1) {
            affected = personMapper.update(null, new LambdaUpdateWrapper<MisInsuredPerson>()
                    .eq(MisInsuredPerson::getUnitName, g.getGroupName())
                    .eq(MisInsuredPerson::getPersonStatus, 1)
                    .set(MisInsuredPerson::getPersonStatus, 0)
                    .set(MisInsuredPerson::getTreatStatus, 0)
                    .set(MisInsuredPerson::getStatusRemark,
                            status == 3 ? "单位注销同步终止参保" : "单位停保同步中止参保"));
            writeChange("GROUP-" + g.getGroupCode(), g.getGroupName(),
                    status == 3 ? "单位注销" : "单位停保",
                    "单位状态 1-正常", "单位状态 " + status + "，人员中止 " + affected + " 人",
                    "单位整体停保登记", LocalDate.now());
        } else {
            affected = personMapper.update(null, new LambdaUpdateWrapper<MisInsuredPerson>()
                    .eq(MisInsuredPerson::getUnitName, g.getGroupName())
                    .eq(MisInsuredPerson::getPersonStatus, 0)
                    .set(MisInsuredPerson::getPersonStatus, 1)
                    .set(MisInsuredPerson::getTreatStatus, 1)
                    .set(MisInsuredPerson::getStatusRemark, "单位恢复参保同步恢复"));
            writeChange("GROUP-" + g.getGroupCode(), g.getGroupName(), "单位恢复",
                    "单位状态 2-停保", "单位状态 1-正常，人员恢复 " + affected + " 人",
                    "单位恢复参保登记", LocalDate.now());
        }
        g.setInsuredCount((int) liveMemberCount(g.getGroupName()));
        groupMapper.updateById(g);
        return ActionVO.ok().message("单位状态已更新，同步处理人员 " + affected + " 人");
    }

    @Override
    public ActionVO groupRefreshCount(Long id) {
        List<MisInsureGroup> groups;
        if (id == null) {
            groups = groupMapper.selectList(new LambdaQueryWrapper<>());
        } else {
            MisInsureGroup one = groupMapper.selectById(id);
            if (one == null) {
                return ActionVO.fail("单位不存在");
            }
            groups = List.of(one);
        }
        int n = 0;
        for (MisInsureGroup g : groups) {
            g.setInsuredCount((int) liveMemberCount(g.getGroupName()));
            groupMapper.updateById(g);
            n++;
        }
        return ActionVO.ok().message("已回填 " + n + " 个单位参保人数");
    }

    // ------------------------------------------------------------------ 统一社会信用代码库

    @Override
    public PageVO<MisCreditRegistry> creditPage(CreditQueryDTO q) {
        Page<MisCreditRegistry> page = new Page<>(q.getPage(), q.getSize());
        LambdaQueryWrapper<MisCreditRegistry> w = new LambdaQueryWrapper<>();
        if (StringUtils.hasText(q.getKeyword())) {
            String k = q.getKeyword();
            w.and(x -> x.like(MisCreditRegistry::getGroupName, k)
                    .or().like(MisCreditRegistry::getSocialCreditCode, k)
                    .or().like(MisCreditRegistry::getLegalPerson, k));
        }
        if (q.getGroupType() != null) {
            w.eq(MisCreditRegistry::getGroupType, q.getGroupType());
        }
        if (StringUtils.hasText(q.getRegion())) {
            w.eq(MisCreditRegistry::getRegion, q.getRegion());
        }
        if (StringUtils.hasText(q.getSource())) {
            w.eq(MisCreditRegistry::getSource, q.getSource());
        }
        w.orderByDesc(MisCreditRegistry::getUpdateTime);
        Page<MisCreditRegistry> res = creditMapper.selectPage(page, w);
        return PageVO.of(res.getRecords(), res.getTotal());
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public ActionVO creditSave(CreditSaveDTO dto) {
        String code = dto.getSocialCreditCode() == null ? "" : dto.getSocialCreditCode().trim().toUpperCase();
        String name = dto.getGroupName() == null ? "" : dto.getGroupName().trim();
        if (code.length() != 18) {
            return ActionVO.fail("统一社会信用代码为 18 位，请核对后维护");
        }
        if (!StringUtils.hasText(name)) {
            return ActionVO.fail("单位名称（信用代码库核定名称）不能为空");
        }
        MisCreditRegistry same = creditMapper.selectOne(new LambdaQueryWrapper<MisCreditRegistry>()
                .eq(MisCreditRegistry::getSocialCreditCode, code).last("limit 1"));
        if (dto.getId() == null) {
            if (same != null) {
                return ActionVO.fail("该信用代码已在代码库中（" + same.getGroupName() + "），请直接修改");
            }
            MisCreditRegistry r = new MisCreditRegistry();
            r.setSocialCreditCode(code);
            r.setGroupName(name);
            r.setGroupType(dto.getGroupType() != null ? dto.getGroupType() : 2);
            r.setLegalPerson(dto.getLegalPerson());
            r.setAddress(dto.getAddress());
            r.setRegion(dto.getRegion());
            r.setSource("手工维护");
            r.setRemark(dto.getRemark());
            creditMapper.insert(r);
            return ActionVO.ok().message("信用代码库已新增「" + name + "」，可直接用于单位参保登记");
        }
        MisCreditRegistry r = creditMapper.selectById(dto.getId());
        if (r == null) {
            return ActionVO.fail("代码库条目不存在");
        }
        if (same != null && !same.getId().equals(dto.getId())) {
            return ActionVO.fail("该信用代码已被「" + same.getGroupName() + "」占用");
        }
        // 已登记单位：名称变更必须同时改参保档案，避免两边口径不一致
        MisInsureGroup used = groupMapper.selectOne(new LambdaQueryWrapper<MisInsureGroup>()
                .eq(MisInsureGroup::getSocialCreditCode, code).last("limit 1"));
        if (used != null && !used.getGroupName().equals(name)) {
            return ActionVO.fail("「" + name + "」已在医保登记为单位 " + used.getGroupCode()
                    + "，名称变更请走单位信息变更流程");
        }
        r.setSocialCreditCode(code);
        r.setGroupName(name);
        if (dto.getGroupType() != null) {
            r.setGroupType(dto.getGroupType());
        }
        r.setLegalPerson(dto.getLegalPerson());
        r.setAddress(dto.getAddress());
        r.setRegion(dto.getRegion());
        r.setRemark(dto.getRemark());
        creditMapper.updateById(r);
        return ActionVO.ok().message("信用代码库条目已更新");
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public ActionVO creditDelete(Long id) {
        MisCreditRegistry r = creditMapper.selectById(id);
        if (r == null) {
            return ActionVO.fail("代码库条目不存在");
        }
        MisInsureGroup used = groupMapper.selectOne(new LambdaQueryWrapper<MisInsureGroup>()
                .eq(MisInsureGroup::getSocialCreditCode, r.getSocialCreditCode()).last("limit 1"));
        if (used != null) {
            return ActionVO.fail("该信用代码已登记为单位 " + used.getGroupCode() + "，不允许删除");
        }
        creditMapper.deleteById(id);
        return ActionVO.ok().message("信用代码库条目已删除");
    }

    /** 单位登记成功后把核定信息收档进信用代码库 */
    private void saveRegistryFromGroup(MisInsureGroup g) {
        if (!StringUtils.hasText(g.getSocialCreditCode())) {
            return;
        }
        MisCreditRegistry r = creditMapper.selectOne(new LambdaQueryWrapper<MisCreditRegistry>()
                .eq(MisCreditRegistry::getSocialCreditCode, g.getSocialCreditCode()).last("limit 1"));
        if (r == null) {
            r = new MisCreditRegistry();
            r.setSocialCreditCode(g.getSocialCreditCode());
            r.setGroupName(g.getGroupName());
            r.setGroupType(g.getGroupType());
            r.setLegalPerson(g.getLegalPerson());
            r.setAddress(g.getAddress());
            r.setRegion(g.getRegion());
            r.setSource("医保登记收档");
            r.setRemark("已登记单位 " + g.getGroupCode());
            creditMapper.insert(r);
        }
    }

    private String nv(String s) {
        return s == null ? "" : s;
    }

    // ------------------------------------------------------------------ 人员增减变更

    @Override
    public PageVO<MisInsureChange> changePage(ChangeQueryDTO q) {
        Page<MisInsureChange> page = new Page<>(q.getPage(), q.getSize());
        LambdaQueryWrapper<MisInsureChange> w = new LambdaQueryWrapper<>();
        if (StringUtils.hasText(q.getKeyword())) {
            String k = q.getKeyword();
            w.and(x -> x.like(MisInsureChange::getPersonName, k)
                    .or().like(MisInsureChange::getIdCard, k)
                    .or().like(MisInsureChange::getChangeReason, k));
        }
        if (StringUtils.hasText(q.getIdCard())) {
            w.eq(MisInsureChange::getIdCard, q.getIdCard());
        }
        if (StringUtils.hasText(q.getChangeType())) {
            w.eq(MisInsureChange::getChangeType, q.getChangeType());
        }
        if (StringUtils.hasText(q.getBeginDate())) {
            w.ge(MisInsureChange::getEffectiveDate, q.getBeginDate());
        }
        if (StringUtils.hasText(q.getEndDate())) {
            w.le(MisInsureChange::getEffectiveDate, q.getEndDate());
        }
        w.orderByDesc(MisInsureChange::getOperTime).orderByDesc(MisInsureChange::getId);
        Page<MisInsureChange> res = changeMapper.selectPage(page, w);
        return PageVO.of(res.getRecords(), res.getTotal());
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public ActionVO changeApply(ChangeApplyDTO dto) {
        String type = dto.getChangeType();
        String idCard = dto.getIdCard().trim().toUpperCase();
        MisInsuredPerson p = personMapper.selectOne(new LambdaQueryWrapper<MisInsuredPerson>()
                .eq(MisInsuredPerson::getIdCard, idCard).last("limit 1"));
        LocalDate effective = dto.getEffectiveDate() != null ? dto.getEffectiveDate() : LocalDate.now();

        if ("参保".equals(type) || "续保".equals(type) || "增员".equals(type)) {
            if (p != null && p.getPersonStatus() != null && p.getPersonStatus() == 1) {
                return ActionVO.fail("该人员已在保，不能重复增员");
            }
            if (p == null) {
                if (!StringUtils.hasText(dto.getPersonName())) {
                    return ActionVO.fail("新增参保人必须填写姓名");
                }
                PersonSaveDTO save = new PersonSaveDTO();
                save.setIdCard(idCard);
                save.setName(dto.getPersonName().trim());
                save.setGender(genderOf(idCard));
                save.setInsuranceType(StringUtils.hasText(dto.getInsuranceType()) ? dto.getInsuranceType() : STAFF);
                save.setPersonStatus(1);
                save.setInsuredDate(effective);
                save.setUnitName(dto.getUnitName());
                save.setPayBase(dto.getPayBase());
                save.setPhone(dto.getPhone());
                save.setAddress(dto.getAddress());
                personService.save(save);
                writeChange(idCard, dto.getPersonName(), "参保", "未参保",
                        "参保单位=" + nvl(dto.getUnitName()) + "，起始 " + effective,
                        dto.getChangeReason(), effective);
                return ActionVO.ok().message("增员登记完成，已建立参保档案（个人账户自缴费到账后划入）");
            }
            personMapper.update(null, new LambdaUpdateWrapper<MisInsuredPerson>()
                    .eq(MisInsuredPerson::getId, p.getId())
                    .set(MisInsuredPerson::getPersonStatus, 1)
                    .set(MisInsuredPerson::getTreatStatus, 1)
                    .set(MisInsuredPerson::getStatusRemark, StringUtils.hasText(dto.getChangeReason())
                            ? dto.getChangeReason() : "增员/续保恢复")
                    .set(StringUtils.hasText(dto.getUnitName()), MisInsuredPerson::getUnitName, dto.getUnitName())
                    .set(dto.getPayBase() != null, MisInsuredPerson::getPayBase, dto.getPayBase()));
            writeChange(idCard, p.getName(), "参保", "停保", "恢复参保，参保单位=" + nvl(dto.getUnitName()),
                    dto.getChangeReason(), effective);
            return ActionVO.ok().message("已恢复参保");
        }

        if (p == null) {
            return ActionVO.fail("参保人不存在，无法办理该业务");
        }

        if ("停保".equals(type) || "减员".equals(type)) {
            if (p.getPersonStatus() != null && p.getPersonStatus() == 0) {
                return ActionVO.fail("该人员已是停保状态");
            }
            personMapper.update(null, new LambdaUpdateWrapper<MisInsuredPerson>()
                    .eq(MisInsuredPerson::getId, p.getId())
                    .set(MisInsuredPerson::getPersonStatus, 0)
                    .set(MisInsuredPerson::getTreatStatus, 0)
                    .set(MisInsuredPerson::getStatusRemark,
                            StringUtils.hasText(dto.getChangeReason()) ? dto.getChangeReason() : "办理减员"));
            writeChange(idCard, p.getName(), "停保", "正常参保", "停保，待遇暂停", dto.getChangeReason(), effective);
            return ActionVO.ok().message("减员办理完成，待遇已暂停");
        }
        if ("恢复".equals(type)) {
            if (p.getPersonStatus() != null && p.getPersonStatus() == 1) {
                return ActionVO.fail("该人员已在保");
            }
            personMapper.update(null, new LambdaUpdateWrapper<MisInsuredPerson>()
                    .eq(MisInsuredPerson::getId, p.getId())
                    .set(MisInsuredPerson::getPersonStatus, 1)
                    .set(MisInsuredPerson::getTreatStatus, 1)
                    .set(MisInsuredPerson::getStatusRemark,
                            StringUtils.hasText(dto.getChangeReason()) ? dto.getChangeReason() : "恢复参保"));
            writeChange(idCard, p.getName(), "恢复", "停保", "恢复参保，待遇恢复", dto.getChangeReason(), effective);
            return ActionVO.ok().message("已恢复参保");
        }
        if ("终止".equals(type)) {
            personMapper.update(null, new LambdaUpdateWrapper<MisInsuredPerson>()
                    .eq(MisInsuredPerson::getId, p.getId())
                    .set(MisInsuredPerson::getPersonStatus, 0)
                    .set(MisInsuredPerson::getTreatStatus, 0)
                    .set(MisInsuredPerson::getStatusRemark,
                            StringUtils.hasText(dto.getChangeReason()) ? dto.getChangeReason() : "终止参保"));
            writeChange(idCard, p.getName(), "终止", "正常参保", "终止参保关系", dto.getChangeReason(), effective);
            return ActionVO.ok().message("已终止参保关系");
        }
        if ("信息变更".equals(type)) {
            StringBuilder after = new StringBuilder();
            if (StringUtils.hasText(dto.getUnitName())) {
                after.append("单位=").append(dto.getUnitName()).append(" ");
            }
            if (dto.getPayBase() != null && dto.getPayBase().compareTo(BigDecimal.ZERO) > 0) {
                after.append("基数=").append(dto.getPayBase()).append(" ");
            }
            if (StringUtils.hasText(dto.getPhone())) {
                after.append("电话=").append(dto.getPhone()).append(" ");
            }
            if (StringUtils.hasText(dto.getAddress())) {
                after.append("地址=").append(dto.getAddress());
            }
            if (after.length() == 0) {
                return ActionVO.fail("没有需要变更的内容");
            }
            personMapper.update(null, new LambdaUpdateWrapper<MisInsuredPerson>()
                    .eq(MisInsuredPerson::getId, p.getId())
                    .set(StringUtils.hasText(dto.getUnitName()), MisInsuredPerson::getUnitName, dto.getUnitName())
                    .set(dto.getPayBase() != null && dto.getPayBase().compareTo(BigDecimal.ZERO) > 0,
                            MisInsuredPerson::getPayBase, dto.getPayBase())
                    .set(StringUtils.hasText(dto.getPhone()), MisInsuredPerson::getPhone, dto.getPhone())
                    .set(StringUtils.hasText(dto.getAddress()), MisInsuredPerson::getAddress, dto.getAddress()));
            writeChange(idCard, p.getName(), "信息变更",
                    "单位=" + nvl(p.getUnitName()) + " 基数=" + nvl(p.getPayBase()), after.toString().trim(),
                    dto.getChangeReason(), effective);
            return ActionVO.ok().message("信息变更完成");
        }
        return ActionVO.fail("不支持的变更类型：" + type);
    }

    // ------------------------------------------------------------------ 缴费基数申报

    @Override
    public InsuredPersonVO personBrief(String idCard) {
        if (!StringUtils.hasText(idCard)) {
            return null;
        }
        MisInsuredPerson p = personMapper.selectOne(new LambdaQueryWrapper<MisInsuredPerson>()
                .eq(MisInsuredPerson::getIdCard, idCard.trim().toUpperCase()).last("limit 1"));
        if (p == null) {
            return null;
        }
        InsuredPersonVO vo = new InsuredPersonVO();
        org.springframework.beans.BeanUtils.copyProperties(p, vo);
        return vo;
    }
    @Override
    public PageVO<MisPayBase> payBasePage(PayBaseQueryDTO q) {
        Page<MisPayBase> page = new Page<>(q.getPage(), q.getSize());
        LambdaQueryWrapper<MisPayBase> w = new LambdaQueryWrapper<>();
        if (StringUtils.hasText(q.getKeyword())) {
            String k = q.getKeyword();
            w.and(x -> x.like(MisPayBase::getGroupName, k).or().like(MisPayBase::getGroupCode, k));
        }
        if (StringUtils.hasText(q.getPayYear())) {
            w.eq(MisPayBase::getPayYear, q.getPayYear());
        }
        if (q.getStatus() != null) {
            w.eq(MisPayBase::getStatus, q.getStatus());
        }
        w.orderByDesc(MisPayBase::getPayYear).orderByAsc(MisPayBase::getStatus).orderByDesc(MisPayBase::getDeclareBase);
        Page<MisPayBase> res = payBaseMapper.selectPage(page, w);
        return PageVO.of(res.getRecords(), res.getTotal());
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public ActionVO payBaseDeclare(PayBaseDeclareDTO dto) {
        MisInsureGroup g = groupMapper.selectOne(new LambdaQueryWrapper<MisInsureGroup>()
                .eq(MisInsureGroup::getGroupCode, dto.getGroupCode()).last("limit 1"));
        if (g == null) {
            return ActionVO.fail("单位未登记，不能申报缴费基数");
        }
        String year = StringUtils.hasText(dto.getPayYear()) ? dto.getPayYear()
                : String.valueOf(LocalDate.now().getYear());
        List<MisInsuredPerson> members = membersOf(g.getGroupName());
        if (members.isEmpty()) {
            return ActionVO.fail("该单位没有在保职工，无需申报");
        }
        BigDecimal base = members.stream()
                .map(m -> m.getPayBase() == null ? BigDecimal.ZERO : m.getPayBase())
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        int count = members.size();
        BigDecimal amount = base.multiply(TOTAL_RATE).setScale(2, RoundingMode.HALF_UP);

        MisPayBase pb = payBaseMapper.selectOne(new LambdaQueryWrapper<MisPayBase>()
                .eq(MisPayBase::getGroupCode, g.getGroupCode())
                .eq(MisPayBase::getPayYear, year).last("limit 1"));
        if (pb != null && pb.getStatus() != null && pb.getStatus() >= 2) {
            return ActionVO.fail(year + " 年度基数已审核，不能重复申报");
        }
        if (pb == null) {
            pb = new MisPayBase();
            pb.setGroupCode(g.getGroupCode());
            pb.setPayYear(year);
        }
        pb.setGroupName(g.getGroupName());
        pb.setDeclareBase(base);
        pb.setPersonCount(count);
        pb.setDeclareAmount(amount);
        pb.setStatus(1);
        pb.setDeclareTime(LocalDateTime.now());
        if (pb.getId() == null) {
            payBaseMapper.insert(pb);
        } else {
            payBaseMapper.updateById(pb);
        }
        return ActionVO.ok().message("已申报：" + count + " 人，基数合计 " + base + "，应缴 " + amount);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public ActionVO payBaseAudit(Long id) {
        MisPayBase pb = payBaseMapper.selectById(id);
        if (pb == null) {
            return ActionVO.fail("申报记录不存在");
        }
        if (pb.getStatus() == null || pb.getStatus() != 1) {
            return ActionVO.fail("只有「已申报」的记录可以审核");
        }
        pb.setStatus(2);
        pb.setReviewer(UserContext.username());
        payBaseMapper.updateById(pb);
        // 审核通过：单位按统一基数核定，写回在保职工参保档案
        int count = pb.getPersonCount() == null ? 0 : pb.getPersonCount();
        if (count > 0 && pb.getDeclareBase() != null) {
            BigDecimal avg = pb.getDeclareBase().divide(BigDecimal.valueOf(count), 2, RoundingMode.HALF_UP);
            personMapper.update(null, new LambdaUpdateWrapper<MisInsuredPerson>()
                    .eq(MisInsuredPerson::getUnitName, pb.getGroupName())
                    .eq(MisInsuredPerson::getPersonStatus, 1)
                    .set(MisInsuredPerson::getPayBase, avg));
        }
        return ActionVO.ok().message("审核通过，单位统一基数已写回 " + count + " 人");
    }

    // ------------------------------------------------------------------ 内部

    private long liveMemberCount(String unitName) {
        Long c = personMapper.selectCount(new LambdaQueryWrapper<MisInsuredPerson>()
                .eq(MisInsuredPerson::getUnitName, unitName)
                .eq(MisInsuredPerson::getPersonStatus, 1));
        return c == null ? 0 : c;
    }

    private List<MisInsuredPerson> membersOf(String unitName) {
        return personMapper.selectList(new LambdaQueryWrapper<MisInsuredPerson>()
                .eq(MisInsuredPerson::getUnitName, unitName)
                .eq(MisInsuredPerson::getPersonStatus, 1)
                .eq(MisInsuredPerson::getInsuranceType, STAFF));
    }

    private String nextGroupCode() {
        List<MisInsureGroup> list = groupMapper.selectList(new LambdaQueryWrapper<MisInsureGroup>()
                .select(MisInsureGroup::getGroupCode)
                .likeRight(MisInsureGroup::getGroupCode, "G"));
        int max = 0;
        for (MisInsureGroup g : list) {
            try {
                max = Math.max(max, Integer.parseInt(g.getGroupCode().substring(1)));
            } catch (RuntimeException ignored) {
                // 非 G+序号 格式的编码跳过
            }
        }
        return String.format("G%04d", max + 1);
    }

    private void writeChange(String idCard, String name, String type, String before, String after,
                             String reason, LocalDate effective) {
        MisInsureChange c = new MisInsureChange();
        c.setIdCard(idCard);
        c.setPersonName(name);
        c.setChangeType(type);
        c.setBeforeValue(before);
        c.setAfterValue(after);
        c.setChangeReason(reason);
        c.setEffectiveDate(effective);
        c.setOperator(UserContext.username());
        c.setOperTime(LocalDateTime.now());
        changeMapper.insert(c);
    }

    private String genderOf(String idCard) {
        if (idCard == null || idCard.length() < 17) {
            return "9";
        }
        char c = idCard.charAt(16);
        if (!Character.isDigit(c)) {
            return "9";
        }
        return (c - '0') % 2 == 1 ? "1" : "2";
    }

    private String nvl(Object v) {
        return v == null ? "-" : String.valueOf(v);
    }
}
