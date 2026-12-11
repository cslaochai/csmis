package com.mis.settle.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.mis.common.base.PageVO;
import com.mis.common.config.UserContext;
import com.mis.common.dto.BizPageParam;
import com.mis.common.exception.BusinessException;
import com.mis.common.vo.ActionVO;
import com.mis.domain.entity.MisBill;
import com.mis.domain.entity.MisSettlement;
import com.mis.domain.mapper.MisBillMapper;
import com.mis.domain.mapper.MisSettlementMapper;
import com.mis.settle.entity.MisRecon;
import com.mis.settle.entity.MisSettleList;
import com.mis.settle.mapper.MisReconMapper;
import com.mis.settle.mapper.MisSettleListMapper;
import com.mis.settle.service.ReconService;
import com.mis.settle.vo.ReconDetailVO;
import com.mis.settle.vo.ReconVO;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.YearMonth;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.TreeSet;

/**
 * 结算对账实现（申报前置校验口径）。
 *
 * <p>三条与老实现不同的约定：
 * <ol>
 *   <li>台账是「2304 报盘 + 窗口结算」的同一本账，按账单号去重，2304 优先；</li>
 *   <li>账期一律按「结算日期」归月（台账 bill_date / 窗口 settle_time），
 *       清单跟着所属结算单走，上传月份只作为跨期补报的兜底，不再拿 upload_time 直接切账期；</li>
 *   <li>差异只认「台账申报 vs 清单申报」的配对差异；「平台核定 vs 机构申报」的金额差
 *       是审核扣款、政策核定的正常结果，单独展示，不作为对账失败的依据。</li>
 * </ol>
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class ReconServiceImpl implements ReconService {

    private static final BigDecimal TOLERANCE = new BigDecimal("0.01");
    private static final String STATUS_WAIT = "待对账";
    private static final String STATUS_DIFF = "存在差异";
    private static final String STATUS_DONE = "已对账";

    private final MisReconMapper reconMapper;
    private final MisSettlementMapper settlementMapper;
    private final MisBillMapper billMapper;
    private final MisSettleListMapper listMapper;

    // ================= 列表 =================

    @Override
    public PageVO<ReconVO> reconPage(BizPageParam q) {
        List<String> periods = periods();
        long page = q.getPage();
        long size = q.getSize();
        int from = (int) Math.min(Math.max(page - 1, 0) * size, periods.size());
        int to = (int) Math.min(from + size, periods.size());
        List<ReconVO> vos = new ArrayList<>();
        for (String p : periods.subList(from, to)) {
            vos.add(toVO(p));
        }
        return PageVO.of(vos, periods.size());
    }

    /** 账期候选：台账/窗口结算/清单真正出现过数据的月份，倒序。没有数据的空账期不上列表。 */
    private List<String> periods() {
        Set<String> set = new TreeSet<>(Comparator.reverseOrder());

        settlementMapper.selectList(new LambdaQueryWrapper<MisSettlement>()
                        .select(MisSettlement::getBillDate)
                        .isNotNull(MisSettlement::getBillDate))
                .forEach(s -> addIfMonth(set, monthOf(s.getBillDate())));

        billMapper.selectList(new LambdaQueryWrapper<MisBill>()
                        .select(MisBill::getSettleTime)
                        .isNotNull(MisBill::getSettleTime))
                .forEach(b -> addIfMonth(set, monthOf(b.getSettleTime().toLocalDate())));

        listMapper.selectList(new LambdaQueryWrapper<MisSettleList>()
                        .select(MisSettleList::getUploadTime)
                        .isNotNull(MisSettleList::getUploadTime))
                .forEach(l -> addIfMonth(set, monthOf(l.getUploadTime().toLocalDate())));

        return new ArrayList<>(set);
    }

    private ReconVO toVO(String period) {
        Snapshot s = snapshot(period);
        MisRecon stored = find(period);
        ReconVO vo = new ReconVO();
        vo.setPeriod(period);
        vo.setBillCount(s.billCount);
        vo.setListCount(s.listCount);
        vo.setDiffCount(s.diffCount);
        vo.setSettleAmount(s.totalAmount);
        vo.setInsurancePay(s.declared);
        vo.setPoolAmount(s.pool);
        vo.setDiff(s.diff);
        if (stored == null) {
            vo.setStatus(STATUS_WAIT);
            vo.setReceivedFromFund(BigDecimal.ZERO);
        } else {
            vo.setId(stored.getId());
            vo.setStatus(resolveStatus(stored, s));
            vo.setReceivedFromFund(nz(stored.getReceivedFromFund()));
            vo.setRemark(stored.getRemark());
            vo.setConfirmBy(stored.getConfirmBy());
            vo.setConfirmTime(stored.getConfirmTime());
            vo.setCreateTime(stored.getCreateTime());
        }
        return vo;
    }

    @Override
    public String state(String period) {
        return resolveStatus(find(period), snapshot(period));
    }

    /**
     * 状态判定：账期数据在确认后又有变动（新结算/补清单），上一次结论作废，回到待对账；
     * 否则以落库状态为准。
     */
    private String resolveStatus(MisRecon stored, Snapshot s) {
        if (stored == null) {
            return STATUS_WAIT;
        }
        boolean stale = !Objects.equals(stored.getBillCount(), s.billCount)
                || !Objects.equals(stored.getListCount(), s.listCount)
                || !Objects.equals(stored.getDiffCount(), s.diffCount);
        if (stale || stored.getStatus() == null) {
            return STATUS_WAIT;
        }
        return stored.getStatus();
    }

    // ================= 对账校验 =================

    @Override
    @Transactional(rollbackFor = Exception.class)
    public ActionVO doReconcile(String period) {
        Snapshot s = snapshot(period);
        MisRecon r = find(period);
        if (r == null) {
            r = new MisRecon();
            r.setPeriod(period);
            r.setReceivedFromFund(BigDecimal.ZERO);
        }
        r.setBillCount(s.billCount);
        r.setListCount(s.listCount);
        r.setDiffCount(s.diffCount);
        r.setSettleAmount(s.totalAmount);
        r.setInsurancePay(s.declared);
        r.setPoolAmount(s.pool);
        r.setDiff(s.diff);
        // 每执行一次都以当前数据重判：有差异就回到「存在差异」，旧结论不再顶用
        r.setStatus(s.diffCount > 0 ? STATUS_DIFF : STATUS_DONE);
        if (r.getId() == null) {
            reconMapper.insert(r);
        } else {
            reconMapper.updateById(r);
        }

        if (s.diffCount == 0) {
            return ActionVO.ok();
        }
        return ActionVO.fail(period + " 对账存在 " + s.diffCount + " 笔差异（"
                + s.diffSummary() + "）。台账申报 " + s.declared + "，清单申报 " + s.listDeclared
                + "。请点「对明细账」逐笔核实，确认后再申报月度结算");
    }

    // ================= 明细 =================

    @Override
    public List<ReconDetailVO> detail(String period) {
        return snapshot(period).rows;
    }

    @Override
    public List<ReconDetailVO> missingLists(String period) {
        return snapshot(period).rows.stream()
                .filter(r -> "缺清单".equals(r.getMatchStatus()))
                .toList();
    }

    // ================= 差异确认 =================

    @Override
    @Transactional(rollbackFor = Exception.class)
    public ActionVO confirmDiff(String period, String remark) {
        if (remark == null || remark.isBlank()) {
            return ActionVO.fail("差异核实结论不能为空");
        }
        MisRecon r = find(period);
        if (r == null) {
            return ActionVO.fail("账期尚未对账，请先执行对账校验");
        }
        if (STATUS_DONE.equals(r.getStatus())) {
            return ActionVO.fail("该账期已对账，无需重复确认");
        }
        r.setRemark(remark.trim());
        r.setConfirmBy(UserContext.username());
        r.setConfirmTime(LocalDateTime.now());
        r.setStatus(STATUS_DONE);
        reconMapper.updateById(r);
        log.info("[对账差异确认] {} 差异 {} 笔：{}", period, r.getDiffCount(), remark);
        return ActionVO.ok();
    }

    // ================= 内部：取数与逐笔配对 =================

    private Snapshot snapshot(String period) {
        YearMonth ym = parse(period);
        LocalDate start = ym.atDay(1);
        LocalDate end = ym.atEndOfMonth();
        Snapshot s = new Snapshot();

        // ---- 1. 平台台账：2304 报盘 + 窗口结算，同一账单号只留一条（2304 优先） ----
        Map<String, Ledger> valid = new LinkedHashMap<>();
        Map<String, Ledger> cancelled = new LinkedHashMap<>();
        Map<String, String> settlementNo2Key = new HashMap<>();

        List<MisSettlement> settles = settlementMapper.selectList(new LambdaQueryWrapper<MisSettlement>()
                .in(MisSettlement::getStatus, 1, 2)
                .between(MisSettlement::getBillDate, start, end)
                .orderByAsc(MisSettlement::getId));
        for (MisSettlement st : settles) {
            Ledger l = Ledger.of(st);
            String key = l.key();
            if (l.cancelled) {
                cancelled.putIfAbsent(key, l);
                continue;
            }
            Ledger prev = valid.get(key);
            // 同一账单既有窗口结算台账、又有 2304 报盘时以报盘为准（机构申报口径优先），
            // 窗口行只在没有报盘行时兜底
            boolean incomingIsReport = l.tradeNo == null || !l.tradeNo.startsWith("WIN");
            boolean prevIsWindow = prev != null && prev.tradeNo != null && prev.tradeNo.startsWith("WIN");
            if (prev == null || (prevIsWindow && incomingIsReport)) {
                valid.put(key, l);
            }
            if (st.getSettlementNo() != null && !st.getSettlementNo().isBlank()) {
                settlementNo2Key.putIfAbsent(st.getSettlementNo(), key);
            }
        }

        List<MisBill> bills = billMapper.selectList(new LambdaQueryWrapper<MisBill>()
                .eq(MisBill::getStatus, "已结算")
                .ge(MisBill::getSettleTime, start.atStartOfDay())
                .lt(MisBill::getSettleTime, end.plusDays(1).atStartOfDay())
                .orderByAsc(MisBill::getId));
        for (MisBill b : bills) {
            Ledger l = Ledger.of(b);
            valid.putIfAbsent(l.key(), l);
        }

        // ---- 2. 机构清单：账期跟着所属结算单走，跨月上传的按上传月兜底归集 ----
        List<String> billNos = new ArrayList<>();
        valid.values().forEach(l -> {
            if (l.billNo != null && !l.billNo.isBlank()) {
                billNos.add(l.billNo);
            }
        });
        cancelled.values().forEach(l -> {
            if (l.billNo != null && !l.billNo.isBlank()) {
                billNos.add(l.billNo);
            }
        });

        LambdaQueryWrapper<MisSettleList> lw = new LambdaQueryWrapper<MisSettleList>()
                .ne(MisSettleList::getCheckStatus, 3);
        if (billNos.isEmpty()) {
            lw.between(MisSettleList::getUploadTime, start.atStartOfDay(), end.plusDays(1).atStartOfDay());
        } else {
            lw.and(x -> x.between(MisSettleList::getUploadTime, start.atStartOfDay(), end.plusDays(1).atStartOfDay())
                    .or().in(MisSettleList::getBillNo, billNos));
        }
        List<MisSettleList> lists = listMapper.selectList(lw.orderByAsc(MisSettleList::getId));

        // ---- 3. 逐笔配对：账单号为自然键，清单号 ↔ 受理流水只在缺账单号时兜底 ----
        Map<String, ReconDetailVO> rows = new LinkedHashMap<>();
        for (Map.Entry<String, Ledger> e : valid.entrySet()) {
            rows.put(e.getKey(), toRow(e.getValue()));
        }
        for (MisSettleList l : lists) {
            String key = null;
            if (l.getBillNo() != null && !l.getBillNo().isBlank()) {
                key = billKey(l.getBillNo());
            }
            if ((key == null || !rows.containsKey(key)) && l.getListNo() != null) {
                String byNo = settlementNo2Key.get(l.getListNo());
                if (byNo != null) {
                    key = byNo;
                }
            }
            if (key == null || !rows.containsKey(key)) {
                key = "L:" + (l.getListNo() == null ? l.getId() : l.getListNo());
            }
            ReconDetailVO row = rows.computeIfAbsent(key, k -> {
                ReconDetailVO v = new ReconDetailVO();
                v.setBillNo(l.getBillNo());
                v.setListNo(l.getListNo());
                v.setPatientName(l.getPatientName());
                v.setInsuranceType(l.getInsuranceType());
                v.setEncounterType(l.getEncounterType());
                v.setMedinsCode(l.getMedinsCode());
                return v;
            });
            row.setListNo(l.getListNo());
            row.setListPay(nz(l.getInsurancePay()));
            row.setListUploadTime(l.getUploadTime());
            row.setPeriodTag(l.getUploadTime() != null && !monthOf(l.getUploadTime().toLocalDate()).equals(period)
                    ? "跨期补报" : "本期");
        }

        // ---- 4. 判结果 ----
        for (Map.Entry<String, ReconDetailVO> e : rows.entrySet()) {
            ReconDetailVO row = e.getValue();
            boolean ledgerOnly = row.getLedgerPay() != null && row.getListPay() == null;
            boolean listOnly = row.getLedgerPay() == null && row.getListPay() != null;
            if (ledgerOnly) {
                row.setMatchStatus("缺清单");
                row.setDiff(scale(row.getLedgerPay()));
            } else if (listOnly) {
                row.setMatchStatus(cancelled.containsKey(e.getKey()) ? "台账已撤销" : "仅清单");
                row.setDiff(scale(nz(row.getListPay()).negate()));
            } else {
                BigDecimal d = scale(nz(row.getLedgerPay()).subtract(nz(row.getListPay())));
                row.setDiff(d);
                row.setMatchStatus(d.abs().compareTo(TOLERANCE) < 0 ? "一致" : "金额不一致");
            }
        }

        s.rows = new ArrayList<>(rows.values());
        s.billCount = valid.size();
        s.listCount = (int) s.rows.stream().filter(r -> r.getListNo() != null).count();
        s.diffCount = (int) s.rows.stream().filter(r -> !"一致".equals(r.getMatchStatus())).count();
        for (Ledger l : valid.values()) {
            s.declared = s.declared.add(nz(l.declared));
            s.pool = s.pool.add(nz(l.pool));
            s.totalAmount = s.totalAmount.add(nz(l.totalAmount));
        }
        s.declared = scale(s.declared);
        s.pool = scale(s.pool);
        s.totalAmount = scale(s.totalAmount);
        s.diff = scale(s.pool.subtract(s.declared));
        s.listDeclared = scale(s.rows.stream()
                .map(r -> nz(r.getListPay()))
                .reduce(BigDecimal.ZERO, BigDecimal::add));
        return s;
    }

    private ReconDetailVO toRow(Ledger l) {
        ReconDetailVO row = new ReconDetailVO();
        row.setBillNo(l.billNo);
        row.setSettlementNo(l.settlementNo);
        row.setMedinsCode(l.medinsCode);
        row.setPatientName(l.patientName);
        row.setInsuranceType(l.insuranceType);
        row.setEncounterType(l.encounterType);
        row.setLedgerPay(scale(l.declared));
        row.setPoolPay(scale(l.pool));
        row.setPeriodTag("本期");
        return row;
    }

    // ================= 工具 =================

    private MisRecon find(String period) {
        return reconMapper.selectOne(new LambdaQueryWrapper<MisRecon>()
                .eq(MisRecon::getPeriod, period).last("limit 1"));
    }

    private YearMonth parse(String period) {
        try {
            return YearMonth.parse(period);
        } catch (Exception e) {
            throw new BusinessException("账期格式应为 yyyy-MM：" + period);
        }
    }

    private static String billKey(String billNo) {
        return "B:" + billNo;
    }

    private static String monthOf(LocalDate d) {
        return d == null ? null : d.format(DateTimeFormatter.ofPattern("yyyy-MM"));
    }

    private static void addIfMonth(Set<String> set, String month) {
        if (month != null && month.matches("\\d{4}-\\d{2}")) {
            set.add(month);
        }
    }

    private static BigDecimal nz(BigDecimal v) {
        return v == null ? BigDecimal.ZERO : v;
    }

    private static BigDecimal scale(BigDecimal v) {
        return nz(v).setScale(2, RoundingMode.HALF_UP);
    }

    /** 台账侧统一模型：2304 报盘与窗口结算都折算成这一层 */
    private static class Ledger {
        String billNo;
        String settlementNo;
        String tradeNo;
        String medinsCode;
        String patientName;
        String insuranceType;
        String encounterType;
        BigDecimal declared;
        BigDecimal pool;
        BigDecimal totalAmount;
        boolean cancelled;

        static Ledger of(MisSettlement s) {
            Ledger l = new Ledger();
            l.billNo = s.getBillNo();
            l.settlementNo = s.getSettlementNo();
            l.tradeNo = s.getTradeNo();
            l.medinsCode = s.getFixMedinsCode();
            l.patientName = s.getPatientName();
            l.insuranceType = s.getInsuranceType();
            l.encounterType = s.getEncounterType();
            l.declared = s.getInsurancePay();
            l.pool = s.getPoolConfirm() == null ? s.getInsurancePay() : s.getPoolConfirm();
            l.totalAmount = s.getTotalAmount();
            l.cancelled = s.getStatus() != null && s.getStatus() == 2;
            return l;
        }

        static Ledger of(MisBill b) {
            Ledger l = new Ledger();
            l.billNo = b.getBillNo();
            l.settlementNo = null;
            l.tradeNo = b.getBizNo();
            l.patientName = b.getPatientName();
            l.insuranceType = b.getInsuranceType();
            l.encounterType = b.getSettleType();
            l.declared = b.getInsurancePay();
            // 窗口结算是政策引擎当场核定的，申报额即核定额
            l.pool = b.getInsurancePay();
            l.totalAmount = b.getTotalAmount();
            l.cancelled = false;
            return l;
        }

        String key() {
            if (billNo != null && !billNo.isBlank()) {
                return billKey(billNo);
            }
            if (settlementNo != null && !settlementNo.isBlank()) {
                return "S:" + settlementNo;
            }
            return "T:" + tradeNo;
        }
    }

    private static class Snapshot {
        List<ReconDetailVO> rows = new ArrayList<>();
        int billCount;
        int listCount;
        int diffCount;
        BigDecimal declared = BigDecimal.ZERO;
        BigDecimal listDeclared = BigDecimal.ZERO;
        BigDecimal pool = BigDecimal.ZERO;
        BigDecimal totalAmount = BigDecimal.ZERO;
        BigDecimal diff = BigDecimal.ZERO;

        String diffSummary() {
            int missing = 0, listOnly = 0, amount = 0, cancelled = 0;
            for (ReconDetailVO r : rows) {
                switch (r.getMatchStatus() == null ? "" : r.getMatchStatus()) {
                    case "缺清单" -> missing++;
                    case "仅清单" -> listOnly++;
                    case "金额不一致" -> amount++;
                    case "台账已撤销" -> cancelled++;
                    default -> {
                    }
                }
            }
            List<String> parts = new ArrayList<>();
            if (missing > 0) parts.add("缺清单 " + missing + " 笔");
            if (listOnly > 0) parts.add("清单无台账 " + listOnly + " 笔");
            if (amount > 0) parts.add("申报金额不一致 " + amount + " 笔");
            if (cancelled > 0) parts.add("台账已撤销 " + cancelled + " 笔");
            return String.join("、", parts);
        }
    }
}
