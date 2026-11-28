package com.mis.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.mis.common.base.PageVO;
import com.mis.dto.TodoHandleDTO;
import com.mis.dto.TodoQueryDTO;
import com.mis.entity.SysTodo;
import com.mis.entity.MisPendingSettle;
import com.mis.entity.MisFeeAudit;
import com.mis.entity.MisRecon;
import com.mis.entity.MisSettleList;
import com.mis.entity.MisMonthly;
import com.mis.entity.MifSuspicion;
import com.mis.entity.MifRecover;
import com.mis.mapper.SysTodoMapper;
import com.mis.mapper.MisPendingSettleMapper;
import com.mis.mapper.MisFeeAuditMapper;
import com.mis.mapper.MisReconMapper;
import com.mis.mapper.MisSettleListMapper;
import com.mis.mapper.MisMonthlyMapper;
import com.mis.mapper.MifSuspicionMapper;
import com.mis.mapper.MifRecoverMapper;
import com.mis.service.TodoService;
import com.mis.vo.ActionVO;
import com.mis.vo.TodoVO;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.BeanUtils;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * 待办任务服务实现
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class TodoServiceImpl implements TodoService {

    private final SysTodoMapper todoMapper;
    private final MisPendingSettleMapper pendingMapper;
    private final MisFeeAuditMapper auditMapper;
    private final MisReconMapper reconMapper;
    private final MisSettleListMapper settleListMapper;
    private final MisMonthlyMapper monthlyMapper;
    private final MifSuspicionMapper suspicionMapper;
    private final MifRecoverMapper recoverMapper;

    /** 静态门面：业务模块可直接调用，无需注入本 Service */
    private static TodoService facade;

    /**
     * 由 Spring 注入自身引用（用 ObjectProvider 避免构造期循环依赖）。
     * 用法：TodoServiceImpl.pushTodo(...) —— 业务模块零注入成本。
     */
    @org.springframework.context.annotation.Lazy
    @org.springframework.beans.factory.annotation.Autowired
    public void setFacade(TodoService self) {
        facade = self;
    }

    /**
     * 静态推待办入口（供各业务模块调用）。
     * 失败不抛异常——待办是辅助能力，不能因为它拖垮主业务。
     */
    public static Long pushTodo(String todoType, String title, String bizType, Long bizId, String bizNo,
                                String assignee, Long assigneeId, Integer priority) {
        try {
            if (facade == null) {
                return null;
            }
            return facade.push(todoType, title, bizType, bizId, bizNo, assignee, assigneeId, priority);
        } catch (Exception ex) {
            log.warn("[待办] 推送失败（不影响主流程）：{} - {}", title, ex.getMessage());
            return null;
        }
    }

    /**
     * 静态关待办入口（业务办结时调用）。
     */
    public static int closeTodo(String bizType, Long bizId, String opinion) {
        try {
            if (facade == null) {
                return 0;
            }
            return facade.closeByBiz(bizType, bizId, opinion);
        } catch (Exception ex) {
            log.warn("[待办] 关闭失败（不影响主流程）：{}", ex.getMessage());
            return 0;
        }
    }

    @Override
    public Long push(String todoType, String title, String bizType, Long bizId, String bizNo,
                     String assignee, Long assigneeId, Integer priority) {
        // 同业务对象 + 同类型已有未完成待办则不重复推送
        if (bizType != null && bizId != null) {
            Long exists = todoMapper.selectCount(new LambdaQueryWrapper<SysTodo>()
                    .eq(SysTodo::getBizType, bizType)
                    .eq(SysTodo::getBizId, bizId)
                    .eq(SysTodo::getTodoType, todoType)
                    .in(SysTodo::getStatus, 0, 1));
            if (exists != null && exists > 0) {
                return null;
            }
        }
        SysTodo t = new SysTodo();
        t.setTodoType(todoType);
        t.setTodoTitle(title);
        t.setBizType(bizType);
        t.setBizId(bizId);
        t.setBizNo(bizNo);
        t.setAssignee(assignee);
        t.setAssigneeId(assigneeId);
        t.setPriority(priority == null ? 2 : priority);
        t.setStatus(0);
        todoMapper.insert(t);
        return t.getId();
    }

    @Override
    public int closeByBiz(String bizType, Long bizId, String opinion) {
        if (bizType == null || bizId == null) {
            return 0;
        }
        List<SysTodo> list = todoMapper.selectList(new LambdaQueryWrapper<SysTodo>()
                .eq(SysTodo::getBizType, bizType)
                .eq(SysTodo::getBizId, bizId)
                .in(SysTodo::getStatus, 0, 1));
        for (SysTodo t : list) {
            t.setStatus(2);
            t.setFinishTime(LocalDateTime.now());
            t.setFinishOpinion(opinion);
            todoMapper.updateById(t);
        }
        return list.size();
    }

    @Override
    public PageVO<TodoVO> page(TodoQueryDTO q) {
        LambdaQueryWrapper<SysTodo> mw = new LambdaQueryWrapper<>();
        if (StringUtils.hasText(q.getTodoType())) {
            mw.eq(SysTodo::getTodoType, q.getTodoType());
        }
        if (StringUtils.hasText(q.getBizType())) {
            mw.eq(SysTodo::getBizType, q.getBizType());
        }
        if (StringUtils.hasText(q.getAssignee())) {
            mw.like(SysTodo::getAssignee, q.getAssignee());
        }
        if (q.getPriority() != null) {
            mw.eq(SysTodo::getPriority, q.getPriority());
        }
        if (q.getStatus() != null) {
            mw.eq(SysTodo::getStatus, q.getStatus());
        }
        if (StringUtils.hasText(q.getKeyword())) {
            mw.and(w -> w.like(SysTodo::getTodoTitle, q.getKeyword())
                    .or().like(SysTodo::getBizNo, q.getKeyword()));
        }
        mw.orderByAsc(SysTodo::getPriority).orderByDesc(SysTodo::getCreateTime);

        IPage<SysTodo> pg = todoMapper.selectPage(new Page<>(q.getPage(), q.getSize()), mw);
        List<TodoVO> list = new ArrayList<>();
        for (SysTodo e : pg.getRecords()) {
            list.add(toVO(e));
        }
        return PageVO.of(list, pg.getTotal());
    }

    @Override
    public Map<String, Long> countByStatus() {
        Map<String, Long> m = new HashMap<>();
        m.put("待处理", 0L);
        m.put("处理中", 0L);
        m.put("已完成", 0L);
        m.put("已取消", 0L);
        for (SysTodo t : todoMapper.selectList(new LambdaQueryWrapper<SysTodo>()
                .select(SysTodo::getStatus))) {
            String k = switch (t.getStatus() == null ? 0 : t.getStatus()) {
                case 1 -> "处理中";
                case 2 -> "已完成";
                case 3 -> "已取消";
                default -> "待处理";
            };
            m.merge(k, 1L, Long::sum);
        }
        return m;
    }

    @Override
    public ActionVO handle(TodoHandleDTO dto) {
        SysTodo t = todoMapper.selectById(dto.getId());
        if (t == null) {
            return ActionVO.fail("待办不存在");
        }
        if (t.getStatus() != null && (t.getStatus() == 2 || t.getStatus() == 3)) {
            return ActionVO.fail("该待办已处理，不能重复操作");
        }
        t.setStatus(dto.getStatus());
        t.setFinishTime(LocalDateTime.now());
        t.setFinishOpinion(dto.getFinishOpinion());
        todoMapper.updateById(t);
        return ActionVO.ok();
    }

    @Override
    public int syncFromBusiness() {
        int n = 0;

        // 1) 待结算业务（经办窗口）
        for (MisPendingSettle p : pendingMapper.selectList(new LambdaQueryWrapper<MisPendingSettle>()
                .eq(MisPendingSettle::getStatus, 1))) {
            n += created(push("mis_settle_pending",
                    "待结算：" + (p.getPatientName() == null ? "" : p.getPatientName()) + " " + p.getBizNo(),
                    "mis_pending_settle", p.getId(), p.getBizNo(), "经办员A", 2L, 1));
        }

        // 2) 费用审核
        for (MisFeeAudit a : auditMapper.selectList(new LambdaQueryWrapper<MisFeeAudit>()
                .eq(MisFeeAudit::getStatus, "待审核"))) {
            n += created(push("mis_fee_audit",
                    "费用审核待办：" + a.getBillNo() + " " + (a.getReason() == null ? "" : a.getReason()),
                    "mis_fee_audit", a.getId(), a.getBillNo(), "审核员B", 3L, 1));
        }

        // 3) 账期待对账
        for (MisRecon r : reconMapper.selectList(new LambdaQueryWrapper<MisRecon>()
                .eq(MisRecon::getStatus, "待对账"))) {
            n += created(push("mis_recon", r.getPeriod() + " 账期待对账",
                    "mis_recon", r.getId(), r.getPeriod(), "基金财务", 4L, 2));
        }

        // 4) 结算清单待质控（对应 4104 质控结果下发前的节点）
        for (MisSettleList l : settleListMapper.selectList(new LambdaQueryWrapper<MisSettleList>()
                .eq(MisSettleList::getCheckStatus, 0))) {
            n += created(push("mis_settle_list", "结算清单待质控：" + l.getListNo(),
                    "mis_settle_list", l.getId(), l.getListNo(), "审核员B", 3L, 2));
        }
        // 4.1) 质控退回的清单：待经办科室整改重传（与待质控分开计数）
        for (MisSettleList l : settleListMapper.selectList(new LambdaQueryWrapper<MisSettleList>()
                .eq(MisSettleList::getCheckStatus, 2))) {
            n += created(push("mis_settle_list_rect", "清单退回整改：" + l.getListNo(),
                    "mis_settle_list", l.getId(), l.getListNo(), "经办员A", 2L, 1));
        }

        // 5) 监管疑点待核实
        for (MifSuspicion s : suspicionMapper.selectList(new LambdaQueryWrapper<MifSuspicion>()
                .eq(MifSuspicion::getStatus, "待核实"))) {
            n += created(push("mif_suspicion",
                    "疑点稽核待核实：" + s.getSuspicionNo() + " " + (s.getReason() == null ? "" : s.getReason()),
                    "mif_suspicion", s.getId(), s.getSuspicionNo(), "审核员B", 3L, 1));
        }

        // 6) 违规资金待追回
        for (MifRecover r : recoverMapper.selectList(new LambdaQueryWrapper<MifRecover>()
                .eq(MifRecover::getStatus, "待追回"))) {
            n += created(push("mif_recover",
                    "违规资金待追回：" + r.getRecoverNo() + " " + (r.getRecoverAmount() == null ? "" : r.getRecoverAmount()),
                    "mif_recover", r.getId(), r.getRecoverNo(), "审核员B", 3L, 1));
        }

        // 7) 月度结算节点：已申报待审核 / 已审核待拨付
        for (MisMonthly m : monthlyMapper.selectList(new LambdaQueryWrapper<MisMonthly>()
                .in(MisMonthly::getStatus, 1, 2))) {
            String title = m.getStatus() == 1
                    ? "月度结算待审核：" + m.getMonth()
                    : "月度拨付待执行：" + m.getMonth();
            n += created(push("mis_monthly", title, "mis_monthly", m.getId(), m.getMonth(), "基金财务", 4L, 1));
        }
        return n;
    }

    @Override
    public Map<String, Long> countOpenByType() {
        Map<String, Long> m = new HashMap<>();
        for (SysTodo t : todoMapper.selectList(new LambdaQueryWrapper<SysTodo>()
                .in(SysTodo::getStatus, 0, 1))) {
            if (t.getTodoType() != null) {
                m.merge(t.getTodoType(), 1L, Long::sum);
            }
        }
        return m;
    }

    /** 推送成功返回 1，重复/失败返回 0 */
    private int created(Long id) {
        return id == null ? 0 : 1;
    }

    private TodoVO toVO(SysTodo e) {
        TodoVO vo = new TodoVO();
        BeanUtils.copyProperties(e, vo);
        vo.setRoute(routeOf(e.getBizType()));
        return vo;
    }

    /** 业务类型 → 前端路由（让待办能直接点进单据） */
    private String routeOf(String bizType) {
        if (bizType == null) {
            return null;
        }
        return switch (bizType) {
            case "mis_pending_settle", "mis_settle_pending" -> "/settlement/gateway";
            case "mis_bill", "mis_settlement" -> "/settlement/bill";
            case "mis_fee_audit" -> "/audit/fee";
            case "mis_recon" -> "/reconciliation";
            case "mis_settle_list", "mis_settle_list_rect" -> "/settle/list";
            case "mif_suspicion" -> "/supervise/suspicion";
            case "mif_recover" -> "/supervise/recover";
            case "mis_monthly" -> "/settlement/monthly";
            case "mif_fraud_clue" -> "/supervise/fraud";
            case "mif_stock_check" -> "/supervise/stock";
            default -> null;
        };
    }
}
