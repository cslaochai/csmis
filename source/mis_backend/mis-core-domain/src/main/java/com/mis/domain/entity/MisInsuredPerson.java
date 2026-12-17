package com.mis.domain.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.fasterxml.jackson.databind.annotation.JsonSerialize;
import com.fasterxml.jackson.databind.ser.std.ToStringSerializer;
import lombok.Data;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.FieldFill;

/**
 * 参保人（医保侧参保库）
 */
@Data
@TableName("mis_insured_person")
public class MisInsuredPerson implements Serializable {

    @TableId(type = IdType.ASSIGN_ID)
    @JsonSerialize(using = ToStringSerializer.class)
    private Long id;

    /** 人员编号（医保业务编码，经办按此检索） */
    private String personNo;
    private String idCard;
    private String insuranceNo;
    private String name;
    private String gender;
    private LocalDate birthDate;
    /** 险种（2-城镇职工医保 3-城乡居民医保） */
    private String insuranceType;
    /** 人员类别（11-在职职工 12-退休人员 13-灵活就业 31-居民成年 32-居民学生 33-居民儿童） */
    private String personType;
    /** 参保状态（1-正常参保 0-停保） */
    private Integer personStatus;
    /** 停保/恢复原因留痕 */
    private String statusRemark;
    /** 首次参保日期 */
    private LocalDate insuredDate;
    /** 参保单位（职工：用人单位；居民：学校/社区） */
    private String unitName;
    /** 缴费基数 */
    private BigDecimal payBase;
    /** 累计缴费月数 */
    private Integer payMonths;
    /** 待遇享受状态（1-正常享受 0-暂停享受） */
    private Integer treatStatus;
    private String phone;
    private String address;
    private BigDecimal accountBalance;
    private String region;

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
