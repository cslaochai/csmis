package com.mis.agent.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.mis.common.base.PageVO;
import com.mis.common.config.MisProperties;
import com.mis.agent.dto.CancelSettlementDTO;
import com.mis.agent.dto.UploadSettlementDTO;
import com.mis.agent.support.PayloadUnpacker;
import com.mis.settle.engine.PolicyEngine;
import com.mis.settle.mapper.DrgSettleMapper;
import com.mis.settle.service.DrgSettleService;
import com.mis.settle.vo.DrgSettleVO;
import com.mis.domain.entity.MisInsuredPerson;
import com.mis.domain.service.SettleListQualityChecker;
import com.mis.domain.vo.QualityCheckSummary;
import com.mis.settle.entity.MisMessage;
import com.mis.settle.entity.MisSettleList;
import com.mis.domain.entity.MisSettlement;
import com.mis.domain.mapper.MisInsuredPersonMapper;
import com.mis.settle.mapper.MisMessageMapper;
import com.mis.settle.mapper.MisSettleListMapper;
import com.mis.domain.mapper.MisSettlementMapper;
import com.mis.agent.service.SettlementGatewayService;
import com.mis.agent.vo.DayBillItemVO;
import com.mis.agent.vo.ReceiptVO;
import com.mis.settle.vo.SettlementVO;
import org.springframework.beans.BeanUtils;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

@Service
@lombok.extern.slf4j.Slf4j
public class SettlementGatewayServiceImpl implements SettlementGatewayService {

    private static final DateTimeFormatter DT = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");
    private static final DateTimeFormatter DAY = DateTimeFormatter.ofPattern("yyyyMMdd");

    private final MisSettlementMapper settlementMapper;
    private final MisMessageMapper messageMapper;
    private final MisInsuredPersonMapper personMapper;
    private final MisSettleListMapper settleListMapper;
    private final PolicyEngine policyEngine;
    private final MisProperties properties;
    private final ObjectMapper objectMapper;
    private final JdbcTemplate jdbcTemplate;
    /**
     * DRG 核定：4101 清单上传后由医保端自己分组、自己算钱，回执把组码与金额带回医院。
     * 这一步是「医保结算经办机构」的本职——不通它，上传清单就只是留档，永远不产生病组应付。
     */
    private final DrgSettleService drgSettleService;
    private final DrgSettleMapper drgSettleMapper;
    /**
     * 清单质控：4101 受理后同步执行，把「事中审核」落在上传关口。
     * 接口在共享层（mis-core-domain），实现由 mis-ms-supervise 提供，agent 不直连基金监管模块。
     */
    private final SettleListQualityChecker settleListQualityChecker;

    public SettlementGatewayServiceImpl(MisSettlementMapper settlementMapper,
                                        MisMessageMapper messageMapper,
                                        MisInsuredPersonMapper personMapper,
                                        MisSettleListMapper settleListMapper,
                                        PolicyEngine policyEngine,
                                        MisProperties properties,
                                        ObjectMapper objectMapper,
                                        JdbcTemplate jdbcTemplate,
                                        DrgSettleService drgSettleService,
                                        DrgSettleMapper drgSettleMapper,
                                        SettleListQualityChecker settleListQualityChecker) {
        this.settlementMapper = settlementMapper;
        this.messageMapper = messageMapper;
        this.personMapper = personMapper;
        this.settleListMapper = settleListMapper;
        this.policyEngine = policyEngine;
        this.properties = properties;
        this.objectMapper = objectMapper;
        this.jdbcTemplate = jdbcTemplate;
        this.drgSettleService = drgSettleService;
        this.drgSettleMapper = drgSettleMapper;
        this.settleListQualityChecker = settleListQualityChecker;
    }

    @Override
    public ReceiptVO receive4101Raw(String body) {
        try {
            UploadSettlementDTO dto = PayloadUnpacker.bind(body, UploadSettlementDTO.class);
            return receive4101(dto, body);
        } catch (Exception e) {
            return parseFail("4101", e);
        }
    }

    @Override
    public ReceiptVO modify4102Raw(String body) {
        try {
            CancelSettlementDTO dto = PayloadUnpacker.bind(body, CancelSettlementDTO.class);
            return modify4102(dto, body);
        } catch (Exception e) {
            return parseFail("4102", e);
        }
    }

