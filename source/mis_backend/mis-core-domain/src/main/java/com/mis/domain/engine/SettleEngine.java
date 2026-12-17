package com.mis.domain.engine;

import com.mis.domain.entity.MisFeeItem;
import com.mis.domain.vo.DecVO;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.List;

/**
 * 经办窗口医保费用分解（即时结算）。
 * 规则：甲类全额计入、乙类先按自付比例扣除、丙类全额自费；
 * 扣除起付线后按险种比例报销统筹；职工医保再从个账划扣一部分。
 */
@Component
public class SettleEngine {

    /** 个账支付不设单次封顶：封顶口径是参保人实时余额，由正式结算按余额现算 */

    public DecVO compute(List<MisFeeItem> items, String insuranceType) {
        // 参保人表 insurance_type 可能存码值（2-城镇职工 3-城乡居民）也可能是文字（经办窗口录入），先归一
        String type = normalizeInsuranceType(insuranceType);
        BigDecimal total = z();
        BigDecimal basePool = z();
        BigDecimal selfPay = z();
        BigDecimal fullySelf = z();

        if (items != null) {
            for (MisFeeItem it : items) {
                BigDecimal price = it.getPrice() == null ? z() : it.getPrice();
                BigDecimal qty = it.getQty() == null ? BigDecimal.ONE : new BigDecimal(it.getQty());
                BigDecimal amount = price.multiply(qty).setScale(2, RoundingMode.HALF_UP);
                it.setAmount(amount);
                total = total.add(amount);

                if ("丙".equals(it.getPayClass())) {
                    fullySelf = fullySelf.add(amount);
                } else {
                    BigDecimal ratio = it.getSelfRatio() == null ? z() : it.getSelfRatio();
                    BigDecimal selfPart = amount.multiply(ratio).setScale(2, RoundingMode.HALF_UP);
                    basePool = basePool.add(amount.subtract(selfPart));
                    selfPay = selfPay.add(selfPart);
                }
            }
        }

        BigDecimal deductible = deductible(type);
        BigDecimal insRatio = ratio(type);
        BigDecimal effectiveBase = basePool.subtract(deductible).max(z());
        BigDecimal insurancePay = effectiveBase.multiply(insRatio).setScale(2, RoundingMode.HALF_UP);
        // 起付线 + 报销后个人自付的统筹段
        selfPay = selfPay.add(basePool.subtract(insurancePay));

        BigDecimal personalCashPay = fullySelf.add(selfPay);
        // 职工医保：个人负担（丙类全额 + 乙类自付 + 统筹未报部分）优先由个人账户支付，余额不足部分转现金。
        // 不按比例折算——门诊挂号/诊查费属"个账可全额支付"范围，湖南口径是「挂号调医保、只扣个账、统筹恒 0」；
        // 余额封顶在 GatewayRealTimeSettleServiceImpl 正式结算里按参保人实时余额现算，本处只出应扣个账额度。
        BigDecimal personalAccount = z();
        BigDecimal cashPay = personalCashPay;
        if ("职工医保".equals(type)) {
            personalAccount = personalCashPay.setScale(2, RoundingMode.HALF_UP);
            cashPay = z();
        }

        DecVO d = new DecVO();
        d.setTotal(total.setScale(2, RoundingMode.HALF_UP));
        d.setInsurancePay(insurancePay);
        d.setPersonalAccount(personalAccount);
        d.setCashPay(cashPay.setScale(2, RoundingMode.HALF_UP));
        d.setSelfPay(personalCashPay.setScale(2, RoundingMode.HALF_UP));
        d.setDeductible(deductible);
        d.setBasePool(basePool.setScale(2, RoundingMode.HALF_UP));
        return d;
    }

    /** 码值与文字双兼容：2→职工医保，3→居民医保，4→公费医疗，0→商业医疗保险，其余原样（异地就医等） */
    private String normalizeInsuranceType(String t) {
        if (t == null) {
            return null;
        }
        switch (t) {
            case "2":
            case "城镇职工医保":
                return "职工医保";
            case "3":
            case "城乡居民医保":
                return "居民医保";
            case "4":
            case "公费医疗":
                return "公费医疗";
            case "0":
            case "商业医疗保险":
                return "商业医疗保险";
            default:
                return t;
        }
    }

    private BigDecimal deductible(String insuranceType) {
        if ("职工医保".equals(insuranceType)) {
            return new BigDecimal("300");
        }
        if ("居民医保".equals(insuranceType)) {
            return new BigDecimal("500");
        }
        // 公费医疗不设起付线；商业医疗保险不走医保统筹，自己不承担起付线
        if ("公费医疗".equals(insuranceType) || "商业医疗保险".equals(insuranceType)) {
            return BigDecimal.ZERO;
        }
        return new BigDecimal("800");
    }

    private BigDecimal ratio(String insuranceType) {
        if ("职工医保".equals(insuranceType)) {
            return new BigDecimal("0.85");
        }
        if ("居民医保".equals(insuranceType)) {
            return new BigDecimal("0.70");
        }
        // 公费医疗按 HIS 政策档案口径 90% 报销；商业医疗保险不走医保统筹，统筹支付恒为 0（全额自付/事后商保理赔）
        if ("公费医疗".equals(insuranceType)) {
            return new BigDecimal("0.90");
        }
        if ("商业医疗保险".equals(insuranceType)) {
            return BigDecimal.ZERO;
        }
        return new BigDecimal("0.60");
    }

    private static BigDecimal z() {
        return BigDecimal.ZERO;
    }
}
