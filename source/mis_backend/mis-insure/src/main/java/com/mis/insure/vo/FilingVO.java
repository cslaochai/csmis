package com.mis.insure.vo;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.fasterxml.jackson.databind.annotation.JsonSerialize;
import com.fasterxml.jackson.databind.ser.std.ToStringSerializer;
import lombok.Data;

import java.io.Serializable;
import java.time.LocalDate;
import java.time.LocalDateTime;

/**
 * 异地就医备案出参：备案列表行。
 * 码值与中文并存，前端下拉回显用 code，列表展示用 label（也可直接用字典渲染）。
 */
@Data
public class FilingVO implements Serializable {

    @JsonSerialize(using = ToStringSerializer.class)
    private Long id;
    private String name;
    private String idCardMask;

    private String insuranceArea;
    private String insuranceAreaCode;

    private String hospital;
    private String medinsCode;

    private String reason;
    private String reasonCode;
    /** 备案原因中文（服务端按字典回填，避免前端再查一次） */
    private String reasonLabel;

    private String fromArea;
    private String toAreaCode;

    @JsonFormat(pattern = "yyyy-MM-dd")
    private LocalDate validStart;
    @JsonFormat(pattern = "yyyy-MM-dd")
    private LocalDate validEnd;

    /** 状态码值（0-审核中 1-已备案 2-已失效 3-已撤销 4-已驳回） */
    private Integer status;
    /** 状态中文 */
    private String statusLabel;

    @JsonFormat(pattern = "yyyy-MM-dd")
    private LocalDate applyTime;
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime createTime;
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private LocalDateTime updateTime;
}
