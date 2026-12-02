package com.mis.settle.service;

import com.mis.common.base.PageVO;
import com.mis.common.dto.BizPageParam;
import com.mis.common.vo.ActionVO;
import com.mis.settle.vo.ReconDetailVO;
import com.mis.settle.vo.ReconVO;

import java.util.List;

/**
 * 结算对账（申报前置校验）
 * <p>口径：两定接口 3201 对总账 / 3202 对明细账；局端不替机构认定账目，
 * 只做「台账申报 vs 清单申报」的配对校验、差异留存与催报提示。
 */
public interface ReconService {

    PageVO<ReconVO> reconPage(BizPageParam query);

    /** 执行账期对账校验：账期未建档时自动建，按配对差异定状态 */
    ActionVO doReconcile(String period);

    /** 对明细账：逐笔配对结果 */
    List<ReconDetailVO> detail(String period);

    /** 差异确认：核实结论必须落库后才能视为已对账 */
    ActionVO confirmDiff(String period, String remark);

    /** 催报清单：台账有、清单无的单据（只提示，不代机构造清单） */
    List<ReconDetailVO> missingLists(String period);

    /** 当前账期的对账状态（按实时数据判定，供月度申报做前置门禁） */
    String state(String period);
}
