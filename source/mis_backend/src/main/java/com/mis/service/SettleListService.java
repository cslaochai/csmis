package com.mis.service;

import com.mis.common.base.PageVO;
import com.mis.dto.SettleListQueryDTO;
import com.mis.entity.MisBill;
import com.mis.entity.MisFeeItem;
import com.mis.entity.MisSettleList;
import com.mis.vo.ActionVO;
import com.mis.vo.SettleListVO;

import java.util.List;

/**
 * 结算清单主表
 * <p>结算清单是经办机构向医保局报送的费用明细载体，一张结算单对应一张清单；
 * 清单带版本号与上传批次，支撑「清单上传 → 质控（4104）→ 退费作废（4102）」的业务链路。
 * 清单号同时作为平台侧受理流水（mis_settlement.settlement_no），是月度申报/对账/清算的唯一主键。
 */
public interface SettleListService {

    PageVO<SettleListVO> page(SettleListQueryDTO q);

    /**
     * 按结算单生成结算清单（幂等：同一结算单只生成一张有效清单）
     *
     * @return 新生成的清单号；已存在有效清单时返回 null（表示未重复生成）
     */
    String generate(MisBill bill, List<MisFeeItem> items);

    /** 作废清单（退费冲正时调用） */
    ActionVO voidList(Long billId, String reason);

    /** 回写质控状态（清单质控完成后调用） */
    void updateCheckStatus(Long billId, Integer checkStatus);

    /** 清单详情 */
    SettleListVO detail(Long id);

    /** 取结算单当前有效清单（退费冲正时用于撤销平台台账） */
    MisSettleList activeByBill(Long billId);

    /** 平台侧清单质控回写（对应 4104 质控结果）：1-通过 2-退回整改 */
    ActionVO check(Long id, Integer checkStatus, String reason);

    /**
     * 按平台台账补建清单（2304 报盘场景）。
     * <p>真实业务里清单由机构 4101A 上传，报盘与清单应成对；本系统把两者合并演示，
     * 因此 2304 受理后按台账补一张对应清单，保证「清单号 = 受理流水」两侧笔笔可对。
     */
    MisSettleList ensureFromSettlement(com.mis.entity.MisSettlement settlement);

    /** 按清单号作废清单（2305 撤销报盘时调用） */
    void voidBySettlementNo(String settlementNo, String reason);
}
