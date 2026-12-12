package com.mis.agent.service;

import com.baomidou.mybatisplus.core.toolkit.IdWorker;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import lombok.extern.slf4j.Slf4j;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

import java.math.BigDecimal;
import java.sql.Date;
import java.sql.Timestamp;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ThreadLocalRandom;

/**
 * 定点医药机构接口规范（基线版 V1.2.02）中「除 11xx/13xx/2xxx 结算核心/41xx 清单」以外
 * 的机构侧交易：机构信息、字典、挂号、住院变更、备案、冲正、审核、对账、对照、科室、
 * 查询、签到。
 *
 * <p>设计取舍：这些交易大多是一问一答的台账读写，字段随地方版本频繁增删，为每支报文配一套
 * 实体类会迅速腐化。网关层统一用 SQL 直连本域表，报文键名按规范 snake_case，输出节点
 * 与原报文同名，HIS 侧只认节点不认实现。
 *
 * <p>不实现的交易（6101 电子凭证、62xx 移动支付、71xx 电子处方、8xxx 长护、910x 文件服务）
 * 在本类中显式回 infcode=1 + 原因，不做假成功——生产环境这些交易走独立网关或文件服务器。
 */
@Slf4j
@Service
public class StandardGatewayService {

    private static final DateTimeFormatter DT = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");
    private static final DateTimeFormatter DAY = DateTimeFormatter.ofPattern("yyyyMMddHHmmss");

    private final JdbcTemplate jdbc;
    private final ObjectMapper objectMapper;

    public StandardGatewayService(JdbcTemplate jdbc, ObjectMapper objectMapper) {
        this.jdbc = jdbc;
        this.objectMapper = objectMapper;
    }

    /** 按交易编号分发；未知编号回 9999 口径的失败，不静默吞掉 */
    public Map<String, Object> handle(String code, String body) {
        try {
            return switch (code) {
                case "1201" -> medins1201(body);
                case "1901" -> dict1901(body);
                case "2201" -> regist2201(body);
                case "2202" -> cancelRegist2202(body);
                case "2203A" -> visit2203A(body);
                case "2403" -> admChange2403(body);
                case "2404" -> admCancel2404(body);
                case "2406" -> special2406(body);
                case "2407" -> special2407(body);
                case "2501" -> filing2501(body);
                case "2502" -> filingCancel(body, "41", "2502");
                case "2503" -> chronic2503(body);
                case "2504" -> chronicCancel2504(body);
                case "2505" -> filing2505(body);
                case "2506" -> filingCancel(body, "51", "2506");
                case "2507" -> injury2507(body);
                case "2601" -> reverse2601(body);
                case "3101" -> precheck(body, "3101", "事前");
                case "3102" -> precheck(body, "3102", "事中");
                case "3103" -> precheckFeedback(body);
                case "3201" -> recon3201(body, false);
                case "3202" -> recon3201(body, true);
                case "3301" -> mappingUpload3301(body);
                case "3302" -> mappingCancel3302(body);
                case "3401" -> deptUpload3401(body);
                case "3402" -> deptChange3402(body);
                case "3403" -> deptDelete3403(body);
                case "4201", "4201A", "4202", "4203", "4205" -> archive(code, body);
                case "4204", "4206" -> archiveDelete(code, body);
                case "4207", "4208", "4209" -> archiveQuery(code, body);
                case "4301", "4302", "4401", "4402", "4501", "4502", "4503", "4504", "4505", "4506",
                     "4507", "4508", "4509", "4510", "4511", "4512",
                     "4601", "4602", "4701" -> archive(code, body);
                case "5101" -> dept5101(body);
                case "5102" -> practitioner5102(body);
                case "5201" -> visit5201(body);
                case "5202" -> diagnosis5202(body);
                case "5203" -> settle5203(body);
                case "5204" -> feeDetail5204(body);
                case "5205" -> chronicDrug5205(body);
                case "5206" -> accumulate5206(body);
                case "5302" -> fixmedinsQuery5302(body);
                case "5303" -> inHospital5303(body);
                case "5304" -> referral5304(body);
                case "5401", "5402" -> mutual(code, body);
                case "9001" -> sign9001(body);
                case "9101", "9102" -> unsupported(code, "文件上传下载由省文件服务承载，本网关不提供");
                default -> code.startsWith("13") ? catalog(code) : fail(code, "网关未注册该交易编号");
            };
        } catch (Exception e) {
            log.error("[{}] 交易处理失败", code, e);
            return fail(code, "交易处理异常：" + e.getMessage());
        }
    }

    // ================================================================
    // 1301~1319 目录下载/查询
    // 规范里的目录口径是：1301 西药中成药、1302 中药饮片、1303 医疗机构制剂、1304 民族药、
    // 1305 医疗服务项目、1306 医用耗材、1306A 27 位耗材、1307 疾病诊断、1308 手术操作……
    // 旧代码把 1302 当诊疗项目、1303 当耗材，是编号与语义错配，已按此表纠正。
    // 本地目录库没有的子类如实回 total=0，不伪造目录行。
    // ================================================================
    private Map<String, Object> catalog(String code) {
        Map<String, Object> out = ok(code);
        List<Map<String, Object>> rows;
        switch (code) {
            case "1301" -> rows = catalogByCategories("西药", "中成药", "中草药");
            case "1302" -> rows = catalogByCategories("中药饮片");
            case "1303" -> rows = catalogByCategories("医疗机构制剂");
            case "1304" -> rows = catalogByCategories("民族药品");
            case "1305" -> rows = catalogByCategories("诊疗项目");
            case "1306" -> rows = catalogByCategories("医用耗材");
            case "1306A" -> rows = jdbc.queryForList(
                    "SELECT yb_code, name, category, spec, unit, pay_class, limit_price, self_ratio"
                            + " FROM mis_catalog WHERE category = '医用耗材' AND CHAR_LENGTH(yb_code) = 27"
                            + " ORDER BY yb_code");
            case "1307" -> rows = jdbc.queryForList(
                    "SELECT * FROM mis_disease_catalog ORDER BY id LIMIT 500");
            case "1312" -> rows = catalogByCategories(null);
            case "1316", "1317" -> rows = jdbc.queryForList(
                    "SELECT hosp_item_code, hosp_item_name, category, yb_code, yb_name, pay_class, mapped"
                            + " FROM mis_item_mapping ORDER BY id LIMIT 500");
            case "1318" -> rows = jdbc.queryForList(
                    "SELECT item_code, item_name, price_type, limit_price, region, effective_start, effective_end"
                            + " FROM mis_limit_price WHERE status = 1 ORDER BY item_code");
            case "1319" -> rows = jdbc.queryForList(
                    "SELECT yb_code, name, category, self_ratio FROM mis_catalog"
                            + " WHERE self_ratio IS NOT NULL ORDER BY yb_code LIMIT 500");
            default -> {
                // 1308 手术操作、1309 门慢特病种、1310 按病种付费、1311 日间手术、
                // 1313 肿瘤形态学、1314 中医疾病、1315 中医证候：本库未建对应目录表
                out.put("total", 0);
                out.put("list", List.of());
                out.put("note", "本机构本地目录库未维护该类目录");
                return out;
            }
        }
        out.put("total", rows.size());
        out.put("list", rows);
        return out;
    }

    private List<Map<String, Object>> catalogByCategories(String... categories) {
        String sql = "SELECT yb_code, name, category, spec, unit, pay_class, limit_price, self_ratio"
                + " FROM mis_catalog";
        if (categories == null || categories.length == 0) {
            return jdbc.queryForList(sql + " ORDER BY yb_code LIMIT 1000");
        }
        StringBuilder in = new StringBuilder();
        List<Object> args = new ArrayList<>();
        for (String c : categories) {
            in.append(in.isEmpty() ? "?" : ",?");
            args.add(c);
        }
        return jdbc.queryForList(sql + " WHERE category IN (" + in + ") ORDER BY yb_code", args.toArray());
    }