    private ReceiptVO parseFail(String msgType, Exception e) {
        ReceiptVO vo = new ReceiptVO();
        vo.setInfcode(-1);
        vo.setMsgType(msgType);
        vo.setErrMsg("报文格式错误，解析失败：" + e.getMessage());
        return vo;
    }

    @Override
    public ReceiptVO receive4101(UploadSettlementDTO dto, String rawPayload) {
        String replyTime = LocalDateTime.now().format(DT);
        String settlementNo = dto.getSettlementNo();
        BigDecimal total = dto.getFees() == null ? null : dto.getFees().getTotal();

        // 1) 报文合法性校验（与原 mock 前置机同口径）
        if (!StringUtils.hasText(settlementNo)) {
            return fail("4101 报文缺少结算清单号 settlementNo", dto, replyTime, rawPayload);
        }
        if (total == null || total.compareTo(BigDecimal.ZERO) <= 0) {
            return fail("总费用必须大于 0，实际: " + (dto.getFees() == null ? "null" : dto.getFees().getTotal()),
                    dto, replyTime, rawPayload);
        }

        // 2) 幂等：同一 tradeNo 已成功接收过，直接回原回执
        MisSettlement exist = byTradeNo(dto.getTradeNo());
        if (exist != null) {
            return successReceipt(dto, exist.getReceiptNo(), settlementNo, exist.getPoolConfirm(),
                    "重复上传，已按原回执幂等返回", replyTime);
        }

        // 2.5) 同一结算清单号已在本平台落过单。mis_settlement 上 settlement_no 是唯一键，
        //      若不做这层判断，撤销后重报会直接撞唯一约束抛成 500（联调实测就是这么失败的）。
        //      真实业务里「撤销报盘 → 修正后重报」是标准流程，必须能受理：
        //        · 原单已撤销（status=2）→ 在原单上恢复受理，换新流水号与回执号，清掉撤销时间
        //        · 原单仍在保（status=1）→ 同单不同流水的重复上报，明确业务拒绝
        MisSettlement existByNo = bySettlementNo(settlementNo);
        boolean revived = false;
        if (existByNo != null) {
            if (existByNo.getStatus() != null && existByNo.getStatus() == 2) {
                revived = true;
            } else {
                return fail("结算清单号 " + settlementNo + " 已存在有效结算单（流水 "
                        + existByNo.getTradeNo() + "），请先撤销该笔再重新报盘",
                        dto, replyTime, rawPayload);
            }
        }

        // 3) 参保校验（非阻断告警）
        String warn = null;
        String idCard = dto.getPatient() == null ? null : dto.getPatient().getIdCard();
        String insuranceType = dto.getPatient() == null ? null : dto.getPatient().getInsuranceType();
        String encounterType = dto.getVisit() == null ? null : dto.getVisit().getEncounterType();
        if (StringUtils.hasText(idCard)) {
            MisInsuredPerson person = personMapper.selectOne(new LambdaQueryWrapper<MisInsuredPerson>()
                    .eq(MisInsuredPerson::getIdCard, idCard).last("limit 1"));
            if (person == null) {
                warn = "参保人未在本统筹区登记，按报文中险种兜底接收";
            } else if (person.getPersonStatus() != null && person.getPersonStatus() == 0) {
                warn = "参保人当前为停保状态，已标记告警（演示不阻断）";
            }
        }

        // 4) 平台独立核定统筹
        BigDecimal poolConfirm = policyEngine.confirmPool(insuranceType, encounterType, total);

        // 5) 落平台侧结算单（撤销后重报则在原单上恢复受理，不另起一行撞唯一键）
        MisSettlement s = revived ? existByNo : new MisSettlement();
        s.setTradeNo(dto.getTradeNo());
        s.setSettlementNo(settlementNo);
        s.setFixMedinsCode(StringUtils.hasText(dto.getFixMedinsCode())
                ? dto.getFixMedinsCode() : properties.getMedins().getCode());
        s.setBillNo(dto.getVisit() == null ? null : dto.getVisit().getBillNo());
        s.setEncounterType(encounterType);
        s.setPatientName(dto.getPatient() == null ? null : dto.getPatient().getPatientName());
        s.setIdCard(idCard);
        s.setInsuranceNo(dto.getPatient() == null ? null : dto.getPatient().getInsuranceNo());
        s.setInsuranceType(insuranceType);
        s.setTotalAmount(scale(total));
        s.setInsurancePay(dto.getFund() == null || dto.getFund().getInsurancePay() == null
                ? BigDecimal.ZERO : scale(dto.getFund().getInsurancePay()));
        s.setPersonalPay(dto.getFund() == null || dto.getFund().getPersonalPay() == null
                ? BigDecimal.ZERO : scale(dto.getFund().getPersonalPay()));
        s.setSelfPay(dto.getFund() == null || dto.getFund().getSelfPay() == null
                ? BigDecimal.ZERO : scale(dto.getFund().getSelfPay()));
        s.setPoolConfirm(poolConfirm);
        s.setStatus(1);
        s.setBillDate(LocalDate.now());
        s.setWarnMsg(warn);
        s.setRawPayload(rawPayload);
        if (revived) {
            // 复活的单必须是"在保"状态：cancelTime 置空让 MyBatis-Plus 忽略该字段，
            // 再由 wrapper 显式写 NULL —— 否则对象里带的旧撤销时间会被 update 原样写回去。
            s.setCancelTime(null);
            settlementMapper.update(s, new LambdaUpdateWrapper<MisSettlement>()
                    .eq(MisSettlement::getId, s.getId())
                    .set(MisSettlement::getCancelTime, null));
        } else {
            settlementMapper.insert(s);
        }

        String receiptNo = "YBZ" + LocalDate.now().format(DAY) + String.format("%06d", s.getId())
                + (revived ? "R" : "");
        s.setReceiptNo(receiptNo);
        settlementMapper.updateById(s);

        // 5.5) 4101 就是「结算清单上传」：同一次报盘必须同时落清单表，
        //      否则台账与清单永远只有一侧，月末对账必然全量不平。
        MisSettleList list = upsertSettleList(s, dto);

        // 5.6) 清单明细与 DRG 核定：先落诊断/手术（分组事实），再由医保端自己分组算钱。
        //      分组失败不影响受理（清单已经收下），结果以 grouped=false + 说明回执带回。
        DrgSettleVO drg = null;
        if (list != null) {
            saveListDetails(list, dto);
            try {
                drg = drgSettleService.settle(settlementNo);
            } catch (RuntimeException e) {
                log.error("[4101] 清单 {} DRG 核定失败：{}", settlementNo, e.getMessage(), e);
            }
        }

        // 6) 报文台账
        saveMessage("4101", dto.getTradeNo(), null, 1, receiptNo, null, rawPayload);

        // 6.5) 事中审核：清单受理后立即执行质控，命中留痕 + 回写清单质控状态 + 结论随回执带回。
        //      不因质控异常拒收报文（4101 的国标语义是「受理」），明确违规在结算拨付环节扣减，
        //      与「事中审核 → 结算时拒付」的政策口径一致；医院据此整改后重报即可覆盖。
        QualityCheckSummary quality = null;
        if (list != null) {
            try {
                quality = settleListQualityChecker.checkByBillNo(s.getBillNo(), settlementNo);
            } catch (RuntimeException e) {
                log.error("[4101] 清单 {} 质控执行失败：{}", settlementNo, e.getMessage(), e);
            }
        }

        ReceiptVO receipt = successReceipt(dto, receiptNo, settlementNo, poolConfirm,
                (revived
                        ? "撤销后重新报盘，已在原结算单上恢复受理（回执号重出）"
                        : "医保结算经办平台已接收结算信息（模拟医保局核心系统回执）")
                        + (warn == null ? "" : "；告警：" + warn),
                replyTime);
        fillDrg(receipt, drg);
        fillQuality(receipt, quality);
        return receipt;
    }

