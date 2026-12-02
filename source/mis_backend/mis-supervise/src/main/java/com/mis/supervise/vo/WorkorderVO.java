package com.mis.supervise.vo;

import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * 监管工单统一视图（聚合疑点/线索/事前事中/质控结果，仅展示层归一，不写源表）
 */
@Data
public class WorkorderVO {

    /** 工单（来源）单号 */
    private String workorderNo;

    /** 来源类型 1-稽核疑点 2-欺诈线索 3-事前事中 4-清单质控 */
    private Integer sourceType;

    /** 来源中文名 */
    private String sourceName;

    /** 命中规则/模型名称 */
    private String ruleName;

    /** 患者/参保人 */
    private String patientName;

    /** 定点机构 */
    private String medinsName;

    /** 业务单号 */
    private String bizNo;

    /** 涉及金额 */
    private BigDecimal amount;

    /** 风险等级(1-4) */
    private Integer riskLevel;

    /** 归一状态 pending/confirmed/excluded/transferred/done */
    private String statusKey;

    /** 归一状态文案 */
    private String statusText;

    /** 原始状态（回显） */
    private String statusRaw;

    /** 处理人 */
    private String handleUser;

    /** 处理时间 */
    private LocalDateTime handleTime;

    /** 命中/发生时间 */
    private LocalDateTime hitTime;

    /** 源表名（回跳原始详情） */
    private String bizTable;

    /** 源表主键 */
    private Long bizId;
}
