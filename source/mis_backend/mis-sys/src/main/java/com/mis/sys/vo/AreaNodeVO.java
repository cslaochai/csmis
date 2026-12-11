package com.mis.sys.vo;

import lombok.Data;

import java.io.Serializable;
import java.util.ArrayList;
import java.util.List;

/**
 * 行政区划树节点（Element Plus Cascader 直接可用：value/label/children）
 */
@Data
public class AreaNodeVO implements Serializable {

    private String value;
    private String label;
    private String parentCode;
    private Integer areaLevel;
    private List<AreaNodeVO> children = new ArrayList<>();
}