    /**
     * 把清单质控结论挂到回执：医院端据此提示编码员/收费员整改，并作为重报依赖。
     */
    private void fillQuality(ReceiptVO receipt, QualityCheckSummary quality) {
        if (quality == null) {
            receipt.setQualityChecked(false);
            receipt.setQualityNote("清单质控未执行（内部异常，详见平台日志）");
            return;
        }
        receipt.setQualityChecked(quality.isChecked());
        receipt.setQualityHitCount(quality.getHitCount());
        receipt.setQualitySeriousCount(quality.getSeriousCount());
        receipt.setQualityInvolveAmount(quality.getInvolveAmount());
        receipt.setQualityDeductAmount(quality.getDeductAmount());
        receipt.setQualityHits(quality.getHits());
        if (!quality.isChecked()) {
            receipt.setQualityNote("清单质控未执行：" + quality.getReason());
        } else if (quality.getHitCount() == 0) {
            receipt.setQualityNote("清单质控通过，未发现违规");
        } else {
            receipt.setQualityNote("清单质控命中 " + quality.getHitCount() + " 条（严重 "
                    + quality.getSeriousCount() + " 条），涉及 " + quality.getInvolveAmount()
                    + " 元，建议扣减 " + quality.getDeductAmount()
                    + " 元；严重项请整改后重报，或按月度结算扣减处理");
        }
    }

