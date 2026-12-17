package com.mis.settle.drg;

import java.util.List;

/**
 * 分组事实（一次入组所需的全部病案维度，编码已归一）。
 *
 * <p>字段与官方规则 DSL 的变量一一对应：四个「码」变量走 {@link #codes(String)}，
 * 四个「数值」变量走 {@link #number(String)}；清单里没有的维度一律留 null，
 * 由求值器判成不命中——缺数据不等于满足条件。
 *
 * <p>医保端的数据来源是 4101 结算清单：主诊断取 diag_type=1，其他诊断取 diag_type=2，
 * 主手术取 oper_seq=1，其余为其他手术。性别/年龄清单里不带，相关规则（新生儿、
 * 精神科）在本端一律按「无值」处理——宁可判未入组，也不拿猜的值去套高权重组。
 *
 * @param mainDiag          主要诊断编码（ZYZD）
 * @param mainOpers         主要手术操作编码（ZYSS，可多条）
 * @param otherDiags        其他诊断编码（QTZD）
 * @param otherOpers        其他手术操作编码（QTSS）
 * @param gender            性别（XB，1-男 2-女）
 * @param age               年龄数字，配合 ageUnit
 * @param ageUnit           年龄单位（1-岁 2-月 3-天）
 * @param admissionWeightG  入院体重（克，XSRTZ）
 */
public record DrgFacts(String mainDiag,
                       List<String> mainOpers,
                       List<String> otherDiags,
                       List<String> otherOpers,
                       Integer gender,
                       Integer age,
                       Integer ageUnit,
                       Integer admissionWeightG) {

    public static final String VAR_MAIN_DIAG = "ZYZD";
    public static final String VAR_OTHER_DIAG = "QTZD";
    public static final String VAR_MAIN_OPER = "ZYSS";
    public static final String VAR_OTHER_OPER = "QTSS";
    public static final String VAR_AGE_YEAR = "NL";
    public static final String VAR_GENDER = "XB";
    public static final String VAR_NEONATAL_DAY = "XSRTL";
    public static final String VAR_ADMISSION_WEIGHT = "XSRTZ";

    /** 年龄单位：岁 */
    private static final int AGE_UNIT_YEAR = 1;
    /** 年龄单位：天 */
    private static final int AGE_UNIT_DAY = 3;

    public DrgFacts {
        mainDiag = DrgCodes.norm(mainDiag);
        mainOpers = DrgCodes.normList(mainOpers);
        otherDiags = DrgCodes.normList(otherDiags);
        otherOpers = DrgCodes.normList(otherOpers);
    }

    /**
     * 变量取值：码类变量返回编码列表（空列表 = 该维度无值），数值类变量返回空列表。
     */
    public List<String> codes(String var) {
        return switch (var) {
            case VAR_MAIN_DIAG -> List.of(mainDiag);
            case VAR_OTHER_DIAG -> otherDiags;
            case VAR_MAIN_OPER -> mainOpers;
            case VAR_OTHER_OPER -> otherOpers;
            default -> List.of();
        };
    }

    /**
     * 数值类变量取值；无法换算的（如年龄单位是「月」时的出生日龄）返回 null，判成不命中。
     */
    public Integer number(String var) {
        return switch (var) {
            // 周岁：按天/月记年龄的，不满 1 岁记 0 周岁（MDC P 的围手术期规则按 NL=0 判定）
            case VAR_AGE_YEAR -> age == null ? null
                    : (Integer.valueOf(AGE_UNIT_YEAR).equals(ageUnit) ? age : 0);
            case VAR_GENDER -> gender;
            // 出生日龄：只有按「天」记年龄时才是日龄
            case VAR_NEONATAL_DAY -> Integer.valueOf(AGE_UNIT_DAY).equals(ageUnit) ? age : null;
            case VAR_ADMISSION_WEIGHT -> admissionWeightG;
            default -> null;
        };
    }
}