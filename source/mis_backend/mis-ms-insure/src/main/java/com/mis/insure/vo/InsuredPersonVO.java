package com.mis.insure.vo;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.fasterxml.jackson.databind.annotation.JsonSerialize;
import com.fasterxml.jackson.databind.ser.std.ToStringSerializer;
import lombok.Data;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

/**
 * 参保人出参：参保查询 / 管理分页列表行 / 新增同步回显。
 */
@Data
public class InsuredPersonVO implements Serializable {

    @JsonSerialize(using = ToStringSerializer.class)
    private Long id;
    /** 人员编号（医保业务编码） */
    private String personNo;
    private String idCard;
    private String insuranceNo;
    private String name;
    private String gender;
    @JsonFormat(pattern = "yyyy-MM-dd")
    private LocalDate birthDate;
    /** 年龄（按出生日期算，档案缺失时从身份证推） */
    private Integer age;
    /** 险种（2-城镇职工医保 3-城乡居民医保） */
    private String insuranceType;
    /** 人员类别（11-在职职工 12-退休人员 13-灵活就业 31-居民成年 32-居民学生 33-居民儿童） */
    private String personType;
    /** 参保状态（1-正常参保 0-停保） */
    private Integer personStatus;
    /** 停保/恢复原因留痕 */
    private String statusRemark;
    /** 首次参保日期 */
    @JsonFormat(pattern = "yyyy-MM-dd")
    private LocalDate insuredDate;
    /** 参保单位 / 学校 / 社区 */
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
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime createTime;
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime updateTime;
}
