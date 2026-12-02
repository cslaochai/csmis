package com.mis.gateway.controller;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.mis.common.base.Result;
import com.mis.common.base.PageVO;
import com.mis.gateway.dto.CancelSettlementDTO;
import com.mis.gateway.dto.GatewayRealTimeSettleDTO;
import com.mis.gateway.dto.UploadSettlementDTO;
import com.mis.domain.entity.MisCatalog;
import com.mis.domain.mapper.MisCatalogMapper;
import com.mis.gateway.service.GatewayRealTimeSettleService;
import com.mis.gateway.service.PersonGatewayService;
import com.mis.gateway.service.SettlementGatewayService;
import com.mis.gateway.service.VisitGatewayService;
import com.mis.gateway.vo.DayBillItemVO;
import com.mis.gateway.vo.GatewaySettleVO;
import com.mis.gateway.vo.ReceiptVO;
import com.mis.settle.vo.SettlementVO;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * 医保前置网关（HIS 前置机对端）。
 *
 * <p>编号一律按国标：1101 人员信息、2001 待遇检查、2202/2203/2204/2205 门诊过程、
 * 2206/2207/2208 门诊结算与撤销、2301/2302 住院明细、2303/2304/2305 住院结算与撤销、
 * 2401/2402 住院办理、4101/4103 结算清单、5301 慢特病查询。
 * 2201（现为门诊挂号）、2304 旧义（结算清单上传）等历史路径不再提供别名为结算类使用。
 */
@RestController
public class GatewayController {

    private final SettlementGatewayService gatewayService;
    private final GatewayRealTimeSettleService realTimeSettleService;
    private final PersonGatewayService personGatewayService;
    private final VisitGatewayService visitGatewayService;
    private final MisCatalogMapper catalogMapper;

    public GatewayController(SettlementGatewayService gatewayService,
                             GatewayRealTimeSettleService realTimeSettleService,
                             PersonGatewayService personGatewayService,
                             VisitGatewayService visitGatewayService,
                             MisCatalogMapper catalogMapper) {
        this.gatewayService = gatewayService;
        this.realTimeSettleService = realTimeSettleService;
        this.personGatewayService = personGatewayService;
        this.visitGatewayService = visitGatewayService;
        this.catalogMapper = catalogMapper;
    }

    // ================================================================
    // 基础信息与待遇检查（国标 1101 / 2001）
    // HIS 在挂号、入院、结算前调用：先核「人在不在保」，再查「这次能不能报」
    // ================================================================

    /**
     * 1101 人员基本信息获取（基础信息-人员信息）。
     * 入参 certno / psn_no / psn_name 任一；出参带参保地行政区划与异地标志。
     */
    @PostMapping("/gateway/1101")
    public Result<Map<String, Object>> person1101(@RequestBody(required = false) String body) {
        return Result.success(personGatewayService.queryPerson1101(body));
    }

    /**
     * 2001 人员待遇享受检查（医保服务-待遇检查）。
     * 入参 med_type（11-普通门诊 14-门诊慢特病 21-普通住院）+ 病种（慢特病时）；
     * 出参 trt_enjymnt_flag（1 享受 / 0 不享受）与不享受原因，异地人员带备案信息。
     */
    @PostMapping("/gateway/2001")
    public Result<Map<String, Object>> treaty2001(@RequestBody(required = false) String body) {
        return Result.success(personGatewayService.checkTreaty2001(body));
    }

    /** 2401 入院办理：建就医登记号 mdtrt_id，后续 2303/2304 与明细上送靠它关联 */
    @PostMapping("/gateway/2401")
    public Result<Map<String, Object>> adm2401(@RequestBody(required = false) String body) {
        return Result.success(visitGatewayService.adm2401(body));
    }

    /** 2402 出院办理：把就医登记翻成已出院 */
    @PostMapping("/gateway/2402")
    public Result<Map<String, Object>> dchg2402(@RequestBody(required = false) String body) {
        return Result.success(visitGatewayService.dchg2402(body));
    }

    // ---- 过程报文：只做格式校验与台账，不改资金 ----

    /** 2202 门诊挂号撤销 */
    @PostMapping("/gateway/2202")
    public Result<Map<String, Object>> cancelRegist2202(@RequestBody(required = false) String body) {
        return Result.success(visitGatewayService.process("2202", body));
    }

