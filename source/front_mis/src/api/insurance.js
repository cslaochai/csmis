// ============================================================
// 医保结算经办平台 - 接口层（真实后端 mss-back-end，context-path /mss）
// 统一返回 { code:200, message, data }，分页 data 为 { list, total }
// ============================================================
import request, { cleanParams } from './request'

const idBody = (id) => ({ id: String(id) })

// ---------------- 工作台 ----------------
export function dashboardSummary() {
  return request.get('/workbench/summary')
}

// ---------------- 统计报表 ----------------
export function statsData(config) {
  return request.get('/workbench/stats', { ...config })
}

// ---------------- 结算单 ----------------
export function listBills(params) {
  return request.get('/bill/listPage', { params: cleanParams(params) })
}
export function getBillDetail(id) {
  return request.get('/bill/getDetailById', { params: { id } })
}
export function reverseBill(id) {
  return request.post('/bill/reverse', idBody(id))
}

// ---------------- 机构 2304 报盘接收台账（前置网关/对方账） ----------------
export function listGatewaySettlements(params) {
  return request.get('/admin/settlement/listPage', { params: cleanParams(params) })
}
export function getGatewaySettlement(id) {
  return request.get('/admin/settlement/getById', { params: { id } })
}

// ---------------- 门诊即时结算 ----------------
export function listPendingOutpatient(params) {
  return request.get('/settle/outpatient/listPage', { params: cleanParams(params) })
}
export function previewOutpatient(bizNo) {
  return request.post('/settle/outpatient/preview', { bizNo })
}
export function settleOutpatient(bizNo) {
  return request.post('/settle/outpatient/confirm', { bizNo })
}

// ---------------- 住院即时结算 ----------------
export function listPendingInpatient(params) {
  return request.get('/settle/inpatient/listPage', { params: cleanParams(params) })
}
export function previewInpatient(bizNo) {
  return request.post('/settle/inpatient/preview', { bizNo })
}
export function settleInpatient(bizNo) {
  return request.post('/settle/inpatient/confirm', { bizNo })
}

// ---------------- 三大目录 ----------------
export function listCatalog(params) {
  return request.get('/catalog/listPage', { params: cleanParams(params) })
}
export function catalogStats() {
  return request.get('/catalog/stats')
}

// ---------------- 院内项目 ↔ 医保目录对照 ----------------
export function listMappings(params) {
  return request.get('/mapping/listPage', { params: cleanParams(params) })
}
export function mapItem(data) {
  return request.post('/mapping/map', data)
}
export function unmapItem(id) {
  return request.post('/mapping/unmap', idBody(id))
}
export function autoMatch() {
  return request.post('/mapping/autoMatch')
}

// ---------------- 异地就医备案 ----------------
export function listFilings(params) {
  return request.get('/filing/listPage', { params: cleanParams(params) })
}
export function upsertFiling(data) {
  return request.post('/filing/upsert', data)
}
export function revokeFiling(id) {
  return request.post('/filing/revoke', idBody(id))
}
/** 备案审核：approve=true 通过置已备案，false 驳回置已驳回 */
export function auditFiling(id, approve) {
  return request.post('/filing/audit', { id, approve })
}
/** 定点医疗机构下拉（就医医院选填源） */
export function medinsOptions(params) {
  return request.get('/agreement/medinsOptions', { params: cleanParams(params) })
}

// ---------------- 结算对账（申报前置校验） ----------------
export function listReconciliation(params) {
  return request.get('/recon/listPage', { params: cleanParams(params) })
}
/** 执行账期对账校验（3201 对总账口径；账期未建档时自动建） */
export function doReconcile(period) {
  return request.post('/recon/doReconcile', { period })
}
/** 对明细账：逐笔配对结果（3202 口径） */
export function reconDetail(period) {
  return request.get('/recon/detail', { params: { period } })
}
/** 差异核实结论落库，账期置为已对账 */
export function confirmDiff(period, remark) {
  return request.post('/recon/confirmDiff', null, { params: cleanParams({ period, remark }) })
}
/** 催报清单：台账有、清单无的单据（只提示，不代机构造清单） */
export function missingLists(period) {
  return request.get('/recon/missingLists', { params: { period } })
}

// ---------------- 费用合规性审核 ----------------
export function feeAuditList(params) {
  return request.get('/audit/listPage', { params: cleanParams(params) })
}
export function auditPass(id) {
  return request.post('/audit/pass', idBody(id))
}
export function auditReject(id) {
  return request.post('/audit/reject', idBody(id))
}
export function auditAppeal(data) {
  return request.post('/audit/appeal', data)
}
export function auditReview(data) {
  return request.post('/audit/review', data)
}
export function auditConfer(data) {
  return request.post('/audit/confer', data)
}

// ---------------- 月度结算管理（申报→审核→拨付→年终清算） ----------------
export function monthlyPage(params) {
  return request.get('/monthly/listPage', { params: cleanParams(params) })
}
export function monthlyResult(month) {
  return request.get('/monthly/result', { params: { month } })
}
export function monthlyDeclare(month) {
  return request.post('/monthly/declare', { month })
}
export function monthlyAudit(month) {
  return request.post('/monthly/audit', { month })
}
export function monthlyAllocate(month) {
  return request.post('/monthly/allocate', { month })
}
export function monthlyYearSettle(month) {
  return request.post('/monthly/yearSettle', { month })
}

// ---------------- 日拨付（按笔）管理 ----------------
export function dailyListPage(params) {
  return request.get('/settle/daily/listPage', { params: cleanParams(params) })
}
export function dailyGenerate(bizDate) {
  return request.post('/settle/daily/generate', { bizDate })
}
export function dailyRemit(id) {
  return request.post('/settle/daily/remit', idBody(id))
}

