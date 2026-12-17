package com.mis.insure.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.mis.common.vo.ActionVO;
import com.mis.domain.entity.MisInsuredPerson;
import com.mis.domain.mapper.MisInsuredPersonMapper;
import com.mis.insure.dto.PayDeclareDTO;
import com.mis.insure.entity.MisInsurePayRecord;
import com.mis.insure.mapper.MisInsurePayRecordMapper;
import com.mis.insure.service.PayService;
import lombok.RequiredArgsConstructor;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;

/**
 * 参保缴费申报与到账。
 *
 * <p>职工医保：缴费金额 = 基数 × 10%（单位 8% + 个人 2%），其中基数 × 8% 计入个人账户划入额度；
 * 居民医保无个人账户，只登记缴费不产生划入额度。
 */
@Service
@RequiredArgsConstructor
public class PayServiceImpl implements PayService {

    private static final Logger log = LoggerFactory.getLogger(PayServiceImpl.class);
    private static final DateTimeFormatter MONTH = DateTimeFormatter.ofPattern("yyyy-MM");
    /** 缴费总额比例：单位 8% + 个人 2% */
    private static final BigDecimal TOTAL_RATE = new BigDecimal("0.10");
    /** 划入个人账户比例：与 AccountServiceImpl 的划入口径保持一致（基数 8%） */
    private static final BigDecimal ACCOUNT_RATE = new BigDecimal("0.08");

    private final MisInsurePayRecordMapper payRecordMapper;
    private final MisInsuredPersonMapper personMapper;
    private final com.mis.insure.mapper.MisAccountTxnMapper txnMapper;

