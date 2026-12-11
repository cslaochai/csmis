package com.mis.supervise.service;

import com.mis.common.base.PageVO;
import com.mis.supervise.dto.FraudClueHandleDTO;
import com.mis.supervise.dto.FraudClueQueryDTO;
import com.mis.supervise.dto.FraudModelQueryDTO;
import com.mis.supervise.dto.FraudModelStatusDTO;
import com.mis.supervise.dto.FraudModelUpsertDTO;
import com.mis.common.vo.ActionVO;
import com.mis.supervise.vo.FraudClueVO;
import com.mis.supervise.vo.FraudModelVO;

public interface FraudService {

    PageVO<FraudModelVO> pageModel(FraudModelQueryDTO q);

    ActionVO upsertModel(FraudModelUpsertDTO dto);

    ActionVO changeModelStatus(FraudModelStatusDTO dto);

    PageVO<FraudClueVO> pageClue(FraudClueQueryDTO q);

    /** 运行模型（或全部启用模型）生成线索，返回命中条数 */
    ActionVO run(Long modelId);

    ActionVO handleClue(FraudClueHandleDTO dto);
}
