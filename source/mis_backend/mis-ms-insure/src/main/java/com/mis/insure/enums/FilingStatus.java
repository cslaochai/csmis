package com.mis.insure.enums;

/**
 * 异地就医备案状态（码值入库，中文只做展示；标签维护在字典 mis_filing_status）
 */
public enum FilingStatus {

    PENDING(0, "审核中"),
    FILED(1, "已备案"),
    EXPIRED(2, "已失效"),
    REVOKED(3, "已撤销"),
    REJECTED(4, "已驳回");

    private final int code;
    private final String label;

    FilingStatus(int code, String label) {
        this.code = code;
        this.label = label;
    }

    public int getCode() {
        return code;
    }

    public String getLabel() {
        return label;
    }

    public static String labelOf(Integer code) {
        if (code == null) {
            return "";
        }
        for (FilingStatus s : values()) {
            if (s.code == code) {
                return s.label;
            }
        }
        return "";
    }
}