    /** 2203 门诊就诊信息上传 */
    @PostMapping("/gateway/2203")
    public Result<Map<String, Object>> visit2203(@RequestBody(required = false) String body) {
        return Result.success(visitGatewayService.process("2203", body));
    }

    /** 2204 门诊费用明细上传 */
    @PostMapping("/gateway/2204")
    public Result<Map<String, Object>> detail2204(@RequestBody(required = false) String body) {
        return Result.success(visitGatewayService.process("2204", body));
    }

    /** 2205 门诊费用明细撤销 */
    @PostMapping("/gateway/2205")
    public Result<Map<String, Object>> cancelDetail2205(@RequestBody(required = false) String body) {
        return Result.success(visitGatewayService.process("2205", body));
    }

    /** 2301 住院费用明细上传 */
    @PostMapping("/gateway/2301")
    public Result<Map<String, Object>> detail2301(@RequestBody(required = false) String body) {
        return Result.success(visitGatewayService.process("2301", body));
    }

    /** 2302 住院费用明细撤销 */
    @PostMapping("/gateway/2302")
    public Result<Map<String, Object>> cancelDetail2302(@RequestBody(required = false) String body) {
        return Result.success(visitGatewayService.process("2302", body));
    }

    /** 5301 门诊慢特病备案查询 */
    @PostMapping("/gateway/5301")
    public Result<Map<String, Object>> chronic5301(@RequestBody(required = false) String body) {
        return Result.success(visitGatewayService.chronic5301(body));
    }

    /**
     * 4101 结算清单上传（HIS 报盘原文）。
     * 国标编号：4101 医疗保障基金结算清单上传；原 2304 是「住院结算」，本接口与它无关。
     * 报文非法时按前置机口径回 infcode=-1，而非 HTTP 5xx。
     */
    @PostMapping("/gateway/4101")
    public Result<ReceiptVO> upload4101(@RequestBody String body) {
        return Result.success(gatewayService.receive4101Raw(body));
    }

    /**
     * 4103 结算清单撤销。
     * 国标编号：4103 医疗保障基金结算清单撤销；原 2305 是「住院结算撤销」，本接口与它无关。
     * {@code /gateway/2305} 仅作存量调用方的兼容别名，新链路请走 4103。
     */
    /**
     * 4103 结算清单撤销。
     * 国标编号：4103 医疗保障基金结算清单撤销；原 2305 是「住院结算撤销」，本接口与它无关。
     */
    @PostMapping("/gateway/4103")
    public Result<ReceiptVO> upload4103(@RequestBody String body) {
        return Result.success(gatewayService.receive4103Raw(body));
    }

    /** 2208 门诊结算撤销：按原 tradeNo 冲正 2207，个账原额退回 */
    @PostMapping("/gateway/2208")
    public Result<Map<String, Object>> cancel2208(@RequestBody String body) {
        return Result.success(realTimeSettleService.cancelRealtime(body, "2208"));
    }

    /** 2305 住院结算撤销：按原 tradeNo 冲正 2304 */
    @PostMapping("/gateway/2305")
    public Result<Map<String, Object>> cancel2305(@RequestBody String body) {
        return Result.success(realTimeSettleService.cancelRealtime(body, "2305"));
    }

    /** 2303 住院预结算：与门诊预结算同一套分解逻辑，台账按 2303 记账 */
    @PostMapping("/gateway/2303")
    public Result<GatewaySettleVO> preSettleInpatient(@RequestBody GatewayRealTimeSettleDTO dto) {
        return Result.success(realTimeSettleService.preSettle(dto, "2303"));
    }

    /** 2304 住院结算：与门诊结算同一套分解与扣账逻辑，台账按 2304 记账 */
    @PostMapping("/gateway/2304")
    public Result<GatewaySettleVO> formalSettleInpatient(@RequestBody GatewayRealTimeSettleDTO dto) {
        return Result.success(realTimeSettleService.formalSettle(dto, "2304"));
    }

    /** 拉取账期内平台侧“对方账” */
    @GetMapping("/gateway/dayBill")
    public Result<List<DayBillItemVO>> dayBill(@RequestParam String billDate) {
        return Result.success(gatewayService.dayBill(billDate));
    }

