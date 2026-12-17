package com.mis.supervise.engine;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.mis.supervise.entity.MifQualityResult;
import com.mis.supervise.mapper.MifQualityResultMapper;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

import java.time.LocalDateTime;

/**
 * 质控命中留痕：按（结算单 + 规则 + 明细 + 说明）幂等去重后落 {@code mif_quality_result}。
 *
 * <p>批量质控（QualityService#check）与报盘关口单张质控（SettleListQualityChecker）共用这一处，
 * 避免两套判重口径漂移。
 */
@Component
@RequiredArgsConstructor
public class QualityHitWriter {

    private final MifQualityResultMapper resultMapper;

    /**
     * 落一条命中；已存在同口径记录则跳过。
     *
     * @return 本次是否新增
     */
    public boolean save(QualityEngine.Hit h) {
        LambdaQueryWrapper<MifQualityResult> w = new LambdaQueryWrapper<MifQualityResult>()
                .eq(MifQualityResult::getBillId, h.getBillId())
                .eq(MifQualityResult::getRuleCode, h.getRuleCode())
                .eq(MifQualityResult::getItemId, h.getItemId() == null ? 0L : h.getItemId())
                .eq(MifQualityResult::getQualityDesc, h.getQualityDesc() == null ? "" : h.getQualityDesc());
        Long dup = resultMapper.selectCount(w);
        if (dup != null && dup > 0) {
            return false;
        }
        MifQualityResult r = new MifQualityResult();
        r.setBillId(h.getBillId());
        r.setBillNo(h.getBillNo());
        r.setItemId(h.getItemId());
        r.setItemName(h.getItemName());
        r.setYbCode(h.getYbCode());
        r.setMedinsCode(h.getMedinsCode());
        r.setMedinsName(h.getMedinsName());
        r.setRuleId(h.getRuleId());
        r.setRuleCode(h.getRuleCode());
        r.setRuleName(h.getRuleName());
        r.setRuleType(h.getRuleType());
        r.setSeverity(h.getSeverity());
        r.setFieldName(h.getFieldName());
        r.setOriginValue(h.getOriginValue());
        r.setQualityDesc(h.getQualityDesc());
        r.setInvolveAmount(h.getInvolveAmount());
        r.setDeductAmount(h.getDeductAmount());
        r.setHandleStatus(0);
        r.setCheckTime(LocalDateTime.now());
        r.setCreateTime(LocalDateTime.now());
        r.setUpdateTime(LocalDateTime.now());
        resultMapper.insert(r);
        return true;
    }
}
