package com.mis.catalog.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.mis.catalog.dto.AgreementQueryDTO;
import com.mis.catalog.dto.AgreementStatusDTO;
import com.mis.catalog.dto.AgreementUpsertDTO;
import com.mis.catalog.mapper.AgreementAssessStatMapper;
import com.mis.catalog.service.AgreementService;
import com.mis.catalog.vo.AgreementAssessVO;
import com.mis.catalog.vo.AgreementVO;
import com.mis.common.base.PageVO;
import com.mis.common.config.UserContext;
import com.mis.common.vo.ActionVO;
import com.mis.domain.entity.MisAgreement;
import com.mis.domain.entity.MisAgreementAssess;
import com.mis.domain.entity.MisAgreementAssessRule;
import com.mis.domain.entity.MisAgreementBonus;
import com.mis.domain.mapper.MisAgreementAssessMapper;
import com.mis.domain.mapper.MisAgreementAssessRuleMapper;
import com.mis.domain.mapper.MisAgreementBonusMapper;
import com.mis.domain.mapper.MisAgreementMapper;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.BeanUtils;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
public class AgreementServiceImpl implements AgreementService {

    private final MisAgreementMapper agreementMapper;
    private final MisAgreementAssessMapper assessMapper;
    private final MisAgreementAssessRuleMapper ruleMapper;
    private final MisAgreementBonusMapper bonusMapper;
    private final AgreementAssessStatMapper statMapper;
    private final ObjectMapper objectMapper;

    @Override
    public PageVO<AgreementVO> page(AgreementQueryDTO q) {
        Page<MisAgreement> page = new Page<>(q.getPage(), q.getSize());
        LambdaQueryWrapper<MisAgreement> w = new LambdaQueryWrapper<>();
        if (q.getMedinsType() != null) {
            w.eq(MisAgreement::getMedinsType, q.getMedinsType());
        }
        if (q.getAgreementStatus() != null) {
            w.eq(MisAgreement::getAgreementStatus, q.getAgreementStatus());
        }
        w.orderByDesc(MisAgreement::getId);
        Page<MisAgreement> res = agreementMapper.selectPage(page, w);
        List<AgreementVO> vos = res.getRecords().stream().map(this::toVO).collect(Collectors.toList());
        return PageVO.of(vos, res.getTotal());
    }

    @Override
    public ActionVO upsert(AgreementUpsertDTO dto) {
        // 医保定点医药机构编码规则：1 位类别码（H-医疗机构 / P-零售药店）+ 6 位行政区划 + 5 位顺序码，共 12 位
        String code = dto.getMedinsCode() == null ? "" : dto.getMedinsCode().trim().toUpperCase();
        if (!code.matches("^[HP]\\d{11}$")) {
            return ActionVO.fail("机构编码应为 12 位：类别码（H-医疗机构 / P-零售药店）+ 6 位行政区划 + 5 位顺序码，如 H43010400001");
        }
        if (dto.getMedinsType() != null) {
            String expect = dto.getMedinsType() == 2 ? "P" : "H";
            if (!code.startsWith(expect)) {
                return ActionVO.fail("机构类型与编码类别码不一致："
                        + (dto.getMedinsType() == 2 ? "零售药店" : "医疗机构") + "应以 " + expect + " 开头");
            }
        }
        Long dup = agreementMapper.selectCount(new LambdaQueryWrapper<MisAgreement>()
                .eq(MisAgreement::getMedinsCode, code)
                .ne(dto.getId() != null, MisAgreement::getId, dto.getId()));
        if (dup != null && dup > 0) {
            return ActionVO.fail("机构编码已存在");
        }
        MisAgreement a;
        if (dto.getId() == null) {
            a = new MisAgreement();
            a.setAgreementStatus(0);
        } else {
            a = agreementMapper.selectById(dto.getId());
            if (a == null) {
                return ActionVO.fail("协议记录不存在");
            }
        }
        a.setMedinsCode(code);
        a.setMedinsName(dto.getMedinsName());
        a.setMedinsType(dto.getMedinsType());
        a.setAgreementNo(dto.getAgreementNo());
        a.setSignDate(dto.getSignDate());
        a.setExpireDate(dto.getExpireDate());
        a.setServiceScope(dto.getServiceScope());
        a.setRemark(dto.getRemark());
        if (dto.getId() == null) {
            agreementMapper.insert(a);
        } else {
            agreementMapper.updateById(a);
        }
        return ActionVO.ok();
    }

