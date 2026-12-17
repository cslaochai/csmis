<template>
  <div class="space-y-3">
    <!-- 顶部：区间 + 页签 -->
    <div class="his-card p-3">
      <div class="flex items-center justify-between">
        <el-radio-group v-model="rangeDays" size="small" @change="reload">
          <el-radio-button :value="7">近 7 日</el-radio-button>
          <el-radio-button :value="30">近 30 日</el-radio-button>
          <el-radio-button :value="90">近 90 日</el-radio-button>
        </el-radio-group>
        <div class="text-[12px] text-gray-400">
          统计区间 {{ ov.startDate || '-' }} ~ {{ ov.endDate || '-' }} · 口径：基金统筹收入 = 统筹支付 + 个人账户支付 · 点击图表或数字可查看明细
        </div>
      </div>
    </div>

    <!-- ============ 基金运行总览 ============ -->
    <el-tabs v-model="tab" class="his-card p-3" @tab-change="onTabChange">
      <el-tab-pane label="基金运行总览" name="overview">
        <div class="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-6 gap-3">
          <div class="p-3 rounded-lg bg-gray-50 text-center drillable" @click="drillSettleRange('总医疗费用')">
            <div class="text-[12px] text-gray-500">总医疗费用</div>
            <div class="amount-strong">{{ fmt(ov.totalCost) }}</div>
          </div>
          <div class="p-3 rounded-lg bg-[#F3E8FF] text-center drillable" @click="drillSettleRange('基金统筹收入')">
            <div class="text-[12px] text-gray-500">基金统筹收入</div>
            <div class="amount-strong !text-[#7C3AED]">{{ fmt(ov.fundIncome) }}</div>
          </div>
          <div class="p-3 rounded-lg bg-[#FEE2E2] text-center drillable" @click="drill('/settlement/monthly', {}, '基金支出（月度拨付）')">
            <div class="text-[12px] text-gray-500">基金支出（已拨付）</div>
            <div class="amount-strong !text-[#DC2626]">{{ fmt(ov.fundExpense) }}</div>
          </div>
          <div class="p-3 rounded-lg bg-[#FEF3C7] text-center">
            <div class="text-[12px] text-gray-500">基金结余</div>
            <div class="amount-strong !text-[#D97706]">{{ fmt(ov.fundBalance) }}</div>
          </div>
          <div class="p-3 rounded-lg bg-gray-50 text-center">
            <div class="text-[12px] text-gray-500">基金率</div>
            <div class="amount-strong">{{ ov.fundRate ?? 0 }}%</div>
          </div>
          <div class="p-3 rounded-lg bg-gray-50 text-center">
            <div class="text-[12px] text-gray-500">基金支付占比</div>
            <div class="amount-strong">{{ ov.payRatio ?? 0 }}%</div>
          </div>
        </div>

        <div class="grid grid-cols-2 md:grid-cols-4 gap-3 mt-3">
          <div class="p-3 rounded-lg bg-gray-50 text-center drillable" @click="drillSettleRange('结算笔数')">
            <div class="text-[12px] text-gray-500">结算笔数</div>
            <div class="amount-strong">{{ ov.settleCount ?? 0 }}</div>
          </div>
          <div class="p-3 rounded-lg bg-gray-50 text-center">
            <div class="text-[12px] text-gray-500">次均医疗费用</div>
            <div class="amount-strong">{{ fmt(ov.avgCost) }}</div>
          </div>
          <div class="p-3 rounded-lg bg-gray-50 text-center">
            <div class="text-[12px] text-gray-500">人均医疗费用</div>
            <div class="amount-strong">{{ fmt(ov.perCapitaCost) }}</div>
          </div>
          <div class="p-3 rounded-lg bg-gray-50 text-center">
            <div class="text-[12px] text-gray-500">人均基金支出</div>
            <div class="amount-strong">{{ fmt(ov.perCapitaExpense) }}</div>
          </div>
        </div>

        <div class="grid grid-cols-1 lg:grid-cols-2 gap-4 mt-4">
          <div>
            <div class="font-semibold text-[15px] mb-2 text-[#0B3B66]">基金收支与参保结构</div>
            <div ref="fundChart" class="h-[300px]"></div>
          </div>
          <div>
            <div class="font-semibold text-[15px] mb-2 text-[#0B3B66]">费用支付分拆（统筹 / 个账 / 现金）</div>
            <div ref="paySplitChart" class="h-[300px]"></div>
          </div>
        </div>

        <div class="mt-4">
          <div class="font-semibold text-[15px] mb-2 text-[#0B3B66]">月度拨付分析</div>
          <el-table :data="monthly" size="small" v-loading="loading" @row-click="drillMonth">
            <el-table-column prop="month" label="账期" min-width="110" />
            <el-table-column label="申报笔数" min-width="100" align="right">
              <template #default="{ row }">{{ row.declareCount ?? 0 }}</template>
            </el-table-column>
            <el-table-column label="申报金额" align="right" min-width="130">
              <template #default="{ row }">{{ fmt(row.declareAmount) }}</template>
            </el-table-column>
            <el-table-column label="扣减金额" align="right" min-width="130">
              <template #default="{ row }">{{ fmt(row.deductAmount) }}</template>
            </el-table-column>
            <el-table-column label="扣减率" min-width="100" align="right">
              <template #default="{ row }">{{ row.deductRate ?? 0 }}%</template>
            </el-table-column>
            <el-table-column label="拨付金额" align="right" min-width="130">
              <template #default="{ row }">{{ fmt(row.allocatedAmount) }}</template>
            </el-table-column>
            <el-table-column label="状态" min-width="90" align="center">
              <template #default="{ row }">
                <el-tag size="small" :type="monthStatusType(row.status)">{{ monthStatusText(row.status) }}</el-tag>
              </template>
            </el-table-column>
          </el-table>
        </div>
      </el-tab-pane>

      <!-- ============ 结构分析 ============ -->
      <el-tab-pane label="结构分析" name="structure">
        <div class="grid grid-cols-1 lg:grid-cols-2 gap-4">
          <div>
            <div class="font-semibold text-[15px] mb-2 text-[#0B3B66]">险种结构（按医疗费用）</div>
            <div ref="insChart" class="h-[300px]"></div>
          </div>
          <div>
            <div class="font-semibold text-[15px] mb-2 text-[#0B3B66]">就诊类型构成</div>
            <div ref="encChart" class="h-[300px]"></div>
          </div>
          <div>
            <div class="font-semibold text-[15px] mb-2 text-[#0B3B66]">支付类别构成（甲/乙/丙）</div>
            <div ref="payClassChart" class="h-[300px]"></div>
          </div>
          <div>
            <div class="font-semibold text-[15px] mb-2 text-[#0B3B66]">项目类别构成</div>
            <div ref="catChart" class="h-[300px]"></div>
          </div>
        </div>
        <div class="mt-3">
          <div class="font-semibold text-[15px] mb-2 text-[#0B3B66]">各科室结算金额</div>
          <div ref="deptChart" class="h-[300px]"></div>
        </div>
      </el-tab-pane>

      <!-- ============ 机构排名 ============ -->
      <el-tab-pane label="机构排名" name="org">
        <div class="font-semibold text-[15px] mb-2 text-[#0B3B66]">定点机构结算与违规扣减排名</div>
        <div ref="orgChart" class="h-[340px]"></div>
        <el-table :data="orgs" size="small" v-loading="loading" class="mt-3" @row-click="drillOrg">
          <el-table-column prop="rank" label="排名" min-width="70" align="center" />
          <el-table-column prop="medinsName" label="定点机构" min-width="200" show-overflow-tooltip />
          <el-table-column prop="medinsCode" label="机构编码" min-width="140" />
          <el-table-column label="结算笔数" min-width="100" align="right">
            <template #default="{ row }">{{ row.settleCount ?? 0 }}</template>
          </el-table-column>
          <el-table-column label="医疗费用" align="right" min-width="130">
            <template #default="{ row }">{{ fmt(row.totalAmount) }}</template>
          </el-table-column>
          <el-table-column label="统筹支付" align="right" min-width="130">
            <template #default="{ row }">{{ fmt(row.insurancePay) }}</template>
          </el-table-column>
          <el-table-column label="次均费用" align="right" min-width="120">
            <template #default="{ row }">{{ fmt(row.avgAmount) }}</template>
          </el-table-column>
          <el-table-column label="违规扣减" align="right" min-width="120">
            <template #default="{ row }">
              <span :class="row.deductAmount > 0 ? 'text-[#DC2626]' : ''">{{ fmt(row.deductAmount) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="扣减笔数" min-width="90" align="right">
            <template #default="{ row }">{{ row.deductCount ?? 0 }}</template>
          </el-table-column>
        </el-table>
      </el-tab-pane>

      <!-- ============ 趋势对比 ============ -->
      <el-tab-pane label="趋势对比" name="trend">
        <div class="font-semibold text-[15px] mb-2 text-[#0B3B66]">基金运行日趋势（医疗费用 / 统筹支付 / 个人账户 / 现金 / 日拨付）</div>
        <div ref="trendChart" class="h-[360px]"></div>
        <div class="grid grid-cols-1 lg:grid-cols-2 gap-4 mt-4">
          <div>
            <div class="font-semibold text-[15px] mb-2 text-[#0B3B66]">结算笔数趋势</div>
            <div ref="countChart" class="h-[280px]"></div>
          </div>
          <div>
            <div class="font-semibold text-[15px] mb-2 text-[#0B3B66]">各险种结算金额</div>
            <div ref="insBarChart" class="h-[280px]"></div>
          </div>
        </div>
      </el-tab-pane>

      <!-- ============ 监管成效 ============ -->
      <el-tab-pane label="监管成效" name="supervision">
        <div class="grid grid-cols-2 md:grid-cols-4 gap-3">
          <div class="p-3 rounded-lg bg-gray-50 text-center drillable" @click="drillAudit(null, '智能审核任务')">
            <div class="text-[12px] text-gray-500">审核通过率</div>
            <div class="amount-strong">{{ eff.auditPassRate ?? 0 }}%</div>
            <div class="text-[11px] text-gray-400 mt-1">共 {{ eff.auditTotal ?? 0 }} 条审核任务</div>
          </div>
          <div class="p-3 rounded-lg bg-[#FEF3C7] text-center drillable" @click="drill('/supervise/suspicion', {}, '疑点稽核')">
            <div class="text-[12px] text-gray-500">疑点确认率</div>
            <div class="amount-strong !text-[#D97706]">
              {{ suspicionRate }}%
            </div>
            <div class="text-[11px] text-gray-400 mt-1">疑点 {{ eff.suspicionTotal ?? 0 }} 条</div>
          </div>
          <div class="p-3 rounded-lg bg-[#FEE2E2] text-center drillable" @click="drill('/supervise/recover', {}, '违规追回')">
            <div class="text-[12px] text-gray-500">违规追回金额</div>
            <div class="amount-strong !text-[#DC2626]">{{ fmt(eff.recoverAmount) }}</div>
            <div class="text-[11px] text-gray-400 mt-1">追回单 {{ eff.recoverTotal ?? 0 }} 笔</div>
          </div>
          <div class="p-3 rounded-lg bg-[#F3E8FF] text-center drillable" @click="drill('/supervise/selfcheck', {}, '自查自纠')">
            <div class="text-[12px] text-gray-500">自查自纠办结率</div>
            <div class="amount-strong !text-[#7C3AED]">{{ eff.selfCheckDoneRate ?? 0 }}%</div>
            <div class="text-[11px] text-gray-400 mt-1">任务 {{ eff.selfCheckTotal ?? 0 }} 项</div>
          </div>
        </div>

        <div class="grid grid-cols-1 lg:grid-cols-2 gap-4 mt-4">
          <div>
            <div class="font-semibold text-[15px] mb-2 text-[#0B3B66]">监管各环节产出</div>
            <div ref="effectChart" class="h-[320px]"></div>
          </div>
          <div>
            <div class="font-semibold text-[15px] mb-2 text-[#0B3B66]">各环节待办分布</div>
            <div ref="pendingChart" class="h-[320px]"></div>
          </div>
        </div>

        <div class="grid grid-cols-1 lg:grid-cols-2 gap-4 mt-4">
          <div>
            <div class="font-semibold text-[15px] mb-2 text-[#0B3B66]">智能审核流转</div>
            <el-table :data="auditRows" size="small" @row-click="drillAuditRow">
              <el-table-column prop="name" label="环节" />
              <el-table-column prop="value" label="数量" min-width="100" align="right" />
            </el-table>
          </div>
          <div>
            <div class="font-semibold text-[15px] mb-2 text-[#0B3B66]">反欺诈线索处置</div>
            <el-table :data="clueRows" size="small" @row-click="drillClueRow">
              <el-table-column prop="name" label="环节" />
              <el-table-column prop="value" label="数量" min-width="100" align="right" />
            </el-table>
          </div>
        </div>
      </el-tab-pane>
    </el-tabs>
  </div>
</template>

<script setup>
import { ref, reactive, computed, onMounted, onBeforeUnmount, nextTick } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import * as echarts from 'echarts'
import { ElMessage } from 'element-plus'
import { statsData } from '@/api/insurance'
import {
  fundOverview, fundByInsuranceType, fundByEncounterType, fundByPayClass, fundByCategory,
  fundOrgRank, fundTrend, fundMonthlyAlloc, fundSupervisionEffect,
} from '@/api/stats'

const route = useRoute()
const router = useRouter()
const tab = ref('overview')
const rangeDays = ref(30)
const loading = ref(false)

const ov = ref({})
const ins = ref([])
const enc = ref([])
const payClass = ref([])
const cat = ref([])
const orgs = ref([])
const trend = ref([])
const monthly = ref([])
const eff = ref({})

const fundChart = ref(null)
const paySplitChart = ref(null)
const insChart = ref(null)
const encChart = ref(null)
const payClassChart = ref(null)
const catChart = ref(null)
const deptChart = ref(null)
const orgChart = ref(null)
const trendChart = ref(null)
const countChart = ref(null)
const insBarChart = ref(null)
const effectChart = ref(null)
const pendingChart = ref(null)

const chartRefs = {
  fundChart, paySplitChart, insChart, encChart, payClassChart, catChart,
  deptChart, orgChart, trendChart, countChart, insBarChart, effectChart, pendingChart,
}
const deptData = ref({})
const C = {
  blue: '#1269B5', teal: '#0E9488', purple: '#7C3AED', orange: '#D97706',
  red: '#DC2626', green: '#16A34A', gray: '#94A3B8', yellow: '#F59E0B',
}
const PALETTE = [C.blue, C.teal, C.purple, C.orange, C.red, C.green, C.yellow, C.gray]

function fmt(n) {
  return (n ?? 0).toLocaleString('zh-CN', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
}
function monthStatusText(s) {
  return { 1: '待申报', 2: '已审核', 3: '已拨付', 4: '已结算' }[s] || '待申报'
}
function monthStatusType(s) {
  return { 1: 'info', 2: 'warning', 3: 'primary', 4: 'success' }[s] || 'info'
}
const suspicionRate = computed(() => {
  const t = eff.value.suspicionTotal || 0
  if (!t) return '0.0'
  return (((eff.value.suspicionConfirmed || 0) / t) * 100).toFixed(1)
})

// ============================================================
// 下钻：图表/数字 → 明细页
// 统一带上 from=stats、tab、rangeDays，明细页顶栏出现「返回统计报表」，
// 返回时按 tab + 区间还原，不用重新挑条件。
// ============================================================
const TABS = ['overview', 'structure', 'org', 'trend', 'supervision']

function drill(path, query = {}, label = '') {
  const q = { from: 'stats', tab: tab.value, rangeDays: String(rangeDays.value) }
  if (label) q.drill = label
  Object.entries(query).forEach(([k, v]) => {
    if (v !== '' && v !== null && v !== undefined) q[k] = String(v)
  })
  router.push({ path, query: q })
}

/** 统计区间 → 结算清单查询条件（清单上传时间落在该区间内） */
function rangeQuery() {
  const q = {}
  if (ov.value.startDate) q.startDate = ov.value.startDate
  if (ov.value.endDate) q.endDate = ov.value.endDate
  return q
}

function drillSettleRange(label, extra = {}) {
  drill('/settle/list', { ...rangeQuery(), ...extra }, label)
}

function drillMonth(row) {
  if (!row?.month) return
  drill('/settlement/monthly', { month: row.month }, `月度拨付 ${row.month}`)
}

function drillOrg(row) {
  if (!row?.medinsCode) return
  drill('/settlement/gateway', { fixMedinsCode: row.medinsCode, status: 1 }, `机构 ${row.medinsName || row.medinsCode}`)
}

function drillDay(day) {
  drill('/settle/list', { startDate: day, endDate: day }, `${day} 结算清单`)
}

/** 目录类别名 → 目录分表类型（药品/诊疗/耗材） */
function catalogTypeOf(name) {
  const n = String(name || '')
  if (n.includes('药')) return 'drug'
  if (n.includes('诊疗') || n.includes('检查') || n.includes('治疗')) return 'treat'
  if (n.includes('耗材') || n.includes('材料')) return 'material'
  return ''
}

/** 监管环节 → 对应模块页 */
const SUPERVISE_MODULES = {
  审核任务: '/audit/fee',
  疑点: '/supervise/suspicion',
  反欺诈线索: '/supervise/fraud',
  事前事中: '/supervise/precheck',
  清单质控: '/supervise/quality',
  追溯码核验: '/supervise/trace',
}

const PENDING_DRILL = {
  费用审核: () => drill('/audit/fee', { status: '待审核' }, '待审核费用'),
  疑点稽核: () => drill('/supervise/suspicion', { status: '待核实' }, '待核实疑点'),
  反欺诈线索: () => drill('/supervise/fraud', { cqStatus: 1 }, '待核查线索'),
  事前事中: () => drill('/supervise/precheck', { handleStatus: 0 }, '事前事中待处理'),
  清单质控: () => drill('/supervise/quality', { handleStatus: 0 }, '质控待处理'),
  违规追回: () => drill('/supervise/recover', { status: '待追回' }, '待追回款项'),
}

const AUDIT_ROW_STATUS = {
  已通过: '已通过',
  已驳回: '已驳回',
  申诉中: '已申诉',
  已合议: '已合议',
}

const CLUE_ROW_STATUS = {
  待核查: 1,
  已确认: 2,
  已排除: 3,
  已移送: 4,
}

function drillAudit(status, label) {
  drill('/audit/fee', { batch: 'all', ...(status ? { status } : {}) }, label)
}

function drillAuditRow(row) {
  drillAudit(AUDIT_ROW_STATUS[row?.name], `智能审核 ${row?.name || ''}`)
}

function drillClueRow(row) {
  if (row?.name === '追溯码异常核验') {
    drill('/supervise/trace', {}, '追溯码核验')
    return
  }
  const status = CLUE_ROW_STATUS[row?.name]
  drill('/supervise/fraud', status ? { cqStatus: status } : {}, `反欺诈线索 ${row?.name || ''}`)
}

/** 取得/复用图表实例
 *  注意：Element Plus 的 el-tab-pane 未激活时容器宽度为 0，此时 echarts.init 会得到 0 尺寸画布，
 *  因此切页时统一销毁重建（见 disposeAll / renderCurrent）。 */
function chartOf(refEl) {
  if (!refEl.value) return null
  let c = echarts.getInstanceByDom(refEl.value)
  if (!c) {
    c = echarts.init(refEl.value)
  }
  return c
}
function draw(refEl, option) {
  const c = chartOf(refEl)
  if (c) c.setOption(option, true)
}
/** 销毁全部图表实例，避免隐藏页签留下 0 尺寸画布 */
function disposeAll() {
  Object.values(chartRefs).forEach((refEl) => {
    if (refEl.value) {
      const c = echarts.getInstanceByDom(refEl.value)
      if (c) c.dispose()
    }
  })
}

/** 给图表挂点击（重绘/换页后会重建实例，这里先 off 再 on，避免重复绑定） */
function bindClick(refEl, handler) {
  const c = chartOf(refEl)
  if (!c) return
  c.off('click')
  c.on('click', handler)
}

/** 各模块数据源：label 用于失败提示，apply 负责落到响应式变量
 *  统一 silent 关掉拦截器里的逐条弹窗，失败模块最后汇总成一条警告，
 *  避免 10 个并发请求里某个挂掉就把整页拖垮（Promise.all 的旧写法会这样）。 */
function loadTasks() {
  return [
    { label: '基金运行总览', call: () => fundOverview(rangeDays.value, { silent: true }), apply: (d) => (ov.value = d || {}) },
    { label: '险种结构', call: () => fundByInsuranceType(rangeDays.value, { silent: true }), apply: (d) => (ins.value = d || []) },
    { label: '就诊类型构成', call: () => fundByEncounterType(rangeDays.value, { silent: true }), apply: (d) => (enc.value = d || []) },
    { label: '支付类别构成', call: () => fundByPayClass(rangeDays.value, { silent: true }), apply: (d) => (payClass.value = d || []) },
    { label: '项目类别构成', call: () => fundByCategory(rangeDays.value, { silent: true }), apply: (d) => (cat.value = d || []) },
    { label: '机构排名', call: () => fundOrgRank(rangeDays.value, 10, { silent: true }), apply: (d) => (orgs.value = d || []) },
    { label: '基金运行趋势', call: () => fundTrend(rangeDays.value, { silent: true }), apply: (d) => (trend.value = d || []) },
    { label: '月度拨付', call: () => fundMonthlyAlloc({ silent: true }), apply: (d) => (monthly.value = d || []) },
    { label: '监管成效', call: () => fundSupervisionEffect({ silent: true }), apply: (d) => (eff.value = d || {}) },
    { label: '科室维度', call: () => statsData({ silent: true }), apply: (d) => (deptData.value = d?.byDept || {}) },
  ]
}

async function reload() {
  loading.value = true
  const tasks = loadTasks()
  const results = await Promise.allSettled(tasks.map((t) => t.call()))
  const failed = []
  results.forEach((r, i) => {
    if (r.status === 'fulfilled') {
      tasks[i].apply(r.value?.data)
    } else {
      failed.push(tasks[i].label)
      tasks[i].apply(null)
    }
  })
  loading.value = false
  if (failed.length) {
    ElMessage.warning(`统计模块加载失败：${failed.join('、')}，其余模块已正常展示`)
  }
  await nextTick()
  renderCurrent()
}

/** 只渲染当前页签的图表（其余页签容器此时宽度为 0，渲染无意义） */
function renderCurrent() {
  disposeAll()
  switch (tab.value) {
    case 'overview':
      renderFund()
      renderPaySplit()
      break
    case 'structure':
      renderStructure()
      renderDept()
      break
    case 'org':
      renderOrg()
      break
    case 'trend':
      renderTrend()
      break
    case 'supervision':
      renderEffect()
      break
    default:
      break
  }
}

/** 切换页签后重新渲染（容器此时才有实际宽度） */
function onTabChange() {
  nextTick(renderCurrent)
}

function renderFund() {
  draw(fundChart, {
    tooltip: { trigger: 'axis', axisPointer: { type: 'shadow' } },
    legend: { data: ['金额'] },
    grid: { left: 70, right: 30, top: 40, bottom: 40 },
    xAxis: { type: 'category', data: ['基金统筹收入', '基金支出', '基金结余'] },
    yAxis: { type: 'value', axisLabel: { formatter: (v) => (v / 1000).toFixed(0) + 'k' } },
    series: [{
      type: 'bar',
      cursor: 'pointer',
      data: [ov.value.fundIncome, ov.value.fundExpense, ov.value.fundBalance],
      itemStyle: { color: (p) => [C.purple, C.red, C.teal][p.dataIndex] },
      label: { show: true, position: 'top', formatter: (p) => fmt(p.value) },
    }],
  })
  // 统筹收入 → 结算清单；基金支出 → 月度拨付
  bindClick(fundChart, (p) => {
    if (p.dataIndex === 0) drillSettleRange('基金统筹收入')
    else if (p.dataIndex === 1) drill('/settlement/monthly', {}, '基金支出（月度拨付）')
  })
}

function renderPaySplit() {
  draw(paySplitChart, {
    tooltip: { trigger: 'item', formatter: (p) => `${p.name}<br/>${fmt(p.value)} 元（${p.percent}%）` },
    legend: { bottom: 0 },
    series: [{
      type: 'pie',
      radius: ['42%', '66%'],
      center: ['50%', '45%'],
      label: { formatter: '{b}\n{d}%' },
      data: [
        { name: '统筹基金支付', value: ov.value.insurancePay || 0, itemStyle: { color: C.purple } },
        { name: '个人账户支付', value: ov.value.personalAccount || 0, itemStyle: { color: C.teal } },
        { name: '个人现金支付', value: ov.value.cashPay || 0, itemStyle: { color: C.orange } },
        { name: '其他自付', value: Math.max(0, (ov.value.selfPay || 0) - (ov.value.cashPay || 0)), itemStyle: { color: C.gray } },
      ],
    }],
  })
}

function pieOf(refEl, rows, title, onPick) {
  draw(refEl, {
    tooltip: { trigger: 'item', formatter: (p) => `${p.name}<br/>${fmt(p.value)} 元（${p.percent}%）` },
    legend: { bottom: 0 },
    series: [{
      name: title,
      type: 'pie',
      radius: '58%',
      center: ['50%', '44%'],
      cursor: onPick ? 'pointer' : 'default',
      label: { formatter: '{b}\n{d}%' },
      data: rows.map((r, i) => ({
        name: r.name || '未分类',
        value: Number(r.amount || 0),
        itemStyle: { color: PALETTE[i % PALETTE.length] },
      })),
    }],
  })
  if (onPick) bindClick(refEl, (p) => onPick(p.name))
}

function renderStructure() {
  pieOf(insChart, ins.value, '险种', (name) => {
    if (name && name !== '未分类') drillSettleRange(`险种 ${name}`, { insuranceType: name })
  })
  pieOf(encChart, enc.value, '就诊类型', (name) => {
    if (name && name !== '未分类') drillSettleRange(`就诊类型 ${name}`, { encounterType: name })
  })
  pieOf(payClassChart, payClass.value, '支付类别', (name) => {
    if (name && name !== '未分类') drill('/settle/catalog', { payClass: name }, `支付类别 ${name}类`)
  })
  draw(catChart, {
    tooltip: { trigger: 'axis', axisPointer: { type: 'shadow' } },
    grid: { left: 60, right: 40, top: 20, bottom: 30 },
    xAxis: { type: 'value', axisLabel: { formatter: (v) => (v / 1000).toFixed(0) + 'k' } },
    yAxis: { type: 'category', data: cat.value.map((r) => r.name || '未分类'), inverse: true },
    series: [{
      type: 'bar',
      cursor: 'pointer',
      data: cat.value.map((r) => Number(r.amount || 0)),
      itemStyle: { color: C.teal },
      label: { show: true, position: 'right', formatter: (p) => (p.value / 1000).toFixed(1) + 'k' },
    }],
  })
  // 项目类别 → 目录分表（药品 / 诊疗 / 耗材）
  bindClick(catChart, (p) => {
    const t = catalogTypeOf(p.name)
    if (t) drill('/settle/catalog', { catalogType: t }, `项目类别 ${p.name}`)
  })
}

function renderDept() {
  const byDept = deptData.value || {}
  const keys = Object.keys(byDept)
  draw(deptChart, {
    tooltip: { trigger: 'axis', axisPointer: { type: 'shadow' }, valueFormatter: (v) => (v / 1000).toFixed(1) + 'k' },
    grid: { left: 60, right: 40, top: 20, bottom: 30 },
    xAxis: { type: 'value', axisLabel: { formatter: (v) => v / 1000 + 'k' } },
    yAxis: { type: 'category', data: keys, inverse: true },
    series: [{
      type: 'bar',
      data: keys.map((k) => Math.round(byDept[k].amount)),
      itemStyle: { color: C.teal },
      label: { show: true, position: 'right', formatter: (p) => (p.value / 1000).toFixed(1) + 'k' },
    }],
  })
}

function renderOrg() {
  const rows = orgs.value.slice().reverse()
  draw(orgChart, {
    tooltip: { trigger: 'axis', axisPointer: { type: 'shadow' } },
    legend: { data: ['医疗费用', '统筹支付', '违规扣减'] },
    grid: { left: 140, right: 30, top: 40, bottom: 30 },
    xAxis: { type: 'value', axisLabel: { formatter: (v) => (v / 1000).toFixed(0) + 'k' } },
    yAxis: { type: 'category', data: rows.map((r) => r.medinsName), inverse: true },
    series: [
      { name: '医疗费用', type: 'bar', cursor: 'pointer', data: rows.map((r) => Number(r.totalAmount || 0)), itemStyle: { color: C.blue } },
      { name: '统筹支付', type: 'bar', cursor: 'pointer', data: rows.map((r) => Number(r.insurancePay || 0)), itemStyle: { color: C.purple } },
      { name: '违规扣减', type: 'bar', cursor: 'pointer', data: rows.map((r) => Number(r.deductAmount || 0)), itemStyle: { color: C.red } },
    ],
  })
  // y 轴是机构名，按名字回查机构编码再跳报盘明细
  bindClick(orgChart, (p) => {
    const row = orgs.value.find((o) => o.medinsName === p.name)
    if (row) drillOrg(row)
  })
}

function renderTrend() {
  const days = trend.value.map((t) => t.day.slice(5))
  draw(trendChart, {
    tooltip: { trigger: 'axis' },
    legend: { data: ['医疗费用', '统筹支付', '个人账户', '现金支付', '日拨付'] },
    grid: { left: 60, right: 30, top: 40, bottom: 40 },
    xAxis: { type: 'category', data: days },
    yAxis: { type: 'value', axisLabel: { formatter: (v) => (v / 1000).toFixed(0) + 'k' } },
    series: [
      { name: '医疗费用', type: 'bar', data: trend.value.map((t) => Number(t.amount || 0)), itemStyle: { color: C.blue } },
      { name: '统筹支付', type: 'line', smooth: true, data: trend.value.map((t) => Number(t.insurancePay || 0)), itemStyle: { color: C.purple } },
      { name: '个人账户', type: 'line', smooth: true, data: trend.value.map((t) => Number(t.personalAccount || 0)), itemStyle: { color: C.teal } },
      { name: '现金支付', type: 'line', smooth: true, data: trend.value.map((t) => Number(t.cashPay || 0)), itemStyle: { color: C.orange } },
      { name: '日拨付', type: 'line', smooth: true, data: trend.value.map((t) => Number(t.allocAmount || 0)), itemStyle: { color: C.red } },
    ],
  })
  draw(countChart, {
    tooltip: { trigger: 'axis' },
    grid: { left: 50, right: 20, top: 20, bottom: 30 },
    xAxis: { type: 'category', data: days },
    yAxis: { type: 'value', name: '笔数' },
    series: [{ type: 'bar', cursor: 'pointer', data: trend.value.map((t) => t.count || 0), itemStyle: { color: C.blue } }],
  })
  // 日趋势图：点「日拨付」看当日拨付，点其它系列看当日结算清单
  bindClick(trendChart, (p) => {
    const t = trend.value[p.dataIndex]
    if (!t) return
    if (p.seriesName === '日拨付') drill('/settlement/daily', { bizDate: t.day }, `${t.day} 日拨付`)
    else drillDay(t.day)
  })
  bindClick(countChart, (p) => {
    const t = trend.value[p.dataIndex]
    if (t) drillDay(t.day)
  })
  draw(insBarChart, {
    tooltip: { trigger: 'axis', axisPointer: { type: 'shadow' }, valueFormatter: (v) => (v / 1000).toFixed(1) + 'k' },
    legend: { data: ins.value.map((r) => r.name || '未分类') },
    grid: { left: 60, right: 20, top: 40, bottom: 30 },
    xAxis: { type: 'value', axisLabel: { formatter: (v) => (v / 1000).toFixed(0) + 'k' } },
    yAxis: { type: 'category', data: ins.value.map((r) => r.name || '未分类') },
    series: ins.value.map((r, i) => ({
      name: r.name || '未分类',
      type: 'bar',
      stack: 'total',
      data: [Number(r.amount || 0)],
      itemStyle: { color: PALETTE[i % PALETTE.length] },
    })),
  })
}

function renderEffect() {
  const e = eff.value
  draw(effectChart, {
    tooltip: { trigger: 'axis', axisPointer: { type: 'shadow' } },
    grid: { left: 60, right: 20, top: 30, bottom: 60 },
    xAxis: { type: 'category', data: ['审核任务', '疑点', '反欺诈线索', '事前事中', '清单质控', '追溯码核验'] },
    yAxis: { type: 'value', name: '数量' },
    series: [{
      type: 'bar',
      cursor: 'pointer',
      data: [e.auditTotal || 0, e.suspicionTotal || 0, e.clueTotal || 0, e.precheckTotal || 0, e.qualityTotal || 0, e.traceTotal || 0],
      itemStyle: { color: (p) => PALETTE[p.dataIndex % PALETTE.length] },
      label: { show: true, position: 'top' },
    }],
  })
  bindClick(effectChart, (p) => {
    const target = SUPERVISE_MODULES[p.name]
    if (target) drill(target, {}, `${p.name}明细`)
  })
  draw(pendingChart, {
    tooltip: { trigger: 'item', formatter: (p) => `${p.name}<br/>${p.value} 条待处理` },
    legend: { bottom: 0 },
    series: [{
      type: 'pie',
      radius: '58%',
      center: ['50%', '44%'],
      cursor: 'pointer',
      label: { formatter: '{b}\n{c}' },
      data: [
        { name: '费用审核', value: Math.max(0, (e.auditTotal || 0) - (e.auditPassed || 0) - (e.auditRejected || 0)), itemStyle: { color: C.blue } },
        { name: '疑点稽核', value: e.suspicionPending || 0, itemStyle: { color: C.teal } },
        { name: '反欺诈线索', value: e.cluePending || 0, itemStyle: { color: C.purple } },
        { name: '事前事中', value: e.precheckPending || 0, itemStyle: { color: C.orange } },
        { name: '清单质控', value: e.qualityPending || 0, itemStyle: { color: C.red } },
        { name: '违规追回', value: e.recoverPending || 0, itemStyle: { color: C.gray } },
      ].filter((x) => x.value > 0),
    }],
  })
  bindClick(pendingChart, (p) => {
    const fn = PENDING_DRILL[p.name]
    if (fn) fn()
  })
}

const auditRows = computed(() => {
  const e = eff.value
  return [
    { name: '审核任务总数', value: e.auditTotal || 0 },
    { name: '已通过', value: e.auditPassed || 0 },
    { name: '已驳回', value: e.auditRejected || 0 },
    { name: '申诉中', value: e.auditAppealing || 0 },
    { name: '已合议', value: e.auditConferred || 0 },
    { name: '涉及金额（元）', value: fmt(e.auditAmount) },
  ]
})
const clueRows = computed(() => {
  const e = eff.value
  return [
    { name: '线索总数', value: e.clueTotal || 0 },
    { name: '待核查', value: e.cluePending || 0 },
    { name: '已确认', value: e.clueConfirmed || 0 },
    { name: '已排除', value: e.clueExcluded || 0 },
    { name: '已移送', value: e.clueTransferred || 0 },
    { name: '追溯码异常核验', value: e.traceAbnormal || 0 },
  ]
})

onMounted(() => {
  // 从明细页「返回统计报表」回来时，按 query 还原页签和区间
  const q = route.query
  if (q.tab && TABS.includes(String(q.tab))) tab.value = String(q.tab)
  const days = Number(q.rangeDays)
  if ([7, 30, 90].includes(days)) rangeDays.value = days
  reload()
})

// 窗口尺寸变化时同步图表
function onResize() {
  Object.values(chartRefs).forEach((refEl) => {
    if (refEl.value) {
      const c = echarts.getInstanceByDom(refEl.value)
      if (c) c.resize()
    }
  })
}
onMounted(() => window.addEventListener('resize', onResize))
onBeforeUnmount(() => {
  window.removeEventListener('resize', onResize)
  disposeAll()
})
</script>

<style scoped>
/* 可下钻的指标卡 / 表格行：给出明确的点击暗示 */
.drillable {
  cursor: pointer;
  transition: box-shadow 0.15s ease, transform 0.15s ease;
}
.drillable:hover {
  box-shadow: 0 0 0 1px rgba(18, 105, 181, 0.35);
  transform: translateY(-1px);
}
:deep(.el-table__row) {
  cursor: pointer;
}
</style>
