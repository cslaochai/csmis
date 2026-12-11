package com.mis.insure.entity;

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
import java.time.LocalDate;
import java.time.LocalDateTime;

/**
 * 异地就医备案
 * 码值口径：备案原因 reason_code（字典 mis_filing_reason）、状态 status（字典 mis_filing_status）；
 * 中文列 reason/insurance_area/from_area/hospital 保留，仅作展示与 HIS 2201 报文兼容。
 */
@Data
@TableName("mis_filing")
public class MisFiling implements Serializable {

    @TableId(type = IdType.ASSIGN_ID)
    @JsonSerialize(using = ToStringSerializer.class)
    private Long id;

    private String name;
    private String idCardMask;
    /** 证件号码（备案库权威匹配键；老数据只有掩码时按姓名兜底） */
    private String certno;
    private String insuranceArea;
    /** 参保地行政区划代码 */
    private String insuranceAreaCode;
    private String hospital;
    /** 异地定点医疗机构编码 */
    private String medinsCode;
    private String reason;
    /** 备案原因码值 */
    private String reasonCode;
    private String fromArea;
    /** 就医地行政区划代码 */
    private String toAreaCode;

    @JsonFormat(pattern = "yyyy-MM-dd")
    private LocalDate validStart;
    @JsonFormat(pattern = "yyyy-MM-dd")
    private LocalDate validEnd;

    /** 状态（0-审核中 1-已备案 2-已失效 3-已撤销 4-已驳回） */
    private Integer status;

    @JsonFormat(pattern = "yyyy-MM-dd")
    private LocalDate applyTime;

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
