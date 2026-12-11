package com.mis.insure.dto;

import com.fasterxml.jackson.databind.annotation.JsonSerialize;
import com.fasterxml.jackson.databind.ser.std.ToStringSerializer;
import lombok.Data;

import java.io.Serializable;

/**
 * 异地就医备案审核（通过/驳回）
 */
@Data
public class FilingAuditDTO implements Serializable {

    @JsonSerialize(using = ToStringSerializer.class)
    private Long id;

    /** true=审核通过置已备案；false=驳回置已驳回 */
    private boolean approve;
}
