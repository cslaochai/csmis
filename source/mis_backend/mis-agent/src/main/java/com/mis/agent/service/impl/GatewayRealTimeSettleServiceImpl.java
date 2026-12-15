package com.mis.agent.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.databind.JsonNode;
import com.mis.agent.dto.GatewayRealTimeSettleDTO;
import com.mis.agent.support.PayloadUnpacker;
import com.mis.domain.engine.SettleEngine;
import com.mis.domain.entity.MisInsuredPerson;
import com.mis.settle.entity.MisMessage;
import com.mis.domain.entity.MisSettlement;
import com.mis.domain.entity.MisFeeItem;
import com.mis.domain.mapper.MisInsuredPersonMapper;
import com.mis.settle.mapper.MisMessageMapper;
import com.mis.domain.mapper.MisSettlementMapper;
import com.mis.agent.service.GatewayRealTimeSettleService;
import com.mis.domain.vo.DecVO;
import com.mis.agent.vo.GatewaySettleVO;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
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

/**
 * 网关实时结算实现。
 *
 * <p>2206/2207（门诊）与 2303/2304（住院）共用同一套「查参保 → 费用分解」，
 * 正式结算额外落库 + 扣个账。个账只对职工医保扣（居民医保没有个人账户，personalAccount 恒为 0，SettleEngine 已处理）。
 */
@Service
@RequiredArgsConstructor
public class GatewayRealTimeSettleServiceImpl implements GatewayRealTimeSettleService {

    private static final DateTimeFormatter DAY = DateTimeFormatter.ofPattern("yyyyMMdd");

    private final MisInsuredPersonMapper personMapper;
    private final MisSettlementMapper settlementMapper;
    private final MisMessageMapper messageMapper;
    private final SettleEngine settleEngine;

    @Override
    public GatewaySettleVO preSettle(GatewayRealTimeSettleDTO dto) {
        return preSettle(dto, "2206");
    }

