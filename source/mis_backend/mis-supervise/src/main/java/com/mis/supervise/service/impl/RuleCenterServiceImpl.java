package com.mis.supervise.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.mis.common.base.PageVO;
import com.mis.supervise.dto.RuleCenterQueryDTO;
import com.mis.supervise.entity.MifAuditRule;
import com.mis.supervise.entity.MifFraudModel;
import com.mis.supervise.entity.MifPrecheckRule;
import com.mis.supervise.entity.MifQualityRule;
import com.mis.supervise.mapper.MifAuditRuleMapper;
import com.mis.supervise.mapper.MifFraudModelMapper;
import com.mis.supervise.mapper.MifPrecheckRuleMapper;
import com.mis.supervise.mapper.MifQualityRuleMapper;
import com.mis.supervise.service.RuleCenterService;
import com.mis.supervise.vo.RuleCenterVO;
import com.mis.supervise.vo.RuleSourceStatVO;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/**
 * 规则中心实现：只读四张配置表，归一为统一视图。
 * <p>启停/编辑仍由前端按 sourceType 调各自原接口，本服务不写任何源表。</p>
 */
@Service
@RequiredArgsConstructor
public class RuleCenterServiceImpl implements RuleCenterService {

    private static final Map<String, String> AUDIT_TYPE = new HashMap<>();
    private static final Map<String, String> PRECHECK_STAGE = new HashMap<>();
    private static final Map<String, String> QUALITY_TYPE = new HashMap<>();
    private static final Map<String, String> FRAUD_CATEGORY = new HashMap<>();

    static {
        AUDIT_TYPE.put("duplicate_charge", "重复收费");
        AUDIT_TYPE.put("over_limit_price", "超限价收费");
        AUDIT_TYPE.put("split_hospitalization", "分解住院");
        AUDIT_TYPE.put("bed_hanging", "挂床住院");
        AUDIT_TYPE.put("abnormal_cost", "高额住院");
        AUDIT_TYPE.put("payclass_c", "丙类项目入统筹");

        PRECHECK_STAGE.put("before_settle", "事前提醒");
        PRECHECK_STAGE.put("in_settle", "事中拦截");

        QUALITY_TYPE.put("required_field", "必填项缺失");
        QUALITY_TYPE.put("not_mapped", "目录未对照");
        QUALITY_TYPE.put("over_limit_price", "超限价");
        QUALITY_TYPE.put("invalid_qty", "数量异常");
        QUALITY_TYPE.put("pay_class_missing", "支付类别缺失");
        QUALITY_TYPE.put("duplicate_report", "重复上报");
        QUALITY_TYPE.put("amount_mismatch", "金额勾稽不一致");
        QUALITY_TYPE.put("catalog_disabled", "目录已停用");
        QUALITY_TYPE.put("self_ratio_missing", "自付比例缺失");
        QUALITY_TYPE.put("gender_limit", "性别限制");

        FRAUD_CATEGORY.put("01", "分解住院");
        FRAUD_CATEGORY.put("02", "虚假就医/冒名");
        FRAUD_CATEGORY.put("03", "串换药品");
        FRAUD_CATEGORY.put("04", "过度医疗");
        FRAUD_CATEGORY.put("05", "空刷医保卡");
        FRAUD_CATEGORY.put("06", "其他");
    }

    private final MifAuditRuleMapper auditRuleMapper;
    private final MifPrecheckRuleMapper precheckRuleMapper;
    private final MifQualityRuleMapper qualityRuleMapper;
    private final MifFraudModelMapper fraudModelMapper;

    @Override
    public PageVO<RuleCenterVO> ruleCenterPage(RuleCenterQueryDTO q) {
        List<RuleCenterVO> all = collect();

        List<RuleCenterVO> filtered = all.stream()
                .filter(r -> q.getSourceType() == null || q.getSourceType().equals(r.getSourceType()))
                .filter(r -> q.getStatus() == null || q.getStatus().equals(r.getStatus()))
                .filter(r -> q.getRiskLevel() == null || q.getRiskLevel().equals(r.getRiskLevel()))
                .filter(r -> !StringUtils.hasText(q.getKeyword()) || matchKeyword(r, q.getKeyword().trim()))
                .sorted(Comparator.comparing(RuleCenterVO::getUpdateTime,
                        Comparator.nullsLast(Comparator.reverseOrder())))
                .collect(Collectors.toList());

        long total = filtered.size();
        int from = (int) Math.min((q.getPage() - 1) * q.getSize(), total);
        int to = (int) Math.min(from + q.getSize(), total);
        List<RuleCenterVO> page = from >= filtered.size() ? new ArrayList<>() : filtered.subList(from, to);
        return PageVO.of(page, total);
    }

