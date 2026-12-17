package com.mis.settle.service.impl;

import com.mis.settle.drg.DrgFacts;
import com.mis.settle.drg.DrgGrouper;
import com.mis.settle.drg.DrgSchemeRepository;
import com.mis.settle.drg.DrgText;
import com.mis.settle.mapper.DrgRuleMapper;
import com.mis.settle.mapper.DrgSettleMapper;
import com.mis.settle.service.DrgSettleService;
import com.mis.settle.vo.DrgSettleVO;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

/**
 * 医保端 DRG 核定：清单 → 分组 → 权重×费率×系数 → 病组标准 → 扣个人负担 → 基金应付。
 *
 * <p><b>金额只在这里算一次</b>：医院端上传的是分组要素与费用事实，钱由医保端按本端参数算，
 * 回执带回组码与金额。这样「院内预判 vs 医保核定」才有对照意义。
 *
 * <p>倍率处理（统筹区通行口径，参数固定写在本类常量里，冒烟期不做成配置）：
 * <li>实际费用 &lt; 病组标准的 40%（低倍率）：按实际费用结算，医院不吃亏也不占便宜；</li>
 * <li>实际费用 &gt; 病组标准的 3 倍（高倍率）：先按病组标准封顶，超出部分置「需特例单议」，
 *     真实业务里这部分走年终清算或特例单议，本端不自动放行。</li>
 */
@Service
@RequiredArgsConstructor
@Slf4j
public class DrgSettleServiceImpl implements DrgSettleService {

    /** 低倍率阈值：实际费用低于病组标准的 40% 时按实际结算 */
    private static final BigDecimal LOW_RATIO = new BigDecimal("0.4");
    /** 高倍率阈值：实际费用超过病组标准的 3 倍时封顶并置特例单议 */
    private static final BigDecimal HIGH_RATIO = new BigDecimal("3");
    private static final BigDecimal DEFAULT_COEFFICIENT = BigDecimal.ONE;

    private final DrgSettleMapper settleMapper;
    private final DrgRuleMapper ruleMapper;
    private final DrgGrouper grouper;
    private final DrgSchemeRepository schemeRepository;

