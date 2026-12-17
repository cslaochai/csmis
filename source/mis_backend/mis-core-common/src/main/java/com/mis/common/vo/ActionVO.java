package com.mis.common.vo;

import lombok.Data;

import java.io.Serializable;

/**
 * 通用动作结果（前端按 ok / matched 判定）
 */
@Data
public class ActionVO implements Serializable {

    private boolean ok;
    private String error;
    private Integer matched;
    /** 经办结果提示（可选，前端直接展示） */
    private String message;

    public static ActionVO ok() {
        ActionVO v = new ActionVO();
        v.ok = true;
        return v;
    }

    /** 带提示语的成功结果，便于前端把关键数字回显给经办人 */
    public ActionVO message(String message) {
        this.message = message;
        return this;
    }

    public static ActionVO fail(String error) {
        ActionVO v = new ActionVO();
        v.ok = false;
        v.error = error;
        return v;
    }

    public static ActionVO matched(int n) {
        ActionVO v = new ActionVO();
        v.ok = true;
        v.matched = n;
        return v;
    }
}
