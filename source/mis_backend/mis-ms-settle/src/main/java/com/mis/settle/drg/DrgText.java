package com.mis.settle.drg;

/**
 * 分组引擎自带的字符串工具：只做「判空」与「按列宽截断」两件小事。
 *
 * <p>刻意不依赖 common 的 TextUtil / lang3 —— 分组引擎要能被单独拷到别的工程里跑
 * （同一套规则既要跑在医保端，也要跑在医院端做预判），依赖越少越好。
 */
public final class DrgText {

    private DrgText() {
    }

    public static boolean hasText(String value) {
        return value != null && !value.isBlank();
    }

    /** 超长即截断，null 原样返回（说明列 VARCHAR(500)，长病案会顶到上限） */
    public static String cut(String value, int max) {
        if (value == null || value.length() <= max) {
            return value;
        }
        return value.substring(0, max);
    }
}