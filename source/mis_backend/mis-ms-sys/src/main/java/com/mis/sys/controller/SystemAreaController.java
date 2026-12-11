package com.mis.sys.controller;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.mis.common.base.Result;
import com.mis.sys.entity.SysArea;
import com.mis.sys.mapper.SysAreaMapper;
import com.mis.sys.vo.AreaNodeVO;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * 行政区划（只读）：参保地 / 就医地等地址类字段的下拉数据源。
 * 主数据维护归 sys_area 表，前端级联选择器直接用 /tree 的 value/label/children。
 */
@RestController
@RequestMapping("/system/area")
@RequiredArgsConstructor
public class SystemAreaController {

    private final SysAreaMapper areaMapper;

    /**
     * 行政区划树。
     *
     * @param maxLevel 最深层级，默认 3（省/市/区县）；跨省备案传 2 只到地市
     */
    @GetMapping("/tree")
    public Result<List<AreaNodeVO>> tree(@RequestParam(defaultValue = "3") Integer maxLevel) {
        List<SysArea> rows = areaMapper.selectList(new LambdaQueryWrapper<SysArea>()
                .eq(SysArea::getStatus, 1)
                .le(SysArea::getAreaLevel, maxLevel == null ? 3 : maxLevel)
                .orderByAsc(SysArea::getAreaLevel)
                .orderByAsc(SysArea::getSortOrder));
        return Result.success(buildTree(rows));
    }

    private List<AreaNodeVO> buildTree(List<SysArea> rows) {
        Map<String, AreaNodeVO> byCode = new HashMap<>();
        for (SysArea a : rows) {
            AreaNodeVO n = new AreaNodeVO();
            n.setValue(a.getAreaCode());
            n.setLabel(a.getAreaName());
            n.setParentCode(a.getParentCode());
            n.setAreaLevel(a.getAreaLevel());
            byCode.put(a.getAreaCode(), n);
        }
        List<AreaNodeVO> roots = new ArrayList<>();
        for (AreaNodeVO n : byCode.values()) {
            AreaNodeVO parent = n.getParentCode() == null ? null : byCode.get(n.getParentCode());
            if (parent == null) {
                roots.add(n);
            } else {
                parent.getChildren().add(n);
            }
        }
        roots.sort((a, b) -> a.getValue().compareTo(b.getValue()));
        return roots;
    }
}