    @Override
    public ActionVO changeStatus(AgreementStatusDTO dto) {
        MisAgreement a = agreementMapper.selectById(dto.getId());
        if (a == null) {
            return ActionVO.fail("协议记录不存在");
        }
        a.setAgreementStatus(dto.getAgreementStatus());
        if (hasText(dto.getRemark())) {
            a.setRemark(dto.getRemark());
        }
        agreementMapper.updateById(a);
        return ActionVO.ok();
    }

    @Override
    public AgreementAssessVO assessDetail(String medinsCode, String year) {
        MisAgreement a = agreementMapper.selectOne(new LambdaQueryWrapper<MisAgreement>()
                .eq(MisAgreement::getMedinsCode, medinsCode).last("limit 1"));
        if (a == null) {
            return null;
        }
        String y = hasText(year) ? year : String.valueOf(LocalDate.now().getYear());
        return compute(a, y);
    }

    @Override
    public ActionVO assessRun(Long agreementId, String year) {
        MisAgreement a = agreementMapper.selectById(agreementId);
        if (a == null) {
            return ActionVO.fail("协议记录不存在");
        }
        if (a.getAgreementStatus() == null || a.getAgreementStatus() != 1) {
            return ActionVO.fail("仅已签订的协议可做年度考核");
        }
        String y = hasText(year) ? year : String.valueOf(LocalDate.now().getYear());
        AgreementAssessVO vo = compute(a, y);
        MisAgreementAssess rec = new MisAgreementAssess();
        rec.setMedinsCode(a.getMedinsCode());
        rec.setMedinsName(a.getMedinsName());
        rec.setAssessYear(y);
        rec.setBaseScore(vo.getBaseScore());
        rec.setDeductScore(vo.getDeductScore());
        rec.setTotalScore(vo.getTotalScore());
        rec.setGrade(vo.getGrade());
        rec.setConclusion(vo.getConclusion());
        rec.setAssessBy(UserContext.username());
        rec.setAssessTime(LocalDateTime.now());
        try {
            rec.setItemDetail(objectMapper.writeValueAsString(vo.getItems()));
        } catch (Exception ignored) {
            rec.setItemDetail("[]");
        }
        assessMapper.insert(rec);

        if ("N".equals(vo.getGrade())) {
            // 数据不足：只存档，不评级也不回写考核分
            return ActionVO.ok().message("业务数据不足，考核明细已存档但不评级；补录数据后可重新考核");
        }
        a.setAnnualScore(vo.getTotalScore());
        a.setAnnualGrade(vo.getGrade());
        agreementMapper.updateById(a);
        return ActionVO.ok().message("考核结论已出具：" + vo.getTotalScore() + " 分（"
                + vo.getGradeText() + "），明细已存档");
    }

