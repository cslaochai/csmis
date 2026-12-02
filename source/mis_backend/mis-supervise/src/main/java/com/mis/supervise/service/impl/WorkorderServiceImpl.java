package com.mis.supervise.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.mis.common.base.PageVO;
import com.mis.supervise.dto.WorkorderQueryDTO;
import com.mis.supervise.entity.MifFraudClue;
import com.mis.supervise.entity.MifPrecheckResult;
import com.mis.supervise.entity.MifQualityResult;
import com.mis.supervise.entity.MifSuspicion;
import com.mis.supervise.mapper.MifFraudClueMapper;
import com.mis.supervise.mapper.MifPrecheckResultMapper;
import com.mis.supervise.mapper.MifQualityResultMapper;
import com.mis.supervise.mapper.MifSuspicionMapper;
import com.mis.supervise.service.WorkorderService;
import com.mis.supervise.vo.WorkorderVO;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.stream.Collectors;

/**
 * 监管工单聚合实现：只读四张源表，归一为统一视图；处置仍走各原服务接口。
 */
@Service
@RequiredArgsConstructor
public class WorkorderServiceImpl implements WorkorderService {

    private final MifSuspicionMapper suspicionMapper;
    private final MifFraudClueMapper clueMapper;
    private final MifPrecheckResultMapper precheckMapper;
    private final MifQualityResultMapper qualityMapper;

    @Override
    public PageVO<WorkorderVO> workorderPage(WorkorderQueryDTO q) {
        List<WorkorderVO> all = new ArrayList<>();
        all.addAll(fromSuspicion());
        all.addAll(fromClue());
        all.addAll(fromPrecheck());
        all.addAll(fromQuality());

        List<WorkorderVO> filtered = all.stream()
                .filter(w -> q.getSourceType() == null || q.getSourceType().equals(w.getSourceType()))
                .filter(w -> !StringUtils.hasText(q.getStatusKey()) || q.getStatusKey().equals(w.getStatusKey()))
                .filter(w -> q.getRiskLevel() == null || q.getRiskLevel().equals(w.getRiskLevel()))
                .filter(w -> !StringUtils.hasText(q.getKeyword()) || matchKeyword(w, q.getKeyword().trim()))
                .sorted(Comparator.comparing(WorkorderVO::getHitTime,
                        Comparator.nullsLast(Comparator.reverseOrder())))
                .collect(Collectors.toList());

        long total = filtered.size();
        int from = (int) Math.min((q.getPage() - 1) * q.getSize(), total);
        int to = (int) Math.min(from + q.getSize(), total);
        List<WorkorderVO> page = from > filtered.size() ? new ArrayList<>() : filtered.subList(from, to);
        return PageVO.of(page, total);
    }

    private boolean matchKeyword(WorkorderVO w, String kw) {
        String hay = String.join(" ",
                n(w.getWorkorderNo()), n(w.getRuleName()), n(w.getPatientName()),
                n(w.getMedinsName()), n(w.getBizNo()));
        return hay.contains(kw);
    }

    private static String n(String s) {
        return s == null ? "" : s;
    }

    // ---------- 1 稽核疑点 ----------
    private List<WorkorderVO> fromSuspicion() {
        List<MifSuspicion> list = suspicionMapper.selectList(new LambdaQueryWrapper<>());
        List<WorkorderVO> out = new ArrayList<>();
        for (MifSuspicion s : list) {
            WorkorderVO w = new WorkorderVO();
            w.setWorkorderNo(s.getSuspicionNo());
            w.setSourceType(1);
            w.setSourceName("稽核疑点");
            w.setRuleName(s.getRuleName());
            w.setPatientName(s.getPatientName());
            w.setMedinsName(s.getDept());
            w.setBizNo(s.getBizNo());
            w.setAmount(s.getInvolvedAmount());
            w.setHandleUser(s.getHandleUser());
            w.setHandleTime(s.getHandleTime());
            w.setHitTime(s.getBizDate() == null ? null : s.getBizDate().atStartOfDay());
            w.setBizTable("mif_suspicion");
            w.setBizId(s.getId());
            String[] st = mapSuspicion(s.getStatus());
            w.setStatusKey(st[0]);
            w.setStatusText(st[1]);
            w.setStatusRaw(s.getStatus());
            out.add(w);
        }
        return out;
    }