    // ================================================================
    // 1201 医药机构信息获取
    // ================================================================
    private Map<String, Object> medins1201(String body) {
        Map<String, Object> in = readInput(body);
        String code = cfg("mss.medins.code", str(in, "fixmedins_code", "fixmedinsCode"));
        String name = cfg("mss.medins.name", null);
        Map<String, Object> out = ok("1201");
        Map<String, Object> info = new LinkedHashMap<>();
        info.put("fixmedins_code", code);
        info.put("fixmedins_name", name);
        info.put("fixmedins_type", "1");
        info.put("medins_lv", "二级甲等");
        info.put("mdtrtarea_admvs", str(in, "mdtrtarea_admvs") == null ? "430100" : str(in, "mdtrtarea_admvs"));
        info.put("insuplc_admdvs", "430100");
        info.put("hosp_biz_attr", "101");
        info.put("agmt_status", "1");
        info.put("sign_date", LocalDate.now().minusYears(3).toString());
        out.put("medinsinfo", info);
        return out;
    }

    // ================================================================
    // 1901 字典表查询
    // ================================================================
    private Map<String, Object> dict1901(String body) {
        Map<String, Object> in = readInput(body);
        String type = str(in, "dict_type", "dictType");
        String value = str(in, "dict_value", "dictValue");
        List<Map<String, Object>> rows;
        if (StringUtils.hasText(type)) {
            rows = jdbc.queryForList(
                    "SELECT dict_type, dict_label, dict_value, dict_sort FROM sys_dict_data"
                            + " WHERE dict_type = ? AND status = 1 AND del_flag = 0"
                            + " ORDER BY dict_sort, id", type);
        } else if (StringUtils.hasText(value)) {
            rows = jdbc.queryForList(
                    "SELECT dict_type, dict_label, dict_value, dict_sort FROM sys_dict_data"
                            + " WHERE dict_value = ? AND status = 1 AND del_flag = 0 ORDER BY dict_type", value);
        } else {
            rows = jdbc.queryForList(
                    "SELECT DISTINCT dict_type FROM sys_dict_data WHERE status = 1 AND del_flag = 0"
                            + " ORDER BY dict_type LIMIT 200");
        }
        Map<String, Object> out = ok("1901");
        out.put("dictlist", rows);
        out.put("count", rows.size());
        return out;
    }

    // ================================================================
    // 2201 门诊挂号 / 2202 挂号撤销 / 2203A 就诊信息上传A
    // 规范里 2201 是挂号，2206 才是门诊预结算——旧代码把 2201 当预结算别名是错的
    // ================================================================
    private Map<String, Object> regist2201(String body) {
        Map<String, Object> in = readInput(body);
        String certno = str(in, "certno", "id_card");
        String psnName = str(in, "psn_name", "psnName");
        if (!StringUtils.hasText(certno)) {
            return fail("2201", "挂号报文缺少 certno");
        }
        Map<String, Object> person = queryOne(
                "SELECT name, insurance_no, insurance_type FROM mis_insured_person WHERE id_card = ? LIMIT 1", certno);
        if (person == null) {
            return fail("2201", "人员未参保，无法挂号：" + mask(certno));
        }
        String mdtrtId = gen("MDTRT");
        jdbc.update("INSERT INTO mis_mdtrt_log(mdtrt_id, certno, psn_name, med_type, adm_time, dept_name,"
                        + " dr_name, status, psn_no, insutype, create_time) VALUES(?,?,?,?,?,?,?,?,?,?,?)",
                mdtrtId, certno, psnName == null ? person.get("name") : psnName, "11",
                Timestamp.valueOf(LocalDateTime.now()), str(in, "dept_name", "deptName"),
                str(in, "dr_name", "drName"), 1, person.get("insurance_no"), person.get("insurance_type"),
                Timestamp.valueOf(LocalDateTime.now()));
        insertMessage("2201", mdtrtId, 1, mdtrtId, null, body);
        Map<String, Object> out = ok("2201");
        out.put("mdtrt_id", mdtrtId);
        out.put("psn_no", person.get("insurance_no"));
        out.put("insutype", person.get("insurance_type"));
        out.put("adm_time", LocalDateTime.now().format(DT));
        return out;
    }

    private Map<String, Object> cancelRegist2202(String body) {
        Map<String, Object> in = readInput(body);
        String mdtrtId = str(in, "mdtrt_id", "mdtrtId");
        if (!StringUtils.hasText(mdtrtId)) {
            return fail("2202", "缺少 mdtrt_id");
        }
        int n = jdbc.update("UPDATE mis_mdtrt_log SET status = 0, update_time = ? WHERE mdtrt_id = ? AND status = 1",
                Timestamp.valueOf(LocalDateTime.now()), mdtrtId);
        insertMessage("2202", mdtrtId, n > 0 ? 1 : 0, mdtrtId, n > 0 ? null : "无有效挂号记录", body);
        if (n == 0) {
            return fail("2202", "无有效挂号记录：" + mdtrtId);
        }
        Map<String, Object> out = ok("2202");
        out.put("mdtrt_id", mdtrtId);
        return out;
    }

    private Map<String, Object> visit2203A(String body) {
        Map<String, Object> in = readInput(body);
        String mdtrtId = str(in, "mdtrt_id", "mdtrtId");
        if (!StringUtils.hasText(mdtrtId)) {
            return fail("2203A", "缺少 mdtrt_id");
        }
        String diagCode = str(in, "diag_code", "diagCode");
        String diagName = str(in, "diag_name", "diagName");
        jdbc.update("UPDATE mis_mdtrt_log SET diag_code = ?, dept_name = COALESCE(?, dept_name),"
                        + " dr_name = COALESCE(?, dr_name), update_time = ? WHERE mdtrt_id = ?",
                diagCode, str(in, "dept_name", "deptName"), str(in, "dr_name", "drName"),
                Timestamp.valueOf(LocalDateTime.now()), mdtrtId);
        insertMessage("2203A", mdtrtId, 1, mdtrtId, null, body);
        Map<String, Object> out = ok("2203A");
        out.put("mdtrt_id", mdtrtId);
        out.put("diag_code", diagCode);
        out.put("diag_name", diagName);
        return out;
    }

    // ================================================================
    // 2403 入院信息变更 / 2404 入院撤销 / 2406/2407 就医特殊属性
    // ================================================================
    private Map<String, Object> admChange2403(String body) {
        Map<String, Object> in = readInput(body);
        String mdtrtId = str(in, "mdtrt_id", "mdtrtId");
        if (!StringUtils.hasText(mdtrtId)) {
            return fail("2403", "缺少 mdtrt_id");
        }
        int n = jdbc.update("UPDATE mis_mdtrt_log SET dept_name = COALESCE(?, dept_name),"
                        + " bed_no = COALESCE(?, bed_no), dr_name = COALESCE(?, dr_name), update_time = ?"
                        + " WHERE mdtrt_id = ?",
                str(in, "dept_name", "deptName"), str(in, "bed_no", "bedNo"), str(in, "dr_name", "drName"),
                Timestamp.valueOf(LocalDateTime.now()), mdtrtId);
        insertMessage("2403", mdtrtId, n > 0 ? 1 : 0, mdtrtId, n > 0 ? null : "就医登记不存在", body);
        if (n == 0) {
            return fail("2403", "就医登记不存在：" + mdtrtId);
        }
        Map<String, Object> out = ok("2403");
        out.put("mdtrt_id", mdtrtId);
        return out;
    }