    /**
     * 把 DRG 核定结果挂到回执上：医院端据此写回「医保核定」金额，与院内预判并列比对。
     */
    private void fillDrg(ReceiptVO receipt, DrgSettleVO drg) {
        if (drg == null) {
            return;
        }
        receipt.setDrgCode(drg.getDrgCode());
        receipt.setDrgName(drg.getDrgName());
        receipt.setGrouperVersion(drg.getGrouperVersion());
        receipt.setWeight(drg.getWeight());
        receipt.setRate(drg.getRate());
        receipt.setCoefficient(drg.getCoefficient());
        receipt.setStandardAmount(drg.getStandardAmount());
        receipt.setPayAmount(drg.getPayAmount());
        receipt.setProfitLoss(drg.getProfitLoss());
        receipt.setGroupNote(drg.getRuleNote());
        receipt.setSettleNote(drg.getSettleNote());
    }

    /**
     * 落清单诊断与手术：这是医保端分组的唯一事实来源。
     *
     * <p>重报按清单号覆盖（先删后插）：上一版多出来的诊断若残留，同一份病案会分到别的组，
     * 回执金额跟着漂移，事后没人能说清为什么变。
     */
    private void saveListDetails(MisSettleList list, UploadSettlementDTO dto) {
        drgSettleMapper.clearDiags(list.getId());
        drgSettleMapper.clearOpers(list.getId());
        if (dto.getDiags() != null) {
            for (UploadSettlementDTO.Diag diag : dto.getDiags()) {
                if (!StringUtils.hasText(diag.getDiagCode())) {
                    continue;
                }
                drgSettleMapper.insertDiag(list.getId(), list.getListNo(),
                        StringUtils.hasText(diag.getDiagType()) ? diag.getDiagType() : "2",
                        diag.getDiagCode(), diag.getDiagName(), diag.getAdmitCondition());
            }
        }
        if (dto.getOpers() != null) {
            for (UploadSettlementDTO.Oper oper : dto.getOpers()) {
                if (!StringUtils.hasText(oper.getOperCode())) {
                    continue;
                }
                drgSettleMapper.insertOper(list.getId(), list.getListNo(),
                        oper.getOperSeq() == null ? 1 : oper.getOperSeq(),
                        oper.getOperCode(), oper.getOperName(), parseDate(oper.getOperDate()));
            }
        }
    }

    /** 手术日期容错：报文可能给 yyyy-MM-dd，也可能给空串，解析不了就当没填 */
    private static LocalDate parseDate(String text) {
        if (!StringUtils.hasText(text) || text.length() < 10) {
            return null;
        }
        try {
            return LocalDate.parse(text.substring(0, 10));
        } catch (RuntimeException e) {
            return null;
        }
    }

