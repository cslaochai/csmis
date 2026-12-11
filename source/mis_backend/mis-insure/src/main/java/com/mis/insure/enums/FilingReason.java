package com.mis.insure.enums;

/**
 * 异地就医备案原因（码值入库，标签维护在字典 mis_filing_reason，按国家医保备案口径）
 */
public enum FilingReason {

    RETIRED_RESETTLE("1", "异地安置退休人员"),
    LONG_TERM_RESIDE("2", "异地长期居住人员"),
    LONG_TERM_WORK("3", "常驻异地工作人员"),
    REFERRAL("4", "异地转诊人员"),
    EMERGENCY("5", "异地急诊抢救人员"),
    TEMP_OTHER("6", "其他跨省临时外出就医人员");

    private final String code;
    private final String label;

    FilingReason(String code, String label) {
        this.code = code;
        this.label = label;
    }

    public String getCode() {
        return code;
    }

    public String getLabel() {
        return label;
    }

    public static String labelOf(String code) {
        if (code == null) {
            return "";
        }
        for (FilingReason r : values()) {
            if (r.code.equals(code)) {
                return r.label;
            }
        }
        return "";
    }

    /** 按中文标签反查码值，兼容存量/老接口只传中文的情况 */
    public static String codeOfLabel(String label) {
        if (label == null) {
            return null;
        }
        if (label.contains("安置退休")) {
            return RETIRED_RESETTLE.code;
        }
        if (label.contains("长期居住")) {
            return LONG_TERM_RESIDE.code;
        }
        if (label.contains("常驻") || label.contains("工作")) {
            return LONG_TERM_WORK.code;
        }
        if (label.contains("转诊")) {
            return REFERRAL.code;
        }
        if (label.contains("急诊")) {
            return EMERGENCY.code;
        }
        return TEMP_OTHER.code;
    }
}