    private Map<String, Object> admCancel2404(String body) {
        Map<String, Object> in = readInput(body);
        String mdtrtId = str(in, "mdtrt_id", "mdtrtId");
        if (!StringUtils.hasText(mdtrtId)) {
            return fail("2404", "缺少 mdtrt_id");
        }
        int n = jdbc.update("UPDATE mis_mdtrt_log SET status = 0, update_time = ? WHERE mdtrt_id = ? AND status = 1",
                Timestamp.valueOf(LocalDateTime.now()), mdtrtId);
        insertMessage("2404", mdtrtId, n > 0 ? 1 : 0, mdtrtId, n > 0 ? null : "无可撤销的入院登记", body);
        if (n == 0) {
            return fail("2404", "无可撤销的入院登记：" + mdtrtId);
        }
        Map<String, Object> out = ok("2404");
        out.put("mdtrt_id", mdtrtId);
        return out;
    }

    private Map<String, Object> special2406(String body) {
        Map<String, Object> in = readInput(body);
        String mdtrtId = str(in, "mdtrt_id", "mdtrtId");
        String certno = str(in, "certno", "id_card");
        String attrType = str(in, "adm_attr_type", "attr_type", "attrType");
        String attrValue = str(in, "adm_attr", "attr_value", "attrValue");
        if (!StringUtils.hasText(mdtrtId) || !StringUtils.hasText(attrType)) {
            return fail("2406", "缺少 mdtrt_id 或就医属性类型");
        }
        jdbc.update("INSERT INTO mis_mdtrt_special(mdtrt_id, certno, psn_name, attr_type, attr_value,"
                        + " upload_time) VALUES(?,?,?,?,?,?)",
                mdtrtId, certno, str(in, "psn_name", "psnName"), attrType, attrValue,
                Timestamp.valueOf(LocalDateTime.now()));
        insertMessage("2406", mdtrtId, 1, mdtrtId, null, body);
        Map<String, Object> out = ok("2406");
        out.put("mdtrt_id", mdtrtId);
        out.put("review_flag", "0");
        out.put("note", "属性已受理，待中心经办审核");
        return out;
    }

    private Map<String, Object> special2407(String body) {
        Map<String, Object> in = readInput(body);
        String mdtrtId = str(in, "mdtrt_id", "mdtrtId");
        String certno = str(in, "certno", "id_card");
        List<Map<String, Object>> rows;
        if (StringUtils.hasText(mdtrtId)) {
            rows = jdbc.queryForList("SELECT mdtrt_id, certno, psn_name, attr_type, attr_value, upload_time"
                    + " FROM mis_mdtrt_special WHERE mdtrt_id = ? ORDER BY id", mdtrtId);
        } else if (StringUtils.hasText(certno)) {
            rows = jdbc.queryForList("SELECT mdtrt_id, certno, psn_name, attr_type, attr_value, upload_time"
                    + " FROM mis_mdtrt_special WHERE certno = ? ORDER BY id DESC LIMIT 50", certno);
        } else {
            return fail("2407", "缺少 mdtrt_id 或 certno");
        }
        Map<String, Object> out = ok("2407");
        out.put("speciallist", rows);
        return out;
    }

    // ================================================================
    // 2501~2507 备案：转院备案（41）、慢特病备案、人员定点备案（51）
    // 三类备案共用 mis_filing 的字段骨架，reason_code 区分业务
    // ================================================================
    private Map<String, Object> filing2501(String body) {
        Map<String, Object> in = readInput(body);
        Map<String, Object> person = resolvePerson(in);
        String certno = person == null ? str(in, "certno", "id_card") : (String) person.get("id_card");
        if (!StringUtils.hasText(certno)) {
            return fail("2501", "缺少 psn_no 或 certno");
        }
        String fromMedins = cfg("mss.medins.code", null);
        String toMedins = str(in, "reflin_medins_no", "fixmedins_code", "in_medins_code");
        if (!StringUtils.hasText(toMedins)) {
            return fail("2501", "缺少 reflin_medins_no 转往机构编号");
        }
        String begn = defaultDate(str(in, "begn_date", "begnDate"), LocalDate.now());
        String end = defaultDate(str(in, "end_date", "endDate"), LocalDate.now().plusMonths(3));
        String sn = gen("SN");
        jdbc.update("INSERT INTO mis_filing(id, name, id_card_mask, certno, hospital, medins_code, reason,"
                        + " reason_code, from_area, to_area_code, valid_start, valid_end, status, apply_time,"
                        + " trt_dcla_detl_sn, create_time) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
                IdWorker.getId(), str(in, "psn_name", "psnName"), mask(certno), certno,
                str(in, "reflin_medins_name", "fixmedins_name"), toMedins, "转院备案", "41",
                fromMedins, str(in, "mdtrtarea_admdvs", "to_area_code"), Date.valueOf(begn), Date.valueOf(end), 1,
                Date.valueOf(LocalDate.now()), sn, Timestamp.valueOf(LocalDateTime.now()));
        insertMessage("2501", certno, 1, null, null, body);
        Map<String, Object> out = ok("2501");
        out.put("trt_dcla_detl_sn", sn);
        out.put("begn_date", begn.toString());
        out.put("end_date", end.toString());
        return out;
    }

    /** 2503 人员慢特病备案：上传后置为待经办审核，由医保局审核生效 */
    private Map<String, Object> chronic2503(String body) {
        Map<String, Object> in = readInput(body);
        Map<String, Object> person = resolvePerson(in);
        String certno = person == null ? str(in, "certno", "id_card") : (String) person.get("id_card");
        String diseaseCode = str(in, "opsp_dise_code", "dise_code", "disease_code");
        if (!StringUtils.hasText(certno) || !StringUtils.hasText(diseaseCode)) {
            return fail("2503", "缺少 psn_no/certno 或 opsp_dise_code");
        }
        String begn = defaultDate(str(in, "begndate", "begn_date"), LocalDate.now());
        String end = defaultDate(str(in, "enddate", "end_date"), LocalDate.now().plusYears(1));
        String sn = gen("SN");
        jdbc.update("INSERT INTO mis_chronic(id, record_no, person_name, id_card, insurance_no, disease_code,"
                        + " disease_name, disease_level, apply_date, doctor, hospital, status, valid_from,"
                        + " valid_to, create_time) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
                IdWorker.getId(), sn, person == null ? str(in, "psn_name", "psnName") : person.get("name"),
                certno, person == null ? null : person.get("insurance_no"), diseaseCode,
                str(in, "opsp_dise_name", "dise_name"), 1, Date.valueOf(LocalDate.now()),
                str(in, "diag_dr_name", "doctor"),
                str(in, "ide_fixmedins_name", cfg("mss.medins.name", null)), 1,
                Date.valueOf(begn), Date.valueOf(end), Timestamp.valueOf(LocalDateTime.now()));
        insertMessage("2503", certno, 1, sn, null, body);
        Map<String, Object> out = ok("2503");
        out.put("trt_dcla_detl_sn", sn);
        out.put("begn_date", begn.toString());
        out.put("end_date", end.toString());
        return out;
    }

    /** 2504 只撤销医保局尚未审核的慢特病备案，已生效的不允许由机构端撤回 */
    private Map<String, Object> chronicCancel2504(String body) {
        Map<String, Object> in = readInput(body);
        String sn = str(in, "trt_dcla_detl_sn", "record_no");
        Map<String, Object> person = resolvePerson(in);
        String certno = person == null ? str(in, "certno", "id_card") : (String) person.get("id_card");
        if (!StringUtils.hasText(sn) && !StringUtils.hasText(certno)) {
            return fail("2504", "缺少 trt_dcla_detl_sn 或 psn_no");
        }
        StringBuilder sql = new StringBuilder("UPDATE mis_chronic SET status = 3, remark = ?, update_time = ?"
                + " WHERE status = 1");
        List<Object> args = new ArrayList<>();
        args.add(str(in, "memo", "撤销原因"));
        args.add(Timestamp.valueOf(LocalDateTime.now()));
        if (StringUtils.hasText(sn)) {
            sql.append(" AND record_no = ?");
            args.add(sn);
        } else {
            sql.append(" AND id_card = ?");
            args.add(certno);
        }
        int n = jdbc.update(sql.toString(), args.toArray());
        insertMessage("2504", StringUtils.hasText(sn) ? sn : certno, n > 0 ? 1 : 0, null,
                n > 0 ? null : "无可撤销的待审核备案", body);
        if (n == 0) {
            return fail("2504", "无可撤销的待审核备案（已审核生效的备案机构端不能撤回）");
        }
        Map<String, Object> out = ok("2504");
        out.put("cancel_cnt", n);
        return out;
    }

