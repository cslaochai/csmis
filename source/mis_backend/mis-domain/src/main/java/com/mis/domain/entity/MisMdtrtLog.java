package com.mis.domain.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/**
 * 就医登记流水（医保端 2401 入院办理 / 2402 出院办理的落库）。
 *
 * <p>真实医保平台在 2401 时给医院发一个就医登记号 mdtrt_id，之后 2303/2304 结算、
 * 2301/2302 明细上传都靠它关联；出院时 2402 把登记状态翻成「已出院」。
 * 这里按同样口径存一份，HIS 后续交易带上 mdtrt_id 才能在台账里串起来。
 */
@Data
@TableName("mis_mdtrt_log")
public class MisMdtrtLog {

    @TableId(type = IdType.AUTO)
    private Long id;

    /** 就医登记号（医保端下发，结算与明细上传的关联键） */
    private String mdtrtId;

    private String psnNo;

    private String certno;

    private String psnName;

    /** 险种（2 职工 / 3 居民） */
    private String insutype;

    private LocalDateTime admTime;

    private LocalDateTime dchgTime;

    private String deptName;

    private String bedNo;

    private String drName;

    private String diagCode;

    /** 医疗类别：21 普通住院 */
    private String medType;

    /** 1-在院 2-已出院 */
    private Integer status;

    private String tradeNo;

    private LocalDateTime createTime;
}
