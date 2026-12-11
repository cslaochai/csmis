package com.mis.insure.mapper;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

/**
 * 行政区划只读查询（异地备案落码值时补中文，双向兜底）。
 * 区划主数据归 mis-ms-sys 维护，这里只做本地读取，避免模块间强依赖。
 */
@Mapper
public interface AreaLookupMapper {

    @Select("SELECT area_name FROM sys_area WHERE area_code = #{areaCode} AND status = 1 LIMIT 1")
    String selectNameByCode(@Param("areaCode") String areaCode);

    @Select("SELECT area_code FROM sys_area WHERE area_name = #{areaName} AND status = 1 "
            + "ORDER BY area_level DESC LIMIT 1")
    String selectCodeByName(@Param("areaName") String areaName);
}