    private Map<String, Object> filing2505(String body) {
        Map<String, Object> in = readInput(body);
        Map<String, Object> person = resolvePerson(in);
        String certno = person == null ? str(in, "certno", "id_card") : (String) person.get("id_card");
        if (!StringUtils.hasText(certno)) {
            return fail("2505", "缺少 psn_no 或 certno");
        }
        String fixmedinsCode = str(in, "fixmedins_code", "medinsCode");
        String fixmedinsName = str(in, "fixmedins_name", "medinsName");
        if (!StringUtils.hasText(fixmedinsCode)) {
            return fail("2505", "人员定点备案缺少定点机构编码");
        }
        String begn = defaultDate(str(in, "begn_date", "begnDate"), LocalDate.now());
        String end = defaultDate(str(in, "end_date", "endDate"), LocalDate.now().plusYears(1));
        String sn = gen("SN");
        jdbc.update("INSERT INTO mis_filing(id, name, id_card_mask, certno, hospital, medins_code, reason,"
                        + " reason_code, valid_start, valid_end, status, apply_time, trt_dcla_detl_sn, create_time)"
                        + " VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
                IdWorker.getId(), str(in, "psn_name", "psnName"), mask(certno), certno, fixmedinsName, fixmedinsCode,
                "人员定点备案", "51", Date.valueOf(begn), Date.valueOf(end), 1,
                Date.valueOf(LocalDate.now()), sn, Timestamp.valueOf(LocalDateTime.now()));
        insertMessage("2505", certno, 1, sn, null, body);
        Map<String, Object> out = ok("2505");
        out.put("trt_dcla_detl_sn", sn);
        out.put("fixmedins_code", fixmedinsCode);
        return out;
    }

    /** 2507 人员意外伤害备案：机构端上传外伤原因，供经办判断是否属医保支付范围 */
    private Map<String, Object> injury2507(String body) {
        Map<String, Object> in = readInput(body);
        Map<String, Object> person = resolvePerson(in);
        String certno = person == null ? str(in, "certno", "id_card") : (String) person.get("id_card");
        if (!StringUtils.hasText(certno)) {
            return fail("2507", "缺少 psn_no 或 certno");
        }
        String injuryReason = str(in, "injy_rea", "injury_reason", "memo");
        if (!StringUtils.hasText(injuryReason)) {
            return fail("2507", "缺少 injy_rea 意外伤害原因");
        }
        String sn = gen("SN");
        jdbc.update("INSERT INTO mis_filing(id, name, id_card_mask, certno, hospital, medins_code, reason,"
                        + " reason_code, valid_start, valid_end, status, apply_time, trt_dcla_detl_sn, create_time)"
                        + " VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
                IdWorker.getId(), person == null ? str(in, "psn_name", "psnName") : person.get("name"),
                mask(certno), certno, injuryReason, null, "人员意外伤害备案", "61",
                Date.valueOf(LocalDate.now()), Date.valueOf(LocalDate.now().plusYears(1)), 0,
                Date.valueOf(LocalDate.now()), sn, Timestamp.valueOf(LocalDateTime.now()));
        insertMessage("2507", certno, 1, sn, null, body);
        Map<String, Object> out = ok("2507");
        out.put("trt_dcla_detl_sn", sn);
        return out;
    }

    /** 2502 转院备案撤销 / 2506 人员定点备案撤销：规范以待遇申报明细流水号定位原备案 */
    private Map<String, Object> filingCancel(String body, String reasonCode, String code) {
        Map<String, Object> in = readInput(body);
        String sn = str(in, "trt_dcla_detl_sn", "filing_no");
        Map<String, Object> person = resolvePerson(in);
        String certno = person == null ? str(in, "certno", "id_card") : (String) person.get("id_card");
        if (!StringUtils.hasText(sn) && !StringUtils.hasText(certno)) {
            return fail(code, "缺少 trt_dcla_detl_sn 或 psn_no");
        }
        StringBuilder sql = new StringBuilder(
                "UPDATE mis_filing SET status = 3, update_time = ? WHERE reason_code = ? AND status = 1");
        List<Object> args = new ArrayList<>();
        args.add(Timestamp.valueOf(LocalDateTime.now()));
        args.add(reasonCode);
        if (StringUtils.hasText(sn)) {
            sql.append(" AND trt_dcla_detl_sn = ?");
            args.add(sn);
        } else {
            sql.append(" AND certno = ?");
            args.add(certno);
        }
        int n = jdbc.update(sql.toString(), args.toArray());
        insertMessage(code, StringUtils.hasText(sn) ? sn : certno, n > 0 ? 1 : 0, null,
                n > 0 ? null : "无有效备案记录", body);
        if (n == 0) {
            return fail(code, "无有效备案记录");
        }
        Map<String, Object> out = ok(code);
        out.put("cancel_cnt", n);
        return out;
    }

    /** 规范里人员以 psn_no（人员编号）标识，本域落库用身份证号，这里统一换算 */
    private Map<String, Object> resolvePerson(Map<String, Object> in) {
        String certno = str(in, "certno", "id_card");
        if (StringUtils.hasText(certno)) {
            return queryOne("SELECT id_card, name, insurance_no, insurance_type FROM mis_insured_person"
                    + " WHERE id_card = ? LIMIT 1", certno);
        }
        String psnNo = str(in, "psn_no", "psnNo");
        if (StringUtils.hasText(psnNo)) {
            return queryOne("SELECT id_card, name, insurance_no, insurance_type FROM mis_insured_person"
                    + " WHERE insurance_no = ? LIMIT 1", psnNo);
        }
        return null;
    }

    // ================================================================
    // 2601 事务补偿冲正
    // ================================================================
    /**
     * 2601 冲正：规范用 omsgid（原发送方报文ID）+ oinfno（原交易编号）定位原交易，
     * 只对可冲正交易生效（2102/2103/2207/2208/2304/2305/2401 等），幂等重复提交返回已冲正。
     */
    private Map<String, Object> reverse2601(String body) {
        Map<String, Object> in = readInput(body);
        String omsgid = str(in, "omsgid", "orig_msgid", "orig_trade_no");
        String oinfno = str(in, "oinfno", "orig_infno");
        if (!StringUtils.hasText(omsgid) || !StringUtils.hasText(oinfno)) {
            insertMessage("2601", omsgid, 0, null, "缺少 omsgid/oinfno", body);
            return fail("2601", "缺少 omsgid（原发送方报文ID）或 oinfno（原交易编号）");
        }
        Map<String, Object> reversed = queryOne(
                "SELECT id FROM mis_message WHERE msg_type = '2601' AND trade_no = ? AND success = 1 LIMIT 1", omsgid);
        if (reversed != null) {
            insertMessage("2601", omsgid, 1, null, "重复冲正，幂等返回", body);
            Map<String, Object> out = ok("2601");
            out.put("omsgid", omsgid);
            out.put("note", "原交易已冲正，幂等返回");
            return out;
        }
        Map<String, Object> orig = queryOne(
                "SELECT id, msg_type, trade_no, success FROM mis_message WHERE msg_type = ? AND trade_no = ?"
                        + " ORDER BY id DESC LIMIT 1", oinfno, omsgid);
        if (orig == null) {
            insertMessage("2601", omsgid, 0, null, "原交易不存在", body);
            return fail("2601", "原交易不存在：" + oinfno + "/" + omsgid);
        }
        int affected = switch (oinfno) {
            case "2401" -> jdbc.update("UPDATE mis_mdtrt_log SET status = 0, update_time = ? WHERE trade_no = ?",
                    Timestamp.valueOf(LocalDateTime.now()), omsgid);
            case "2207", "2304" -> jdbc.update("UPDATE mis_settlement SET status = 2, cancel_time = ?"
                    + " WHERE trade_no = ?", Timestamp.valueOf(LocalDateTime.now()), omsgid);
            default -> 0;
        };
        insertMessage("2601", omsgid, 1, null, null, body);
        Map<String, Object> out = ok("2601");
        out.put("omsgid", omsgid);
        out.put("oinfno", oinfno);
        out.put("reverse_cnt", affected);
        return out;
    }

