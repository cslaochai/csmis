package com.mis.agent.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.mis.insure.entity.MisChronic;
import com.mis.insure.mapper.MisChronicMapper;
import com.mis.domain.entity.MisInsuredPerson;
import com.mis.domain.entity.MisMdtrtFee;
import com.mis.domain.entity.MisMdtrtLog;
import com.mis.domain.mapper.MisInsuredPersonMapper;
import com.mis.domain.mapper.MisMdtrtFeeMapper;
import com.mis.domain.mapper.MisMdtrtLogMapper;
import com.mis.settle.entity.MisMessage;
import com.mis.settle.mapper.MisMessageMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * 就医过程类交易：2401 入院办理、2402 出院办理，以及上传/撤销/查询类报文。
 *
 * <p>分工：结算类（2206/2207/2303/2304）在 {@code GatewayRealTimeSettleServiceImpl}，
 * 参保与待遇在 {@code PersonGatewayService}；这里只做「就医登记 + 过程报文」。
 *
 * <p>2202/2203/2204/2205/2301/2302 在真实链路里是「上送即记账」的报文，医保端不改变资金：
 * 2204/2301 的明细按 mdtrt_id 落 {@code mis_mdtrt_fee}（重传覆盖），供预结算与稽核取数；
 * 其余只做格式校验 + 报文台账。2401/2402/5301 有真实状态，落到
 * {@code mis_mdtrt_log} 与慢特病认定表。
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class VisitGatewayService {

    private static final DateTimeFormatter DT = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

    private final MisMdtrtLogMapper mdtrtMapper;
    private final MisMessageMapper messageMapper;
    private final MisInsuredPersonMapper personMapper;
    private final MisChronicMapper chronicMapper;
    private final MisMdtrtFeeMapper mdtrtFeeMapper;
    private final ObjectMapper objectMapper = new ObjectMapper();

    // ==================================================================
    // 2401 入院办理
    // ==================================================================

    @Transactional(rollbackFor = Exception.class)
    public Map<String, Object> adm2401(String body) {
        Map<String, Object> data = new LinkedHashMap<>();
        data.put("infcode", -1);
        data.put("errMsg", null);
        JsonNode req = parse(body);
        if (req == null) {
            data.put("errMsg", "报文不是合法 JSON");
            return finish("2401", null, data, false);
        }
        String tradeNo = firstText(req, "tradeNo", "trade_no");
        String certno = firstText(req, "certno", "idCard", "id_card");
        String psnNo = firstText(req, "psn_no", "insuranceNo", "insurance_no");
        String psnName = firstText(req, "psn_name", "name");

        // 幂等：同一 tradeNo 重复上送直接回原登记号
        if (StringUtils.hasText(tradeNo)) {
            MisMdtrtLog exist = mdtrtMapper.selectOne(new LambdaQueryWrapper<MisMdtrtLog>()
                    .eq(MisMdtrtLog::getTradeNo, tradeNo).last("limit 1"));
            if (exist != null) {
                data.put("infcode", 0);
                data.put("mdtrt_id", exist.getMdtrtId());
                data.put("psn_no", exist.getPsnNo());
                data.put("adm_time", exist.getAdmTime() == null ? null : exist.getAdmTime().format(DT));
                data.put("warnMsg", "重复入院办理，按原登记号幂等返回");
                return finish("2401", exist.getPsnNo(), data, true);
            }
        }

        MisInsuredPerson person = findPerson(certno, psnNo, psnName);
        if (person == null) {
            data.put("errMsg", "参保库查无此人，不能办理医保入院登记（2401）");
            return finish("2401", null, data, false);
        }
        if (person.getPersonStatus() == null || person.getPersonStatus() != 1) {
            data.put("errMsg", "参保人 " + person.getName() + " 当前停保，不能办理医保入院登记");
            return finish("2401", person.getInsuranceNo(), data, false);
        }

        MisMdtrtLog row = new MisMdtrtLog();
        row.setPsnNo(person.getInsuranceNo());
        row.setCertno(person.getIdCard());
        row.setPsnName(person.getName());
        row.setInsutype(person.getInsuranceType());
        row.setAdmTime(parseTime(firstText(req, "adm_time", "admTime")));
        row.setDeptName(firstText(req, "dept_name", "dept", "deptName"));
        row.setBedNo(firstText(req, "bed_no", "bedNo"));
        row.setDrName(firstText(req, "dr_name", "doctor", "drName"));
        row.setDiagCode(firstText(req, "diag_code", "diagCode"));
        row.setMedType(firstText(req, "med_type", "medType", "21"));
        row.setStatus(1);
        row.setTradeNo(tradeNo);
        row.setCreateTime(LocalDateTime.now());
        // 先占位再回填，登记号 = MDTRT + 日期 + 自增 id，保证唯一且可读
        row.setMdtrtId("TMP" + System.nanoTime());
        mdtrtMapper.insert(row);
        row.setMdtrtId("MDTRT" + LocalDate.now().format(DateTimeFormatter.BASIC_ISO_DATE)
                + String.format("%06d", row.getId()));
        mdtrtMapper.updateById(row);

        data.put("infcode", 0);
        data.put("mdtrt_id", row.getMdtrtId());
        data.put("psn_no", person.getInsuranceNo());
        data.put("psn_name", person.getName());
        data.put("insutype", person.getInsuranceType());
        data.put("adm_time", row.getAdmTime() == null ? null : row.getAdmTime().format(DT));
        log.info("[2401] 入院办理 {} mdtrt_id={} 科室={}", person.getName(), row.getMdtrtId(), row.getDeptName());
        return finish("2401", person.getInsuranceNo(), data, true);
    }

    // ==================================================================
    // 2402 出院办理
    // ==================================================================

    @Transactional(rollbackFor = Exception.class)
    public Map<String, Object> dchg2402(String body) {
        Map<String, Object> data = new LinkedHashMap<>();
        data.put("infcode", -1);
        data.put("errMsg", null);
        JsonNode req = parse(body);
        if (req == null) {
            data.put("errMsg", "报文不是合法 JSON");
            return finish("2402", null, data, false);
        }
        String mdtrtId = firstText(req, "mdtrt_id", "mdtrtId");
        String certno = firstText(req, "certno", "idCard", "id_card");
        String tradeNo = firstText(req, "tradeNo", "trade_no");

        MisMdtrtLog row = null;
        if (StringUtils.hasText(mdtrtId)) {
            row = mdtrtMapper.selectOne(new LambdaQueryWrapper<MisMdtrtLog>()
                    .eq(MisMdtrtLog::getMdtrtId, mdtrtId).last("limit 1"));
        } else if (StringUtils.hasText(certno)) {
            row = mdtrtMapper.selectOne(new LambdaQueryWrapper<MisMdtrtLog>()
                    .eq(MisMdtrtLog::getCertno, certno)
                    .eq(MisMdtrtLog::getStatus, 1)
                    .orderByDesc(MisMdtrtLog::getId).last("limit 1"));
        }
        if (row == null) {
            data.put("errMsg", "找不到在院就医登记（mdtrt_id=" + (mdtrtId == null ? "-" : mdtrtId) + "），无法出院办理");
            return finish("2402", null, data, false);
        }
        if (row.getStatus() != null && row.getStatus() == 2) {
            data.put("infcode", 0);
            data.put("mdtrt_id", row.getMdtrtId());
            data.put("dchg_time", row.getDchgTime() == null ? null : row.getDchgTime().format(DT));
            data.put("warnMsg", "该就医登记已出院，幂等返回");
            return finish("2402", row.getPsnNo(), data, true);
        }
        row.setStatus(2);
        row.setDchgTime(parseTime(firstText(req, "dchg_time", "dchgTime")));
        mdtrtMapper.updateById(row);

        data.put("infcode", 0);
        data.put("mdtrt_id", row.getMdtrtId());
        data.put("psn_no", row.getPsnNo());
        data.put("dchg_time", row.getDchgTime() == null ? null : row.getDchgTime().format(DT));
        log.info("[2402] 出院办理 {} mdtrt_id={} 出院时间={}", row.getPsnName(), row.getMdtrtId(), row.getDchgTime());
        return finish("2402", row.getPsnNo(), data, true);
    }

    // ==================================================================
    // 过程报文：2202 挂号撤销 / 2203 就诊上传 / 2204 明细上传 / 2205 撤销
    //          2301 住院明细上传 / 2302 明细撤销
    // ==================================================================

    public Map<String, Object> process(String msgType, String body) {
        Map<String, Object> data = new LinkedHashMap<>();
        data.put("infcode", 0);
        data.put("errMsg", null);
        JsonNode req = com.mis.agent.support.PayloadUnpacker.unwrapNode(body);
        if (req == null) {
            data.put("infcode", -1);
            data.put("errMsg", "报文不是合法 JSON");
            return finish(msgType, null, data, false);
        }
        String tradeNo = firstText(req, "tradeNo", "trade_no");
        String mdtrtId = firstText(req, "mdtrt_id", "mdtrtId");
        int itemCount = 0;
        JsonNode items = req.path("items");
        if (items.isMissingNode()) {
            items = req.path("fee_items");
        }
        if (items.isArray()) {
            itemCount = items.size();
        }
        // 2204/2301 是「上送即记账」：明细必须落到医保端，否则预结算与稽核拿不到费用构成。
        // 同一 mdtrt_id 重复上传按「先删后插」覆盖，与医保端「重传以最后一次为准」一致。
        if (("2204".equals(msgType) || "2301".equals(msgType)) && StringUtils.hasText(mdtrtId)) {
            if (items.isArray()) {
                mdtrtFeeMapper.delete(new LambdaQueryWrapper<MisMdtrtFee>()
                        .eq(MisMdtrtFee::getMdtrtId, mdtrtId)
                        .eq(MisMdtrtFee::getMsgType, msgType));
                LocalDateTime now = LocalDateTime.now();
                for (JsonNode it : items) {
                    MisMdtrtFee fee = new MisMdtrtFee();
                    fee.setMdtrtId(mdtrtId);
                    fee.setMsgType(msgType);
                    fee.setTradeNo(tradeNo);
                    fee.setYbCode(firstText(it, "ybCode", "yb_code", "item_code"));
                    fee.setName(firstText(it, "name", "item_name"));
                    fee.setPayClass(firstText(it, "payClass", "pay_class", "catalog_type"));
                    fee.setPrice(dec(it, "price"));
                    Integer qty = it.path("qty").isMissingNode() ? null : it.path("qty").asInt();
                    fee.setQty(qty);
                    fee.setAmount(fee.getPrice() == null ? null
                            : fee.getPrice().multiply(java.math.BigDecimal.valueOf(qty == null ? 1 : qty)));
                    fee.setCreateTime(now);
                    mdtrtFeeMapper.insert(fee);
                }
            } else {
                data.put("infcode", -1);
                data.put("errMsg", "明细上传报文缺少 items 数组");
                return finish(msgType, tradeNo, data, false);
            }
        }
        // 2205/2302 明细撤销：按 mdtrt_id 整批撤（本端没有回传明细行号），撤完预结算就取不到这笔费用。
        if (("2205".equals(msgType) || "2302".equals(msgType)) && StringUtils.hasText(mdtrtId)) {
            String owner = "2205".equals(msgType) ? "2204" : "2301";
            int removed = mdtrtFeeMapper.delete(new LambdaQueryWrapper<MisMdtrtFee>()
                    .eq(MisMdtrtFee::getMdtrtId, mdtrtId)
                    .eq(MisMdtrtFee::getMsgType, owner));
            log.info("[{}] 撤销医保端明细 mdtrt_id={} 删除 {} 条", msgType, mdtrtId, removed);
            if (removed == 0) {
                // 撤一条本来就不在的明细，医保端按「已撤销」幂等放过，不判失败
                log.warn("[{}] mdtrt_id={} 无明细则可撤，按幂等处理", msgType, mdtrtId);
            }
        }
        // 2203 门诊就诊信息上传：把主诉/诊断/接诊科室医生补到就诊台账，2206 预结算按台账算待遇
        if ("2203".equals(msgType) && StringUtils.hasText(mdtrtId)) {
            MisMdtrtLog visit = mdtrtMapper.selectOne(new LambdaQueryWrapper<MisMdtrtLog>()
                    .eq(MisMdtrtLog::getMdtrtId, mdtrtId).last("LIMIT 1"));
            if (visit == null) {
                data.put("infcode", -1);
                data.put("errMsg", "就诊登记不存在：" + mdtrtId + "，请先调 2201 挂号");
                return finish(msgType, tradeNo, data, false);
            }
            String diag = firstText(req, "diag_code", "diagCode", "dise_of_diag");
            String dept = firstText(req, "dept_name", "deptName", "dept");
            String dr = firstText(req, "dr_name", "drName", "chfpdr_name");
            if (StringUtils.hasText(diag)) {
                visit.setDiagCode(diag);
            }
            if (StringUtils.hasText(dept)) {
                visit.setDeptName(dept);
            }
            if (StringUtils.hasText(dr)) {
                visit.setDrName(dr);
            }
            mdtrtMapper.updateById(visit);
        }

        data.put("tradeNo", tradeNo);
        data.put("mdtrt_id", mdtrtId);
        data.put("itemCount", itemCount);
        log.info("[{}] 过程报文 tradeNo={} mdtrt_id={} 明细 {} 条", msgType, tradeNo, mdtrtId, itemCount);
        return finish(msgType, tradeNo, data, true);
    }

    // ==================================================================
    // 5301 门诊慢特病备案查询
    // ==================================================================

    public Map<String, Object> chronic5301(String body) {
        Map<String, Object> data = new LinkedHashMap<>();
        data.put("infcode", -1);
        JsonNode req = parse(body);
        if (req == null) {
            data.put("errMsg", "报文不是合法 JSON");
            return finish("5301", null, data, false);
        }
        String certno = firstText(req, "certno", "idCard", "id_card");
        String psnNo = firstText(req, "psn_no", "insuranceNo", "insurance_no");
        MisInsuredPerson person = findPerson(certno, psnNo, firstText(req, "psn_name", "name"));
        if (person == null) {
            data.put("errMsg", "参保库查无此人，无法查询慢特病备案");
            return finish("5301", null, data, false);
        }
        List<MisChronic> list = chronicMapper.selectList(new LambdaQueryWrapper<MisChronic>()
                .eq(MisChronic::getIdCard, person.getIdCard())
                .in(MisChronic::getStatus, 2, 4)
                .orderByDesc(MisChronic::getValidTo));
        List<Map<String, Object>> rows = new ArrayList<>(list.size());
        for (MisChronic c : list) {
            Map<String, Object> r = new LinkedHashMap<>();
            r.put("dise_codg", c.getDiseaseCode());
            r.put("dise_name", c.getDiseaseName());
            r.put("begndate", c.getValidFrom() == null ? null : c.getValidFrom().toString());
            r.put("enddate", c.getValidTo() == null ? null : c.getValidTo().toString());
            r.put("status", c.getStatus());
            rows.add(r);
        }
        data.put("infcode", 0);
        data.put("psn_no", person.getInsuranceNo());
        data.put("psn_name", person.getName());
        data.put("chronicList", rows);
        return finish("5301", person.getInsuranceNo(), data, true);
    }

    // ==================================================================

    private MisInsuredPerson findPerson(String certno, String psnNo, String name) {
        LambdaQueryWrapper<MisInsuredPerson> w = new LambdaQueryWrapper<>();
        if (StringUtils.hasText(certno)) {
            w.eq(MisInsuredPerson::getIdCard, certno);
        } else if (StringUtils.hasText(psnNo)) {
            w.eq(MisInsuredPerson::getInsuranceNo, psnNo);
        } else if (StringUtils.hasText(name)) {
            w.eq(MisInsuredPerson::getName, name);
        } else {
            return null;
        }
        w.last("limit 1");
        return personMapper.selectOne(w);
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

    private String firstText(JsonNode req, String... keys) {
        for (String key : keys) {
            JsonNode v = req.path(key);
            if (!v.isMissingNode() && !v.isNull() && StringUtils.hasText(v.asText())) {
                return v.asText();
            }
        }
        JsonNode data = req.path("data");
        if (data.isObject()) {
            for (String key : keys) {
                JsonNode v = data.path(key);
                if (!v.isMissingNode() && !v.isNull() && StringUtils.hasText(v.asText())) {
                    return v.asText();
                }
            }
        }
        // 前置机统一入口会把业务体放在 input 节点下，这里一并兼容
        JsonNode input = req.path("input");
        if (input.isObject()) {
            for (String key : keys) {
                JsonNode v = input.path(key);
                if (!v.isMissingNode() && !v.isNull() && StringUtils.hasText(v.asText())) {
                    return v.asText();
                }
            }
        }
        return null;
    }

    private LocalDateTime parseTime(String s) {
        if (!StringUtils.hasText(s)) {
            return LocalDateTime.now();
        }
        try {
            if (s.length() == 10) {
                return LocalDate.parse(s).atStartOfDay();
            }
            String t = s.replace("T", " ");
            if (t.length() >= 19) {
                t = t.substring(0, 19);
            }
            return LocalDateTime.parse(t, DT);
        } catch (Exception e) {
            return LocalDateTime.now();
        }
    }

    /**
     * 明细金额字段：报文里可能是数字也可能是字符串，空值一律回 null，不用 0 冒充。
     */
    private java.math.BigDecimal dec(JsonNode node, String... keys) {
        for (String key : keys) {
            JsonNode v = node.path(key);
            if (v.isMissingNode() || v.isNull()) {
                continue;
            }
            if (v.isNumber()) {
                return v.decimalValue();
            }
            try {
                return new java.math.BigDecimal(v.asText().trim());
            } catch (Exception ignore) {
                return null;
            }
        }
        return null;
    }
}