// ---------------- 参保人管理 ----------------
export function personListPage(params) {
  return request.get('/insure/person/listPage', { params: cleanParams(params) })
}
/** 参保概况：人数、险种结构、个账余额合计、本月划入 */
export function personStats() {
  return request.get('/insure/person/stats')
}
/** 个人账户查询：余额 + 累计划入/支出 + 流水明细 */
export function accountInfo(idCard) {
  return request.get('/insure/account/info', { params: { idCard } })
}
/** 个账流水分页（txnType=1 划入 / 2 结算划扣 / 3 支取 / 4 转出 / 5 转入 / 6 清退） */
export function accountTxnPage(params) {
  return request.get('/insure/account/listPage', { params: cleanParams(params) })
}
/** 个人账户总览：余额合计、本月流入流出、今日笔数 */
export function accountStats() {
  return request.get('/insure/account/stats')
}

// ---------------- 参保缴费（申报 → 到账 → 划入个账） ----------------
export function payListPage(params) {
  return request.get('/insure/pay/listPage', { params: cleanParams(params) })
}
/** 申报当月缴费：{ idCard, payMonth, payBase } */
export function payDeclare(data) {
  return request.post('/insure/pay/declare', data)
}
/** 缴费到账确认 */
export function payReceive(idCard, payMonth) {
  return request.post('/insure/pay/receive', null, { params: cleanParams({ idCard, payMonth }) })
}
/** 申报并立即到账（联调用） */
export function payDeclareAndReceive(data) {
  return request.post('/insure/pay/declareAndReceive', data)
}
/** 按缴费记录划入个人账户（不传 payRecordIds 表示该人全部未划入记录） */
export function accountAccrue(idCard) {
  return request.post('/insure/account/accrue', null, { params: { idCard } })
}
export function personSave(data) {
  return request.post('/insure/person/save', data)
}
/** 参保状态变更（停保 / 恢复） */
export function personStatusChange(data) {
  return request.post('/insure/person/status', data)
}

// ---------------- 参保登记闭环（单位 → 增减变更 → 基数申报） ----------------
export function groupListPage(params) {
  return request.get('/insure/group/listPage', { params: cleanParams(params) })
}
/** 按统一社会信用代码查企业信息（名称/法人/地址/统筹区由此带出） */
export function groupCreditLookup(code) {
  return request.get('/insure/group/creditLookup', { params: { code } })
}
/** 单位登记/变更：带 id 为变更 */
export function groupSave(data) {
  return request.post('/insure/group/save', data)
}
/** 单位状态：1-正常 2-停保 3-注销（停保/注销同步中止单位在保人员） */
export function groupStatus(id, status) {
  return request.post('/insure/group/status', null, { params: { id, status } })
}
/** 按参保库回填单位参保人数 */
export function groupRefreshCount(id) {
  return request.post('/insure/group/refreshCount', null, { params: cleanParams({ id }) })
}
export function changeListPage(params) {
  return request.get('/insure/change/listPage', { params: cleanParams(params) })
}
/** 办理人员增减变更：{ idCard, personName, changeType, unitName, payBase, effectiveDate, changeReason } */
export function changeApply(data) {
  return request.post('/insure/change/apply', data)
}
/** 按身份证带出参保人现有档案（增减变更表单回显） */
export function changePersonBrief(idCard) {
  return request.get('/insure/change/personBrief', { params: { idCard } })
}
export function payBaseListPage(params) {
  return request.get('/insure/payBase/listPage', { params: cleanParams(params) })
}
/** 按单位申报年度缴费基数 */
export function payBaseDeclare(data) {
  return request.post('/insure/payBase/declare', data)
}
/** 基数申报审核通过，并把单位统一基数写回参保档案 */
export function payBaseAudit(id) {
  return request.post('/insure/payBase/audit', null, { params: { id } })
}

// ---------------- 统一社会信用代码库（单位名称/法人的维护入口） ----------------
export function creditListPage(params) {
  return request.get('/insure/credit/listPage', { params: cleanParams(params) })
}
/** 新增/修改信用代码库条目（带 id 为修改） */
export function creditSave(data) {
  return request.post('/insure/credit/save', data)
}
/** 删除信用代码库条目（已登记单位不允许删除） */
export function creditDelete(id) {
  return request.delete(`/insure/credit/${id}`)
}

// ---------------- 定点协议管理 ----------------
export function agreementListPage(params) {
  return request.get('/agreement/listPage', { params: cleanParams(params) })
}
export function agreementUpsert(data) {
  return request.post('/agreement/upsert', data)
}
export function agreementStatus(data) {
  return request.post('/agreement/status', data)
}
/** 年度考核明细：分数按机构业务数据计算，不传分 */
export function agreementAssessDetail(medinsCode, year) {
  return request.get('/agreement/assessDetail', { params: cleanParams({ medinsCode, year }) })
}
/** 出具年度考核结论：重算并回写协议考核分 */
export function agreementAssessRun(id, year) {
  return request.post('/agreement/assessRun', null, { params: cleanParams({ id: String(id), year }) })
}

// ---------------- 手工（零星）报销 ----------------
export function claimListPage(params) {
  return request.get('/claim/listPage', { params: cleanParams(params) })
}
export function claimSubmit(data) {
  return request.post('/claim/submit', data)
}
export function claimAudit(data) {
  return request.post('/claim/audit', data)
}
export function claimPay(id) {
  return request.post('/claim/pay', idBody(id))
}