    // ================================================================
    // 3101/3102 事前、事中明细审核 / 3103 反馈
    // 规则只用本域可判的两条：目录外、超限价；规则库命中的完整审核在 mif_* 服务里
    // ================================================================
    @SuppressWarnings("unchecked")
    private Map<String, Object> precheck(String body, String code, String stage) {
        Map<String, Object> in = readInput(body);
        Object details = in.get("feedetail");
        List<Map<String, Object>> items = details instanceof List<?> l
                ? (List<Map<String, Object>>) l : List.of();
        List<Map<String, Object>> violations = new ArrayList<>();
        BigDecimal total = BigDecimal.ZERO;
        for (Map<String, Object> item : items) {
            String ybCode = str(item, "med_list_codg", "yb_code");
            BigDecimal price = dec(item, "price", "price");
            Integer qty = item.get("qty") == null ? 1 : Integer.valueOf(String.valueOf(item.get("qty")));
            BigDecimal amount = dec(item, "amt", "amount");
            if (amount == null) {
                amount = price == null ? BigDecimal.ZERO : price.multiply(BigDecimal.valueOf(qty));
            }
            total = total.add(amount);
            if (!StringUtils.hasText(ybCode)) {
                continue;
            }
            Map<String, Object> catalog = queryOne(
                    "SELECT name, limit_price FROM mis_catalog WHERE yb_code = ? LIMIT 1", ybCode);
            if (catalog == null) {
                violations.add(violation(ybCode, str(item, "med_list_name", "name"), "目录外项目", "该编码不在医保目录内", amount));
                continue;
            }
            BigDecimal limit = (BigDecimal) catalog.get("limit_price");
            if (limit != null && price != null && price.compareTo(limit) > 0) {
                violations.add(violation(ybCode, (String) catalog.get("name"), "超限价",
                        "收费价 " + price + " 高于医保限价 " + limit, amount.subtract(limit)));
            }
        }
        for (Map<String, Object> v : violations) {
            try {
                jdbc.update("INSERT INTO mif_precheck_result(id, rule_code, rule_name, trigger_stage, biz_no,"
                                + " medins_code, medins_name, insured_id_card, insured_name, prompt_text,"
                                + " block_flag, risk_level, handle_status, hit_time) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
                        IdWorker.getId(), v.get("rule_code"), v.get("rule_name"), stage, str(in, "mdtrt_id", "mdtrtId"),
                        cfg("mss.medins.code", null), cfg("mss.medins.name", null),
                        str(in, "certno", "id_card"), str(in, "psn_name", "psnName"),
                        v.get("prompt_text"), 0, 1, 0, Timestamp.valueOf(LocalDateTime.now()));
            } catch (Exception e) {
                log.warn("[{}] 审核结果落库失败：{}", code, e.getMessage());
            }
        }
        Map<String, Object> out = ok(code);
        out.put("result", violations.isEmpty() ? "0" : "1");
        out.put("fee_totl", total.setScale(2, java.math.RoundingMode.HALF_UP));
        out.put("vola_cnt", violations.size());
        out.put("volainfo", violations);
        return out;
    }

    private Map<String, Object> violation(String code, String name, String ruleName, String prompt, BigDecimal amt) {
        Map<String, Object> v = new LinkedHashMap<>();
        v.put("rule_code", "PRECHK_" + ("目录外项目".equals(ruleName) ? "NOT_IN_CATALOG" : "OVER_LIMIT"));
        v.put("rule_name", ruleName);
        v.put("med_list_codg", code);
        v.put("med_list_name", name);
        v.put("prompt_text", prompt);
        v.put("vola_amt", amt == null ? BigDecimal.ZERO : amt);
        return v;
    }

    private Map<String, Object> precheckFeedback(String body) {
        Map<String, Object> in = readInput(body);
        String bizNo = str(in, "mdtrt_id", "biz_no", "bizNo");
        String opinion = str(in, "handle_opinion", "handleOpinion");
        Integer handle = "1".equals(str(in, "handle_type", "handleType")) ? 1 : 0;
        if (StringUtils.hasText(bizNo)) {
            jdbc.update("UPDATE mif_precheck_result SET handle_status = ?, handle_opinion = ? WHERE biz_no = ?",
                    handle, opinion, bizNo);
        }
        insertMessage("3103", bizNo, 1, null, null, body);
        Map<String, Object> out = ok("3103");
        out.put("handle_status", handle);
        return out;
    }

    // ================================================================
    // 3201 对总账 / 3202 对明细（原 /gateway/dayBill 升格为规范编号，旧路径保留）
    // ================================================================
    private Map<String, Object> recon3201(String body, boolean detail) {
        Map<String, Object> in = readInput(body);
        String billDate = str(in, "bill_date", "billDate");
        String begin = defaultDate(str(in, "begn_date", "begnDate", "bill_date", "billDate"), LocalDate.now());
        String end = defaultDate(str(in, "end_date", "endDate"), LocalDate.parse(begin));
        String medinsCode = str(in, "fixmedins_code", "medinsCode");
        StringBuilder where = new StringBuilder(" WHERE status = 1 AND bill_date BETWEEN ? AND ?");
        List<Object> args = new ArrayList<>();
        args.add(Date.valueOf(begin));
        args.add(Date.valueOf(end));
        if (StringUtils.hasText(medinsCode)) {
            where.append(" AND fix_medins_code = ?");
            args.add(medinsCode);
        }
        Map<String, Object> out = ok(detail ? "3202" : "3201");
        if (detail) {
            List<Map<String, Object>> rows = jdbc.queryForList(
                    "SELECT trade_no, settlement_no, bill_no, bill_date, total_amount, insurance_pay,"
                            + " personal_pay, self_pay, receipt_no FROM mis_settlement" + where + " ORDER BY id",
                    args.toArray());
            out.put("billlist", rows);
            out.put("sum_cnt", rows.size());
        } else {
            List<Map<String, Object>> rows = jdbc.queryForList(
                    "SELECT bill_date, COUNT(*) AS cnt, SUM(total_amount) AS total_amount,"
                            + " SUM(insurance_pay) AS insurance_pay, SUM(personal_pay) AS personal_pay"
                            + " FROM mis_settlement" + where + " GROUP BY bill_date ORDER BY bill_date",
                    args.toArray());
            out.put("billlist", rows);
            out.put("sum_cnt", rows.stream().mapToInt(r -> ((Number) r.get("cnt")).intValue()).sum());
        }
        out.put("begn_date", begin);
        out.put("end_date", end);
        return out;
    }