    /** 按机构业务数据计算考核分：扣分项全部取系统内真实业务数据 */
    private AgreementAssessVO compute(MisAgreement a, String year) {
        int y = Integer.parseInt(year);
        AgreementAssessVO vo = new AgreementAssessVO();
        vo.setMedinsCode(a.getMedinsCode());
        vo.setMedinsName(a.getMedinsName());
        vo.setMedinsType(a.getMedinsType());
        vo.setAssessYear(year);
        vo.setBaseScore(100);

        List<MisAgreementAssessRule> rules = ruleMapper.selectList(
                new LambdaQueryWrapper<MisAgreementAssessRule>()
                        .eq(MisAgreementAssessRule::getEnabled, 1)
                        .orderByAsc(MisAgreementAssessRule::getSortNo));
        Map<String, Long> m = new HashMap<>();
        for (Map<String, Object> row : statMapper.metrics(a.getMedinsCode(), y)) {
            m.put(String.valueOf(row.get("metric_key")), num(row, "num"));
        }

        List<AgreementAssessVO.Item> items = new ArrayList<>();
        int deduct = 0;
        int onsite = 0;
        int uncovered = 0;
        int veto = m.getOrDefault("PENALTY_VETO", 0L).intValue();

        for (MisAgreementAssessRule r : rules) {
            String type = r.getCalcType() == null ? "" : r.getCalcType();
            AgreementAssessVO.Item it = new AgreementAssessVO.Item();
            it.setRuleCode(r.getRuleCode());
            it.setCategory(r.getCategory());
            it.setItemName(r.getItemName());
            it.setCalcType(type);
            it.setMaxDeduct(r.getMaxDeduct() == null ? 0 : r.getMaxDeduct());
            it.setBasis(r.getBasisDesc());
            it.setSource(r.getSourceTable());
            it.setNoData(false);
            it.setOnsite(false);
            int d = 0;
            switch (type) {
                case "ONSITE" -> {
                    it.setOnsite(true);
                    it.setSample("现场采集");
                    onsite++;
                }
                case "VETO" -> it.setSample(veto > 0 ? "存在 " + veto + " 次暂停/解除协议" : "无");
                case "RATIO" -> {
                    long v1 = m.getOrDefault(r.getMetricKey(), 0L);
                    long v2 = m.getOrDefault(r.getMetricKey2(), 0L);
                    it.setSample(label(r.getMetricKey()) + " " + v1 + "，" + label(r.getMetricKey2()) + " " + v2);
                    if (v2 == 0) {
                        it.setNoData(true);
                        it.setSample(hasText(r.getNote()) ? r.getNote() : "本年度无相关业务数据");
                        uncovered++;
                    } else {
                        d = (int) Math.min(it.getMaxDeduct(),
                                Math.round(v1 * 1.0 * it.getMaxDeduct() / v2));
                    }
                }
                case "MONTH_GAP" -> {
                    long batches = m.getOrDefault(r.getMetricKey(), 0L);
                    int per = r.getPerDeduct() == null ? 1 : r.getPerDeduct();
                    // 追溯码为定点机构强制上传项，整年 0 批次按未执行处理，扣满本项分值
                    it.setSample(batches == 0
                            ? "全年未上传追溯码批次（强制上传项）"
                            : "已上传 " + batches + " 个月批次（应有 12 个）");
                    d = batches == 0 ? it.getMaxDeduct()
                            : (int) Math.min(it.getMaxDeduct(), Math.max(0, 12 - batches) * per);
                }
                default -> {
                    long v1 = m.getOrDefault(r.getMetricKey(), 0L);
                    String comp = companionOf(r.getMetricKey());
                    long cv = comp == null ? v1 : m.getOrDefault(comp, 0L);
                    String compLabel = comp == null || comp.equals(r.getMetricKey())
                            ? "" : "，" + label(comp) + " " + cv;
                    it.setSample(label(r.getMetricKey()) + " " + v1 + compLabel
                            + (comp != null && comp.equals(r.getMetricKey()) && v1 == 0 ? "（全年未发生）" : ""));
                    // 伴随指标为 0 才算"未开展"；无伴随指标（如行政处罚）为 0 表示无此情形
                    boolean measurable = comp == null || cv > 0;
                    if (!measurable) {
                        it.setNoData(true);
                        it.setSample(label(r.getMetricKey()) + " 0（全年未发生）");
                        uncovered++;
                    } else {
                        double coef = r.getCoef() == null ? 1 : r.getCoef().doubleValue();
                        int per = r.getPerDeduct() == null ? 1 : r.getPerDeduct();
                        d = (int) Math.min(it.getMaxDeduct(),
                                (long) (Math.floor(v1 / coef) * per));
                    }
                }
            }
            it.setDeduct(d);
            deduct += d;
            items.add(it);
        }

        // 加分项：只累计经办审核认定通过的（合计不超过 5 分）
        List<MisAgreementBonus> bonuses = bonusMapper.selectList(new LambdaQueryWrapper<MisAgreementBonus>()
                .eq(MisAgreementBonus::getMedinsCode, a.getMedinsCode())
                .eq(MisAgreementBonus::getAssessYear, year)
                .eq(MisAgreementBonus::getStatus, 1)
                .orderByAsc(MisAgreementBonus::getId));
        int bonus = Math.min(5, bonuses.stream().mapToInt(x -> x.getScore() == null ? 0 : x.getScore()).sum());
        vo.setBonusScore(bonus);
        vo.setBonusItems(bonuses.stream().map(x -> {
            AgreementAssessVO.Bonus b = new AgreementAssessVO.Bonus();
            b.setBonusType(x.getBonusType());
            b.setReason(x.getReason());
            b.setScore(x.getScore());
            b.setAuditBy(x.getAuditBy());
            return b;
        }).collect(Collectors.toList()));

        vo.setItems(items);
        vo.setRuleVersion(rules.isEmpty() ? null : rules.get(0).getVersion());
        vo.setOnsiteCount(onsite);
        vo.setUncoveredCount(uncovered);
        vo.setDeductScore(deduct);
        vo.setTotalScore(Math.min(105, Math.max(0, 100 - deduct + bonus)));

        long covered = items.stream()
                .filter(x -> !Boolean.TRUE.equals(x.getOnsite()) && !Boolean.TRUE.equals(x.getNoData())
                        && !"VETO".equals(x.getCalcType()))
                .count();
        long scored = items.stream()
                .filter(x -> !Boolean.TRUE.equals(x.getOnsite()) && !"VETO".equals(x.getCalcType()))
                .count();
        vo.setDataNote("按 " + rules.size() + " 项指标计分，其中现场考核项 " + onsite
                + " 项（需考核组现场采集，本次不计分）、本年度无业务数据未计分 " + uncovered + " 项；"
                + "有效计分 " + covered + "/" + scored + " 项，未开展项不扣分，分数偏乐观；"
                + "加分项经认定的计入总分（本次 " + bonus + " 分，上限 5 分）");
        if (veto > 0) {
            vo.setGrade("D");
            vo.setGradeText("不合格");
            vo.setConclusion("存在暂停/解除协议处罚，属否决项，直接判定不合格："
                    + "终止或暂停协议、追回违规基金，当年质量保证金不予返还");
        } else if (covered < 5) {
            vo.setGrade("N");
            vo.setGradeText("数据不足");
            vo.setConclusion("本年度有数据的计分指标只有 " + covered + " 项（不足 5 项），不定级；"
                    + "待补齐结算清单、盘点、自查、追溯码等业务数据后重新考核，最终等级以现场考核结果为准");
        } else {
            int total = vo.getTotalScore() == null ? 0 : vo.getTotalScore();
            String g = gradeOf(total);
            String concl = conclusionOf(total);
            boolean capped = "A".equals(g) && onsite > 0;
            // 优秀等级必须经现场考核确认；现场项未采集前最高按良好预评
            if (capped) {
                g = "B";
                concl = "等级 B（预评）：现场考核项尚未采集，A 级须现场核查无问题后方可认定；"
                        + "质量保证金按 97% 返还，正常续签，常规稽核";
            }
            vo.setGrade(g);
            vo.setGradeText(capped ? "良好（预评）" : gradeTextOf(total));
            vo.setConclusion(concl);
        }

        MisAgreementAssess last = assessMapper.selectOne(new LambdaQueryWrapper<MisAgreementAssess>()
                .eq(MisAgreementAssess::getMedinsCode, a.getMedinsCode())
                .eq(MisAgreementAssess::getAssessYear, year)
                .orderByDesc(MisAgreementAssess::getAssessTime).last("limit 1"));
        if (last != null) {
            vo.setAssessTime(last.getAssessTime() == null ? null : last.getAssessTime().toString().replace('T', ' '));
            vo.setAssessBy(last.getAssessBy());
        }
        return vo;
    }

