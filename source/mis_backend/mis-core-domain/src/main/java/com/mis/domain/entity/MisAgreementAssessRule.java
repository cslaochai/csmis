package com.mis.domain.entity;

import com.baomidou.mybatisplus.annotation.FieldFill;
import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.fasterxml.jackson.databind.annotation.JsonSerialize;
import com.fasterxml.jackson.databind.ser.std.ToStringSerializer;
import lombok.Data;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * 定点机构年度考核指标规则
 * <p>考核办法换版时只改这张表的指标、分值、系数，不改计算代码。</p>
 */
@Data
@TableName("mis_agreement_assess_rule")
public class MisAgreementAssessRule implements Serializable {

    @TableId(type = IdType.ASSIGN_ID)
    @JsonSerialize(using = ToStringSerializer.class)
    private Long id;

    /** 指标编码，如 B01 */
    private String ruleCode;
    /** 指标大类：协议履行与内部管理 / 基金使用与费用管理 / 医药服务质量 / 信息与数据 / 违规违约 */
    private String category;
    /** 指标名称 */
    private String itemName;
    /** 本项分值（最高扣分） */
    private Integer maxDeduct;
    /** 计算方式：RATIO-比例 / PER_COUNT-按数量 / MONTH_GAP-按期数缺口 / ONSITE-现场考核项 / VETO-否决项 */
    private String calcType;
    /** 主指标 */
    private String metricKey;
    /** 分母指标（比例型使用） */
    private String metricKey2;
    /** 每 coef 个单位扣 perDeduct 分 */
    private BigDecimal coef;
    /** 每单位扣分 */
    private Integer perDeduct;
    /** 评分标准（写明口径） */
    private String basisDesc;
    /** 数据来源表 */
    private String sourceTable;
    /** 取数说明 / 未开展原因 */
    private String note;
    /** 是否启用 */
    private Integer enabled;
    /** 排序 */
    private Integer sortNo;
    /** 适用考核办法版本 */
    private String version;

    @TableField(fill = FieldFill.INSERT)
    @JsonSerialize(using = ToStringSerializer.class)
    private Long createById;
    @TableField(fill = FieldFill.INSERT)
    private String createBy;
    @TableField(fill = FieldFill.INSERT)
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime createTime;
    @TableField(fill = FieldFill.INSERT_UPDATE)
    @JsonSerialize(using = ToStringSerializer.class)
    private Long updateById;
    @TableField(fill = FieldFill.INSERT_UPDATE)
    private String updateBy;
    @TableField(fill = FieldFill.INSERT_UPDATE)
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime updateTime;
}
