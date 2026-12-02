package com.mis.insure.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.mis.common.base.PageVO;
import com.mis.domain.entity.MisAgreement;
import com.mis.domain.mapper.MisAgreementMapper;
import com.mis.insure.dto.FilingQueryDTO;
import com.mis.insure.dto.FilingUpsertDTO;
import com.mis.insure.entity.MisFiling;
import com.mis.insure.enums.FilingReason;
import com.mis.insure.enums.FilingStatus;
import com.mis.insure.mapper.AreaLookupMapper;
import com.mis.insure.mapper.MisFilingMapper;
import com.mis.insure.service.FilingService;
import com.mis.common.vo.ActionVO;
import com.mis.insure.vo.FilingVO;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.BeanUtils;
import org.springframework.stereotype.Service;

import java.time.LocalDate;
import java.util.List;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
public class FilingServiceImpl implements FilingService {

    private final MisFilingMapper filingMapper;
    private final AreaLookupMapper areaLookupMapper;
    private final MisAgreementMapper agreementMapper;

    @Override
    public PageVO<FilingVO> filingPage(FilingQueryDTO q) {
        Page<MisFiling> page = new Page<>(q.getPage(), q.getSize());
        LambdaQueryWrapper<MisFiling> w = new LambdaQueryWrapper<>();
        if (hasText(q.getKeyword())) {
            String kw = q.getKeyword().trim();
            w.and(x -> x.like(MisFiling::getName, kw)
                    .or().like(MisFiling::getInsuranceArea, kw)
                    .or().like(MisFiling::getFromArea, kw)
                    .or().like(MisFiling::getHospital, kw)
                    .or().like(MisFiling::getMedinsCode, kw));
        }
        if (q.getStatus() != null) {
            w.eq(MisFiling::getStatus, q.getStatus());
        }
        w.orderByDesc(MisFiling::getId);
        Page<MisFiling> res = filingMapper.selectPage(page, w);
        List<FilingVO> vos = res.getRecords().stream().map(this::toVO).collect(Collectors.toList());
        return PageVO.of(vos, res.getTotal());
    }

