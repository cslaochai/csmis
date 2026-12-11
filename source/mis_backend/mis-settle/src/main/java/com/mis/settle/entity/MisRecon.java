package com.mis.settle.entity;

import com.baomidou.mybatisplus.annotation.FieldFill;
import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import com.fasterxml.jackson.databind.annotation.JsonSerialize;
import com.fasterxml.jackson.databind.ser.std.ToStringSerializer;
import lombok.Data;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDateTime;
import com.fasterxml.jackson.annotation.JsonFormat;

/**
 * 结算对账（按月）
 */
@Data
@TableName("mis_recon")
public class MisRecon implements Serializable {

    @TableId(type = IdType.ASSIGN_ID)
    @JsonSerialize(using = ToStringSerializer.class)
    private Long id;

    /** 清算账期（yyyy-MM） */
    private String period;
    /** 平台台账笔数（2304 报盘 + 窗口结算） */
    private Integer billCount;
    /** 机构清单笔数（归入本账期的有效清单） */
    private Integer listCount;
    /** 结算总额 */
    private BigDecimal settleAmount;
    /** 机构申报统筹（台账 insurance_pay 汇总） */
    private BigDecimal insurancePay;
    /** 平台核定统筹（台账 pool_confirm 汇总） */
    private BigDecimal poolAmount;
    /** 基金实际到账（财务拨付回单，未对接前为 0） */
    private BigDecimal receivedFromFund;
    /** 核定 - 申报 差额（政策扣减结果，属正常业务差异） */
    private BigDecimal diff;
    /** 对账差异笔数（缺清单 / 仅清单 / 金额不一致 / 台账已撤销） */
    private Integer diffCount;
    /** 状态（待对账/存在差异/已对账） */
    private String status;
    /** 差异核实结论（存在差异确认时必填，审计留痕） */
    private String remark;
    /** 差异确认人 */
    private String confirmBy;
    /** 差异确认时间 */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime confirmTime;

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
