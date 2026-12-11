package com.mis.insure.job;

import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.mis.insure.entity.MisFiling;
import com.mis.insure.enums.FilingStatus;
import com.mis.insure.mapper.MisFilingMapper;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import java.time.LocalDate;

/**
 * 备案到期自动置失效。
 * 列表状态必须跟网关（1101/2001 的 findValidFiling）口径一致：过了 valid_end 就不再享受异地待遇，
 * 页面还挂"已备案"会让经办人员误判，所以每天凌晨扫一遍把过期记录置为已失效。
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class FilingExpireJob {

    private final MisFilingMapper filingMapper;

    @Scheduled(cron = "0 10 1 * * ?")
    public void expireOverdue() {
        LambdaUpdateWrapper<MisFiling> w = new LambdaUpdateWrapper<>();
        w.eq(MisFiling::getStatus, FilingStatus.FILED.getCode())
                .isNotNull(MisFiling::getValidEnd)
                .lt(MisFiling::getValidEnd, LocalDate.now())
                .set(MisFiling::getStatus, FilingStatus.EXPIRED.getCode());
        int n = filingMapper.update(null, w);
        if (n > 0) {
            log.info("[异地备案] 到期自动置失效 {} 条", n);
        }
    }
}