    @Override
    @Transactional(rollbackFor = Exception.class)
    public DrgSettleVO settle(String settleNo) {
        if (!DrgText.hasText(settleNo)) {
            return empty(null, "结算清单号为空，无法分组");
        }
        DrgSettleMapper.ListRow list = settleMapper.list(settleNo);
        if (list == null) {
            return empty(settleNo, "医保端未收到该结算清单（请先完成 4101 清单上传）");
        }

        // 1) 分组事实：主诊断 + 其他诊断 + 主手术 + 其他手术（全部来自清单，缺则留空）
        List<DrgSettleMapper.DiagRow> diags = settleMapper.diags(list.getId());
        List<DrgSettleMapper.OperRow> opers = settleMapper.opers(list.getId());
        String mainDiag = null;
        List<String> otherDiags = new ArrayList<>();
        for (DrgSettleMapper.DiagRow diag : diags) {
            if (mainDiag == null && "1".equals(diag.getDiagType())) {
                mainDiag = diag.getDiagCode();
            } else {
                otherDiags.add(diag.getDiagCode());
            }
        }
        List<String> mainOpers = new ArrayList<>();
        List<String> otherOpers = new ArrayList<>();
        for (DrgSettleMapper.OperRow oper : opers) {
            boolean first = oper.getOperSeq() != null && oper.getOperSeq() == 1;
            (first ? mainOpers : otherOpers).add(oper.getOperCode());
        }
        // 性别/年龄/入院体重清单里不带：新生儿与精神科相关规则在本端按「无值」判不命中，
        // 宁可判未入组，也不拿猜的值去套高权重组
        DrgFacts facts = new DrgFacts(mainDiag, mainOpers, otherDiags, otherOpers, null, null, null, null);
        if (facts.mainDiag().isEmpty()) {
            return persist(list, empty(settleNo, "清单未带主诊断（diag_type=1），无法分组"));
        }

        // 2) 分组
        String version = schemeRepository.defaultVersion();
        DrgGrouper.GroupResult group = grouper.group(facts, version);
        if (!group.grouped()) {
            DrgSettleVO vo = empty(settleNo, group.ruleNote());
            vo.setDrgCode(group.drgCode());
            vo.setAmbiguous(group.ambiguous());
            vo.setGrouperVersion(version);
            return persist(list, vo);
        }

        // 3) 参数：权重（目录快照优先，缺则取权重表）× 费率 × 机构系数
        BigDecimal weight = group.weight() != null ? group.weight() : ruleMapper.weight(group.drgCode());
        BigDecimal rate = ruleMapper.rate();
        BigDecimal coefficient = coefficientOf(list.getMedinsCode());
        if (weight == null || rate == null) {
            DrgSettleVO vo = empty(settleNo, group.ruleNote()
                    + "；本统筹区未下发" + (weight == null ? "该病组权重" : "年度费率") + "，只出分组不出钱");
            vo.setDrgCode(group.drgCode());
            vo.setDrgName(group.drgName());
            vo.setGrouperVersion(version);
            return persist(list, vo);
        }

        BigDecimal standard = scale(weight.multiply(rate).multiply(coefficient));
        BigDecimal actual = nz(list.getTotalAmount());
        // 患者个人负担取实时结算事实（总费用 − 已结算统筹），不在这里重算政策
        BigDecimal patientBurden = nz(actual.subtract(nz(list.getInsurancePay()))).max(BigDecimal.ZERO);

        String settleNote;
        BigDecimal fundPay;
        if (actual.compareTo(scale(standard.multiply(LOW_RATIO))) < 0) {
            // 低倍率：按实际费用结算
            fundPay = scale(actual.subtract(patientBurden)).max(BigDecimal.ZERO);
            settleNote = "低倍率（实际费用低于病组标准的 40%），按实际费用结算";
        } else if (actual.compareTo(scale(standard.multiply(HIGH_RATIO))) > 0) {
            // 高倍率：封顶，超出部分不自动放行
            fundPay = scale(standard.subtract(patientBurden)).max(BigDecimal.ZERO);
            settleNote = "高倍率（实际费用超过病组标准的 3 倍），按病组标准封顶，超出部分需特例单议";
        } else {
            fundPay = scale(standard.subtract(patientBurden)).max(BigDecimal.ZERO);
            settleNote = "正常倍率，按病组标准结算";
        }

        DrgSettleVO vo = new DrgSettleVO();
        vo.setSettleNo(settleNo);
        vo.setGrouped(true);
        vo.setAmbiguous(false);
        vo.setDrgCode(group.drgCode());
        vo.setDrgName(group.drgName());
        vo.setMdcCode(group.mdcCode());
        vo.setGrouperVersion(version);
        vo.setWeight(weight);
        vo.setRate(rate);
        vo.setCoefficient(coefficient);
        vo.setStandardAmount(standard);
        vo.setActualAmount(actual);
        vo.setPayAmount(fundPay);
        vo.setProfitLoss(scale(standard.subtract(actual)));
        vo.setStatus("1");
        vo.setRuleNote(group.ruleNote());
        vo.setSettleNote(settleNote);
        DrgRuleMapper.HeaderRow header = schemeRepository.header();
        vo.setRuleSource(header == null ? null : header.getRuleSource());
        log.info("[DRG核定] 清单 {} → {} 权重 {} 费率 {} 系数 {} 标准 {} 实发 {}（{}）",
                settleNo, group.drgCode(), weight, rate, coefficient, standard, fundPay, settleNote);
        return persist(list, vo);
    }

