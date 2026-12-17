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
import java.time.LocalDateTime;

/**
 * 定点机构年度考核结论（分数由系统按机构业务数据计算，不允许手工改分）
 */
@Data
@TableName("mis_agreement_assess")
public class MisAgreementAssess implements Serializable {

    @TableId(type = IdType.ASSIGN_ID)
    @JsonSerialize(using = ToStringSerializer.class)
    private Long id;

    /** 定点机构编码 */
    private String medinsCode;
    /** 定点机构名称 */
    private String medinsName;
    /** 考核年度 */
    private String assessYear;
    /** 基础分 */
    private Integer baseScore;
    /** 合计扣分 */
    private Integer deductScore;
    /** 考核总分 */
    private Integer totalScore;
    /** 等级（A-优秀 B-良好 C-合格 D-不合格） */
    private String grade;
    /** 分项明细（JSON） */
    private String itemDetail;
    /** 考核结论与处理措施 */
    private String conclusion;
    /** 考核人 */
    private String assessBy;
    /** 考核时间 */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime assessTime;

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
