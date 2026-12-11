package com.mis.supervise.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.mis.common.base.PageVO;
import com.mis.common.config.MisProperties;
import com.mis.supervise.dto.InspectionFinishDTO;
import com.mis.supervise.dto.InspectionItemUpsertDTO;
import com.mis.supervise.dto.InspectionQueryDTO;
import com.mis.supervise.dto.InspectionUpsertDTO;
import com.mis.supervise.entity.MifInspection;
import com.mis.supervise.entity.MifInspectionItem;
import com.mis.supervise.entity.MifRecover;
import com.mis.supervise.mapper.MifInspectionItemMapper;
import com.mis.supervise.mapper.MifInspectionMapper;
import com.mis.supervise.mapper.MifRecoverMapper;
import com.mis.supervise.service.InspectionService;
import com.mis.common.vo.ActionVO;
import com.mis.supervise.vo.InspectionDetailVO;
import com.mis.supervise.vo.InspectionItemVO;
import com.mis.supervise.vo.InspectionVO;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.BeanUtils;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
public class InspectionServiceImpl implements InspectionService {

    private static final DateTimeFormatter DAY = DateTimeFormatter.ofPattern("yyyyMMdd");

    private final MifInspectionMapper inspectionMapper;
    private final MifInspectionItemMapper itemMapper;
    private final MifRecoverMapper recoverMapper;
    private final MisProperties properties;

    @Override
    public PageVO<InspectionVO> inspectionPage(InspectionQueryDTO q) {
        Page<MifInspection> page = new Page<>(q.getPage(), q.getSize());
        LambdaQueryWrapper<MifInspection> w = new LambdaQueryWrapper<>();
        if (hasText(q.getKeyword())) {
            String kw = q.getKeyword().trim();
            w.and(x -> x.like(MifInspection::getInspectionNo, kw)
                    .or().like(MifInspection::getTitle, kw)
                    .or().like(MifInspection::getTargetOrg, kw));
        }
        if (hasText(q.getInspectType())) {
            w.eq(MifInspection::getInspectType, q.getInspectType());
        }
        if (hasText(q.getStatus())) {
            w.eq(MifInspection::getStatus, q.getStatus());
        }
        w.orderByDesc(MifInspection::getId);
        Page<MifInspection> res = inspectionMapper.selectPage(page, w);
        List<InspectionVO> vos = res.getRecords().stream().map(t -> {
            InspectionVO vo = new InspectionVO();
            BeanUtils.copyProperties(t, vo);
            return vo;
        }).collect(Collectors.toList());
        return PageVO.of(vos, res.getTotal());
    }

    @Override
    public ActionVO upsert(InspectionUpsertDTO dto) {
        MifInspection t;
        if (dto.getId() == null) {
            t = new MifInspection();
            t.setInspectionNo("FJ" + LocalDate.now().format(DAY)
                    + String.format("%03d", inspectionMapper.selectCount(null) + 1));
            t.setStatus("草稿");
        } else {
            t = inspectionMapper.selectById(dto.getId());
            if (t == null) {
                return ActionVO.fail("任务不存在");
            }
        }
        t.setTitle(dto.getTitle());
        t.setInspectType(dto.getInspectType());
        t.setTargetOrg(dto.getTargetOrg());
        t.setPlanStart(dto.getPlanStart());
        t.setPlanEnd(dto.getPlanEnd());
        t.setLeader(dto.getLeader());
        t.setMembers(dto.getMembers());
        t.setScopeDesc(dto.getScopeDesc());
        if (dto.getId() == null) {
            inspectionMapper.insert(t);
        } else {
            inspectionMapper.updateById(t);
        }
        return ActionVO.ok();
    }

    @Override
    public ActionVO start(Long id) {
        MifInspection t = inspectionMapper.selectById(id);
        if (t == null) {
            return ActionVO.fail("任务不存在");
        }
        if (!"草稿".equals(t.getStatus()) && !"待开展".equals(t.getStatus())) {
            return ActionVO.fail("当前状态不可开始检查");
        }
        t.setStatus("检查中");
        inspectionMapper.updateById(t);
        return ActionVO.ok();
    }

    @Override
    public ActionVO finish(InspectionFinishDTO dto) {
        MifInspection t = inspectionMapper.selectById(dto.getId());
        if (t == null) {
            return ActionVO.fail("任务不存在");
        }
        if (!"检查中".equals(t.getStatus())) {
            return ActionVO.fail("仅检查中的任务可办结");
        }
        t.setStatus("已完成");
        t.setResultSummary(dto.getResultSummary());
        inspectionMapper.updateById(t);
        return ActionVO.ok();
    }

