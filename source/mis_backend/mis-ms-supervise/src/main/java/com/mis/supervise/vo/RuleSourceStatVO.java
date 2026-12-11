package com.mis.supervise.vo;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;

/**
 * 规则中心来源统计（按四类配置分别汇总总量与启用量）
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class RuleSourceStatVO implements Serializable {

    /** 来源类型 1-稽核规则 2-事前事中 3-质控规则 4-反欺诈模型 */
    private Integer sourceType;

    /** 来源中文名 */
    private String sourceName;

    /** 规则总数 */
    private long total;

    /** 启用数 */
    private long enabled;
}