    // ---------- 2 欺诈线索 ----------
    private List<WorkorderVO> fromClue() {
        List<MifFraudClue> list = clueMapper.selectList(new LambdaQueryWrapper<>());
        List<WorkorderVO> out = new ArrayList<>();
        for (MifFraudClue c : list) {
            WorkorderVO w = new WorkorderVO();
            w.setWorkorderNo(c.getClueNo());
            w.setSourceType(2);
            w.setSourceName("欺诈线索");
            w.setRuleName(c.getModelName());
            w.setPatientName(c.getInsuredName());
            w.setMedinsName(c.getMedinsName());
            w.setBizNo(c.getBizNo());
            w.setAmount(c.getInvolveAmount());
            w.setRiskLevel(c.getRiskLevel());
            w.setHandleUser(c.getHandleUser());
            w.setHandleTime(c.getHandleTime());
            w.setHitTime(c.getCreateTime());
            w.setBizTable("mif_fraud_clue");
            w.setBizId(c.getId());
            String[] st = mapClue(c.getStatus());
            w.setStatusKey(st[0]);
            w.setStatusText(st[1]);
            w.setStatusRaw(String.valueOf(c.getStatus()));
            out.add(w);
        }
        return out;
    }

    // ---------- 3 事前事中 ----------
    private List<WorkorderVO> fromPrecheck() {
        List<MifPrecheckResult> list = precheckMapper.selectList(new LambdaQueryWrapper<>());
        List<WorkorderVO> out = new ArrayList<>();
        for (MifPrecheckResult r : list) {
            WorkorderVO w = new WorkorderVO();
            w.setWorkorderNo("YJ" + r.getId());
            w.setSourceType(3);
            w.setSourceName("事前事中");
            w.setRuleName(r.getRuleName());
            w.setPatientName(r.getInsuredName());
            w.setMedinsName(r.getMedinsName());
            w.setBizNo(r.getBizNo());
            w.setRiskLevel(r.getRiskLevel());
            w.setHandleTime(r.getHitTime());
            w.setHitTime(r.getHitTime() == null ? r.getCreateTime() : r.getHitTime());
            w.setBizTable("mif_precheck_result");
            w.setBizId(r.getId());
            String[] st = mapPrecheck(r.getHandleStatus());
            w.setStatusKey(st[0]);
            w.setStatusText(st[1]);
            w.setStatusRaw(String.valueOf(r.getHandleStatus()));
            out.add(w);
        }
        return out;
    }

    // ---------- 4 清单质控 ----------
    private List<WorkorderVO> fromQuality() {
        List<MifQualityResult> list = qualityMapper.selectList(new LambdaQueryWrapper<>());
        List<WorkorderVO> out = new ArrayList<>();
        for (MifQualityResult r : list) {
            WorkorderVO w = new WorkorderVO();
            w.setWorkorderNo("ZK" + r.getId());
            w.setSourceType(4);
            w.setSourceName("清单质控");
            w.setRuleName(r.getRuleName());
            w.setMedinsName(r.getMedinsName());
            w.setBizNo(r.getBillNo());
            w.setAmount(r.getInvolveAmount());
            w.setRiskLevel(r.getSeverity());
            w.setHandleUser(r.getHandleUser());
            w.setHandleTime(r.getHandleTime());
            w.setHitTime(r.getCheckTime() == null ? r.getCreateTime() : r.getCheckTime());
            w.setBizTable("mif_quality_result");
            w.setBizId(r.getId());
            String[] st = mapQuality(r.getHandleStatus());
            w.setStatusKey(st[0]);
            w.setStatusText(st[1]);
            w.setStatusRaw(String.valueOf(r.getHandleStatus()));
            out.add(w);
        }
        return out;
    }

    private String[] mapSuspicion(String status) {
        if ("已确认".equals(status)) return new String[]{"confirmed", "已确认"};
        if ("已排除".equals(status)) return new String[]{"excluded", "已排除"};
        return new String[]{"pending", "待处理"};
    }

    private String[] mapClue(Integer status) {
        if (status != null) {
            switch (status) {
                case 2: return new String[]{"confirmed", "核查属实"};
                case 3: return new String[]{"excluded", "已排除"};
                case 4: return new String[]{"transferred", "已移送追回"};
                default: return new String[]{"pending", "待核查"};
            }
        }
        return new String[]{"pending", "待核查"};
    }

    private String[] mapPrecheck(Integer handleStatus) {
        if (handleStatus != null && handleStatus == 1) return new String[]{"done", "已处理"};
        return new String[]{"pending", "待处理"};
    }

    private String[] mapQuality(Integer handleStatus) {
        if (handleStatus != null) {
            switch (handleStatus) {
                case 1: return new String[]{"confirmed", "已确认"};
                case 2: return new String[]{"done", "已整改"};
                case 3: return new String[]{"excluded", "已忽略"};
                default: return new String[]{"pending", "待处理"};
            }
        }
        return new String[]{"pending", "待处理"};
    }
}