    @Override
    public GatewaySettleVO preSettle(GatewayRealTimeSettleDTO dto, String msgType) {
        return doSettle(dto, false, msgType);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public GatewaySettleVO formalSettle(GatewayRealTimeSettleDTO dto) {
        return formalSettle(dto, "2207");
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public GatewaySettleVO formalSettle(GatewayRealTimeSettleDTO dto, String msgType) {
        // 幂等：同一 tradeNo 已正式结算过，直接回原结果
        MisSettlement exist = byTradeNo(dto.getTradeNo());
        if (exist != null && exist.getStatus() != null && exist.getStatus() == 1) {
            return toVO(exist, null, "重复结算，按原结果幂等返回");
        }
        return doSettle(dto, true, msgType);
    }

    @Override
    public GatewaySettleVO preSettle(String body, String msgType) {
        GatewayRealTimeSettleDTO dto;
        try {
            dto = PayloadUnpacker.bind(body, GatewayRealTimeSettleDTO.class);
        } catch (Exception e) {
            GatewaySettleVO vo = new GatewaySettleVO();
            return fail(vo, "报文格式错误，解析失败：" + e.getMessage());
        }
        return preSettle(dto, msgType);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public GatewaySettleVO formalSettle(String body, String msgType) {
        GatewayRealTimeSettleDTO dto;
        try {
            dto = PayloadUnpacker.bind(body, GatewayRealTimeSettleDTO.class);
        } catch (Exception e) {
            GatewaySettleVO vo = new GatewaySettleVO();
            return fail(vo, "报文格式错误，解析失败：" + e.getMessage());
        }
        return formalSettle(dto, msgType);
    }

    // ------------------------------------------------------------------

    private GatewaySettleVO doSettle(GatewayRealTimeSettleDTO dto, boolean persist, String msgType) {
        GatewaySettleVO vo = new GatewaySettleVO();
        vo.setTradeNo(dto.getTradeNo());

        // 1) 必填入参
        if (!StringUtils.hasText(dto.getTradeNo())) {
            return fail(vo, "缺少 tradeNo");
        }
        if (!StringUtils.hasText(dto.getIdCard()) && !StringUtils.hasText(dto.getInsuranceNo())) {
            return fail(vo, "必须传 idCard 或 insuranceNo");
        }
        if (dto.getItems() == null || dto.getItems().isEmpty()) {
            return fail(vo, "费用明细为空");
        }

        // 2) 查参保人（按身份证优先，与 /insure/person/query 同口径）
        MisInsuredPerson person = findPerson(dto);
        if (person == null) {
            return fail(vo, "参保库查无此人（idCard=" + dto.getIdCard() + "，insuranceNo=" + dto.getInsuranceNo() + "）");
        }
        vo.setName(person.getName());
        vo.setInsuranceType(person.getInsuranceType());
        if (person.getPersonStatus() == null || person.getPersonStatus() != 1) {
            return fail(vo, "参保人 " + person.getName() + " 当前为停保/异常状态，不能联网结算");
        }

        // 3) 费用分解
        List<MisFeeItem> engineItems = new ArrayList<>(dto.getItems().size());
        for (GatewayRealTimeSettleDTO.Item it : dto.getItems()) {
            MisFeeItem m = new MisFeeItem();
            m.setName(it.getName());
            m.setYbCode(it.getYbCode());
            m.setPayClass(it.getPayClass());
            m.setSelfRatio(it.getSelfRatio() == null ? BigDecimal.ZERO : it.getSelfRatio());
            m.setPrice(it.getPrice());
            m.setQty(it.getQty() == null ? 1 : it.getQty());
            engineItems.add(m);
        }
        DecVO d = settleEngine.compute(engineItems, person.getInsuranceType());

        vo.setTotal(d.getTotal());
        vo.setInsurancePay(d.getInsurancePay());
        vo.setPersonalAccount(d.getPersonalAccount());
        vo.setCashPay(d.getCashPay());
        vo.setSelfPay(d.getSelfPay());
        vo.setDeductible(d.getDeductible());

        // 4) 正式结算才落库 + 扣个账
        if (!persist) {
            vo.setInfcode(0);
            vo.setAccountBalanceAfter(person.getAccountBalance());
            saveMessage(msgType, dto.getTradeNo(), 1, null,
                    "pre-settle: " + person.getName() + " total=" + d.getTotal()
                            + " insurancePay=" + d.getInsurancePay() + " account=" + d.getPersonalAccount());
            return vo;
        }

        // 个账余额校验（职工个账不够扣时按余额封顶，不硬拦——真实医保也是个账优先、不够的转现金）
        BigDecimal accountBefore = person.getAccountBalance() == null ? BigDecimal.ZERO : person.getAccountBalance();
        BigDecimal accountToDeduct = d.getPersonalAccount().min(accountBefore).max(BigDecimal.ZERO);
        BigDecimal accountAfter = accountBefore.subtract(accountToDeduct);
        // 个账扣不足的部分转现金
        BigDecimal cashPayFinal = d.getCashPay().add(d.getPersonalAccount().subtract(accountToDeduct));

        // 扣个账
        person.setAccountBalance(accountAfter);
        personMapper.updateById(person);

        // 落 mis_settlement：settlement_no 存「医保结算单号」（YBZ 开头，回执原值），
        // 不是 HIS 传上来的 tradeNo —— 真实医保的结算单号由医保端生成，机构申报和对账都用它，
        // 拿 tradeNo 充当会把两边编号体系搅在一起，3202 明细也就没法跟 HIS 逐笔勾对。
        MisSettlement s = new MisSettlement();
        s.setId(com.baomidou.mybatisplus.core.toolkit.IdWorker.getId());
        String receiptNo = "YBZ" + LocalDate.now().format(DAY) + String.format("%06d", s.getId());
        s.setTradeNo(dto.getTradeNo());
        s.setSettlementNo(receiptNo);
        s.setBillNo(dto.getBillNo());
        s.setEncounterType(dto.getEncounterType());
        s.setPatientName(person.getName());
        s.setIdCard(person.getIdCard());
        s.setInsuranceNo(person.getInsuranceNo());
        s.setInsuranceType(person.getInsuranceType());
        s.setTotalAmount(scale(d.getTotal()));
        s.setInsurancePay(scale(d.getInsurancePay()));
        s.setPersonalPay(scale(accountToDeduct.add(cashPayFinal)));
        s.setSelfPay(scale(d.getSelfPay()));
        s.setPoolConfirm(scale(d.getInsurancePay()));
        s.setAccountDeduct(accountToDeduct);
        s.setStatus(1);
        s.setBillDate(LocalDate.now());
        s.setWarnMsg(accountToDeduct.compareTo(d.getPersonalAccount()) < 0
                ? "个账余额不足，缺口 ¥" + d.getPersonalAccount().subtract(accountToDeduct) + " 已转现金收取" : null);
        s.setReceiptNo(receiptNo);
        settlementMapper.insert(s);

        // 报文台账
        saveMessage(msgType, dto.getTradeNo(), 1, receiptNo,
                "real-time settle: " + person.getName() + " total=" + d.getTotal()
                        + " insurancePay=" + d.getInsurancePay() + " account=" + accountToDeduct + " cash=" + cashPayFinal);

        vo.setInfcode(0);
        vo.setReceiptNo(receiptNo);
        vo.setSettlementNo(receiptNo);
        vo.setPersonalAccount(scale(accountToDeduct));
        vo.setCashPay(scale(cashPayFinal));
        vo.setAccountBalanceAfter(scale(accountAfter));
        return vo;
    }

    /**
     * 2208 门诊结算撤销 / 2305 住院结算撤销：按原 tradeNo 冲正实时结算，个账原额退回。
     * 幂等：已撤销的单再次撤销直接回成功，不重复退钱。
     */
    public Map<String, Object> cancelRealtime(String body, String msgType) {
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("infcode", -1);
        out.put("msgType", msgType);
        JsonNode req = PayloadUnpacker.unwrapNode(body);
        if (req == null) {
            out.put("errMsg", "报文不是合法 JSON");
            return out;
        }
        String origTradeNo = text(req, "origTradeNo", "orig_trade_no", "tradeNo");
        String tradeNo = text(req, "tradeNo");
        out.put("tradeNo", tradeNo);
        if (!StringUtils.hasText(origTradeNo)) {
            out.put("errMsg", "撤销报文缺少被撤销交易号 origTradeNo");
            return out;
        }
        MisSettlement original = byTradeNo(origTradeNo);
        if (original == null) {
            out.put("errMsg", "原结算流水不存在：" + origTradeNo);
            return out;
        }
        if (original.getStatus() != null && original.getStatus() == 2) {
            out.put("infcode", 0);
            out.put("receiptNo", original.getReceiptNo());
            out.put("warnMsg", "原结算已撤销，幂等返回");
            saveMessage(msgType, tradeNo, 1, original.getReceiptNo(), "cancel idempotent: " + origTradeNo);
            return out;
        }
        original.setStatus(2);
        original.setCancelTime(LocalDateTime.now());
        settlementMapper.updateById(original);
        refundAccountOnCancel(original);
        out.put("infcode", 0);
        out.put("receiptNo", original.getReceiptNo());
        out.put("warnMsg", "已撤销该笔实时结算并冲正个账");
        saveMessage(msgType, tradeNo, 1, original.getReceiptNo(), "cancel: " + origTradeNo);
        return out;
    }

    private void refundAccountOnCancel(MisSettlement s) {
        BigDecimal deduct = s.getAccountDeduct();
        if (deduct == null || deduct.signum() <= 0) {
            return;
        }
        MisInsuredPerson person = personMapper.selectOne(new LambdaQueryWrapper<MisInsuredPerson>()
                .eq(MisInsuredPerson::getInsuranceNo, s.getInsuranceNo()).last("limit 1"));
        if (person == null && s.getIdCard() != null) {
            person = personMapper.selectOne(new LambdaQueryWrapper<MisInsuredPerson>()
                    .eq(MisInsuredPerson::getIdCard, s.getIdCard()).last("limit 1"));
        }
        if (person == null) {
            return;
        }
        BigDecimal before = person.getAccountBalance() == null ? BigDecimal.ZERO : person.getAccountBalance();
        person.setAccountBalance(before.add(deduct));
        personMapper.updateById(person);
    }

    private void saveMessage(String msgType, String tradeNo, int success, String receiptNo, String payload) {
        MisMessage msg = new MisMessage();
        msg.setMsgType(msgType);
        msg.setTradeNo(StringUtils.hasText(tradeNo) ? tradeNo : "-");
        msg.setSuccess(success);
        msg.setReceiptNo(receiptNo);
        msg.setPayload(payload);
        messageMapper.insert(msg);
    }

    private String text(JsonNode node, String... keys) {
        for (String key : keys) {
            JsonNode v = node.path(key);
            if (!v.isMissingNode() && !v.isNull() && StringUtils.hasText(v.asText())) {
                return v.asText();
            }
        }
        return null;
    }

    private MisInsuredPerson findPerson(GatewayRealTimeSettleDTO dto) {        LambdaQueryWrapper<MisInsuredPerson> w = new LambdaQueryWrapper<>();
        if (StringUtils.hasText(dto.getIdCard())) {
            w.eq(MisInsuredPerson::getIdCard, dto.getIdCard());
        } else {
            w.eq(MisInsuredPerson::getInsuranceNo, dto.getInsuranceNo());
        }
        w.last("limit 1");
        return personMapper.selectOne(w);
    }

    private MisSettlement byTradeNo(String tradeNo) {
        if (!StringUtils.hasText(tradeNo)) {
            return null;
        }
        return settlementMapper.selectOne(new LambdaQueryWrapper<MisSettlement>()
                .eq(MisSettlement::getTradeNo, tradeNo)
                .orderByDesc(MisSettlement::getId)
                .last("limit 1"));
    }

    private GatewaySettleVO toVO(MisSettlement s, BigDecimal accountAfter, String warn) {
        GatewaySettleVO vo = new GatewaySettleVO();
        vo.setInfcode(0);
        vo.setTradeNo(s.getTradeNo());
        vo.setReceiptNo(s.getReceiptNo());
        vo.setSettlementNo(s.getSettlementNo());
        vo.setInsuranceType(s.getInsuranceType());
        vo.setName(s.getPatientName());
        vo.setTotal(s.getTotalAmount());
        vo.setInsurancePay(s.getInsurancePay());
        vo.setSelfPay(s.getSelfPay());
        vo.setAccountBalanceAfter(accountAfter);
        vo.setWarnMsg(warn);
        return vo;
    }

    private GatewaySettleVO fail(GatewaySettleVO vo, String errMsg) {
        vo.setInfcode(-1);
        vo.setErrMsg(errMsg);
        return vo;
    }

    private BigDecimal scale(BigDecimal v) {
        return v == null ? BigDecimal.ZERO.setScale(2, RoundingMode.HALF_UP) : v.setScale(2, RoundingMode.HALF_UP);
    }
}
