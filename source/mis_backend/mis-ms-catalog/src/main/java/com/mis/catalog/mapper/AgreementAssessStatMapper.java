package com.mis.catalog.mapper;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

import java.util.List;
import java.util.Map;

/**
 * 年度考核取数：全部来自机构在系统里真实发生的业务数据，不读人工填写的分数。
 * 每条口径都限定在考核年度（自然年 1.1-12.31）内。
 */
@Mapper
public interface AgreementAssessStatMapper {

    /**
     * 一次性取回该机构考核年度内所有原子指标，返回 metric_key / num。
     */
    @Select("""
            SELECT 'PRE_HIT' AS metric_key, COUNT(1) AS num FROM mif_precheck_result
              WHERE medins_code = #{code} AND YEAR(hit_time) = #{year}
            UNION ALL
            SELECT 'PRE_UNHANDLED', COUNT(1) FROM mif_precheck_result
              WHERE medins_code = #{code} AND YEAR(hit_time) = #{year} AND handle_status = 0
            UNION ALL
            SELECT 'SETTLE_TOTAL', COUNT(1) FROM mis_settle_list
              WHERE medins_code = #{code} AND YEAR(upload_time) = #{year}
            UNION ALL
            SELECT 'SETTLE_PROBLEM', COUNT(1) FROM mis_settle_list
              WHERE medins_code = #{code} AND YEAR(upload_time) = #{year} AND check_status = 2
            UNION ALL
            SELECT 'SETTLE_UNCHECKED', COUNT(1) FROM mis_settle_list
              WHERE medins_code = #{code} AND YEAR(upload_time) = #{year} AND check_status = 0
            UNION ALL
            SELECT 'STOCK_ITEM', COALESCE(SUM(item_count), 0) FROM mif_stock_check
              WHERE medins_code = #{code} AND YEAR(check_date) = #{year}
                AND status IN (2, 3) AND item_count > 0
                AND NOT (diff_count = item_count AND ABS(diff_amount) > 50000)
            UNION ALL
            SELECT 'STOCK_DIFF', COALESCE(SUM(diff_count), 0) FROM mif_stock_check
              WHERE medins_code = #{code} AND YEAR(check_date) = #{year}
                AND status IN (2, 3) AND item_count > 0
                AND NOT (diff_count = item_count AND ABS(diff_amount) > 50000)
            UNION ALL
            SELECT 'SELF_TOTAL', COUNT(1) FROM mif_self_check
              WHERE medins_code = #{code} AND YEAR(start_date) = #{year}
            UNION ALL
            SELECT 'SELF_UNFINISHED', COUNT(1) FROM mif_self_check
              WHERE medins_code = #{code} AND YEAR(start_date) = #{year} AND status < 5
            UNION ALL
            SELECT 'CLUE_TOTAL', COUNT(1) FROM mif_fraud_clue
              WHERE medins_code = #{code} AND YEAR(create_time) = #{year}
            UNION ALL
            SELECT 'CLUE_CONFIRMED', COUNT(1) FROM mif_fraud_clue
              WHERE medins_code = #{code} AND YEAR(create_time) = #{year} AND status IN (2, 4)
            UNION ALL
            SELECT 'QUALITY_TOTAL', COUNT(1) FROM mif_quality_result
              WHERE medins_code = #{code} AND YEAR(check_time) = #{year}
            UNION ALL
            SELECT 'QUALITY_UNHANDLED', COUNT(1) FROM mif_quality_result
              WHERE medins_code = #{code} AND YEAR(check_time) = #{year} AND handle_status = 0
            UNION ALL
            SELECT 'TRACE_BATCH', COUNT(DISTINCT MONTH(upload_time)) FROM mif_trace_batch
              WHERE medins_code = #{code} AND YEAR(upload_time) = #{year}
            UNION ALL
            SELECT 'PENALTY_POINT', COALESCE(SUM(
                     CASE WHEN penalty_type IN ('4','解除') THEN 15
                          WHEN penalty_type IN ('3','暂停') THEN 12
                          WHEN penalty_type IN ('2','罚款') THEN 6
                          WHEN penalty_type IN ('1','警告') THEN 3
                          ELSE 0 END), 0) FROM mif_penalty
              WHERE medins_code = #{code} AND YEAR(penalty_date) = #{year}
            UNION ALL
            SELECT 'PENALTY_VETO', COUNT(1) FROM mif_penalty
              WHERE medins_code = #{code} AND YEAR(penalty_date) = #{year}
                AND penalty_type IN ('3','4','暂停','解除')
            UNION ALL
            SELECT 'MSG_TOTAL', COUNT(1) FROM mis_message
              WHERE medins_code = #{code} AND YEAR(create_time) = #{year}
            UNION ALL
            SELECT 'MSG_FAIL', COUNT(1) FROM mis_message
              WHERE medins_code = #{code} AND YEAR(create_time) = #{year} AND success = 0
            UNION ALL
            SELECT 'MATCH_TOTAL', COUNT(1) FROM mis_item_mapping
              WHERE medins_code = #{code}
            UNION ALL
            SELECT 'MATCH_UNMAPPED', COUNT(1) FROM mis_item_mapping
              WHERE medins_code = #{code} AND mapped = 0
            """)
    List<Map<String, Object>> metrics(@Param("code") String code, @Param("year") int year);
}