    @Override
    public ActionVO upsert(FilingUpsertDTO dto) {
        if (!hasText(dto.getName())) {
            return ActionVO.fail("请填写参保人姓名");
        }
        if (!hasText(dto.getIdCardMask())) {
            return ActionVO.fail("请填写身份证号");
        }
        if (!hasText(dto.getReasonCode()) && !hasText(dto.getReason())) {
            return ActionVO.fail("请选择备案原因");
        }
        if (dto.getValidStart() != null && dto.getValidEnd() != null
                && !dto.getValidStart().isBefore(dto.getValidEnd())) {
            return ActionVO.fail("生效日必须早于失效日");
        }

        MisFiling f;
        if (dto.getId() == null) {
            f = new MisFiling();
            f.setStatus(FilingStatus.PENDING.getCode());
            f.setApplyTime(LocalDate.now());
        } else {
            f = filingMapper.selectById(dto.getId());
            if (f == null) {
                return ActionVO.fail("备案记录不存在");
            }
        }
        f.setName(dto.getName().trim());
        f.setIdCardMask(dto.getIdCardMask().trim());

        // 参保地：码值优先，只有中文时反查码值
        String insuranceAreaCode = dto.getInsuranceAreaCode();
        String insuranceAreaName = dto.getInsuranceArea();
        if (hasText(insuranceAreaCode)) {
            f.setInsuranceAreaCode(insuranceAreaCode);
            f.setInsuranceArea(hasText(insuranceAreaName) ? insuranceAreaName
                    : fallback(areaLookupMapper.selectNameByCode(insuranceAreaCode), insuranceAreaCode));
        } else if (hasText(insuranceAreaName)) {
            String code = areaLookupMapper.selectCodeByName(insuranceAreaName);
            f.setInsuranceAreaCode(code);
            f.setInsuranceArea(insuranceAreaName);
        } else {
            return ActionVO.fail("请选择参保地");
        }

        // 就医地
        String toAreaCode = dto.getToAreaCode();
        String fromAreaName = dto.getFromArea();
        if (hasText(toAreaCode)) {
            f.setToAreaCode(toAreaCode);
            f.setFromArea(hasText(fromAreaName) ? fromAreaName
                    : fallback(areaLookupMapper.selectNameByCode(toAreaCode), toAreaCode));
        } else if (hasText(fromAreaName)) {
            f.setToAreaCode(areaLookupMapper.selectCodeByName(fromAreaName));
            f.setFromArea(fromAreaName);
        } else {
            return ActionVO.fail("请选择就医地");
        }

        // 就医医院：机构编码优先，只有名称时按协议库反查
        String medinsCode = dto.getMedinsCode();
        String hospitalName = dto.getHospital();
        if (hasText(medinsCode)) {
            if (!hasText(hospitalName)) {
                hospitalName = medinsNameOf(medinsCode);
            }
            f.setMedinsCode(medinsCode);
            f.setHospital(fallback(hospitalName, medinsCode));
        } else if (hasText(hospitalName)) {
            f.setHospital(hospitalName);
            f.setMedinsCode(medinsCodeOf(hospitalName));
        } else {
            return ActionVO.fail("请选择就医医院");
        }

        // 备案原因：码值入库，中文标签同步写回（HIS 2201 filing_type 沿用中文）
        String reasonCode = dto.getReasonCode();
        if (!hasText(reasonCode) && hasText(dto.getReason())) {
            reasonCode = FilingReason.codeOfLabel(dto.getReason());
        }
        if (!hasText(reasonCode)) {
            return ActionVO.fail("请选择备案原因");
        }
        f.setReasonCode(reasonCode);
        f.setReason(hasText(dto.getReason()) ? dto.getReason() : FilingReason.labelOf(reasonCode));

        f.setValidStart(dto.getValidStart());
        f.setValidEnd(dto.getValidEnd());

        if (dto.getId() == null) {
            filingMapper.insert(f);
        } else {
            filingMapper.updateById(f);
        }
        return ActionVO.ok();
    }

    @Override
    public ActionVO revoke(Long id) {
        MisFiling f = filingMapper.selectById(id);
        if (f == null) {
            return ActionVO.fail("备案记录不存在");
        }
        if (Integer.valueOf(FilingStatus.EXPIRED.getCode()).equals(f.getStatus())) {
            return ActionVO.fail("备案已失效，无需撤销");
        }
        if (Integer.valueOf(FilingStatus.REVOKED.getCode()).equals(f.getStatus())) {
            return ActionVO.fail("备案已撤销");
        }
        f.setStatus(FilingStatus.REVOKED.getCode());
        filingMapper.updateById(f);
        return ActionVO.ok();
    }

    private FilingVO toVO(MisFiling f) {
        FilingVO vo = new FilingVO();
        BeanUtils.copyProperties(f, vo);
        vo.setStatusLabel(FilingStatus.labelOf(f.getStatus()));
        vo.setReasonLabel(hasText(f.getReasonCode())
                ? FilingReason.labelOf(f.getReasonCode()) : f.getReason());
        return vo;
    }

    private String medinsNameOf(String medinsCode) {
        MisAgreement a = agreementMapper.selectOne(new LambdaQueryWrapper<MisAgreement>()
                .eq(MisAgreement::getMedinsCode, medinsCode).last("limit 1"));
        return a == null ? null : a.getMedinsName();
    }

    private String medinsCodeOf(String medinsName) {
        MisAgreement a = agreementMapper.selectOne(new LambdaQueryWrapper<MisAgreement>()
                .eq(MisAgreement::getMedinsName, medinsName).last("limit 1"));
        return a == null ? null : a.getMedinsCode();
    }

    private static String fallback(String preferred, String backup) {
        return hasText(preferred) ? preferred : backup;
    }

    private static boolean hasText(String s) {
        return s != null && !s.trim().isEmpty();
    }
}
