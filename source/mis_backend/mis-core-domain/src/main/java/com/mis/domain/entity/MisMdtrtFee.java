package com.mis.domain.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * 就医费用明细（医保端 2204 门诊明细 / 2301 住院明细上传的落库）。
 *
 * <p>真实医保平台收到明细报文后按 mdtrt_id 归集到医院机构号下，用于预结算、结算、稽核与
 * 结算清单核对。这里按同一口径落一份：同一 mdtrt_id 重复上传按「先删后插」覆盖，
 * 与医保端「上送即记账、重传以最后一次为准」的行为一致。
 */
@Data
@TableName("mis_mdtrt_fee")
public class MisMdtrtFee {

    @TableId(type = IdType.AUTO)
    private Long id;

    /** 就医登记号（2201 门诊挂号 / 2401 入院办理下发） */
    private String mdtrtId;

    /** 上传报文编号：2204 门诊明细 / 2301 住院明细 */
    private String msgType;

    /** HIS 侧流水号，一次上传一个，便于反查报文台账 */
    private String tradeNo;

    /** 医保目录编码 */
    private String ybCode;

    /** 项目名称 */
    private String name;

    /** 目录支付类别：甲/乙/丙 */
    private String payClass;

    private BigDecimal price;

    private Integer qty;

    /** 金额 = 单价 × 数量 */
    private BigDecimal amount;

    private LocalDateTime createTime;
}