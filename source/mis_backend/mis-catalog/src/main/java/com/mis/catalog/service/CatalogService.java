package com.mis.catalog.service;

import com.mis.common.base.PageVO;
import com.mis.catalog.dto.CatalogQueryDTO;
import com.mis.catalog.dto.MappingMapDTO;
import com.mis.catalog.dto.MappingQueryDTO;
import com.mis.common.vo.ActionVO;
import com.mis.catalog.vo.CatalogStatsVO;
import com.mis.catalog.vo.CatalogVO;
import com.mis.catalog.vo.ItemMappingVO;

/**
 * 医保三大目录 + 院内项目对照
 */
public interface CatalogService {

    PageVO<CatalogVO> catalogPage(CatalogQueryDTO query);

    CatalogStatsVO catalogStats();

    PageVO<ItemMappingVO> mappingPage(MappingQueryDTO query);

    ActionVO map(MappingMapDTO dto);

    ActionVO unmap(Long id);

    ActionVO autoMatch();
}