    /**
     * 4101 落清单：清单号取报文里的结算清单号（机构生成），账单号与台账同键，
     * 供月末对账按账单号逐笔配对。同一清单号重复上传按版本覆盖，幂等。
     */
    private MisSettleList upsertSettleList(MisSettlement s, UploadSettlementDTO dto) {
        if (!StringUtils.hasText(s.getSettlementNo())) {
            return null;
        }
        MisSettleList list = settleListMapper.selectOne(new LambdaQueryWrapper<MisSettleList>()
                .eq(MisSettleList::getListNo, s.getSettlementNo())
                .orderByDesc(MisSettleList::getId).last("limit 1"));
        boolean isNew = list == null;
        if (isNew) {
            list = new MisSettleList();
            list.setListNo(s.getSettlementNo());
        }
        list.setBillNo(s.getBillNo());
        list.setMedinsCode(s.getFixMedinsCode());
        list.setMedinsName(properties.getMedins().getName());
        list.setPatientName(s.getPatientName());
        list.setIdCardMask(maskIdCard(s.getIdCard()));
        list.setInsuranceType(s.getInsuranceType());
        list.setEncounterType(s.getEncounterType());
        list.setItemCount(dto.getItems() == null ? 0 : dto.getItems().size());
        list.setTotalAmount(s.getTotalAmount());
        list.setInsurancePay(s.getInsurancePay());
        list.setListVersion("1.0");
        list.setUploadBatchNo("PC" + LocalDate.now().format(DAY));
        list.setCheckStatus(list.getCheckStatus() == null ? 0 : list.getCheckStatus());
        list.setUploadTime(LocalDateTime.now());
        if (isNew) {
            settleListMapper.insert(list);
        } else {
            settleListMapper.updateById(list);
        }
        return list;
    }

    /** 身份证掩码：前 6 后 4，中间固定 8 位星号 */
    private static String maskIdCard(String idCard) {
        if (!StringUtils.hasText(idCard) || idCard.length() < 10) {
            return idCard;
        }
        return idCard.substring(0, 6) + "********" + idCard.substring(idCard.length() - 4);
    }

    @Override
    public ReceiptVO modify4102(CancelSettlementDTO dto, String rawPayload) {
        String replyTime = LocalDateTime.now().format(DT);
        if (!StringUtils.hasText(dto.getOrigTradeNo())) {
            return failCancel("4102 清单状态修改缺少原清单流水 origTradeNo", dto, replyTime, rawPayload);
        }

        MisSettlement original = settlementMapper.selectOne(new LambdaQueryWrapper<MisSettlement>()
                .eq(MisSettlement::getTradeNo, dto.getOrigTradeNo())
                .orderByDesc(MisSettlement::getId).last("limit 1"));
        if (original == null) {
            return failCancel("原上传流水不存在：" + dto.getOrigTradeNo(), dto, replyTime, rawPayload);
        }

        // 已撤销：幂等成功
        if (original.getStatus() != null && original.getStatus() == 2) {
            return successReceipt4102(dto, original.getReceiptNo(), "原清单已撤回，幂等返回", replyTime);
        }

        original.setStatus(2);
        original.setCancelTime(LocalDateTime.now());
        settlementMapper.updateById(original);

        // 4102 撤回连带作废清单：否则台账撤了、清单还在，对账会一直挂着「台账已撤回」
        if (StringUtils.hasText(original.getSettlementNo())) {
            MisSettleList list = settleListMapper.selectOne(new LambdaQueryWrapper<MisSettleList>()
                    .eq(MisSettleList::getListNo, original.getSettlementNo())
                    .ne(MisSettleList::getCheckStatus, 3)
                    .orderByDesc(MisSettleList::getId).last("limit 1"));
            if (list != null) {
                list.setCheckStatus(3);
                settleListMapper.updateById(list);
            }
        }

        // 冲正退个账：2301 实时结算扣过的个账必须原额退回参保人余额，否则撤销后患者的钱凭空消失。
        // 4101 报盘单 account_deduct=0，天然跳过。
        refundAccountOnRevoke(original);

        saveMessage("4102", dto.getTradeNo(), dto.getOrigTradeNo(), 1, original.getReceiptNo(), null, rawPayload);
        return successReceipt4102(dto, original.getReceiptNo(), "医保结算经办平台已撤回该张清单并冲正", replyTime);
    }

    /** 撤销冲正连带退个账：按 account_deduct 原额退回参保人（先按医保卡号找人，退化为身份证）。 */
    private void refundAccountOnRevoke(MisSettlement original) {
        java.math.BigDecimal deduct = original.getAccountDeduct();
        if (deduct == null || deduct.signum() <= 0) {
            return;
        }
        MisInsuredPerson person = personMapper.selectOne(new LambdaQueryWrapper<MisInsuredPerson>()
                .eq(MisInsuredPerson::getInsuranceNo, original.getInsuranceNo())
                .last("limit 1"));
        if (person == null && original.getIdCard() != null) {
            person = personMapper.selectOne(new LambdaQueryWrapper<MisInsuredPerson>()
                    .eq(MisInsuredPerson::getIdCard, original.getIdCard())
                    .last("limit 1"));
        }
        if (person == null) {
            log.warn("[4103冲正] 找不到参保人，个账 ¥{} 未退回（tradeNo={}）", deduct.toPlainString(), original.getTradeNo());
            return;
        }
        BigDecimal before = person.getAccountBalance() == null ? BigDecimal.ZERO : person.getAccountBalance();
        person.setAccountBalance(before.add(deduct));
        personMapper.updateById(person);
        log.info("[4103冲正] 个账退回 ¥{}，参保人 {} 余额 {} → {}（tradeNo={}）",
                deduct.toPlainString(), person.getName(), before.toPlainString(),
                person.getAccountBalance().toPlainString(), original.getTradeNo());
    }