    @Override
    public com.mis.common.base.PageVO<com.mis.insure.vo.PayRecordVO> page(com.mis.insure.dto.PayQueryDTO q) {
        com.baomidou.mybatisplus.extension.plugins.pagination.Page<MisInsurePayRecord> page =
                new com.baomidou.mybatisplus.extension.plugins.pagination.Page<>(q.getPage(), q.getSize());
        LambdaQueryWrapper<MisInsurePayRecord> w = new LambdaQueryWrapper<>();
        if (StringUtils.hasText(q.getKeyword())) {
            String k = q.getKeyword();
            w.and(x -> x.like(MisInsurePayRecord::getPersonName, k)
                    .or().like(MisInsurePayRecord::getIdCard, k)
                    .or().like(MisInsurePayRecord::getSourceNo, k));
        }
        if (StringUtils.hasText(q.getIdCard())) {
            w.eq(MisInsurePayRecord::getIdCard, q.getIdCard());
        }
        if (StringUtils.hasText(q.getPayMonth())) {
            w.eq(MisInsurePayRecord::getPayMonth, q.getPayMonth());
        }
        if (q.getPayStatus() != null) {
            w.eq(MisInsurePayRecord::getPayStatus, q.getPayStatus());
        }
        w.orderByDesc(MisInsurePayRecord::getId);
        com.baomidou.mybatisplus.extension.plugins.pagination.Page<MisInsurePayRecord> res =
                payRecordMapper.selectPage(page, w);
        List<MisInsurePayRecord> records = res.getRecords();
        // 一次性把本页涉及的单号对应的划入流水捞出来，避免逐行查库
        java.util.Set<String> sourceNos = new java.util.HashSet<>();
        records.forEach(r -> {
            if (StringUtils.hasText(r.getSourceNo())) {
                sourceNos.add(r.getSourceNo());
            }
        });
        java.util.Set<String> accrued = new java.util.HashSet<>();
        if (!sourceNos.isEmpty()) {
            List<com.mis.insure.entity.MisAccountTxn> txns = txnMapper.selectList(
                    new LambdaQueryWrapper<com.mis.insure.entity.MisAccountTxn>()
                            .select(com.mis.insure.entity.MisAccountTxn::getRefNo)
                            .in(com.mis.insure.entity.MisAccountTxn::getRefNo, sourceNos)
                            .eq(com.mis.insure.entity.MisAccountTxn::getTxnType, 1));
            txns.forEach(t -> accrued.add(t.getRefNo()));
        }
        List<com.mis.insure.vo.PayRecordVO> vos = records.stream().map(r -> {
            com.mis.insure.vo.PayRecordVO vo = new com.mis.insure.vo.PayRecordVO();
            org.springframework.beans.BeanUtils.copyProperties(r, vo);
            vo.setAccrued(accrued.contains(r.getSourceNo()));
            return vo;
        }).collect(java.util.stream.Collectors.toList());
        return com.mis.common.base.PageVO.of(vos, res.getTotal());
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public ActionVO declare(PayDeclareDTO dto) {
        MisInsuredPerson person = personMapper.selectOne(new LambdaQueryWrapper<MisInsuredPerson>()
                .eq(MisInsuredPerson::getIdCard, dto.getIdCard())
                .last("limit 1"));
        if (person == null) {
            return ActionVO.fail("参保人不存在，无法申报缴费");
        }
        if (person.getPersonStatus() == null || person.getPersonStatus() != 1) {
            return ActionVO.fail("参保人已停保，不能申报缴费");
        }
        String payMonth = StringUtils.hasText(dto.getPayMonth()) ? dto.getPayMonth() : LocalDate.now().format(MONTH);
        String sourceNo = sourceNoOf(dto.getIdCard(), payMonth);
        Long exists = payRecordMapper.selectCount(new LambdaQueryWrapper<MisInsurePayRecord>()
                .eq(MisInsurePayRecord::getSourceNo, sourceNo));
        if (exists != null && exists > 0) {
            return ActionVO.fail(payMonth + " 该月缴费已申报，无需重复申报");
        }
        BigDecimal base = dto.getPayBase() != null ? dto.getPayBase() : person.getPayBase();
        if (base == null || base.compareTo(BigDecimal.ZERO) <= 0) {
            return ActionVO.fail("缴费基数缺失，请先在参保档案里登记缴费基数");
        }
        boolean staff = "2".equals(person.getInsuranceType());

        MisInsurePayRecord r = new MisInsurePayRecord();
        r.setPersonId(person.getId());
        r.setIdCard(person.getIdCard());
        r.setPersonName(person.getName());
        r.setGroupCode(StringUtils.hasText(dto.getGroupCode()) ? dto.getGroupCode() : "GRP-SIM");
        r.setPayYear(payMonth.substring(0, 4));
        r.setPayMonth(payMonth);
        r.setPayLevelCode(staff ? "ZG01" : "JM01");
        r.setPayBase(base);
        r.setPayAmount(base.multiply(TOTAL_RATE).setScale(2, RoundingMode.HALF_UP));
        // 居民医保不设个人账户，划入额度为 0
        r.setAccountAmount(staff ? base.multiply(ACCOUNT_RATE).setScale(2, RoundingMode.HALF_UP)
                : BigDecimal.ZERO);
        r.setPayType(dto.getPayType() != null ? dto.getPayType() : 1);
        r.setPayStatus(2);
        r.setSourceNo(sourceNo);
        payRecordMapper.insert(r);
        return ActionVO.ok();
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public ActionVO receive(String idCard, String payMonth) {
        String month = StringUtils.hasText(payMonth) ? payMonth : LocalDate.now().format(MONTH);
        MisInsurePayRecord r = payRecordMapper.selectOne(new LambdaQueryWrapper<MisInsurePayRecord>()
                .eq(MisInsurePayRecord::getSourceNo, sourceNoOf(idCard, month))
                .last("limit 1"));
        if (r == null) {
            return ActionVO.fail(month + " 没有待处理的缴费申报记录");
        }
        if (r.getPayStatus() != null && r.getPayStatus() == 1) {
            return ActionVO.fail("该笔缴费已到账，请勿重复确认");
        }
        if (r.getPayStatus() != null && r.getPayStatus() == 3) {
            return ActionVO.fail("该笔缴费已退费，不能确认到账");
        }
        r.setPayStatus(1);
        r.setPayTime(LocalDateTime.now());
        payRecordMapper.updateById(r);
        return ActionVO.ok();
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public ActionVO declareAndReceive(PayDeclareDTO dto) {
        ActionVO d = declare(dto);
        if (!d.isOk()) {
            return d;
        }
        String month = StringUtils.hasText(dto.getPayMonth()) ? dto.getPayMonth() : LocalDate.now().format(MONTH);
        ActionVO r = receive(dto.getIdCard(), month);
        if (!r.isOk()) {
            log.warn("缴费到账确认失败 {} {}：{}", dto.getIdCard(), month, r.getError());
        }
        return r;
    }

    private String sourceNoOf(String idCard, String payMonth) {
        return "PAY-" + idCard + "-" + payMonth;
    }
}