    private AgreementAssessVO.Item item(String name, int max, int deduct, String basis, String source, boolean noData) {
        AgreementAssessVO.Item it = new AgreementAssessVO.Item();
        it.setItemName(name);
        it.setMaxDeduct(max);
        it.setDeduct(deduct);
        it.setBasis(basis);
        it.setSource(source);
        it.setNoData(noData);
        return it;
    }

    /** 指标中文名，用于页面展示样本量 */
    private static String label(String metricKey) {
        return switch (metricKey == null ? "" : metricKey) {
            case "PRE_HIT" -> "预审命中";
            case "PRE_UNHANDLED" -> "未处理提示";
            case "SETTLE_TOTAL" -> "上报清单";
            case "SETTLE_PROBLEM" -> "质控问题清单";
            case "SETTLE_UNCHECKED" -> "待审核清单";
            case "STOCK_ITEM" -> "盘点品项";
            case "STOCK_DIFF" -> "差异品项";
            case "SELF_TOTAL" -> "自查任务";
            case "SELF_UNFINISHED" -> "未办结任务";
            case "CLUE_TOTAL" -> "线索";
            case "CLUE_CONFIRMED" -> "已查实线索";
            case "QUALITY_TOTAL" -> "质控问题";
            case "QUALITY_UNHANDLED" -> "未整改问题";
            case "TRACE_BATCH" -> "上传批次";
            case "PENALTY_POINT" -> "处罚累计分";
            case "PENALTY_VETO" -> "暂停/解除次数";
            case "MSG_TOTAL" -> "报文笔数";
            case "MSG_FAIL" -> "失败报文";
            case "MATCH_TOTAL" -> "对照项目";
            case "MATCH_UNMAPPED" -> "未对照项目";
            default -> metricKey;
        };
    }