    @Override
    public DrgSettleVO get(String settleNo) {
        DrgSettleMapper.SettleRow row = settleMapper.settle(settleNo);
        if (row == null) {
            return null;
        }
        DrgSettleVO vo = new DrgSettleVO();
        vo.setSettleNo(row.getSettleNo());
        vo.setDrgCode(row.getDrgCode());
        vo.setDrgName(row.getDrgName());
        vo.setGrouperVersion(row.getGrouperVersion());
        vo.setWeight(row.getWeight());
        vo.setRate(row.getRate());
        vo.setCoefficient(row.getCoefficient());
        vo.setStandardAmount(row.getStandardAmount());
        vo.setActualAmount(row.getActualAmount());
        vo.setPayAmount(row.getPayAmount());
        vo.setProfitLoss(row.getProfitLoss());
        vo.setStatus(row.getStatus());
        vo.setRuleNote(row.getRuleNote());
        vo.setGrouped(DrgGrouper.UNGROUPED_CODE.equals(row.getDrgCode()) ? Boolean.FALSE : Boolean.TRUE);
        DrgRuleMapper.HeaderRow header = schemeRepository.header();
        vo.setRuleSource(header == null ? null : header.getRuleSource());
        return vo;
    }

    @Override
    public void refreshScheme() {
        schemeRepository.refresh();
    }

    // ---------------------------------------------------------------

    /**
     * 落库：同一清单号覆盖同一行（重报/重算不改历史结算单号），并追加一条入组留痕。
     */
    private DrgSettleVO persist(DrgSettleMapper.ListRow list, DrgSettleVO vo) {
        DrgSettleMapper.SettleRow row = new DrgSettleMapper.SettleRow();
        Long id = settleMapper.findId(list.getListNo());
        row.setId(id);
        row.setSettleNo(list.getListNo());
        row.setMedinsCode(list.getMedinsCode());
        row.setDrgCode(vo.getDrgCode());
        row.setDrgName(vo.getDrgName());
        row.setGrouperVersion(vo.getGrouperVersion());
        row.setWeight(vo.getWeight());
        row.setRate(vo.getRate());
        row.setCoefficient(vo.getCoefficient());
        row.setStandardAmount(vo.getStandardAmount());
        row.setActualAmount(vo.getActualAmount() == null ? nz(list.getTotalAmount()) : vo.getActualAmount());
        row.setPayAmount(vo.getPayAmount());
        row.setProfitLoss(vo.getProfitLoss());
        row.setStatus(DrgText.hasText(vo.getStatus()) ? vo.getStatus() : "0");
        row.setRuleNote(DrgText.cut(joinNote(vo), 500));
        row.setGroupTime(LocalDateTime.now());
        if (id == null) {
            settleMapper.insert(row);
        } else {
            settleMapper.update(row);
        }
        if (Boolean.TRUE.equals(vo.getGrouped())) {
            settleMapper.insertResult(row);
        }
        return vo;
    }

    private String joinNote(DrgSettleVO vo) {
        String note = vo.getRuleNote() == null ? "" : vo.getRuleNote();
        if (DrgText.hasText(vo.getSettleNote())) {
            note = note + "｜" + vo.getSettleNote();
        }
        return note;
    }

    private DrgSettleVO empty(String settleNo, String reason) {
        DrgSettleVO vo = new DrgSettleVO();
        vo.setSettleNo(settleNo);
        vo.setGrouped(false);
        vo.setAmbiguous(false);
        vo.setStatus("0");
        vo.setRuleNote(reason);
        return vo;
    }

    private BigDecimal coefficientOf(String medinsCode) {
        BigDecimal coefficient = DrgText.hasText(medinsCode) ? ruleMapper.coefficient(medinsCode) : null;
        return coefficient == null ? DEFAULT_COEFFICIENT : coefficient;
    }

    private static BigDecimal nz(BigDecimal value) {
        return value == null ? BigDecimal.ZERO : value;
    }

    private static BigDecimal scale(BigDecimal value) {
        return value.setScale(2, RoundingMode.HALF_UP);
    }
}