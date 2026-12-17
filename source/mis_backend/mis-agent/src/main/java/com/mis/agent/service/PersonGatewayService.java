package com.mis.agent.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.mis.domain.entity.MisInsuredPerson;
import com.mis.domain.mapper.MisInsuredPersonMapper;
import com.mis.insure.entity.MisChronic;
import com.mis.insure.entity.MisFiling;
import com.mis.insure.mapper.MisChronicMapper;
import com.mis.insure.mapper.MisFilingMapper;
import com.mis.settle.entity.MisMessage;
import com.mis.settle.mapper.MisMessageMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

import java.time.LocalDate;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * 参保人基础信息（1101）与待遇检查（2001）两个交易。
 *
 * <p>为什么放在网关模块：这两个是 HIS 在每个医保动作前必调的「前置校验」，和 2201/2301 一样
 * 走 {@code /gateway/{msgType}} 契约，由前置机（csmig）转发并记账，不应走本地业务 REST。
 *
 * <p>数据来源不做冗余建档：参保状态取自 {@code mis_insured_person}，异地就医取自备案表
 * {@code mis_filing}，门诊慢特病取自认定表 {@code mis_chronic}——这三张表本来就是医保端权威口径，
 * 再单独存一份「待遇字段」只会两边不一致。
 *
 * <p>参保地行政区划：库里只存了「长沙市」这类中文地名，按湖南省内统筹区映射出 6 位区划码；
 * 参保地不是本市即视为异地参保（{@code out_area_flag=1}），异地人员再查备案表判断待遇是否成立。
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class PersonGatewayService {

    /** 本地经办地：长沙市 */
    private static final String LOCAL_REGION = "长沙市";
    private static final String LOCAL_ADMDVS = "430100";

    /** 湖南省内统筹区中文名 → 6 位行政区划码；不在表内的一律按参保地不明处理，仍返回原中文名 */
    private static final Map<String, String> ADMDVS_MAP = Map.ofEntries(
            Map.entry("长沙市", "430100"),
            Map.entry("株洲市", "430200"),
            Map.entry("湘潭市", "430300"),
            Map.entry("衡阳市", "430400"),
            Map.entry("邵阳市", "430500"),
            Map.entry("岳阳市", "430600"),
            Map.entry("常德市", "430700"),
            Map.entry("张家界市", "430800"),
            Map.entry("益阳市", "430900"),
            Map.entry("郴州市", "431000"),
            Map.entry("永州市", "431100"),
            Map.entry("怀化市", "431200"),
            Map.entry("娄底市", "431300"),
            Map.entry("湘西州", "433100"));

    /** 医疗类别：11-普通门诊 14-门诊慢特病 21-普通住院 */
    private static final String MED_TYPE_OUTPATIENT = "11";
    private static final String MED_TYPE_CHRONIC = "14";
    private static final String MED_TYPE_INPATIENT = "21";

    private final MisInsuredPersonMapper personMapper;
    private final MisFilingMapper filingMapper;
    private final MisChronicMapper chronicMapper;
    private final MisMessageMapper messageMapper;
    private final ObjectMapper objectMapper = new ObjectMapper();

    // ==================================================================
    // 1101 人员基本信息获取
    // ==================================================================

    public Map<String, Object> queryPerson1101(String body) {
        Map<String, Object> data = new LinkedHashMap<>();
        data.put("infcode", -1);
        data.put("errMsg", null);

        JsonNode req = parse(body);
        if (req == null) {
            data.put("errMsg", "报文不是合法 JSON");
            return finish("1101", null, data, false);
        }
        String tradeNo = firstText(req, "tradeNo");
        String certno = firstText(req, "certno", "idCard", "id_card", "psn_cert_no");
        String psnNo = firstText(req, "psn_no", "insuranceNo", "insurance_no");
        String psnName = firstText(req, "psn_name", "name", "psnName");
        if (!StringUtils.hasText(certno) && !StringUtils.hasText(psnNo) && !StringUtils.hasText(psnName)) {
            data.put("errMsg", "1101 入参至少需要 certno（身份证）/psn_no（人员编号）/psn_name 之一");
            return finish("1101", tradeNo, data, false);
        }

        MisInsuredPerson person = findPerson(certno, psnNo, psnName);
        if (person == null) {
            data.put("errMsg", "参保库查无此人（certno=" + nullToDash(certno)
                    + "，psn_no=" + nullToDash(psnNo) + "），未参保登记");
            return finish("1101", tradeNo, data, false);
        }

        String region = StringUtils.hasText(person.getRegion()) ? person.getRegion() : LOCAL_REGION;
        boolean outArea = !LOCAL_REGION.equals(region);

        data.put("infcode", 0);
        data.put("errMsg", null);
        data.put("psn_no", person.getInsuranceNo());
        data.put("psn_name", person.getName());
        data.put("psn_cert_type", "01");
        data.put("certno", person.getIdCard());
        data.put("gend", genderCode(person.getGender()));
        data.put("brdy", birthDate(person.getIdCard()));
        data.put("insutype", person.getInsuranceType());
        data.put("insutype_name", insuranceTypeName(person.getInsuranceType()));
        data.put("insuplc_admdvs", ADMDVS_MAP.getOrDefault(region, LOCAL_ADMDVS));
        data.put("insuplc_name", region);
        data.put("out_area_flag", outArea ? 1 : 0);
        data.put("psn_status", person.getPersonStatus() == null ? 0 : person.getPersonStatus());
        data.put("psn_status_name", person.getPersonStatus() != null && person.getPersonStatus() == 1 ? "正常参保" : "停保");
        data.put("trt_begndate", LocalDate.now().withDayOfYear(1).toString());
        data.put("trt_enddate", LocalDate.now().withDayOfYear(1).plusYears(1).minusDays(1).toString());
        return finish("1101", tradeNo, data, true);
    }

    // ==================================================================
    // 2001 人员待遇享受检查
    // ==================================================================

    public Map<String, Object> checkTreaty2001(String body) {
        Map<String, Object> data = new LinkedHashMap<>();
        data.put("infcode", -1);
        data.put("errMsg", null);

        JsonNode req = parse(body);
        if (req == null) {
            data.put("errMsg", "报文不是合法 JSON");
            return finish("2001", null, data, false);
        }
        String tradeNo = firstText(req, "tradeNo");
        String certno = firstText(req, "certno", "idCard", "id_card");
        String psnNo = firstText(req, "psn_no", "insuranceNo", "insurance_no");
        String psnName = firstText(req, "psn_name", "name");
        String medType = firstText(req, "med_type", "medType", "encounterType");
        String diseCodg = firstText(req, "dise_codg", "diseCodg");
        if (!StringUtils.hasText(medType)) {
            medType = MED_TYPE_OUTPATIENT;
        }
        if (!StringUtils.hasText(certno) && !StringUtils.hasText(psnNo) && !StringUtils.hasText(psnName)) {
            data.put("errMsg", "2001 入参至少需要 certno（身份证）/psn_no（人员编号）/psn_name 之一");
            return finish("2001", tradeNo, data, false);
        }

        MisInsuredPerson person = findPerson(certno, psnNo, psnName);
        if (person == null) {
            data.put("errMsg", "参保库查无此人，无法做待遇检查");
            return finish("2001", tradeNo, data, false);
        }

        String region = StringUtils.hasText(person.getRegion()) ? person.getRegion() : LOCAL_REGION;
        boolean outArea = !LOCAL_REGION.equals(region);

        // 逐条判定，第一条不通过即定「不享受」，原因取最具体的那条
        String reason = null;
        String filingType = null;
        String filingArea = null;
        String filingBegin = null;
        String filingEnd = null;
        String chronicCode = null;
        String chronicName = null;
        String chronicEnd = null;

        if (person.getPersonStatus() == null || person.getPersonStatus() != 1) {
            reason = "参保状态为停保，本次不享受医保待遇";
        } else if (outArea) {
            // 异地参保：必须有生效中的备案，否则异地待遇不成立
            MisFiling filing = findValidFiling(person.getName(), person.getIdCard());
            if (filing == null) {
                reason = "异地参保（参保地：" + region + "）但无生效中的异地就医备案";
            } else {
                filingType = filing.getReason();
                filingArea = filing.getFromArea();
                filingBegin = filing.getValidStart() == null ? null : filing.getValidStart().toString();
                filingEnd = filing.getValidEnd() == null ? null : filing.getValidEnd().toString();
            }
        } else if (MED_TYPE_CHRONIC.equals(medType)) {
            // 门诊慢特病：必须已认定且在有效期内，指定病种时还要病种对得上
            MisChronic chronic = findValidChronic(person, diseCodg);
            if (chronic == null) {
                reason = StringUtils.hasText(diseCodg)
                        ? "无该病种（" + diseCodg + "）的门诊慢特病认定或认定已过期"
                        : "无生效中的门诊慢特病认定";
            } else {
                chronicCode = chronic.getDiseaseCode();
                chronicName = chronic.getDiseaseName();
                chronicEnd = chronic.getValidTo() == null ? null : chronic.getValidTo().toString();
            }
        }

        boolean entitled = reason == null;

        Map<String, Object> trt = new LinkedHashMap<>();
        trt.put("psn_no", person.getInsuranceNo());
        trt.put("trt_chk_type", medType);
        trt.put("med_type_name", medTypeName(medType));
        trt.put("fund_pay_type", entitled ? "310" : "0");
        trt.put("trt_enjymnt_flag", entitled ? "1" : "0");
        trt.put("begndate", LocalDate.now().withDayOfYear(1).toString());
        trt.put("enddate", LocalDate.now().withDayOfYear(1).plusYears(1).minusDays(1).toString());
        trt.put("trt_chk_rslt", entitled ? null : reason);
        trt.put("out_area_flag", outArea ? 1 : 0);
        trt.put("filing_type", filingType);
        trt.put("filing_area", filingArea);
        trt.put("filing_begndate", filingBegin);
        trt.put("filing_enddate", filingEnd);
        trt.put("chronic_code", chronicCode);
        trt.put("chronic_name", chronicName);
        trt.put("chronic_enddate", chronicEnd);

        data.put("infcode", 0);
        data.put("psn_no", person.getInsuranceNo());
        data.put("psn_name", person.getName());
        data.put("insutype", person.getInsuranceType());
        data.put("insuplc_admdvs", ADMDVS_MAP.getOrDefault(region, LOCAL_ADMDVS));
        data.put("out_area_flag", outArea ? 1 : 0);
        data.put("trtinfo", List.of(trt));
        // HIS 侧按这两个字段就能落「待遇是否成立」与快照文案，不用再解析 trtinfo
        data.put("trt_enjymnt_flag", entitled ? "1" : "0");
        data.put("trt_chk_rslt", reason);
        log.info("[2001] 待遇检查 psn_no={} med_type={} 结果={}{}", person.getInsuranceNo(), medType,
                entitled ? "享受" : "不享受", entitled ? "" : "（" + reason + "）");
        return finish("2001", tradeNo, data, true);
    }

    // ==================================================================

    private MisInsuredPerson findPerson(String certno, String psnNo, String name) {
        LambdaQueryWrapper<MisInsuredPerson> w = new LambdaQueryWrapper<>();
        if (StringUtils.hasText(certno)) {
            w.eq(MisInsuredPerson::getIdCard, certno);
        } else if (StringUtils.hasText(psnNo)) {
            w.eq(MisInsuredPerson::getInsuranceNo, psnNo);
        } else {
            w.eq(MisInsuredPerson::getName, name);
        }
        w.last("limit 1");
        return personMapper.selectOne(w);
    }

    /** 生效中的异地备案：状态已备案 + 有效期内；多份时取最近生效的一份 */
    private MisFiling findValidFiling(String name, String certno) {
        LocalDate today = LocalDate.now();
        LambdaQueryWrapper<MisFiling> w = new LambdaQueryWrapper<>();
        // 备案核对以证件号码为准（同名不同人不能串备案）；历史数据没录证件号时退回姓名匹配
        if (StringUtils.hasText(certno)) {
            w.eq(MisFiling::getCertno, certno);
        } else {
            w.eq(MisFiling::getName, name);
        }
        w.eq(MisFiling::getStatus, 1)
                .le(MisFiling::getValidStart, today)
                .ge(MisFiling::getValidEnd, today)
                .orderByDesc(MisFiling::getValidStart)
                .last("limit 1");
        MisFiling hit = filingMapper.selectOne(w);
        if (hit == null && StringUtils.hasText(certno)) {
            return filingMapper.selectOne(new LambdaQueryWrapper<MisFiling>()
                    .eq(MisFiling::getName, name)
                    .eq(MisFiling::getStatus, 1)
                    .le(MisFiling::getValidStart, today)
                    .ge(MisFiling::getValidEnd, today)
                    .orderByDesc(MisFiling::getValidStart)
                    .last("limit 1"));
        }
        return hit;
    }

    /** 生效中的慢特病认定：状态已认定/已复审 + 有效期内，指定病种时按病种过滤 */
    private MisChronic findValidChronic(MisInsuredPerson person, String diseCodg) {
        LocalDate today = LocalDate.now();
        LambdaQueryWrapper<MisChronic> w = new LambdaQueryWrapper<>();
        w.eq(MisChronic::getIdCard, person.getIdCard())
                .in(MisChronic::getStatus, 2, 4)
                .le(MisChronic::getValidFrom, today)
                .ge(MisChronic::getValidTo, today)
                .eq(StringUtils.hasText(diseCodg), MisChronic::getDiseaseCode, diseCodg)
                .orderByDesc(MisChronic::getValidTo)
                .last("limit 1");
        return chronicMapper.selectOne(w);
    }

    private Map<String, Object> finish(String msgType, String tradeNo, Map<String, Object> data, boolean success) {
        try {
            MisMessage msg = new MisMessage();
            msg.setMsgType(msgType);
            msg.setTradeNo(StringUtils.hasText(tradeNo) ? tradeNo : "-");
            msg.setSuccess(success ? 1 : 0);
            msg.setErrMsg(success ? null : (String) data.get("errMsg"));
            msg.setPayload(objectMapper.writeValueAsString(data));
            messageMapper.insert(msg);
        } catch (Exception e) {
            log.warn("[{}] 报文台账落库失败：{}", msgType, e.getMessage());
        }
        return data;
    }

    private JsonNode parse(String body) {
        if (!StringUtils.hasText(body)) {
            return null;
        }
        try {
            return objectMapper.readTree(body);
        } catch (Exception e) {
            return null;
        }
    }

    private String firstText(JsonNode node, String... keys) {
        if (node == null) {
            return null;
        }
        for (String key : keys) {
            JsonNode v = node.path(key);
            if (!v.isMissingNode() && !v.isNull() && StringUtils.hasText(v.asText())) {
                return v.asText();
            }
        }
        // 兼容包一层 data 的报文
        JsonNode data = node.path("data");
        if (data.isObject()) {
            for (String key : keys) {
                JsonNode v = data.path(key);
                if (!v.isMissingNode() && !v.isNull() && StringUtils.hasText(v.asText())) {
                    return v.asText();
                }
            }
        }
        return null;
    }

    /** 性别按 HIS 主系统口径：1-男 2-女 9-未知 */
    private String genderCode(String gender) {
        if (!StringUtils.hasText(gender)) {
            return "9";
        }
        return switch (gender) {
            case "男", "1", "M" -> "1";
            case "女", "2", "F" -> "2";
            default -> "9";
        };
    }

    /** 18 位身份证取出生日期；非 18 位返回 null，不阻断 1101 */
    private String birthDate(String idCard) {
        if (!StringUtils.hasText(idCard) || idCard.length() != 18) {
            return null;
        }
        String d = idCard.substring(6, 14);
        return d.substring(0, 4) + "-" + d.substring(4, 6) + "-" + d.substring(6, 8);
    }

    /** 险种按 HIS 主系统口径：2-城镇职工医保 3-城乡居民医保 4-公费医疗 0-商业医疗保险 */
    private String insuranceTypeName(String type) {
        if (!StringUtils.hasText(type)) {
            return "未知";
        }
        return switch (type) {
            case "2", "310" -> "城镇职工医保";
            case "3", "390" -> "城乡居民医保";
            case "4" -> "公费医疗";
            case "0" -> "商业医疗保险";
            default -> "其他险种(" + type + ")";
        };
    }

    private String medTypeName(String medType) {
        return switch (medType) {
            case MED_TYPE_OUTPATIENT -> "普通门诊";
            case MED_TYPE_CHRONIC -> "门诊慢特病";
            case MED_TYPE_INPATIENT -> "普通住院";
            default -> "医疗类别" + medType;
        };
    }

    private String nullToDash(String s) {
        return StringUtils.hasText(s) ? s : "-";
    }
}