    /**
     * 2206 门诊预结算（HIS 收费窗口实时调，不落库）。
     * 传患者身份 + 费用明细，返回统筹/个账/现金 splits，供收费员与患者核对。
     * 原 2201 在规范里是「门诊挂号」，此处保留为兼容别名，新链路走 2206。
     */
    @PostMapping({"/gateway/2206", "/gateway/2201"})
    public Result<GatewaySettleVO> preSettle(@RequestBody GatewayRealTimeSettleDTO dto) {
        return Result.success(realTimeSettleService.preSettle(dto));
    }

    /**
     * 2207 门诊结算（HIS 收费窗口实时调，落库 + 扣个账）。
     * 同一 tradeNo 幂等；成功回医保结算单号 receiptNo 与 splits。
     */
    @PostMapping("/gateway/2207")
    public Result<GatewaySettleVO> formalSettle(@RequestBody GatewayRealTimeSettleDTO dto) {
        return Result.success(realTimeSettleService.formalSettle(dto));
    }

    /** 管理端：平台侧结算单分页（机构 2304 报盘接收台账，可按患者/单号过滤） */
    @GetMapping("/admin/settlement/listPage")
    public Result<PageVO<SettlementVO>> settlementListPage(@RequestParam(required = false) String month,
                                                          @RequestParam(required = false) Integer status,
                                                          @RequestParam(required = false) String patientName,
                                                          @RequestParam(required = false) String settlementNo,
                                                          @RequestParam(required = false) String billNo,
                                                          @RequestParam(required = false) String tradeNo,
                                                          @RequestParam(required = false) String fixMedinsCode,
                                                          @RequestParam(defaultValue = "1") int pageNum,
                                                          @RequestParam(defaultValue = "10") int pageSize) {
        return Result.success(gatewayService.settlementPage(month, status, patientName, settlementNo, billNo,
                tradeNo, fixMedinsCode, pageNum, pageSize));
    }

    /** 管理端：平台侧结算单明细（含 2304 原始报文） */
    @GetMapping("/admin/settlement/getById")
    public Result<SettlementVO> settlementById(@RequestParam Long id) {
        return Result.success(gatewayService.getById(id));
    }

    // ================================================================
    // 目录下载（国家医保接口 1301/1302/1303：药品/诊疗项目/医用耗材）
    // 供医院前置机（csmig）定期拉取医保目录，离线缓存后做院内↔医保对照
    // ================================================================

    /** 1301 药品目录下载（西药/中成药/中草药） */
    @PostMapping("/gateway/1301")
    public Result<Map<String, Object>> download1301() {
        return catalogDownload("DRUG");
    }

    /** 1302 诊疗项目目录下载 */
    @PostMapping("/gateway/1302")
    public Result<Map<String, Object>> download1302() {
        return catalogDownload("DIAG");
    }

    /** 1303 医用耗材目录下载 */
    @PostMapping("/gateway/1303")
    public Result<Map<String, Object>> download1303() {
        return catalogDownload("MAT");
    }

    private Result<Map<String, Object>> catalogDownload(String dictType) {
        LambdaQueryWrapper<MisCatalog> q = new LambdaQueryWrapper<>();
        switch (dictType) {
            case "DRUG" -> q.in(MisCatalog::getCategory, "西药", "中成药", "中草药");
            case "DIAG" -> q.eq(MisCatalog::getCategory, "诊疗项目");
            case "MAT" -> q.eq(MisCatalog::getCategory, "医用耗材");
            default -> throw new IllegalArgumentException("不支持的目录类型：" + dictType);
        }
        List<MisCatalog> list = catalogMapper.selectList(q.orderByAsc(MisCatalog::getYbCode));
        Map<String, Object> data = new HashMap<>();
        data.put("infcode", 0);
        data.put("errMsg", null);
        data.put("catalogType", dictType);
        data.put("total", list.size());
        data.put("list", list.stream().map(c -> {
            Map<String, Object> m = new HashMap<>();
            m.put("ybCode", c.getYbCode());
            m.put("name", c.getName());
            m.put("category", c.getCategory());
            m.put("spec", c.getSpec());
            m.put("unit", c.getUnit());
            m.put("payClass", c.getPayClass());
            m.put("limitPrice", c.getLimitPrice());
            m.put("status", c.getStatus());
            return m;
        }).toList());
        return Result.success(data);
    }
}
