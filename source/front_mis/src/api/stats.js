// ============================================================
// 基金运行分析与监管成效分析（统计报表深化）
// ============================================================
import request, { cleanParams } from './request'

// 第二个参数统一为 axios 配置透传（页面并发拉多个模块时用 silent 关掉单请求弹窗，改为整页统一提示）
/** 基金运行总览 */
export function fundOverview(rangeDays, config) {
  return request.get('/stats/fund/overview', { params: { rangeDays }, ...config })
}
/** 险种结构 */
export function fundByInsuranceType(rangeDays, config) {
  return request.get('/stats/fund/insurance-type', { params: { rangeDays }, ...config })
}
/** 就诊类型构成 */
export function fundByEncounterType(rangeDays, config) {
  return request.get('/stats/fund/encounter-type', { params: { rangeDays }, ...config })
}
/** 支付类别构成 */
export function fundByPayClass(rangeDays, config) {
  return request.get('/stats/fund/pay-class', { params: { rangeDays }, ...config })
}
/** 项目类别构成 */
export function fundByCategory(rangeDays, config) {
  return request.get('/stats/fund/category', { params: { rangeDays }, ...config })
}
/** 定点机构结算排名 */
export function fundOrgRank(rangeDays, limit = 10, config) {
  return request.get('/stats/fund/org-rank', { params: { rangeDays, limit }, ...config })
}
/** 基金运行日趋势 */
export function fundTrend(rangeDays, config) {
  return request.get('/stats/fund/trend', { params: { rangeDays }, ...config })
}
/** 月度拨付分析 */
export function fundMonthlyAlloc(config) {
  return request.get('/stats/fund/monthly-alloc', { ...config })
}
/** 基金监管成效 */
export function fundSupervisionEffect(config) {
  return request.get('/stats/fund/supervision-effect', { ...config })
}
