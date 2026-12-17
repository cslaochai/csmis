package com.mis.settle.drg;

/**
 * 并发症合并症级别（口径 = 并发症合并症目录 cc_level 列：MCC / CC / NONE）。
 *
 * <p>声明顺序即严重程度（NONE &lt; CC &lt; MCC），一个病例有多条其他诊断时取最严重的一档。
 */
public enum DrgCcLevel {

    NONE("NONE", "无"),
    CC("CC", "并发症合并症"),
    MCC("MCC", "严重并发症合并症");

    private final String code;
    private final String label;

    DrgCcLevel(String code, String label) {
        this.code = code;
        this.label = label;
    }

    public String getCode() {
        return code;
    }

    public String getLabel() {
        return label;
    }

    public static DrgCcLevel fromCode(String code) {
        if (code == null) {
            return null;
        }
        for (DrgCcLevel item : values()) {
            if (item.code.equals(code)) {
                return item;
            }
        }
        return null;
    }

    /** 取更严重的一档（null 按 NONE） */
    public static DrgCcLevel max(DrgCcLevel a, DrgCcLevel b) {
        if (a == null) {
            return b == null ? NONE : b;
        }
        if (b == null) {
            return a;
        }
        return a.ordinal() >= b.ordinal() ? a : b;
    }
}