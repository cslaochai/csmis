package com.mis.agent.controller;

import com.mis.common.base.Result;
import com.mis.common.base.PageVO;
import com.mis.agent.service.GatewayRealTimeSettleService;
import com.mis.agent.service.PersonGatewayService;
import com.mis.agent.service.SettlementGatewayService;
import com.mis.agent.service.StandardGatewayService;
import com.mis.agent.service.VisitGatewayService;
import com.mis.agent.vo.DayBillItemVO;
import com.mis.agent.vo.GatewaySettleVO;
import com.mis.agent.vo.ReceiptVO;
import com.mis.settle.vo.SettlementVO;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/**
 * 医保前置网关（HIS 前置机对端）。
 *
 * <p>编号一律按《定点医药机构接口规范（基线版）V1.2.02》：1101 人员信息、2001 待遇检查、
 * 2201 门诊挂号、2202/2203/2204/2205 门诊过程、2206/2207/2208 门诊结算与撤销、
 * 2301/2302 住院明细、2303/2304/2305 住院结算与撤销、2401/2402 住院办理、
 * 4101/4101A 清单上传、4102 清单状态修改、4103 清单查询、4104 质控、4105 统计、5301 慢特病查询。
 * 2201 曾被当作 2206 的兼容别名，已按规范拆开：挂号走 2201，预结算只走 2206。
 */
@RestController
public class GatewayController {

    private final SettlementGatewayService gatewayService;
    private final GatewayRealTimeSettleService realTimeSettleService;
    private final PersonGatewayService personGatewayService;
    private final VisitGatewayService visitGatewayService;
    private final StandardGatewayService standardGatewayService;

