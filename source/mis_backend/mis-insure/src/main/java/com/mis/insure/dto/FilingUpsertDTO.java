package com.mis.insure.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.fasterxml.jackson.databind.annotation.JsonSerialize;
import com.fasterxml.jackson.databind.ser.std.ToStringSerializer;
import lombok.Data;

import java.io.Serializable;
import java.time.LocalDate;

/**
 * 异地就医备案新增/修改
 * 码值字段：reasonCode、insuranceAreaCode、toAreaCode、medinsCode；
 * 同名字段（reason/insuranceArea/fromArea/hospital）由服务端按码值回填中文，前端可不传。
 */
@Data
public class FilingUpsertDTO implements Serializable {

    @JsonSerialize(using = ToStringSerializer.class)
    private Long id;

    private String name;
    private String idCardMask;

    /** 完整证件号码（备案核对主键）；传完整 18 位时服务端生成脱敏号，列表仍只展示掩码 */
    private String certno;

    /** 参保地行政区划代码（sys_area.area_code） */
    private String insuranceAreaCode;
    private String insuranceArea;

    /** 异地定点医疗机构编码（mis_agreement.medins_code） */
    private String medinsCode;
    private String hospital;

    /** 备案原因码值（字典 mis_filing_reason） */
    private String reasonCode;
    private String reason;

    /** 就医地行政区划代码（sys_area.area_code） */
    private String toAreaCode;
    private String fromArea;

    @JsonFormat(pattern = "yyyy-MM-dd")
    private LocalDate validStart;
    @JsonFormat(pattern = "yyyy-MM-dd")
    private LocalDate validEnd;
}