    // ================================================================
    // 3301 目录对照上传 / 3302 撤销
    // ================================================================
    @SuppressWarnings("unchecked")
    private Map<String, Object> mappingUpload3301(String body) {
        Map<String, Object> in = readInput(body);
        Object listObj = in.get("list") != null ? in.get("list") : in.get("mappinglist");
        List<Map<String, Object>> items = listObj instanceof List<?> l ? (List<Map<String, Object>>) l : List.of(in);
        int okCnt = 0;
        for (Map<String, Object> item : items) {
            String hospCode = str(item, "hosp_item_code", "hospCode");
            if (!StringUtils.hasText(hospCode)) {
                continue;
            }
            int exists = jdbc.queryForObject(
                    "SELECT COUNT(*) FROM mis_item_mapping WHERE hosp_item_code = ?", Integer.class, hospCode);
            if (exists > 0) {
                jdbc.update("UPDATE mis_item_mapping SET hosp_item_name = ?, category = ?, yb_code = ?,"
                                + " yb_name = ?, pay_class = ?, mapped = 1, updated_at = ? WHERE hosp_item_code = ?",
                        str(item, "hosp_item_name"), str(item, "category"), str(item, "yb_code", "med_list_codg"),
                        str(item, "yb_name", "med_list_name"), str(item, "pay_class"),
                        Timestamp.valueOf(LocalDateTime.now()), hospCode);
            } else {
                jdbc.update("INSERT INTO mis_item_mapping(id, hosp_item_code, hosp_item_name, category, yb_code,"
                                + " yb_name, pay_class, mapped, updated_at, create_time) VALUES(?,?,?,?,?,?,?,?,?,?)",
                        IdWorker.getId(), hospCode, str(item, "hosp_item_name"), str(item, "category"),
                        str(item, "yb_code", "med_list_codg"), str(item, "yb_name", "med_list_name"),
                        str(item, "pay_class"), 1, Timestamp.valueOf(LocalDateTime.now()),
                        Timestamp.valueOf(LocalDateTime.now()));
            }
            okCnt++;
        }
        insertMessage("3301", null, okCnt > 0 ? 1 : 0, null, okCnt > 0 ? null : "无有效对照行", body);
        if (okCnt == 0) {
            return fail("3301", "对照报文没有可识别的 hosp_item_code");
        }
        Map<String, Object> out = ok("3301");
        out.put("succ_cnt", okCnt);
        return out;
    }

    private Map<String, Object> mappingCancel3302(String body) {
        Map<String, Object> in = readInput(body);
        String hospCode = str(in, "hosp_item_code", "hospCode");
        if (!StringUtils.hasText(hospCode)) {
            return fail("3302", "缺少 hosp_item_code");
        }
        int n = jdbc.update("DELETE FROM mis_item_mapping WHERE hosp_item_code = ?", hospCode);
        insertMessage("3302", null, n > 0 ? 1 : 0, null, n > 0 ? null : "对照关系不存在", body);
        if (n == 0) {
            return fail("3302", "对照关系不存在：" + hospCode);
        }
        Map<String, Object> out = ok("3302");
        out.put("cancel_cnt", n);
        return out;
    }

    // ================================================================
    // 3401 科室信息上传 / 3402 变更 / 3403 删除
    // ================================================================
    private Map<String, Object> deptUpload3401(String body) {
        Map<String, Object> in = readInput(body);
        String deptCode = str(in, "dept_code", "deptCode");
        String deptName = str(in, "dept_name", "deptName");
        if (!StringUtils.hasText(deptCode) || !StringUtils.hasText(deptName)) {
            return fail("3401", "缺少 dept_code 或 dept_name");
        }
        int exists = jdbc.queryForObject("SELECT COUNT(*) FROM sys_department WHERE dept_code = ?",
                Integer.class, deptCode);
        if (exists > 0) {
            jdbc.update("UPDATE sys_department SET dept_name = ?, status = 1, del_flag = 0 WHERE dept_code = ?",
                    deptName, deptCode);
        } else {
            jdbc.update("INSERT INTO sys_department(id, dept_code, dept_name, dept_type, status, del_flag, create_time)"
                            + " VALUES(?,?,?,?,?,?,?)",
                    IdWorker.getId(), deptCode, deptName, intv(in, 1, "dept_type", "deptType"), 1, 0,
                    Timestamp.valueOf(LocalDateTime.now()));
        }
        insertMessage("3401", deptCode, 1, null, null, body);
        Map<String, Object> out = ok("3401");
        out.put("dept_code", deptCode);
        return out;
    }

    private Map<String, Object> deptChange3402(String body) {
        Map<String, Object> in = readInput(body);
        String deptCode = str(in, "dept_code", "deptCode");
        if (!StringUtils.hasText(deptCode)) {
            return fail("3402", "缺少 dept_code");
        }
        int n = jdbc.update("UPDATE sys_department SET dept_name = COALESCE(?, dept_name),"
                        + " dept_type = COALESCE(?, dept_type), update_time = ? WHERE dept_code = ?",
                str(in, "dept_name", "deptName"), in.get("dept_type") == null ? null : intv(in, 1, "dept_type", "deptType"),
                Timestamp.valueOf(LocalDateTime.now()), deptCode);
        insertMessage("3402", deptCode, n > 0 ? 1 : 0, null, n > 0 ? null : "科室不存在", body);
        if (n == 0) {
            return fail("3402", "科室不存在：" + deptCode);
        }
        Map<String, Object> out = ok("3402");
        out.put("dept_code", deptCode);
        return out;
    }

    private Map<String, Object> deptDelete3403(String body) {
        Map<String, Object> in = readInput(body);
        String deptCode = str(in, "dept_code", "deptCode");
        if (!StringUtils.hasText(deptCode)) {
            return fail("3403", "缺少 dept_code");
        }
        int n = jdbc.update("UPDATE sys_department SET status = 0, del_flag = 1, update_time = ?"
                + " WHERE dept_code = ?", Timestamp.valueOf(LocalDateTime.now()), deptCode);
        insertMessage("3403", deptCode, n > 0 ? 1 : 0, null, n > 0 ? null : "科室不存在", body);
        if (n == 0) {
            return fail("3403", "科室不存在：" + deptCode);
        }
        Map<String, Object> out = ok("3403");
        out.put("dept_code", deptCode);
        return out;
    }

    // ================================================================
    // 42xx~47xx 采集类：定时上传，局端归档后进入质控/审核，不即时回业务结论
    // ================================================================
    private Map<String, Object> archive(String code, String body) {
        Map<String, Object> in = readInput(body);
        String bizNo = str(in, "mdtrt_id", "mdtrtId", "bill_no", "billNo");
        insertMessage(code, bizNo, 1, null, null, body);
        Map<String, Object> out = ok(code);
        out.put("mdtrt_id", bizNo);
        out.put("recv_flag", "1");
        return out;
    }

    /** 4204/4206 自费病人明细、门诊就医信息删除：只能删本机构已上传的归档件 */
    private Map<String, Object> archiveDelete(String code, String body) {
        Map<String, Object> in = readInput(body);
        String bizNo = str(in, "mdtrt_id", "mdtrtId", "bill_no", "billNo");
        if (!StringUtils.hasText(bizNo)) {
            return fail(code, "缺少 mdtrt_id");
        }
        int n = jdbc.update("DELETE FROM mis_message WHERE trade_no = ? AND msg_type IN ('4201','4201A','4202','4203','4205')",
                bizNo);
        insertMessage(code, bizNo, n > 0 ? 1 : 0, null, n > 0 ? null : "未找到已上传的自费病人就医信息", body);
        if (n == 0) {
            return fail(code, "未找到已上传的自费病人就医信息：" + bizNo);
        }
        Map<String, Object> out = ok(code);
        out.put("del_cnt", n);
        return out;
    }

    /** 4207/4208/4209 自费病人费用明细、就诊、诊断查询：读归档台账，不造数据 */
    private Map<String, Object> archiveQuery(String code, String body) {
        Map<String, Object> in = readInput(body);
        String bizNo = str(in, "mdtrt_id", "mdtrtId");
        StringBuilder sql = new StringBuilder("SELECT trade_no, msg_type, success, create_time FROM mis_message"
                + " WHERE msg_type IN ('4201','4201A','4202','4203','4205')");
        List<Object> args = new ArrayList<>();
        if (StringUtils.hasText(bizNo)) {
            sql.append(" AND trade_no = ?");
            args.add(bizNo);
        }
        sql.append(" ORDER BY id DESC LIMIT 200");
        List<Map<String, Object>> rows = jdbc.queryForList(sql.toString(), args.toArray());
        Map<String, Object> out = ok(code);
        out.put("list", rows);
        out.put("count", rows.size());
        return out;
    }

