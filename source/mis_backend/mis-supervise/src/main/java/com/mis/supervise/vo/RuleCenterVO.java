package com.mis.supervise.vo;

import lombok.Data;

import java.io.Serializable;
import java.time.LocalDateTime;

/**
 * 规则中心统一视图
 * <p>聚合稽核规则、事前事中规则、质控规则、反欺诈模型四类配置，仅做展示层归一；
 * 新增/编辑仍走各自原接口，启停按 sourceType 分派回原状态接口。</p>
 */
@Data
public class RuleCenterVO implements Serializable {

    /** 来源类型 1-稽核规则 2-事前事中 3-质控规则 4-反欺诈模型 */
    private Integer sourceType;

    /** 来源中文名 */
    private String sourceName;

    /** 规则/模型主键（原表 id，字符串化避免前端精度丢失） */
    private String ruleId;

    /** 规则/模型编码 */
    private String ruleCode;

    /** 规则/模型名称 */
    private String ruleName;

    /** 子类型原值（ruleType / triggerStage / category / category 等源表口径） */
    private String typeRaw;

    /** 子类型中文 */
    private String typeLabel;

    /** 风险等级 1-低 2-中 3-高（源表 severity/riskLevel 归一） */
    private Integer riskLevel;

    /** 风险等级文案（保留源表口径差异说明） */
    private String riskLevelText;

    /** 适用范围（仅稽核规则有：1-经办结算单 2-机构报盘） */
    private Integer target;

    /** 参数 JSON 原文 */
    private String params;

    /** 附加约束描述（阻断标记、扣款方式、算法摘要等） */
    private String extra;

    /** 状态 1-启用 0-停用 */
    private Integer status;

    /** 说明 */
    private String description;

    /** 最后更新人 */
    private String updateBy;

    /** 最后更新时间 */
    private LocalDateTime updateTime;

    /** 编辑页路由（跳回原专页维护） */
    private String editorRoute;
}