    // ================================================================
    // 41xx 查询域：4103 清单详情、4104 质控结果、4105 数量统计
    // 这三支只读，HIS 与经办端都会调，不写资金
    // ================================================================

    @Override
    public Map<String, Object> query4103(String body) {
        Map<String, Object> in = readInput(body);
        String listNo = str(in, "list_no", "listNo");
        String billNo = str(in, "bill_no", "billNo");
        String certno = str(in, "certno", "id_card");
        String psnName = str(in, "psn_name", "patientName");
        String begin = str(in, "begn_date", "beginDate");
        String end = str(in, "end_date", "endDate");

        StringBuilder sql = new StringBuilder("SELECT * FROM mis_settle_list WHERE 1=1");
        List<Object> args = new ArrayList<>();
        if (StringUtils.hasText(listNo)) {
            sql.append(" AND list_no = ?");
            args.add(listNo);
        }
        if (StringUtils.hasText(billNo)) {
            sql.append(" AND bill_no = ?");
            args.add(billNo);
        }
        if (StringUtils.hasText(psnName)) {
            sql.append(" AND patient_name LIKE ?");
            args.add("%" + psnName + "%");
        }
        if (StringUtils.hasText(certno)) {
            // 清单只存掩码身份证，按前 6 后 4 比对
            String mask = certno.length() >= 10
                    ? certno.substring(0, 6) + "********" + certno.substring(certno.length() - 4) : certno;
            sql.append(" AND id_card_mask = ?");
            args.add(mask);
        }
        if (StringUtils.hasText(begin)) {
            sql.append(" AND DATE(upload_time) >= ?");
            args.add(begin);
        }
        if (StringUtils.hasText(end)) {
            sql.append(" AND DATE(upload_time) <= ?");
            args.add(end);
        }
        sql.append(" ORDER BY id DESC LIMIT 200");
        List<Map<String, Object>> lists = jdbcTemplate.queryForList(sql.toString(), args.toArray());

        Map<String, Object> out = ok("4103");
        out.put("list_count", lists.size());
        out.put("setlinfo", lists);
        return out;
    }

    @Override
    public Map<String, Object> quality4104(String body) {
        Map<String, Object> in = readInput(body);
        String billNo = str(in, "bill_no", "billNo");
        String listNo = str(in, "list_no", "listNo");
        if (!StringUtils.hasText(billNo) && !StringUtils.hasText(listNo)) {
            return fail("4104", "缺少 bill_no / list_no");
        }
        List<Map<String, Object>> rows = jdbcTemplate.queryForList(
                "SELECT bill_no, item_name, yb_code, rule_code, rule_name, rule_type, severity,"
                        + " field_name, origin_value, quality_desc, deduct_amount, handle_status, check_time"
                        + " FROM mif_quality_result WHERE bill_no = ? OR bill_no = ? ORDER BY id",
                StringUtils.hasText(billNo) ? billNo : listNo,
                StringUtils.hasText(listNo) ? listNo : billNo);
        BigDecimal deduct = rows.stream()
                .map(r -> (BigDecimal) r.get("deduct_amount"))
                .filter(java.util.Objects::nonNull)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        Map<String, Object> out = ok("4104");
        out.put("qc_cnt", rows.size());
        out.put("deduct_amount", scale(deduct));
        out.put("qc_result", rows);
        return out;
    }