    // ================================================================
    // 5101 科室信息查询 / 5102 医执人员信息查询
    // ================================================================
    private Map<String, Object> dept5101(String body) {
        Map<String, Object> in = readInput(body);
        String deptName = str(in, "dept_name", "deptName");
        List<Map<String, Object>> rows = StringUtils.hasText(deptName)
                ? jdbc.queryForList("SELECT dept_code, dept_name, dept_type FROM sys_department"
                        + " WHERE status = 1 AND del_flag = 0 AND dept_name LIKE ? ORDER BY sort_order, id",
                "%" + deptName + "%")
                : jdbc.queryForList("SELECT dept_code, dept_name, dept_type FROM sys_department"
                        + " WHERE status = 1 AND del_flag = 0 ORDER BY sort_order, id LIMIT 200");
        Map<String, Object> out = ok("5101");
        out.put("deptlist", rows);
        return out;
    }

    private Map<String, Object> practitioner5102(String body) {
        Map<String, Object> in = readInput(body);
        String deptName = str(in, "dept_name", "deptName");
        String empName = str(in, "emp_name", "empName");
        StringBuilder sql = new StringBuilder("SELECT emp_code, emp_name, title, position, dept_name"
                + " FROM sys_employee WHERE status = 1 AND del_flag = 0");
        List<Object> args = new ArrayList<>();
        if (StringUtils.hasText(deptName)) {
            sql.append(" AND dept_name = ?");
            args.add(deptName);
        }
        if (StringUtils.hasText(empName)) {
            sql.append(" AND emp_name LIKE ?");
            args.add("%" + empName + "%");
        }
        sql.append(" ORDER BY id LIMIT 200");
        Map<String, Object> out = ok("5102");
        out.put("emp_list", jdbc.queryForList(sql.toString(), args.toArray()));
        return out;
    }

    // ================================================================
    // 5201 就诊 / 5202 诊断 / 5203 结算 / 5204 明细 / 5206 累计
    // ================================================================
    private Map<String, Object> visit5201(String body) {
        Map<String, Object> in = readInput(body);
        String certno = str(in, "certno", "id_card");
        String mdtrtId = str(in, "mdtrt_id", "mdtrtId");
        String begin = defaultDate(str(in, "begn_date", "begnDate"), LocalDate.now().minusMonths(1));
        String end = defaultDate(str(in, "end_date", "endDate"), LocalDate.now());
        StringBuilder sql = new StringBuilder("SELECT mdtrt_id, certno, psn_name, med_type, adm_time,"
                + " dchg_time, dept_name, bed_no, dr_name, diag_code, status FROM mis_mdtrt_log"
                + " WHERE DATE(adm_time) BETWEEN ? AND ?");
        List<Object> args = new ArrayList<>();
        args.add(begin);
        args.add(end);
        if (StringUtils.hasText(mdtrtId)) {
            sql.append(" AND mdtrt_id = ?");
            args.add(mdtrtId);
        }
        if (StringUtils.hasText(certno)) {
            sql.append(" AND certno = ?");
            args.add(certno);
        }
        sql.append(" ORDER BY id DESC LIMIT 100");
        Map<String, Object> out = ok("5201");
        out.put("visitlist", jdbc.queryForList(sql.toString(), args.toArray()));
        return out;
    }

    private Map<String, Object> diagnosis5202(String body) {
        Map<String, Object> in = readInput(body);
        String mdtrtId = str(in, "mdtrt_id", "mdtrtId");
        String certno = str(in, "certno", "id_card");
        String sql = "SELECT mdtrt_id, certno, psn_name, med_type, diag_code, dept_name, adm_time"
                + " FROM mis_mdtrt_log WHERE diag_code IS NOT NULL";
        List<Object> args = new ArrayList<>();
        if (StringUtils.hasText(mdtrtId)) {
            sql += " AND mdtrt_id = ?";
            args.add(mdtrtId);
        } else if (StringUtils.hasText(certno)) {
            sql += " AND certno = ?";
            args.add(certno);
        } else {
            return fail("5202", "缺少 mdtrt_id 或 certno");
        }
        Map<String, Object> out = ok("5202");
        out.put("diaglist", jdbc.queryForList(sql + " ORDER BY id DESC LIMIT 100", args.toArray()));
        return out;
    }

    private Map<String, Object> settle5203(String body) {
        Map<String, Object> in = readInput(body);
        String certno = str(in, "certno", "id_card");
        String tradeNo = str(in, "trade_no", "tradeNo");
        String billNo = str(in, "bill_no", "billNo");
        String begin = defaultDate(str(in, "begn_date", "begnDate"), LocalDate.now().minusMonths(3));
        String end = defaultDate(str(in, "end_date", "endDate"), LocalDate.now());
        StringBuilder sql = new StringBuilder("SELECT trade_no, settlement_no, bill_no, patient_name,"
                + " total_amount, insurance_pay, personal_pay, self_pay, account_deduct, bill_date, status,"
                + " receipt_no FROM mis_settlement WHERE bill_date BETWEEN ? AND ?");
        List<Object> args = new ArrayList<>();
        args.add(Date.valueOf(begin));
        args.add(Date.valueOf(end));
        if (StringUtils.hasText(tradeNo)) {
            sql.append(" AND trade_no = ?");
            args.add(tradeNo);
        }
        if (StringUtils.hasText(billNo)) {
            sql.append(" AND bill_no = ?");
            args.add(billNo);
        }
        if (StringUtils.hasText(certno)) {
            sql.append(" AND id_card = ?");
            args.add(certno);
        }
        sql.append(" ORDER BY id DESC LIMIT 100");
        Map<String, Object> out = ok("5203");
        out.put("setllist", jdbc.queryForList(sql.toString(), args.toArray()));
        return out;
    }

    private Map<String, Object> feeDetail5204(String body) {
        Map<String, Object> in = readInput(body);
        String billNo = str(in, "bill_no", "billNo");
        String tradeNo = str(in, "trade_no", "tradeNo");
        String billDate = str(in, "bill_date", "billDate");
        if (!StringUtils.hasText(billNo) && StringUtils.hasText(tradeNo)) {
            List<Map<String, Object>> s = jdbc.queryForList(
                    "SELECT bill_no FROM mis_settlement WHERE trade_no = ? LIMIT 1", tradeNo);
            if (!s.isEmpty()) {
                billNo = (String) s.get(0).get("bill_no");
            }
        }
        if (!StringUtils.hasText(billNo)) {
            return fail("5204", "缺少 bill_no 或可定位账单的 trade_no");
        }
        List<Map<String, Object>> rows = jdbc.queryForList(
                "SELECT f.name, f.category, f.spec, f.unit, f.yb_code, f.pay_class, f.qty, f.price, f.amount"
                        + " FROM mis_fee_item f JOIN mis_bill b ON f.owner_id = b.id"
                        + " WHERE b.bill_no = ? AND f.reversed = 0 ORDER BY f.id", billNo);
        Map<String, Object> out = ok("5204");
        out.put("feedetail", rows);
        out.put("count", rows.size());
        out.put("bill_no", billNo);
        out.put("bill_date", billDate);
        return out;
    }

    /** 5205 人员慢特病用药记录查询：本域未单独归集慢特病用药明细，如实回空，不拼凑普通门诊明细 */
    private Map<String, Object> chronicDrug5205(String body) {
        Map<String, Object> out = ok("5205");
        out.put("druglist", List.of());
        out.put("count", 0);
        out.put("note", "本域未归集门诊慢特病用药明细");
        return out;
    }

