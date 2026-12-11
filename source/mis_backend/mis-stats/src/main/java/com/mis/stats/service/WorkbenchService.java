package com.mis.stats.service;

import com.mis.stats.vo.StatsVO;
import com.mis.stats.vo.WorkbenchVO;

/**
 * 经办工作台 + 统计报表
 */
public interface WorkbenchService {

    WorkbenchVO summary();

    StatsVO stats();
}