    @Override
    public Map<String, Object> count4105(String body) {
        Map<String, Object> in = readInput(body);
        String begin = str(in, "begn_date", "beginDate");
        String end = str(in, "end_date", "endDate");
        String medinsCode = str(in, "fixmedins_code", "medinsCode");
        StringBuilder sql = new StringBuilder(
                "SELECT check_status, COUNT(*) AS cnt, SUM(total_amount) AS total_amount,"
                        + " SUM(insurance_pay) AS insurance_pay FROM mis_settle_list WHERE 1=1");
        List<Object> args = new ArrayList<>();
        if (StringUtils.hasText(medinsCode)) {
            sql.append(" AND medins_code = ?");
            args.add(medinsCode);
        }
        if (StringUtils.hasText(begin)) {
            sql.append(" AND DATE(upload_time) >= ?");
            args.add(begin);
        }
        if (StringUtils.hasText(end)) {
            sql.append(" AND DATE(upload_time) <= ?");
            args.add(end);
        }
        sql.append(" GROUP BY check_status");
        List<Map<String, Object>> groups = jdbcTemplate.queryForList(sql.toString(), args.toArray());
        int total = groups.stream().mapToInt(g -> ((Number) g.get("cnt")).intValue()).sum();
        Map<String, Object> out = ok("4105");
        out.put("sum_cnt", total);
        out.put("detail", groups);
        return out;
    }

    /** 报文入参：兼容 HIS 直传 data 与前置机 {infno,input} 两种形态 */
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

    private static String str(Map<String, Object> m, String... keys) {
        for (String k : keys) {
            Object v = m.get(k);
            if (v != null && StringUtils.hasText(String.valueOf(v))) {
                return String.valueOf(v);
            }
        }
        return null;
    }

    private Map<String, Object> ok(String msgType) {
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("infcode", 0);
        out.put("errMsg", "");
        out.put("msgType", msgType);
        return out;
    }

    private Map<String, Object> fail(String msgType, String errMsg) {
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("infcode", -1);
        out.put("errMsg", errMsg);
        out.put("msgType", msgType);
        return out;
    }

    @Override
    public List<DayBillItemVO> dayBill(String billDate) {
        LocalDate date = LocalDate.parse(billDate);
        List<MisSettlement> list = settlementMapper.selectList(new LambdaQueryWrapper<MisSettlement>()
                .eq(MisSettlement::getBillDate, date)
                .eq(MisSettlement::getStatus, 1)
                .orderByAsc(MisSettlement::getId));
        List<DayBillItemVO> result = new ArrayList<>(list.size());
        for (MisSettlement s : list) {
            DayBillItemVO item = new DayBillItemVO();
            item.setTradeNo(s.getTradeNo());
            item.setSettlementNo(s.getSettlementNo());
            item.setTotalAmount(s.getTotalAmount());
            item.setInsurancePay(s.getInsurancePay());
            item.setReceiptNo(s.getReceiptNo());
            result.add(item);
        }
        return result;
    }

    @Override
    public PageVO<SettlementVO> settlementPage(String month, Integer status, String patientName,
                                              String settlementNo, String billNo, String tradeNo,
                                              String fixMedinsCode, int pageNum, int pageSize) {
        LambdaQueryWrapper<MisSettlement> wrapper = new LambdaQueryWrapper<>();
        if (StringUtils.hasText(month)) {
            LocalDate start = LocalDate.parse(month + "-01");
            LocalDate end = start.withDayOfMonth(start.lengthOfMonth());
            wrapper.between(MisSettlement::getBillDate, start, end);
        }
        wrapper.eq(status != null, MisSettlement::getStatus, status);
        wrapper.like(StringUtils.hasText(patientName), MisSettlement::getPatientName, patientName);
        wrapper.like(StringUtils.hasText(settlementNo), MisSettlement::getSettlementNo, settlementNo);
        wrapper.like(StringUtils.hasText(billNo), MisSettlement::getBillNo, billNo);
        wrapper.like(StringUtils.hasText(tradeNo), MisSettlement::getTradeNo, tradeNo);
        wrapper.eq(StringUtils.hasText(fixMedinsCode), MisSettlement::getFixMedinsCode, fixMedinsCode);
        wrapper.orderByDesc(MisSettlement::getId);
        Page<MisSettlement> page = settlementMapper.selectPage(new Page<>(pageNum, pageSize), wrapper);
        // 列表不带原始报文，明细接口再返回，避免分页体积过大
        List<SettlementVO> vos = page.getRecords().stream()
                .map(s -> toVO(s, false)).collect(Collectors.toList());
        return PageVO.of(vos, page.getTotal());
    }

