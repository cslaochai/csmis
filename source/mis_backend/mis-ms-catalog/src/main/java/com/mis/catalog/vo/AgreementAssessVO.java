package com.mis.catalog.vo;

import lombok.Data;

import java.util.List;

/**
 * 定点机构年度考核明细（分数由业务数据按考核规则计算得出）
 */
@Data
public class AgreementAssessVO {

    private String medinsCode;
    private String medinsName;
    private Integer medinsType;
    private String assessYear;
    /** 基础分 */
    private Integer baseScore;
    /** 合计扣分 */
    private Integer deductScore;
    /** 加分（集采、DRG 协同等，按办法申报，上限 5 分） */
    private Integer bonusScore;
    /** 考核总分 */
    private Integer totalScore;
    /** 等级 A/B/C/D/N */
    private String grade;
    /** 等级说明 */
    private String gradeText;
    /** 分项明细 */
    private List<Item> items;
    /** 结论与处理措施 */
    private String conclusion;
    /** 数据充分性提示（无业务数据的考核项说明） */
    private String dataNote;
    /** 本次采用的考核办法版本 */
    private String ruleVersion;
    /** 现场考核项数量（系统不计分，需考核组现场采集） */
    private Integer onsiteCount;
    /** 因无业务数据未计分的项数 */
    private Integer uncoveredCount;
    /** 加分事项明细（仅认定通过的计入） */
    private List<Bonus> bonusItems;
    /** 最近一次出具结论的时间 */
    private String assessTime;
    private String assessBy;

    @Data
    public static class Bonus {
        /** 加分事项 */
        private String bonusType;
        /** 加分理由 */
        private String reason;
        /** 加分值 */
        private Integer score;
        /** 认定人 */
        private String auditBy;
    }

    @Data
    public static class Item {
        /** 指标编码 */
        private String ruleCode;
        /** 指标大类 */
        private String category;
        /** 考核项 */
        private String itemName;
        /** 计算方式 */
        private String calcType;
        /** 满分（该项最多扣多少） */
        private Integer maxDeduct;
        /** 实际扣分 */
        private Integer deduct;
        /** 判断依据 */
        private String basis;
        /** 数据来源 */
        private String source;
        /** 本期样本量描述 */
        private String sample;
        /** 是否无业务数据（未开展） */
        private Boolean noData;
        /** 是否现场考核项 */
        private Boolean onsite;
    }
}