    /** 判断"本年度是否开展"用的伴随指标：伴随指标为 0 说明该业务整年没有发生，不算 0 分而是未开展 */
    private static String companionOf(String metricKey) {
        return switch (metricKey == null ? "" : metricKey) {
            case "PRE_HIT" -> "PRE_HIT";
            case "SELF_UNFINISHED" -> "SELF_TOTAL";
            case "CLUE_CONFIRMED" -> "CLUE_TOTAL";
            default -> null;
        };
    }
    private static String gradeOf(int score) {
        if (score >= 90) return "A";
        if (score >= 80) return "B";
        if (score >= 60) return "C";
        return "D";
    }

    private static String gradeTextOf(int score) {
        if (score >= 90) return "优秀";
        if (score >= 80) return "良好";
        if (score >= 60) return "合格";
        return "不合格";
    }

    private static String conclusionOf(int score) {
        if (score >= 90) return "等级 A：质量保证金全额返还，优先续签，降低次年稽核频次";
        if (score >= 80) return "等级 B：质量保证金按 97% 返还，正常续签，常规稽核";
        if (score >= 60) return "等级 C：质量保证金按 95% 返还，次年保证金上浮 1 个百分点，限期 3 个月整改";
        return "等级 D：质量保证金按 90% 返还，约谈整改；连续两年不合格的终止服务协议";
    }

    @Override
    public List<AgreementVO> medinsOptions(String keyword, Integer limit) {
        int size = limit == null || limit < 1 || limit > 50 ? 20 : limit;
        LambdaQueryWrapper<MisAgreement> w = new LambdaQueryWrapper<>();
        w.eq(MisAgreement::getMedinsType, 1);
        if (hasText(keyword)) {
            String kw = keyword.trim();
            w.and(x -> x.like(MisAgreement::getMedinsCode, kw)
                    .or().like(MisAgreement::getMedinsName, kw));
        }
        w.last("limit " + size);
        return agreementMapper.selectList(w).stream().map(this::toVO).collect(Collectors.toList());
    }

    private AgreementVO toVO(MisAgreement a) {
        AgreementVO vo = new AgreementVO();
        BeanUtils.copyProperties(a, vo);
        if (a.getAnnualScore() != null || hasText(a.getAnnualGrade())) {
            // 以落库结论为准（否决项判 D 时分数可能仍在合格区间）
            String g = hasText(a.getAnnualGrade()) ? a.getAnnualGrade()
                    : gradeOf(a.getAnnualScore() == null ? 0 : a.getAnnualScore());
            vo.setGrade(g);
            vo.setGradeText(gradeTextByGrade(g));
        }
        return vo;
    }

    private static String gradeTextByGrade(String grade) {
        return switch (grade == null ? "" : grade) {
            case "A" -> "优秀";
            case "B" -> "良好";
            case "C" -> "合格";
            case "D" -> "不合格";
            default -> "数据不足";
        };
    }

    private static long num(Map<String, Object> m, String key) {
        if (m == null) return 0;
        Object v = m.get(key);
        if (v == null) return 0;
        return v instanceof Number n ? n.longValue() : Long.parseLong(v.toString());
    }

    private static String dec(Map<String, Object> m, String key) {
        if (m == null) return "0.00";
        Object v = m.get(key);
        if (v == null) return "0.00";
        BigDecimal d = v instanceof BigDecimal b ? b : new BigDecimal(v.toString());
        return d.setScale(2, java.math.RoundingMode.HALF_UP).toString();
    }

    private static String pct(long part, long all) {
        return all == 0 ? "0%" : (Math.round(part * 1000.0 / all) / 10.0) + "%";
    }

    private static boolean hasText(String s) {
        return s != null && !s.trim().isEmpty();
    }
}









