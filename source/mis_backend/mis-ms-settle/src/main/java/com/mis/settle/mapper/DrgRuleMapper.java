package com.mis.settle.mapper;

import lombok.Data;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

import java.math.BigDecimal;
import java.util.List;

/**
 * DRG 分组规则只读访问（MDC / ADRG / DRG / 码集合 / 并发症目录 + 权重费率系数）。
 *
 * <p>规则数据由医院端分组方案经一次性同步脚本搬到医保端（见 cslk/workspace/_sync_drg_rules_to_mis.mjs），
 * 之后两端各跑各的分组器、按同一套规则出结果——这才是「院内预判 vs 医保核定」可比的前提。
 */
@Mapper
public interface DrgRuleMapper {

    @Select("""
            SELECT grouper_code AS schemeCode, grouper_name AS schemeName, grouper_version AS version,
                   rule_source AS ruleSource, verified
              FROM mif_drg_grouper WHERE status = '1' ORDER BY id DESC LIMIT 1
            """)
    HeaderRow header();

    @Select("""
            SELECT mdc_code AS mdcCode, mdc_name AS mdcName, mdc_rule AS mdcRule,
                   pre_group_flag AS preGroupFlag, group_step AS groupStep, sort_no AS sortNo
              FROM mif_drg_mdc
             WHERE version = #{v} AND status = 1
             ORDER BY group_step, sort_no
            """)
    List<MdcRow> mdcs(@Param("v") String version);

    @Select("""
            SELECT adrg_code AS adrgCode, adrg_name AS adrgName, mdc_code AS mdcCode, adrg_rule AS adrgRule,
                   sort_no AS sortNo, row_kind AS rowKind
              FROM mif_drg_adrg
             WHERE version = #{v} AND status = 1
             ORDER BY sort_no
            """)
    List<AdrgRow> adrgs(@Param("v") String version);

    @Select("""
            SELECT drg_code AS drgCode, drg_name AS drgName, adrg_code AS adrgCode, drg_rule AS drgRule,
                   weight, sort_no AS sortNo, row_kind AS rowKind
              FROM mif_drg_drg
             WHERE version = #{v} AND status = 1
             ORDER BY sort_no, drg_code
            """)
    List<DrgRow> drgs(@Param("v") String version);

    @Select("""
            SELECT set_code AS setCode, icd_code AS icdCode
              FROM mif_drg_set WHERE version = #{v} AND status = 1
            """)
    List<SetRow> sets(@Param("v") String version);

    @Select("""
            SELECT icd_code AS icdCode, cc_level AS ccLevel, excl_group AS exclGroup
              FROM mif_drg_ccmcc WHERE version = #{v} AND status = 1
            """)
    List<CcRow> ccs(@Param("v") String version);

    /** 权重：同一 DRG 可能有多年度，取最新年度 */
    @Select("""
            SELECT weight FROM mif_drg_weight
             WHERE drg_code = #{code} ORDER BY year DESC LIMIT 1
            """)
    BigDecimal weight(@Param("code") String code);

    /** 费率：统筹区年度费率，取最新年度（仿真里只有一个统筹区） */
    @Select("SELECT rate FROM mif_drg_rate ORDER BY year DESC LIMIT 1")
    BigDecimal rate();

    /** 机构系数：取该机构最新年度 */
    @Select("""
            SELECT coefficient FROM mif_drg_coefficient
             WHERE medins_code = #{code} ORDER BY year DESC LIMIT 1
            """)
    BigDecimal coefficient(@Param("code") String medinsCode);

    @Select("SELECT COUNT(*) FROM mif_drg_mdc WHERE version = #{v} AND status = 1")
    int mdcCount(@Param("v") String version);

    @Data
    class HeaderRow {
        private String schemeCode;
        private String schemeName;
        private String version;
        private String ruleSource;
        private Integer verified;
    }

    @Data
    class MdcRow {
        private String mdcCode;
        private String mdcName;
        private String mdcRule;
        private Integer preGroupFlag;
        private Integer groupStep;
        private Integer sortNo;
    }

    @Data
    class AdrgRow {
        private String adrgCode;
        private String adrgName;
        private String mdcCode;
        private String adrgRule;
        private Integer sortNo;
        private Integer rowKind;
    }

    @Data
    class DrgRow {
        private String drgCode;
        private String drgName;
        private String adrgCode;
        private String drgRule;
        private BigDecimal weight;
        private Integer sortNo;
        private Integer rowKind;
    }

    @Data
    class SetRow {
        private String setCode;
        private String icdCode;
    }

    @Data
    class CcRow {
        private String icdCode;
        private String ccLevel;
        private String exclGroup;
    }
}