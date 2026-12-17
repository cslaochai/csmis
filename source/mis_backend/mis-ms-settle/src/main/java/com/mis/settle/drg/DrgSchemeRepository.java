package com.mis.settle.drg;

import com.mis.settle.mapper.DrgRuleMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;

/**
 * 分组方案装载器：把库里的三级目录 + 码集合 + 并发症目录装成一份 {@link DrgScheme} 快照并缓存。
 *
 * <p>为什么缓存而不是每次查库：13 万条码集合 + 1.2 万条 CC/MCC，一例结算查一次库要几百毫秒，
 * 批量结算直接超时。方案是「一年换一次」的静态数据，进程内缓存住即可；
 * 同步脚本跑完调 {@link #refresh()} 重装（医保端管理中心有刷新入口）。
 */
@Component
@RequiredArgsConstructor
@Slf4j
public class DrgSchemeRepository {

    private final DrgRuleMapper ruleMapper;

    /** 版本 → 方案快照 */
    private final Map<String, DrgScheme> cache = new ConcurrentHashMap<>();

    /**
     * 取方案快照；version 为空时取库里登记的分组器版本。装载失败返回空方案（分组器据此报「未接入」）。
     */
    public DrgScheme get(String version) {
        String v = DrgText.hasText(version) ? version : defaultVersion();
        if (!DrgText.hasText(v)) {
            return emptyScheme(null);
        }
        return cache.computeIfAbsent(v, this::load);
    }

    /** 清缓存，下次访问重新装载 */
    public void refresh() {
        cache.clear();
        log.info("[DRG] 分组方案缓存已清空，下次结算重新装载");
    }

    /** 库里登记的分组器版本（mif_drg_grouper.grouper_version） */
    public String defaultVersion() {
        DrgRuleMapper.HeaderRow header = ruleMapper.header();
        return header == null ? null : header.getVersion();
    }

    public DrgRuleMapper.HeaderRow header() {
        return ruleMapper.header();
    }

    private DrgScheme load(String version) {
        long begin = System.currentTimeMillis();
        DrgRuleMapper.HeaderRow header = ruleMapper.header();
        List<DrgScheme.MdcNode> mdcs = new ArrayList<>();
        for (DrgRuleMapper.MdcRow row : ruleMapper.mdcs(version)) {
            mdcs.add(new DrgScheme.MdcNode(row.getMdcCode(), row.getMdcName(),
                    parse(row.getMdcRule(), row.getMdcCode()),
                    row.getSortNo(),
                    row.getPreGroupFlag() != null && row.getPreGroupFlag() == 1,
                    row.getGroupStep()));
        }
        Map<String, List<DrgScheme.AdrgNode>> adrgByMdc = new HashMap<>();
        for (DrgRuleMapper.AdrgRow row : ruleMapper.adrgs(version)) {
            adrgByMdc.computeIfAbsent(row.getMdcCode(), k -> new ArrayList<>())
                    .add(new DrgScheme.AdrgNode(row.getAdrgCode(), row.getAdrgName(), row.getMdcCode(),
                            parse(row.getAdrgRule(), row.getAdrgCode()),
                            row.getSortNo(), row.getRowKind()));
        }
        Map<String, List<DrgScheme.DrgNode>> drgByAdrg = new HashMap<>();
        for (DrgRuleMapper.DrgRow row : ruleMapper.drgs(version)) {
            drgByAdrg.computeIfAbsent(row.getAdrgCode(), k -> new ArrayList<>())
                    .add(new DrgScheme.DrgNode(row.getDrgCode(), row.getDrgName(), row.getAdrgCode(),
                            parse(row.getDrgRule(), row.getDrgCode()),
                            row.getWeight(), row.getSortNo(), row.getRowKind()));
        }
        Map<String, Set<String>> sets = new HashMap<>();
        for (DrgRuleMapper.SetRow row : ruleMapper.sets(version)) {
            sets.computeIfAbsent(row.getSetCode(), k -> new HashSet<>())
                    .add(DrgCodes.norm(row.getIcdCode()));
        }
        Map<String, DrgScheme.CcEntry> ccmcc = new LinkedHashMap<>();
        for (DrgRuleMapper.CcRow row : ruleMapper.ccs(version)) {
            DrgCcLevel level = DrgCcLevel.fromCode(row.getCcLevel());
            ccmcc.put(DrgCodes.norm(row.getIcdCode()),
                    new DrgScheme.CcEntry(level == null ? DrgCcLevel.NONE : level, row.getExclGroup()));
        }
        DrgScheme scheme = new DrgScheme(
                header == null ? null
                        : new DrgScheme.Header(header.getVersion(), header.getSchemeCode(), header.getSchemeName(),
                        header.getRuleSource(), header.getVerified() != null && header.getVerified() == 1,
                        null, null, null),
                List.copyOf(mdcs), adrgByMdc, drgByAdrg, sets, ccmcc,
                missingRefs(mdcs, adrgByMdc, drgByAdrg, sets));
        log.info("[DRG] 方案 {} 装载完成：MDC {} / ADRG {} / DRG {} / 集合码 {} / CCMCC {}，缺失集合 {}，耗时 {}ms",
                version, mdcs.size(), adrgByMdc.values().stream().mapToInt(List::size).sum(),
                drgByAdrg.values().stream().mapToInt(List::size).sum(),
                sets.values().stream().mapToInt(Set::size).sum(), ccmcc.size(), scheme.missingRefs().size(),
                System.currentTimeMillis() - begin);
        return scheme;
    }

    /**
     * 规则引用但库内不存在的集合编号：这类组永远不会命中，必须显式报出来，
     * 否则病例「判不进组」会被误当成「病案编码有问题」。
     */
    private Set<String> missingRefs(List<DrgScheme.MdcNode> mdcs,
                                    Map<String, List<DrgScheme.AdrgNode>> adrgByMdc,
                                    Map<String, List<DrgScheme.DrgNode>> drgByAdrg,
                                    Map<String, Set<String>> sets) {
        Set<String> refs = new HashSet<>();
        mdcs.forEach(m -> collect(refs, m.rule()));
        adrgByMdc.values().forEach(list -> list.forEach(a -> collect(refs, a.rule())));
        drgByAdrg.values().forEach(list -> list.forEach(d -> collect(refs, d.rule())));
        refs.removeAll(sets.keySet());
        refs.remove(DrgScheme.REF_CC);
        refs.remove(DrgScheme.REF_MCC);
        return refs;
    }

    private void collect(Set<String> refs, DrgRule rule) {
        if (rule != null) {
            refs.addAll(rule.refs());
        }
    }

    /**
     * 单条规则编译失败不能拖垮整套方案：记 error 并当「无规则」处理（该行退化为兜底档），
     * 否则一条脏规则会让全部结算不可用。
     */
    private DrgRule parse(String text, String sourceCode) {
        try {
            return DrgRuleParser.parse(text, sourceCode);
        } catch (RuntimeException e) {
            log.error("[DRG] 规则编译失败，{} 按无规则处理：{}", sourceCode, e.getMessage());
            return null;
        }
    }

    private DrgScheme emptyScheme(String version) {
        return new DrgScheme(null, List.of(), Map.of(), Map.of(), Map.of(), Map.of(), Set.of());
    }
}