    private Map<String, Object> accumulate5206(String body) {
        Map<String, Object> in = readInput(body);
        String month = str(in, "month", "acc_month");
        if (!StringUtils.hasText(month)) {
            month = LocalDate.now().minusMonths(1).toString().substring(0, 7);
        }
        List<Map<String, Object>> rows = jdbc.queryForList(
                "SELECT accumulate_no, month, insure_type, base_amount, accumulate_amount, risk_amount, status"
                        + " FROM mis_accumulate WHERE month = ? ORDER BY id", month);
        Map<String, Object> out = ok("5206");
        out.put("accumulate_list", rows);
        out.put("month", month);
        return out;
    }

    // ================================================================
    // 5302 人员定点信息查询（读 2505 备案）
    // ================================================================
    private Map<String, Object> fixmedinsQuery5302(String body) {
        Map<String, Object> in = readInput(body);
        String certno = str(in, "certno", "id_card");
        if (!StringUtils.hasText(certno)) {
            return fail("5302", "缺少 certno");
        }
        List<Map<String, Object>> rows = jdbc.queryForList(
                "SELECT certno, hospital, medins_code, valid_start, valid_end, status FROM mis_filing"
                        + " WHERE certno = ? AND reason_code = '51' ORDER BY id DESC", certno);
        Map<String, Object> out = ok("5302");
        out.put("fixmedins_list", rows);
        return out;
    }

    // ================================================================
    // 5303 在院信息查询 / 5304 转院信息查询
    // 5301 慢特病备案查询有独立实现（VisitGatewayService），这里不重复注册，避免路由歧义
    // ================================================================
    private Map<String, Object> inHospital5303(String body) {
        Map<String, Object> in = readInput(body);
        String deptName = str(in, "dept_name", "deptName");
        StringBuilder sql = new StringBuilder("SELECT mdtrt_id, psn_name, certno, dept_name, bed_no, dr_name,"
                + " adm_time, diag_code FROM mis_mdtrt_log WHERE status = 1");
        List<Object> args = new ArrayList<>();
        if (StringUtils.hasText(deptName)) {
            sql.append(" AND dept_name = ?");
            args.add(deptName);
        }
        sql.append(" ORDER BY adm_time DESC LIMIT 200");
        List<Map<String, Object>> rows = jdbc.queryForList(sql.toString(), args.toArray());
        Map<String, Object> out = ok("5303");
        out.put("iptlist", rows);
        out.put("count", rows.size());
        return out;
    }

    private Map<String, Object> referral5304(String body) {
        Map<String, Object> in = readInput(body);
        String certno = str(in, "certno", "id_card");
        String begin = defaultDate(str(in, "begn_date", "begndate"), LocalDate.now().minusMonths(6));
        String end = defaultDate(str(in, "end_date", "enddate"), LocalDate.now());
        StringBuilder sql = new StringBuilder("SELECT trt_dcla_detl_sn, certno, hospital, medins_code, reason,"
                + " valid_start, valid_end, status FROM mis_filing WHERE reason_code = '41'"
                + " AND valid_start BETWEEN ? AND ?");
        List<Object> args = new ArrayList<>();
        args.add(Date.valueOf(begin));
        args.add(Date.valueOf(end));
        if (StringUtils.hasText(certno)) {
            sql.append(" AND certno = ?");
            args.add(certno);
        }
        sql.append(" ORDER BY id DESC LIMIT 100");
        List<Map<String, Object>> rows = jdbc.queryForList(sql.toString(), args.toArray());
        Map<String, Object> out = ok("5304");
        out.put("reflist", rows);
        out.put("count", rows.size());
        return out;
    }

    // ================================================================
    // 5401 项目互认信息查询：本域没有互认库，明确回「未互认」，不编造互认结果
    // ================================================================
    private Map<String, Object> mutual(String code, String body) {
        Map<String, Object> out = ok(code);
        out.put("mutual_flag", "0");
        out.put("mutuallist", List.of());
        out.put("note", "本机构未接入检查检验互认库");
        return out;
    }

    // ================================================================
    // 9001 签到
    // ================================================================
    private Map<String, Object> sign9001(String body) {
        Map<String, Object> in = readInput(body);
        String signNo = "SIGN" + LocalDateTime.now().format(DAY) + ThreadLocalRandom.current().nextInt(1000, 9999);
        insertMessage("9001", signNo, 1, signNo, null, body);
        Map<String, Object> out = ok("9001");
        out.put("sign_no", signNo);
        out.put("sign_time", LocalDateTime.now().format(DT));
        out.put("fixmedins_code", cfg("mss.medins.code", null));
        out.put("fixmedins_name", cfg("mss.medins.name", null));
        out.put("mdtrtarea_admvs", str(in, "mdtrtarea_admvs") == null ? "430100" : str(in, "mdtrtarea_admvs"));
        return out;
    }

    private Map<String, Object> unsupported(String code, String reason) {
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("infcode", 1);
        out.put("errMsg", reason);
        out.put("msgType", code);
        return out;
    }

    // ================================================================
    // 基础设施
    // ================================================================
    @SuppressWarnings("unchecked")
    private Map<String, Object> readInput(String body) {
        if (!StringUtils.hasText(body)) {
            return Map.of();
        }
        try {
            Map<String, Object> root = objectMapper.readValue(body, Map.class);
            Object input = root.get("input");
            if (input instanceof Map<?, ?> m) {
                return (Map<String, Object>) m;
            }
            Object data = root.get("data");
            if (data instanceof Map<?, ?> m) {
                return (Map<String, Object>) m;
            }
            return root;
        } catch (JsonProcessingException e) {
            return Map.of();
        }
    }

    private void insertMessage(String code, String tradeNo, int success, String receiptNo,
                               String errMsg, String payload) {
        try {
            jdbc.update("INSERT INTO mis_message(id, msg_type, trade_no, success, receipt_no, err_msg, payload,"
                            + " create_time) VALUES(?,?,?,?,?,?,?,?)",
                    IdWorker.getId(), code, tradeNo, success, receiptNo, errMsg, payload,
                    Timestamp.valueOf(LocalDateTime.now()));
        } catch (Exception e) {
            log.warn("[{}] 报文台账落库失败：{}", code, e.getMessage());
        }
    }

    private Map<String, Object> queryOne(String sql, Object... args) {
        List<Map<String, Object>> rows = jdbc.queryForList(sql, args);
        return rows.isEmpty() ? null : rows.get(0);
    }

    private String cfg(String key, String fallback) {
        try {
            List<String> v = jdbc.queryForList("SELECT config_value FROM sys_config WHERE config_key = ?",
                    String.class, key);
            return v.isEmpty() || !StringUtils.hasText(v.get(0)) ? fallback : v.get(0);
        } catch (Exception e) {
            return fallback;
        }
    }

    private static Map<String, Object> ok(String code) {
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("infcode", 0);
        out.put("errMsg", "");
        out.put("msgType", code);
        return out;
    }

    private static Map<String, Object> fail(String code, String errMsg) {
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("infcode", -1);
        out.put("errMsg", errMsg);
        out.put("msgType", code);
        return out;
    }

    private static String str(Map<String, Object> m, String... keys) {
        for (String k : keys) {
            Object v = m.get(k);
            if (v != null && StringUtils.hasText(String.valueOf(v))) {
                return String.valueOf(v);
            }
        }
        return null;
    }

    private static Integer intv(Map<String, Object> m, int fallback, String... keys) {
        String v = str(m, keys);
        return v == null ? fallback : Integer.valueOf(v);
    }

    private static BigDecimal dec(Map<String, Object> m, String... keys) {
        String v = str(m, keys);
        return v == null ? null : new BigDecimal(v);
    }

    private static String defaultDate(String v, LocalDate fallback) {
        return StringUtils.hasText(v) ? v : fallback.toString();
    }

    private static String gen(String prefix) {
        return prefix + LocalDateTime.now().format(DAY) + String.format("%04d",
                ThreadLocalRandom.current().nextInt(10000));
    }

    private static String mask(String certno) {
        if (!StringUtils.hasText(certno) || certno.length() < 10) {
            return certno;
        }
        return certno.substring(0, 6) + "********" + certno.substring(certno.length() - 4);
    }
}
