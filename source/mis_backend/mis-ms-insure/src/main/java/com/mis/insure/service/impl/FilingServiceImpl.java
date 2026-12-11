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
import java.util.regex.Pattern;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
public class FilingServiceImpl implements FilingService {

    /** 18 位二代身份证：地区码 + 出生日期 + 顺序码 + 校验位 */
    private static final Pattern ID18 = Pattern.compile(
            "^[1-9]\\d{5}(18|19|20)\\d{2}(0[1-9]|1[0-2])(0[1-9]|[12]\\d|3[01])\\d{3}[\\dX]$");
    private static final int[] ID_WEIGHTS = {7, 9, 10, 5, 8, 4, 2, 1, 6, 3, 7, 9, 10, 5, 8, 4, 2};
    private static final char[] ID_CHECK = "10X98765432".toCharArray();

    private final MisFilingMapper filingMapper;
    private final AreaLookupMapper areaLookupMapper;
    private final MisAgreementMapper agreementMapper;

    @Override
    public PageVO<FilingVO> filingPage(FilingQueryDTO q) {
        Page<MisFiling> page = new Page<>(q.getPage(), q.getSize());
        LambdaQueryWrapper<MisFiling> w = new LambdaQueryWrapper<>();
        if (hasText(q.getKeyword())) {
            // LIKE 通配符按字面值处理，避免 % / _ 把查询放大成全表匹配
            String kw = q.getKeyword().trim().replace("%", "").replace("_", "");
            if (!kw.isEmpty()) {
                w.and(x -> x.like(MisFiling::getName, kw)
                        .or().like(MisFiling::getInsuranceArea, kw)
                        .or().like(MisFiling::getFromArea, kw)
                        .or().like(MisFiling::getHospital, kw)
                        .or().like(MisFiling::getMedinsCode, kw));
            }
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
        String name = hasText(dto.getName()) ? dto.getName().trim() : "";
        if (name.isEmpty()) {
            return ActionVO.fail("请填写参保人姓名");
        }
        if (name.length() > 64) {
            return ActionVO.fail("参保人姓名不能超过 64 个字符");
        }

        MisFiling existing = null;
        if (dto.getId() != null) {
            existing = filingMapper.selectById(dto.getId());
            if (existing == null) {
                return ActionVO.fail("备案记录不存在");
            }
            if (isClosed(existing.getStatus())) {
                return ActionVO.fail("已失效或已撤销的备案不可修改，请重新办理新增");
            }
        }

        if (dto.getValidStart() == null || dto.getValidEnd() == null) {
            return ActionVO.fail("请选择备案有效期");
        }
        if (!dto.getValidStart().isBefore(dto.getValidEnd())) {
            return ActionVO.fail("生效日必须早于失效日");
        }
        if (dto.getValidEnd().isBefore(LocalDate.now())) {
            return ActionVO.fail("失效日不能早于今天");
        }

        // 证件号：新增必须给完整 18 位，服务端生成脱敏号入库；编辑沿用脱敏号时保留原证件
        String rawCert = hasText(dto.getCertno()) ? dto.getCertno().trim()
                : (hasText(dto.getIdCardMask()) ? dto.getIdCardMask().trim() : "");
        if (rawCert.isEmpty()) {
            return ActionVO.fail("请填写身份证号");
        }
        String certno;
        String idCardMask;
        if (rawCert.indexOf('*') >= 0) {
            if (existing == null) {
                return ActionVO.fail("新增备案请填写完整 18 位身份证号，用于参保人核对");
            }
            if (!rawCert.equals(existing.getIdCardMask())) {
                return ActionVO.fail("修改身份证号请填写完整 18 位号码");
            }
            certno = existing.getCertno();
            idCardMask = rawCert;
        } else {
            String id = rawCert.toUpperCase();
            if (!ID18.matcher(id).matches()) {
                return ActionVO.fail("身份证号格式不正确，应为 18 位");
            }
            if (!checkIdCard(id)) {
                return ActionVO.fail("身份证号校验位不正确，请核对后重新填写");
            }
            certno = id;
            idCardMask = maskOf(id);
        }

        // 参保地：码值优先，只有中文时反查码值；码值必须落在行政区划主数据内
        String insuranceAreaCode = trim(dto.getInsuranceAreaCode());
        if (insuranceAreaCode.isEmpty() && hasText(dto.getInsuranceArea())) {
            insuranceAreaCode = trim(areaLookupMapper.selectCodeByName(dto.getInsuranceArea().trim()));
        }
        if (insuranceAreaCode.isEmpty()) {
            return ActionVO.fail("请选择参保地");
        }
        String insuranceAreaName = areaLookupMapper.selectNameByCode(insuranceAreaCode);
        if (insuranceAreaName == null) {
            return ActionVO.fail("参保地区划代码不存在：" + insuranceAreaCode);
        }
        if (hasText(dto.getInsuranceArea()) && !insuranceAreaName.equals(dto.getInsuranceArea().trim())) {
            return ActionVO.fail("参保地区划代码与名称不一致");
        }

        // 就医地
        String toAreaCode = trim(dto.getToAreaCode());
        if (toAreaCode.isEmpty() && hasText(dto.getFromArea())) {
            toAreaCode = trim(areaLookupMapper.selectCodeByName(dto.getFromArea().trim()));
        }
        if (toAreaCode.isEmpty()) {
            return ActionVO.fail("请选择就医地");
        }
        String fromAreaName = areaLookupMapper.selectNameByCode(toAreaCode);
        if (fromAreaName == null) {
            return ActionVO.fail("就医地区划代码不存在：" + toAreaCode);
        }
        if (hasText(dto.getFromArea()) && !fromAreaName.equals(dto.getFromArea().trim())) {
            return ActionVO.fail("就医地区划代码与名称不一致");
        }

        // 就医医院：填了机构编码就必须能在协议库找到；只有名称时按名称反查编码（存量医院名允许无编码）
        String medinsCode = trim(dto.getMedinsCode());
        String hospitalName = trim(dto.getHospital());
        if (!medinsCode.isEmpty()) {
            String dbName = medinsNameOf(medinsCode);
            if (dbName == null) {
                return ActionVO.fail("就医医院编码不在协议机构库：" + medinsCode);
            }
            hospitalName = dbName;
        } else if (!hospitalName.isEmpty()) {
            String dbCode = medinsCodeOf(hospitalName);
            medinsCode = fallback(dbCode, existing != null ? fallback(existing.getMedinsCode(), "") : "");
        } else {
            return ActionVO.fail("请选择就医医院");
        }

        // 备案原因：只认 1-6 的码值，中文标签由码值回填，避免出现列表原因为"—"的脏数据
        String reasonCode = trim(dto.getReasonCode());
        if (reasonCode.isEmpty() && hasText(dto.getReason())) {
            reasonCode = fallback(FilingReason.codeOfLabel(dto.getReason().trim()), "");
        }
        if (reasonCode.isEmpty()) {
            return ActionVO.fail("请选择备案原因");
        }
        String reasonLabel = FilingReason.labelOf(reasonCode);
        if (reasonLabel.isEmpty()) {
            return ActionVO.fail("备案原因码值不正确：" + reasonCode);
        }

        // 同一参保人在同一就医地不允许并存两条审核中/已备案记录
        if (existing == null) {
            LambdaQueryWrapper<MisFiling> dup = new LambdaQueryWrapper<>();
            if (hasText(certno)) {
                dup.eq(MisFiling::getCertno, certno);
            } else {
                dup.eq(MisFiling::getName, name);
            }
            dup.eq(MisFiling::getToAreaCode, toAreaCode)
                    .in(MisFiling::getStatus, FilingStatus.PENDING.getCode(), FilingStatus.FILED.getCode());
            if (filingMapper.selectCount(dup) > 0) {
                return ActionVO.fail("该参保人在该就医地已有审核中或已备案的记录，请勿重复备案");
            }
        }

        MisFiling f;
        if (existing == null) {
            f = new MisFiling();
            f.setStatus(FilingStatus.PENDING.getCode());
            f.setApplyTime(LocalDate.now());
        } else {
            f = existing;
            // 驳回后修改再提交，回到审核中，重新走人工审核
            if (Integer.valueOf(FilingStatus.REJECTED.getCode()).equals(f.getStatus())) {
                f.setStatus(FilingStatus.PENDING.getCode());
                f.setApplyTime(LocalDate.now());
            }
        }
        f.setName(name);
        f.setCertno(certno);
        f.setIdCardMask(idCardMask);
        f.setInsuranceAreaCode(insuranceAreaCode);
        f.setInsuranceArea(insuranceAreaName);
        f.setToAreaCode(toAreaCode);
        f.setFromArea(fromAreaName);
        f.setMedinsCode(medinsCode);
        f.setHospital(fallback(hospitalName, medinsCode));
        f.setReasonCode(reasonCode);
        f.setReason(reasonLabel);
        f.setValidStart(dto.getValidStart());
        f.setValidEnd(dto.getValidEnd());

        if (existing == null) {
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

    @Override
    public ActionVO audit(Long id, boolean approve) {
        if (id == null) {
            return ActionVO.fail("缺少备案记录 ID");
        }
        MisFiling f = filingMapper.selectById(id);
        if (f == null) {
            return ActionVO.fail("备案记录不存在");
        }
        if (!Integer.valueOf(FilingStatus.PENDING.getCode()).equals(f.getStatus())) {
            return ActionVO.fail("只有审核中的备案可以审核，当前状态：" + FilingStatus.labelOf(f.getStatus()));
        }
        if (approve) {
            if (f.getValidEnd() == null || f.getValidEnd().isBefore(LocalDate.now())) {
                return ActionVO.fail("备案有效期已过，不能审核通过");
            }
            f.setStatus(FilingStatus.FILED.getCode());
        } else {
            f.setStatus(FilingStatus.REJECTED.getCode());
        }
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

    /** 失效/撤销都是终态，不允许再走修改 */
    private static boolean isClosed(Integer status) {
        return Integer.valueOf(FilingStatus.EXPIRED.getCode()).equals(status)
                || Integer.valueOf(FilingStatus.REVOKED.getCode()).equals(status);
    }

    /** GB 11643 校验位：前 17 位加权求和后查表 */
    private static boolean checkIdCard(String id) {
        int sum = 0;
        for (int i = 0; i < 17; i++) {
            sum += (id.charAt(i) - '0') * ID_WEIGHTS[i];
        }
        return ID_CHECK[sum % 11] == id.charAt(17);
    }

    /** 列表脱敏：保留前 6 位地区码与后 4 位，中间 8 位打星 */
    private static String maskOf(String id) {
        return id.substring(0, 6) + "********" + id.substring(14);
    }

    private static String trim(String s) {
        return s == null ? "" : s.trim();
    }

    private static String fallback(String preferred, String backup) {
        return hasText(preferred) ? preferred : backup;
    }

    private static boolean hasText(String s) {
        return s != null && !s.trim().isEmpty();
    }
}
