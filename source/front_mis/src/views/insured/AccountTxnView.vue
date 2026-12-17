<template>
  <div class="space-y-3">
    <!-- 统计条 -->
    <div class="grid grid-cols-2 md:grid-cols-4 gap-3">
      <div class="his-card p-3 flex items-center gap-3">
        <div class="w-9 h-9 rounded-lg bg-[#E8F1FA] flex items-center justify-center text-[#0B4F8A]">
          <el-icon><Wallet /></el-icon>
        </div>
        <div>
          <div class="text-[12px] text-[#6B7C8C]">个人账户余额合计（元）</div>
          <div class="amount-strong">{{ fmt(stats.balanceSum) }}</div>
          <div class="text-[11px] text-[#98A9B8]">有账户职工 {{ stats.accountCount ?? 0 }} 人</div>
        </div>
      </div>
      <div class="his-card p-3 flex items-center gap-3">
        <div class="w-9 h-9 rounded-lg bg-[#E9F7EF] flex items-center justify-center text-[#16A34A]">
          <el-icon><Top /></el-icon>
        </div>
        <div>
          <div class="text-[12px] text-[#6B7C8C]">本月划入（元）</div>
          <div class="amount-strong !text-[#16A34A]">{{ fmt(stats.monthIn) }}</div>
          <div class="text-[11px] text-[#98A9B8]">缴费到账后按基数划入</div>
        </div>
      </div>
      <div class="his-card p-3 flex items-center gap-3">
        <div class="w-9 h-9 rounded-lg bg-[#FDECEC] flex items-center justify-center text-[#DC2626]">
          <el-icon><Bottom /></el-icon>
        </div>
        <div>
          <div class="text-[12px] text-[#6B7C8C]">本月支出（元）</div>
          <div class="amount-strong !text-[#DC2626]">{{ fmt(stats.monthOut) }}</div>
          <div class="text-[11px] text-[#98A9B8]">结算划扣 / 支取 / 转出</div>
        </div>
      </div>
      <div class="his-card p-3 flex items-center gap-3">
        <div class="w-9 h-9 rounded-lg bg-[#F3E8FF] flex items-center justify-center text-[#7C3AED]">
          <el-icon><Tickets /></el-icon>
        </div>
        <div>
          <div class="text-[12px] text-[#6B7C8C]">今日变动笔数</div>
          <div class="amount-strong !text-[#7C3AED]">{{ stats.todayCount ?? 0 }}</div>
          <div class="text-[11px] text-[#98A9B8]">流水累计 {{ stats.txnCount ?? 0 }} 笔</div>
        </div>
      </div>
    </div>

    <!-- 查询条 -->
    <div class="his-card p-3">
      <div class="query-grid-wrap">
        <div class="query-grid">
          <div class="q-item">
            <el-input v-model="q.keyword" placeholder="流水号/姓名/身份证/事由/来源单号" clearable @keyup.enter="search" />
          </div>
          <div class="q-item">
            <el-select v-model="q.txnType" placeholder="交易类型" clearable style="width:100%">
              <el-option v-for="(v, k) in TXN_TYPES" :key="k" :label="v" :value="Number(k)" />
            </el-select>
          </div>
          <div class="q-item">
            <el-date-picker v-model="dateRange" type="daterange" value-format="YYYY-MM-DD"
              start-placeholder="开始日期" end-placeholder="结束日期" style="width:100%" @change="search" />
          </div>
        </div>
        <div class="query-grid-ops">
          <el-button type="primary" @click="search">查询</el-button>
          <el-button @click="reset">重置</el-button>
          <el-button :loading="loading" @click="refresh">刷新</el-button>
        </div>
      </div>
    </div>

    <!-- 流水表 -->
    <div class="his-card p-3">
      <div class="flex items-center justify-between mb-2">
        <div class="section-title">个人账户流水</div>
        <div class="text-[12px] text-[#98A9B8]">共 {{ total }} 笔 · 每笔都带交易后余额，可对账</div>
      </div>
      <el-table :data="rows" size="small" v-loading="loading" stripe>
        <el-table-column prop="txnNo" label="流水号" min-width="182" show-overflow-tooltip />
        <el-table-column prop="txnTime" label="交易时间" min-width="148" />
        <el-table-column prop="personName" label="姓名" min-width="84" show-overflow-tooltip />
        <el-table-column prop="idCard" label="身份证号" min-width="168" show-overflow-tooltip />
        <el-table-column label="类型" min-width="100" align="center">
          <template #default="{ row }">
            <el-tag size="small" :type="txnTypeType(row.txnType)">{{ txnTypeText(row.txnType) }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="发生金额" min-width="112" align="right">
          <template #default="{ row }">
            <span :class="row.amount < 0 ? 'text-[#DC2626]' : 'text-[#16A34A]'">{{ fmt(row.amount) }}</span>
          </template>
        </el-table-column>
        <el-table-column label="交易后余额" min-width="116" align="right">
          <template #default="{ row }">{{ fmt(row.balanceAfter) }}</template>
        </el-table-column>
        <el-table-column prop="reason" label="事由" min-width="196" show-overflow-tooltip />
        <el-table-column prop="refNo" label="来源单号" min-width="176" show-overflow-tooltip>
          <template #default="{ row }">
            <span :class="row.refNo ? '' : 'text-[#98A9B8]'">{{ row.refNo || '—' }}</span>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="152" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openAccount(row)">账户</el-button>
            <el-button link type="primary" @click="filterPerson(row)">只看此人</el-button>
          </template>
        </el-table-column>
      </el-table>
      <div class="flex justify-end mt-3">
        <el-pagination
          :page-sizes="PAGE_SIZES" :page-size="q.size" :current-page="q.page" :total="total"
          layout="total, sizes, prev, pager, next"
          @current-change="(p) => { q.page = p; load() }"
          @size-change="(s) => { q.size = s; q.page = 1; load() }"
        />
      </div>
    </div>

    <!-- 单人账户抽屉 -->
    <el-drawer v-model="drawer" size="720px" :title="`个人账户 · ${info.personName || ''}`">
      <div class="grid grid-cols-2 md:grid-cols-4 gap-3">
        <div class="p-3 rounded-lg bg-[#E8F1FA] text-center">
          <div class="text-[12px] text-[#6B7C8C]">当前余额</div>
          <div class="amount-strong">{{ fmt(info.balance) }}</div>
        </div>
        <div class="p-3 rounded-lg bg-[#E9F7EF] text-center">
          <div class="text-[12px] text-[#6B7C8C]">累计划入</div>
          <div class="amount-strong !text-[#16A34A]">{{ fmt(info.totalIn) }}</div>
        </div>
        <div class="p-3 rounded-lg bg-[#FDECEC] text-center">
          <div class="text-[12px] text-[#6B7C8C]">累计支出</div>
          <div class="amount-strong !text-[#DC2626]">{{ fmt(info.totalOut) }}</div>
        </div>
        <div class="p-3 rounded-lg bg-[#F3E8FF] text-center">
          <div class="text-[12px] text-[#6B7C8C]">流水笔数</div>
          <div class="amount-strong !text-[#7C3AED]">{{ info.txnCount ?? 0 }}</div>
        </div>
      </div>
      <div class="text-[12px] text-[#98A9B8] mt-3 mb-2">身份证号 {{ info.idCard }}</div>
      <el-table :data="info.txns || []" size="small" max-height="calc(100vh - 320px)">
        <el-table-column prop="txnTime" label="交易时间" min-width="148" />
        <el-table-column label="类型" min-width="96" align="center">
          <template #default="{ row }">
            <el-tag size="small" :type="txnTypeType(row.txnType)">{{ txnTypeText(row.txnType) }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="发生金额" min-width="106" align="right">
          <template #default="{ row }">
            <span :class="row.amount < 0 ? 'text-[#DC2626]' : 'text-[#16A34A]'">{{ fmt(row.amount) }}</span>
          </template>
        </el-table-column>
        <el-table-column label="交易后余额" min-width="110" align="right">
          <template #default="{ row }">{{ fmt(row.balanceAfter) }}</template>
        </el-table-column>
        <el-table-column prop="reason" label="事由" min-width="200" show-overflow-tooltip />
      </el-table>
    </el-drawer>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted, onBeforeUnmount } from 'vue'
import { ElMessage } from 'element-plus'
import { Wallet, Top, Bottom, Tickets } from '@element-plus/icons-vue'
import { accountTxnPage, accountStats, accountInfo } from '@/api/insurance'
import { PAGE_SIZES } from '@/lib/pagination'
import { TXN_TYPES, txnTypeText, txnTypeType } from './insureMeta'

const rows = ref([])
const total = ref(0)
const loading = ref(false)
const stats = ref({})
const dateRange = ref([])
const q = reactive({ keyword: '', txnType: '', page: 1, size: 10 })

const drawer = ref(false)
const info = ref({})

function fmt(n) {
  return (n ?? 0).toLocaleString('zh-CN', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
}

async function load() {
  loading.value = true
  try {
    const res = await accountTxnPage({
      page: q.page,
      size: q.size,
      keyword: q.keyword || undefined,
      txnType: q.txnType === '' ? undefined : q.txnType,
      beginDate: dateRange.value?.[0] || undefined,
      endDate: dateRange.value?.[1] || undefined,
    })
    rows.value = res.data.list
    total.value = res.data.total
  } finally {
    loading.value = false
  }
}

async function loadStats() {
  const res = await accountStats()
  stats.value = res.data || {}
}

function search() { q.page = 1; load() }
function reset() {
  q.keyword = ''
  q.txnType = ''
  dateRange.value = []
  q.page = 1
  load()
}
function refresh() {
  load()
  loadStats()
}

async function openAccount(row) {
  const res = await accountInfo(row.idCard)
  info.value = res.data || {}
  drawer.value = true
}

function filterPerson(row) {
  q.keyword = row.idCard
  q.page = 1
  load()
  ElMessage.success(`已按 ${row.personName || ''} 过滤`)
}

let timer = null
onMounted(() => {
  load()
  loadStats()
  // 统计卡自动跟进；列表只在自己停在第一页且没开抽屉时跟着刷，避免翻页时被打断
  timer = setInterval(() => {
    loadStats()
    if (q.page === 1 && !drawer.value) load()
  }, 30000)
})
onBeforeUnmount(() => timer && clearInterval(timer))
</script>

<style scoped>
.section-title {
  font-size: 14px;
  font-weight: 600;
  color: #1f2d3d;
}
</style>
