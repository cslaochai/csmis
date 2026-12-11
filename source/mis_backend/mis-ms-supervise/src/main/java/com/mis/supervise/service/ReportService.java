package com.mis.supervise.service;

import com.mis.common.base.PageVO;
import com.mis.supervise.dto.ReportProcessDTO;
import com.mis.supervise.dto.ReportQueryDTO;
import com.mis.supervise.dto.ReportRewardDTO;
import com.mis.supervise.dto.ReportUpsertDTO;
import com.mis.common.vo.ActionVO;
import com.mis.supervise.vo.ReportVO;

public interface ReportService {

    PageVO<ReportVO> page(ReportQueryDTO q);

    ActionVO submit(ReportUpsertDTO dto);

    ActionVO process(ReportProcessDTO dto);

    ActionVO reward(ReportRewardDTO dto);
}