    @Override
    public InspectionDetailVO getDetail(Long id) {
        MifInspection t = inspectionMapper.selectById(id);
        if (t == null) {
            return null;
        }
        List<MifInspectionItem> items = itemMapper.selectList(new LambdaQueryWrapper<MifInspectionItem>()
                .eq(MifInspectionItem::getInspectionId, id)
                .orderByAsc(MifInspectionItem::getId));
        BigDecimal total = BigDecimal.ZERO;
        for (MifInspectionItem it : items) {
            if (it.getInvolvedAmount() != null) {
                total = total.add(it.getInvolvedAmount());
            }
        }
        InspectionDetailVO vo = new InspectionDetailVO();
        vo.setTask(toInspectionVO(t));
        vo.setItems(items.stream().map(it -> {
            InspectionItemVO iv = new InspectionItemVO();
            BeanUtils.copyProperties(it, iv);
            return iv;
        }).collect(Collectors.toList()));
        vo.setTotalAmount(total);
        return vo;
    }

    private InspectionVO toInspectionVO(MifInspection t) {
        InspectionVO vo = new InspectionVO();
        BeanUtils.copyProperties(t, vo);
        return vo;
    }

    @Override
    public ActionVO addItem(InspectionItemUpsertDTO dto) {
        MifInspection t = inspectionMapper.selectById(dto.getInspectionId());
        if (t == null) {
            return ActionVO.fail("任务不存在");
        }
        if (!"检查中".equals(t.getStatus())) {
            return ActionVO.fail("仅检查中的任务可录入问题");
        }
        MifInspectionItem item = new MifInspectionItem();
        item.setInspectionId(dto.getInspectionId());
        item.setProblemType(dto.getProblemType());
        item.setProblemDesc(dto.getProblemDesc());
        item.setEvidence(dto.getEvidence());
        item.setInvolvedAmount(dto.getInvolvedAmount());
        item.setDispose(dto.getDispose());
        itemMapper.insert(item);
        return ActionVO.ok();
    }

    @Override
    public ActionVO deleteItem(Long id) {
        MifInspectionItem item = itemMapper.selectById(id);
        if (item == null) {
            return ActionVO.fail("问题记录不存在");
        }
        // 本表无 del_flag，删除走物理删
        itemMapper.deleteById(id);
        return ActionVO.ok();
    }

    @Override
    public ActionVO toRecover(Long id) {
        MifInspection t = inspectionMapper.selectById(id);
        if (t == null) {
            return ActionVO.fail("任务不存在");
        }
        List<MifInspectionItem> items = itemMapper.selectList(new LambdaQueryWrapper<MifInspectionItem>()
                .eq(MifInspectionItem::getInspectionId, id)
                .eq(MifInspectionItem::getDispose, "追回"));
        if (items.isEmpty()) {
            return ActionVO.fail("请先录入处置方式为「追回」的问题明细");
        }
        BigDecimal amount = BigDecimal.ZERO;
        for (MifInspectionItem it : items) {
            if (it.getInvolvedAmount() != null) {
                amount = amount.add(it.getInvolvedAmount());
            }
        }
        MifRecover r = new MifRecover();
        r.setRecoverNo("ZJ" + LocalDate.now().format(DAY)
                + String.format("%03d", recoverMapper.selectCount(null) + 1));
        r.setSourceType(2);
        r.setSourceNo(t.getInspectionNo());
        r.setTargetOrgCode(properties.getMedins().getCode());
        r.setTargetOrgName(t.getTargetOrg() != null ? t.getTargetOrg() : properties.getMedins().getName());
        r.setRecoverAmount(amount);
        r.setReason(cut("飞检任务「" + nz(t.getTitle()) + "」发现违规问题 " + items.size() + " 项，涉及金额合计 " + amount.toPlainString() + " 元", 500));
        r.setStatus("待追回");
        recoverMapper.insert(r);
        return ActionVO.ok();
    }

    private static String nz(String s) {
        return s == null ? "" : s;
    }

    private static String cut(String s, int max) {
        if (s == null) {
            return null;
        }
        return s.length() <= max ? s : s.substring(0, max);
    }

    private static boolean hasText(String s) {
        return s != null && !s.trim().isEmpty();
    }
}
