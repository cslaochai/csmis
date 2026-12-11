package com.mis.supervise.service;

import com.mis.common.base.PageVO;
import com.mis.supervise.dto.QualityResultHandleDTO;
import com.mis.supervise.dto.QualityResultQueryDTO;
import com.mis.supervise.dto.QualityRuleQueryDTO;
import com.mis.supervise.dto.QualityRuleUpsertDTO;
import com.mis.common.vo.ActionVO;
import com.mis.supervise.vo.QualityResultVO;
import com.mis.supervise.vo.QualityRuleVO;
import com.mis.supervise.vo.QualityStatsVO;

public interface QualityService {

    /* ---------------- 质控规则 ---------------- */

    PageVO<QualityRuleVO> pageRule(QualityRuleQueryDTO q);

    ActionVO upsertRule(QualityRuleUpsertDTO dto);

    ActionVO changeRuleStatus(Long id, Integer status);

    /* ---------------- 质控结果 ---------------- */

    PageVO<QualityResultVO> pageResult(QualityResultQueryDTO q);

    /** 对结算单清单批量质控，命中留痕（按 结算单+规则+明细 幂等去重） */
    ActionVO check();

    /** 质控结果处理（确认/整改/忽略），确认时可联动生成违规追回扣款单 */
    ActionVO handleResult(QualityResultHandleDTO dto);

    /** 质控看板统计 */
    QualityStatsVO stats();
}
