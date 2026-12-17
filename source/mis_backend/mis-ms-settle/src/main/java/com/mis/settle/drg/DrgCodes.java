package com.mis.settle.drg;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collection;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;

/**
 * 分组规则用的 ICD 码归一（集合表与结算清单两侧比码前的唯一口径）。
 *
 * <p>医院端存的是字典原样（J18.001），医保端集合表存的是归一码（J18001），
 * 不先归一化就永远比不中。
 */
final class DrgCodes {

    private DrgCodes() {
    }

    /**
     * 归一：去空白、去点、转大写；空值出空串（空串永不等任何码，等于「这个维度没有值」）
     */
    static String norm(String code) {
        if (!DrgText.hasText(code)) {
            return "";
        }
        return code.trim().toUpperCase().replace(".", "").replace(" ", "");
    }

    /**
     * 归一并去重保序（同一条诊断重复上传时不重复参与判定）
     */
    static List<String> normList(Collection<String> codes) {
        if (codes == null || codes.isEmpty()) {
            return List.of();
        }
        Set<String> kept = new LinkedHashSet<>();
        for (String code : codes) {
            String norm = norm(code);
            if (!norm.isEmpty()) {
                kept.add(norm);
            }
        }
        return kept.isEmpty() ? List.of() : List.copyOf(new ArrayList<>(kept));
    }

    /**
     * 逗号拼接的编码串拆回归一码列表；空串出空列表
     */
    static List<String> split(String joined) {
        if (!DrgText.hasText(joined)) {
            return List.of();
        }
        return normList(Arrays.asList(joined.split(",")));
    }
}