    @Override
    public SettlementVO getById(Long id) {
        if (id == null) {
            return null;
        }
        MisSettlement s = settlementMapper.selectById(id);
        return s == null ? null : toVO(s, true);
    }

    private SettlementVO toVO(MisSettlement s, boolean withPayload) {
        SettlementVO vo = new SettlementVO();
        BeanUtils.copyProperties(s, vo);
        if (!withPayload) {
            vo.setRawPayload(null);
        }
        return vo;
    }

    // ===== internal =====

    private MisSettlement byTradeNo(String tradeNo) {
        if (!StringUtils.hasText(tradeNo)) {
            return null;
        }
        return settlementMapper.selectOne(new LambdaQueryWrapper<MisSettlement>()
                .eq(MisSettlement::getTradeNo, tradeNo).last("limit 1"));
    }

    /** 按结算清单号找已有结算单：settlement_no 是唯一键，撤销后重报必须命中这一行。 */
    private MisSettlement bySettlementNo(String settlementNo) {
        if (!StringUtils.hasText(settlementNo)) {
            return null;
        }
        return settlementMapper.selectOne(new LambdaQueryWrapper<MisSettlement>()
                .eq(MisSettlement::getSettlementNo, settlementNo).last("limit 1"));
    }

    private void saveMessage(String msgType, String tradeNo, String origTradeNo, int success,
                             String receiptNo, String errMsg, String payload) {
        MisMessage msg = new MisMessage();
        msg.setMsgType(msgType);
        msg.setTradeNo(tradeNo);
        msg.setOrigTradeNo(origTradeNo);
        msg.setSuccess(success);
        msg.setReceiptNo(receiptNo);
        msg.setErrMsg(errMsg);
        msg.setPayload(payload);
        messageMapper.insert(msg);
    }

    private ReceiptVO successReceipt(UploadSettlementDTO dto, String receiptNo, String settlementNo,
                                     BigDecimal poolConfirm, String note, String replyTime) {
        ReceiptVO vo = new ReceiptVO();
        vo.setInfcode(0);
        vo.setWarnMsg("");
        vo.setErrMsg("");
        vo.setMsgType("4101");
        vo.setTradeNo(dto.getTradeNo());
        vo.setReceiptNo(receiptNo);
        vo.setSettlementNo(settlementNo);
        vo.setReplyTime(replyTime);
        vo.setPoolConfirm(poolConfirm);
        vo.setNote(note);
        return vo;
    }

    private ReceiptVO successReceipt4102(CancelSettlementDTO dto, String receiptNo, String note, String replyTime) {
        ReceiptVO vo = new ReceiptVO();
        vo.setInfcode(0);
        vo.setWarnMsg("");
        vo.setErrMsg("");
        vo.setMsgType("4102");
        vo.setTradeNo(dto.getTradeNo());
        vo.setReceiptNo(receiptNo);
        vo.setSettlementNo(dto.getSettlementNo());
        vo.setReplyTime(replyTime);
        vo.setNote(note);
        return vo;
    }

    private ReceiptVO fail(String errMsg, UploadSettlementDTO dto, String replyTime, String rawPayload) {
        saveMessage("4101", dto.getTradeNo(), null, 0, null, errMsg, rawPayload);
        ReceiptVO vo = new ReceiptVO();
        vo.setInfcode(-1);
        vo.setErrMsg(errMsg);
        vo.setMsgType("4101");
        vo.setTradeNo(dto.getTradeNo());
        vo.setSettlementNo(dto.getSettlementNo());
        vo.setReplyTime(replyTime);
        return vo;
    }

    private ReceiptVO failCancel(String errMsg, CancelSettlementDTO dto, String replyTime, String rawPayload) {
        saveMessage("4102", dto.getTradeNo(), dto.getOrigTradeNo(), 0, null, errMsg, rawPayload);
        ReceiptVO vo = new ReceiptVO();
        vo.setInfcode(-1);
        vo.setErrMsg(errMsg);
        vo.setMsgType("4102");
        vo.setTradeNo(dto.getTradeNo());
        vo.setSettlementNo(dto.getSettlementNo());
        vo.setReplyTime(replyTime);
        return vo;
    }

    private BigDecimal scale(BigDecimal v) {
        return v.setScale(2, RoundingMode.HALF_UP);
    }
}
