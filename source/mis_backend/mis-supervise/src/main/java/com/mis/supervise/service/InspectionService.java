package com.mis.supervise.service;

import com.mis.common.base.PageVO;
import com.mis.supervise.dto.InspectionFinishDTO;
import com.mis.supervise.dto.InspectionItemUpsertDTO;
import com.mis.supervise.dto.InspectionQueryDTO;
import com.mis.supervise.dto.InspectionUpsertDTO;
import com.mis.common.vo.ActionVO;
import com.mis.supervise.vo.InspectionDetailVO;
import com.mis.supervise.vo.InspectionVO;

/**
 * 飞检任务
 */
public interface InspectionService {

    PageVO<InspectionVO> inspectionPage(InspectionQueryDTO query);

    ActionVO upsert(InspectionUpsertDTO dto);

    /** 开始检查：草稿/待开展 → 检查中 */
    ActionVO start(Long id);

    /** 办结任务：检查中 → 已完成 */
    ActionVO finish(InspectionFinishDTO dto);

    InspectionDetailVO getDetail(Long id);

    /** 记录发现问题 */
    ActionVO addItem(InspectionItemUpsertDTO dto);

    ActionVO deleteItem(Long id);

    /** 从问题明细生成追回单（合计涉及金额） */
    ActionVO toRecover(Long id);
}
