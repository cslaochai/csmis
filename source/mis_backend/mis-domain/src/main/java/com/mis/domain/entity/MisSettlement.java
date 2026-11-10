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
 * 平台侧结算单（2304 接收后独立落库，即“对方账”）
 */
@Data
@TableName("mis_settlement")
public class MisSettlement implements Serializable {

    @TableId(type = IdType.ASSIGN_ID)
    @JsonSerialize(using = ToStringSerializer.class)
    private Long id;

    private String tradeNo;
    private String settlementNo;
    private String origTradeNo;
    private String fixMedinsCode;
    private String billNo;
    private String encounterType;
    private String patientName;
    private String idCard;
    private String insuranceNo;
    private String insuranceType;

    private BigDecimal totalAmount;
    private BigDecimal insurancePay;
    private BigDecimal personalPay;
    private BigDecimal selfPay;
    /** 平台核定统筹 */
    private BigDecimal poolConfirm;
    /** 2301 个账实扣额（撤销冲正时按此退回参保人个账；2304 报盘单为 0） */
    private BigDecimal accountDeduct;

    /** 状态（1-已接收有效 2-已撤销冲正） */
    private Integer status;

    @JsonFormat(pattern = "yyyy-MM-dd")
    private LocalDate billDate;

    private String receiptNo;
    private String warnMsg;
    private String rawPayload;


    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime cancelTime;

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
