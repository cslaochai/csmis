package com.mis.settle.mapper;

import lombok.Data;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Options;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;

/**
 * DRG 结算读写：清单头 + 诊断/手术明细（分组事实来源）+ 病组结算单。
 */
@Mapper
public interface DrgSettleMapper {

    /** 清单头（4101 上传时落的那一行） */
    @Select("""
            SELECT id, list_no AS listNo, medins_code AS medinsCode, patient_name AS patientName,
                   total_amount AS totalAmount, insurance_pay AS insurancePay, encounter_type AS encounterType
              FROM mis_settle_list
             WHERE list_no = #{no}
             ORDER BY id DESC LIMIT 1
            """)
    ListRow list(@Param("no") String listNo);

    @Select("""
            SELECT diag_type AS diagType, diag_code AS diagCode, diag_name AS diagName,
                   admit_condition AS admitCondition
              FROM mis_list_diag WHERE list_id = #{listId} ORDER BY id
            """)
    List<DiagRow> diags(@Param("listId") Long listId);

    @Select("""
            SELECT oper_seq AS operSeq, oper_code AS operCode, oper_name AS operName
              FROM mis_list_oper WHERE list_id = #{listId} ORDER BY oper_seq, id
            """)
    List<OperRow> opers(@Param("listId") Long listId);

    /** 重报覆盖：同一清单号先清诊断再重落，避免上一版多出来的诊断残留导致分组漂移 */
    @Delete("DELETE FROM mis_list_diag WHERE list_id = #{listId}")
    int clearDiags(@Param("listId") Long listId);

    @Insert("""
            INSERT INTO mis_list_diag (list_id, list_no, diag_type, diag_code, diag_name, admit_condition)
            VALUES (#{listId}, #{listNo}, #{diagType}, #{diagCode}, #{diagName}, #{admitCondition})
            """)
    int insertDiag(@Param("listId") Long listId, @Param("listNo") String listNo,
                   @Param("diagType") String diagType, @Param("diagCode") String diagCode,
                   @Param("diagName") String diagName, @Param("admitCondition") String admitCondition);

    @Delete("DELETE FROM mis_list_oper WHERE list_id = #{listId}")
    int clearOpers(@Param("listId") Long listId);

    @Insert("""
            INSERT INTO mis_list_oper (list_id, list_no, oper_seq, oper_code, oper_name, oper_date)
            VALUES (#{listId}, #{listNo}, #{operSeq}, #{operCode}, #{operName}, #{operDate})
            """)
    int insertOper(@Param("listId") Long listId, @Param("listNo") String listNo,
                   @Param("operSeq") Integer operSeq, @Param("operCode") String operCode,
                   @Param("operName") String operName, @Param("operDate") LocalDate operDate);

    @Select("SELECT id FROM mis_drg_settle WHERE settle_no = #{no} LIMIT 1")
    Long findId(@Param("no") String settleNo);

    @Select("""
            SELECT settle_no AS settleNo, drg_code AS drgCode, drg_name AS drgName, grouper_version AS grouperVersion,
                   weight, rate, coefficient, standard_amount AS standardAmount, actual_amount AS actualAmount,
                   pay_amount AS payAmount, profit_loss AS profitLoss, status, rule_note AS ruleNote
              FROM mis_drg_settle WHERE settle_no = #{no} LIMIT 1
            """)
    SettleRow settle(@Param("no") String settleNo);

    @Insert("""
            INSERT INTO mis_drg_settle (settle_no, visit_id, person_id, medins_code, drg_code, drg_name,
                   grouper_version, weight, rate, coefficient, standard_amount, actual_amount, pay_amount,
                   profit_loss, status, rule_note, group_time)
            VALUES (#{settleNo}, #{visitId}, #{personId}, #{medinsCode}, #{drgCode}, #{drgName},
                   #{grouperVersion}, #{weight}, #{rate}, #{coefficient}, #{standardAmount}, #{actualAmount},
                   #{payAmount}, #{profitLoss}, #{status}, #{ruleNote}, #{groupTime})
            """)
    @Options(useGeneratedKeys = true, keyProperty = "id")
    int insert(SettleRow row);

    @Update("""
            UPDATE mis_drg_settle SET drg_code = #{drgCode}, drg_name = #{drgName}, grouper_version = #{grouperVersion},
                   weight = #{weight}, rate = #{rate}, coefficient = #{coefficient},
                   standard_amount = #{standardAmount}, actual_amount = #{actualAmount}, pay_amount = #{payAmount},
                   profit_loss = #{profitLoss}, status = #{status}, rule_note = #{ruleNote}, group_time = #{groupTime}
             WHERE id = #{id}
            """)
    int update(SettleRow row);

    @Insert("""
            INSERT INTO mif_drg_result (grouper_id, drg_code, drg_name, weight, rate, coefficient,
                   standard_amount, actual_amount, group_time)
            VALUES (#{grouperId}, #{drgCode}, #{drgName}, #{weight}, #{rate}, #{coefficient},
                   #{standardAmount}, #{actualAmount}, #{groupTime})
            """)
    int insertResult(SettleRow row);

    @Data
    class ListRow {
        private Long id;
        private String listNo;
        private String medinsCode;
        private String patientName;
        private BigDecimal totalAmount;
        private BigDecimal insurancePay;
        private String encounterType;
    }

    @Data
    class DiagRow {
        private String diagType;
        private String diagCode;
        private String diagName;
        private String admitCondition;
    }

    @Data
    class OperRow {
        private Integer operSeq;
        private String operCode;
        private String operName;
    }

    @Data
    class SettleRow {
        private Long id;
        private String settleNo;
        private Long visitId;
        private Long personId;
        private String medinsCode;
        private String drgCode;
        private String drgName;
        private String grouperVersion;
        private BigDecimal weight;
        private BigDecimal rate;
        private BigDecimal coefficient;
        private BigDecimal standardAmount;
        private BigDecimal actualAmount;
        private BigDecimal payAmount;
        private BigDecimal profitLoss;
        /** 状态（0-待入组 1-已入组 2-已结算 3-已调整） */
        private String status;
        private String ruleNote;
        private LocalDateTime groupTime;
        private Long grouperId;
    }
}