    @Override
    public List<RuleSourceStatVO> summary() {
        List<RuleCenterVO> all = collect();
        List<RuleSourceStatVO> stats = new ArrayList<>();
        for (int type = 1; type <= 4; type++) {
            final int t = type;
            List<RuleCenterVO> group = all.stream()
                    .filter(r -> Integer.valueOf(t).equals(r.getSourceType()))
                    .collect(Collectors.toList());
            long enabled = group.stream().filter(r -> Integer.valueOf(1).equals(r.getStatus())).count();
            stats.add(new RuleSourceStatVO(t, sourceName(t), group.size(), enabled));
        }
        return stats;
    }

    private boolean matchKeyword(RuleCenterVO r, String kw) {
        String hay = String.join(" ", n(r.getRuleCode()), n(r.getRuleName()),
                n(r.getTypeLabel()), n(r.getDescription()));
        return hay.contains(kw);
    }

    private static String n(String s) {
        return s == null ? "" : s;
    }

    private static String sourceName(int type) {
        switch (type) {
            case 1: return "稽核规则";
            case 2: return "事前事中";
            case 3: return "质控规则";
            case 4: return "反欺诈模型";
            default: return "未知";
        }
    }

    private List<RuleCenterVO> collect() {
        List<RuleCenterVO> all = new ArrayList<>();
        all.addAll(fromAudit());
        all.addAll(fromPrecheck());
        all.addAll(fromQuality());
        all.addAll(fromFraud());
        return all;
    }

    // ---------- 1 稽核规则 ----------
    private List<RuleCenterVO> fromAudit() {
        List<MifAuditRule> list = auditRuleMapper.selectList(new LambdaQueryWrapper<>());
        List<RuleCenterVO> out = new ArrayList<>();
        for (MifAuditRule e : list) {
            RuleCenterVO v = base(1, String.valueOf(e.getId()), e.getRuleCode(), e.getRuleName(),
                    e.getStatus(), e.getDescription(), e.getUpdateBy(), e.getUpdateTime(), "/supervise/rule");
            v.setTypeRaw(e.getRuleType());
            v.setTypeLabel(AUDIT_TYPE.getOrDefault(n(e.getRuleType()), n(e.getRuleType())));
            v.setRiskLevel(e.getSeverity());
            v.setRiskLevelText(severityText(e.getSeverity()));
            v.setTarget(e.getTarget());
            v.setParams(e.getParams());
            v.setExtra("稽核对象：" + (e.getTarget() != null && e.getTarget() == 2 ? "机构报盘" : "经办结算单"));
            out.add(v);
        }
        return out;
    }

    // ---------- 2 事前事中 ----------
    private List<RuleCenterVO> fromPrecheck() {
        List<MifPrecheckRule> list = precheckRuleMapper.selectList(new LambdaQueryWrapper<>());
        List<RuleCenterVO> out = new ArrayList<>();
        for (MifPrecheckRule e : list) {
            RuleCenterVO v = base(2, String.valueOf(e.getId()), e.getRuleCode(), e.getRuleName(),
                    e.getStatus(), e.getDescription(), e.getUpdateBy(), e.getUpdateTime(), "/supervise/precheck");
            v.setTypeRaw(e.getTriggerStage());
            v.setTypeLabel(PRECHECK_STAGE.getOrDefault(n(e.getTriggerStage()), n(e.getTriggerStage())));
            v.setRiskLevel(e.getRiskLevel());
            v.setRiskLevelText(riskText(e.getRiskLevel()));
            v.setParams(e.getParams());
            v.setExtra(joinExtra(
                    e.getCategory() == null ? null : "类别：" + e.getCategory(),
                    "处理：" + (Integer.valueOf(1).equals(e.getBlockFlag()) ? "阻断结算" : "仅提醒"),
                    e.getPromptText() == null ? null : "提示语：" + e.getPromptText()));
            out.add(v);
        }
        return out;
    }

