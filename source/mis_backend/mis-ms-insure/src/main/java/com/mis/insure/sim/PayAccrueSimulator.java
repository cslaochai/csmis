package com.mis.insure.sim;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.mis.common.vo.ActionVO;
import com.mis.domain.entity.MisInsuredPerson;
import com.mis.domain.mapper.MisInsuredPersonMapper;
import com.mis.insure.dto.PayDeclareDTO;
import com.mis.insure.service.AccountService;
import com.mis.insure.service.PayService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.concurrent.ThreadLocalRandom;

/**
 * 缴费到账仿真：走的是医保经办真实链路「申报缴费 → 基金到账 → 划入个人账户」，
 * 不是直接改余额。每隔一段时间随机挑几名正常参保的职工，替他们出一张当月缴费单、
 * 确认到账，再由账户服务按缴费基数 × 划入比例生成划入流水。
 *
 * <p>只对职工医保生效（居民医保无个人账户），停保人员不申报。开关与节拍在
 * mis.sim.pay-accrue 下；不演示就关掉，避免无人值守时一直造单。
 */
@Component
@ConditionalOnProperty(prefix = "mis.sim.pay-accrue", name = "enabled", havingValue = "true")
public class PayAccrueSimulator {

    private static final Logger log = LoggerFactory.getLogger(PayAccrueSimulator.class);
    private static final DateTimeFormatter MONTH = DateTimeFormatter.ofPattern("yyyy-MM");

    private final MisInsuredPersonMapper personMapper;
    private final PayService payService;
    private final AccountService accountService;

    /** 每次触发做一笔的概率：不到 1 才叫「偶尔来一笔」 */
    @Value("${mis.sim.pay-accrue.hit-rate:0.6}")
    private double hitRate;
    @Value("${mis.sim.pay-accrue.batch-min:1}")
    private int batchMin;
    @Value("${mis.sim.pay-accrue.batch-max:3}")
    private int batchMax;

    public PayAccrueSimulator(MisInsuredPersonMapper personMapper, PayService payService,
                              AccountService accountService) {
        this.personMapper = personMapper;
        this.payService = payService;
        this.accountService = accountService;
    }

    @Scheduled(fixedDelayString = "${mis.sim.pay-accrue.interval-ms:30000}",
            initialDelayString = "${mis.sim.pay-accrue.initial-delay-ms:20000}")
    public void tick() {
        try {
            ThreadLocalRandom rnd = ThreadLocalRandom.current();
            if (rnd.nextDouble() > hitRate) {
                return;
            }
            int size = batchMin + rnd.nextInt(Math.max(1, batchMax - batchMin + 1));
            List<MisInsuredPerson> picks = personMapper.selectList(new LambdaQueryWrapper<MisInsuredPerson>()
                    .select(MisInsuredPerson::getIdCard, MisInsuredPerson::getName,
                            MisInsuredPerson::getPayBase, MisInsuredPerson::getUnitName)
                    .eq(MisInsuredPerson::getPersonStatus, 1)
                    .eq(MisInsuredPerson::getInsuranceType, "2")
                    .isNotNull(MisInsuredPerson::getPayBase)
                    .last("ORDER BY RAND() LIMIT " + size));
            String payMonth = LocalDate.now().format(MONTH);
            for (MisInsuredPerson p : picks) {
                PayDeclareDTO dto = new PayDeclareDTO();
                dto.setIdCard(p.getIdCard());
                dto.setPayMonth(payMonth);
                dto.setPayBase(p.getPayBase());
                ActionVO paid = payService.declareAndReceive(dto);
                if (!paid.isOk()) {
                    // 该月已申报过（或档案不全），跳过即可，不是异常
                    continue;
                }
                ActionVO acc = accountService.accrueFromPayRecord(p.getIdCard(), null);
                if (acc.isOk()) {
                    log.info("缴费到账并划入个账 {} {}（基数 {}）", p.getName(), payMonth,
                            p.getPayBase() == null ? "-" : p.getPayBase().toPlainString());
                }
            }
        } catch (Exception e) {
            // 仿真任务出错不能影响经办业务，日志留痕即可
            log.warn("缴费到账仿真异常：{}", e.getMessage());
        }
    }
}
