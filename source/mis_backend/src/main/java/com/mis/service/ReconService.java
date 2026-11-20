package com.mis.service;

import com.mis.common.base.PageVO;
import com.mis.dto.BizPageParam;
import com.mis.vo.ActionVO;
import com.mis.vo.ReconDetailVO;
import com.mis.vo.ReconVO;

import java.util.List;

/**
 * 清算对账
 * <p>对齐医保平台 3201/3202：先对总账（平台台账 vs 机构清单汇总），不平再对明细账。
 */
public interface ReconService {

    PageVO<ReconVO> reconPage(BizPageParam query);

    /** 执行账期对账（对总账）；不平返回失败并落「存在差异」 */
    ActionVO doReconcile(String period);

    /** 对明细账：逐笔比对平台台账与机构清单 */
    List<ReconDetailVO> detail(String period);

    /** 差异核实完毕：将账期置为已对账（保留差额与说明） */
    ActionVO confirmDiff(String period, String remark);

    /** 按平台台账补建缺失清单（模拟机构补传 4101A），返回补建笔数 */
    ActionVO backfillLists(String period);
}