    // ---------- 3 质控规则 ----------
    private List<RuleCenterVO> fromQuality() {
        List<MifQualityRule> list = qualityRuleMapper.selectList(new LambdaQueryWrapper<>());
        List<RuleCenterVO> out = new ArrayList<>();
        for (MifQualityRule e : list) {
            RuleCenterVO v = base(3, String.valueOf(e.getId()), e.getRuleCode(), e.getRuleName(),
                    e.getStatus(), e.getDescription(), e.getUpdateBy(), e.getUpdateTime(), "/supervise/quality");
            v.setTypeRaw(e.getRuleType());
            v.setTypeLabel(QUALITY_TYPE.getOrDefault(n(e.getRuleType()), n(e.getRuleType())));
            v.setRiskLevel(e.getSeverity());
            v.setRiskLevelText(severityText(e.getSeverity()));
            v.setParams(e.getParams());
            v.setExtra(joinExtra(
                    Integer.valueOf(2).equals(e.getDeductType())
                            ? "扣款：固定 " + money(e.getDeductAmount())
                            : "扣款：按比例 " + ratio(e.getDeductRatio())));
            out.add(v);
        }
        return out;
    }

    // ---------- 4 反欺诈模型 ----------
    private List<RuleCenterVO> fromFraud() {
        List<MifFraudModel> list = fraudModelMapper.selectList(new LambdaQueryWrapper<>());
        List<RuleCenterVO> out = new ArrayList<>();
        for (MifFraudModel e : list) {
            RuleCenterVO v = base(4, String.valueOf(e.getId()), e.getModelCode(), e.getModelName(),
                    e.getStatus(), e.getDescription(), e.getUpdateBy(), e.getUpdateTime(), "/supervise/fraud");
            v.setTypeRaw(e.getCategory());
            v.setTypeLabel(FRAUD_CATEGORY.getOrDefault(n(e.getCategory()), n(e.getCategory())));
            v.setRiskLevel(e.getRiskLevel());
            v.setRiskLevelText(riskText(e.getRiskLevel()));
            v.setParams(e.getParams());
            v.setExtra(e.getAlgorithm() == null ? null : "算法：" + e.getAlgorithm());
            out.add(v);
        }
        return out;
    }

    private RuleCenterVO base(int type, String id, String code, String name, Integer status,
                              String description, String updateBy, java.time.LocalDateTime updateTime,
                              String editorRoute) {
        RuleCenterVO v = new RuleCenterVO();
        v.setSourceType(type);
        v.setSourceName(sourceName(type));
        v.setRuleId(id);
        v.setRuleCode(code);
        v.setRuleName(name);
        v.setStatus(status);
        v.setDescription(description);
        v.setUpdateBy(updateBy);
        v.setUpdateTime(updateTime);
        v.setEditorRoute(editorRoute);
        return v;
    }

    private static String severityText(Integer s) {
        if (s == null) return "-";
        switch (s) {
            case 1: return "一般";
            case 2: return "较重";
            case 3: return "严重";
            default: return String.valueOf(s);
        }
    }

    private static String riskText(Integer s) {
        if (s == null) return "-";
        switch (s) {
            case 1: return "低";
            case 2: return "中";
            case 3: return "高";
            default: return String.valueOf(s);
        }
    }

    private static String joinExtra(String... parts) {
        StringBuilder sb = new StringBuilder();
        for (String p : parts) {
            if (p == null) continue;
            if (sb.length() > 0) sb.append("；");
            sb.append(p);
        }
        return sb.length() == 0 ? null : sb.toString();
    }

    private static String money(BigDecimal v) {
        return v == null ? "0.00" : v.setScale(2, java.math.RoundingMode.HALF_UP).toPlainString();
    }

    private static String ratio(BigDecimal v) {
        return v == null ? "-" : v.multiply(BigDecimal.valueOf(100)).stripTrailingZeros().toPlainString() + "%";
    }
}
