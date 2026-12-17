package com.mis.settle.service;

import com.mis.settle.vo.DrgSettleVO;

/**
 * 医保端 DRG 分组结算：收到结算清单后自己分组、自己算病组应付，回执把结果带回医院。
 *
 * <p>本服务只做「医保端核定」，不碰患者的实时结算（那一笔按项目口径在 2304 里已经结清）；
 * DRG 是医保与医院之间的清算口径，两笔钱并存才是真实业务形态。
 */
public interface DrgSettleService {

    /**
     * 按结算清单号分组并核算病组应付（幂等：同一清单号重复调用覆盖同一行结算单）。
     *
     * @param settleNo 结算清单号（= 医院 4101 报文里的 settlementNo）
     * @return 分组与金额结果；清单未上传或未入组时 grouped=false，金额留空
     */
    DrgSettleVO settle(String settleNo);

    /** 读已有核定结果（未核算过返回 null） */
    DrgSettleVO get(String settleNo);

    /** 清分组方案缓存（规则同步后调用） */
    void refreshScheme();
}