    public GatewayController(SettlementGatewayService gatewayService,
                             GatewayRealTimeSettleService realTimeSettleService,
                             PersonGatewayService personGatewayService,
                             VisitGatewayService visitGatewayService,
                             StandardGatewayService standardGatewayService) {
        this.gatewayService = gatewayService;
        this.realTimeSettleService = realTimeSettleService;
        this.personGatewayService = personGatewayService;
        this.visitGatewayService = visitGatewayService;
        this.standardGatewayService = standardGatewayService;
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
     * 4101 / 4101A 结算清单上传（HIS 报盘原文）。
     * 4101 是现行编号，4101A 是分期过渡编号，两者入参一致，回执统一按 4101 记。
     * 报文非法时按前置机口径回 infcode=-1，而非 HTTP 5xx。
     */
    @PostMapping({"/gateway/4101", "/gateway/4101A"})
    public Result<ReceiptVO> upload4101(@RequestBody String body) {
        return Result.success(gatewayService.receive4101Raw(body));
    }

    /**
     * 4102 结算清单状态修改（机构撤回已提交清单）。
     * 规范里 4102 才叫「状态修改/撤回」，4103 是查询；把撤销挂在 4103 是常见误用。
     */
    @PostMapping("/gateway/4102")
    public Result<ReceiptVO> modify4102(@RequestBody String body) {
        return Result.success(gatewayService.modify4102Raw(body));
    }

    /** 4103 结算清单详细信息查询 */
    @PostMapping("/gateway/4103")
    public Result<Map<String, Object>> query4103(@RequestBody(required = false) String body) {
        return Result.success(gatewayService.query4103(body));
    }

    /** 4104 结算清单质控结果查询 */
    @PostMapping("/gateway/4104")
    public Result<Map<String, Object>> quality4104(@RequestBody(required = false) String body) {
        return Result.success(gatewayService.quality4104(body));
    }

    /** 4105 结算清单数量统计查询 */
    @PostMapping("/gateway/4105")
    public Result<Map<String, Object>> count4105(@RequestBody(required = false) String body) {
        return Result.success(gatewayService.count4105(body));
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
    public Result<GatewaySettleVO> preSettleInpatient(@RequestBody String body) {
        return Result.success(realTimeSettleService.preSettle(body, "2303"));
    }

    /** 2304 住院结算：与门诊结算同一套分解与扣账逻辑，台账按 2304 记账 */
    @PostMapping("/gateway/2304")
    public Result<GatewaySettleVO> formalSettleInpatient(@RequestBody String body) {
        return Result.success(realTimeSettleService.formalSettle(body, "2304"));
    }

    /** 拉取账期内平台侧“对方账” */
    @GetMapping("/gateway/dayBill")
    public Result<List<DayBillItemVO>> dayBill(@RequestParam String billDate) {
        return Result.success(gatewayService.dayBill(billDate));
    }

    /**
     * 2206 门诊预结算（HIS 收费窗口实时调，不落库）。
     * 传患者身份 + 费用明细，返回统筹/个账/现金 splits，供收费员与患者核对。
     */
    @PostMapping("/gateway/2206")
    public Result<GatewaySettleVO> preSettle(@RequestBody String body) {
        return Result.success(realTimeSettleService.preSettle(body, "2206"));
    }

    /**
     * 2207 门诊结算（HIS 收费窗口实时调，落库 + 扣个账）。
     * 同一 tradeNo 幂等；成功回医保结算单号 receiptNo 与 splits。
     */
    @PostMapping("/gateway/2207")
    public Result<GatewaySettleVO> formalSettle(@RequestBody String body) {
        return Result.success(realTimeSettleService.formalSettle(body, "2207"));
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
    // 其余机构侧交易统一入口：按 URI 末段交易编号分发
    // 覆盖 1201 机构信息、1901 字典、1301~1321 目录、2201/2202 挂号、2203A 就诊、
    // 2403/2404 住院变更与撤销、2406/2407 就医特殊属性、2501~2507 备案、2601 冲正、
    // 3101~3103 明细审核、3201/3202 对账、3301/3302 目录对照、3401~3403 科室、
    // 42xx~47xx 采集上传、5101/5102/5201~5206/5302/5401 查询、9001 签到、9101/9102 文件
    // ================================================================
    @PostMapping({
            "/gateway/1201", "/gateway/1901",
            "/gateway/1301", "/gateway/1302", "/gateway/1303", "/gateway/1304", "/gateway/1305",
            "/gateway/1306", "/gateway/1306A", "/gateway/1307", "/gateway/1308", "/gateway/1309",
            "/gateway/1310", "/gateway/1311", "/gateway/1312", "/gateway/1313", "/gateway/1314",
            "/gateway/1315", "/gateway/1316", "/gateway/1317", "/gateway/1318", "/gateway/1319",
            "/gateway/1321",
            "/gateway/2201", "/gateway/2202", "/gateway/2203A",
            "/gateway/2403", "/gateway/2404", "/gateway/2406", "/gateway/2407",
            "/gateway/2501", "/gateway/2502", "/gateway/2503", "/gateway/2504",
            "/gateway/2505", "/gateway/2506", "/gateway/2507",
            "/gateway/2601",
            "/gateway/3101", "/gateway/3102", "/gateway/3103",
            "/gateway/3201", "/gateway/3202",
            "/gateway/3301", "/gateway/3302",
            "/gateway/3401", "/gateway/3402", "/gateway/3403",
            "/gateway/4201", "/gateway/4201A", "/gateway/4202", "/gateway/4203", "/gateway/4204",
            "/gateway/4205", "/gateway/4206", "/gateway/4207", "/gateway/4208", "/gateway/4209",
            "/gateway/4301", "/gateway/4302", "/gateway/4401", "/gateway/4402",
            "/gateway/4501", "/gateway/4502", "/gateway/4503", "/gateway/4504", "/gateway/4505",
            "/gateway/4506", "/gateway/4507", "/gateway/4508", "/gateway/4509", "/gateway/4510",
            "/gateway/4511", "/gateway/4512",
            "/gateway/4601", "/gateway/4602", "/gateway/4701",
            "/gateway/5101", "/gateway/5102",
            "/gateway/5201", "/gateway/5202", "/gateway/5203", "/gateway/5204", "/gateway/5205", "/gateway/5206",
            "/gateway/5302", "/gateway/5303", "/gateway/5304", "/gateway/5401", "/gateway/5402",
            "/gateway/9001", "/gateway/9101", "/gateway/9102"
    })
    public Result<Map<String, Object>> standard(HttpServletRequest request,
                                                @RequestBody(required = false) String body) {
        String uri = request.getRequestURI();
        String code = uri.substring(uri.lastIndexOf('/') + 1);
        return Result.success(standardGatewayService.handle(code, body));
    }
}
