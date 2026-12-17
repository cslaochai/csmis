<template>
  <div class="space-y-3">
    <div class="his-card p-3">
      <div class="query-grid-wrap">
        <div class="query-grid">
          <div class="q-item">
            <el-input v-model="q.keyword" placeholder="工单号/规则/患者/机构/业务单号" clearable @keyup.enter="search" />
          </div>
          <div class="q-item">
            <el-select v-model="q.sourceType" placeholder="来源" clearable style="width:100%">
              <el-option label="稽核疑点" :value="1" />
              <el-option label="欺诈线索" :value="2" />
              <el-option label="事前事中" :value="3" />
              <el-option label="清单质控" :value="4" />
            </el-select>
          </div>
          <div class="q-item">
            <el-select v-model="q.statusKey" placeholder="状态" clearable style="width:100%">
              <el-option label="待处理" value="pending" />
              <el-option label="已确认" value="confirmed" />
              <el-option label="已排除" value="excluded" />
              <el-option label="已移送追回" value="transferred" />
              <el-option label="已处理" value="done" />
            </el-select>
          </div>
        </div>
        <div class="query-grid-ops">
          <el-button type="primary" @click="search">查询</el-button>
          <el-button @click="reset">重置</el-button>
        </div>
      </div>
    </div>

    <div class="his-card p-3">
      <div class="font-semibold text-[15px] text-[#0B3B66] mb-2">
        监管工单 <el-tag size="small" type="warning">待处理 {{ pending }}</el-tag>
      </div>
      <el-table :data="list" size="small" v-loading="loading">
        <el-table-column prop="workorderNo" label="工单号" min-width="150" />
        <el-table-column label="来源" min-width="100" align="center">
          <template #default="{ row }"><el-tag size="small">{{ row.sourceName }}</el-tag></template>
        </el-table-column>
        <el-table-column prop="ruleName" label="规则/模型" min-width="140" show-overflow-tooltip />
        <el-table-column prop="patientName" label="患者" min-width="90" />
        <el-table-column prop="medinsName" label="机构/科室" min-width="140" show-overflow-tooltip />
        <el-table-column prop="bizNo" label="业务单号" min-width="150" show-overflow-tooltip />
        <el-table-column label="涉及金额" align="right" min-width="110">
          <template #default="{ row }">{{ fmt(row.amount) }}</template>
        </el-table-column>
        <el-table-column label="风险" min-width="80" align="center">
          <template #default="{ row }"><el-tag size="small" :type="riskType(row.riskLevel)">{{ riskText(row.riskLevel) }}</el-tag></template>
        </el-table-column>
        <el-table-column label="状态" min-width="100">
          <template #default="{ row }"><el-tag size="small" :type="statusType(row.statusKey)">{{ row.statusText }}</el-tag></template>
        </el-table-column>
        <el-table-column label="命中时间" min-width="160" align="center">
          <template #default="{ row }">{{ row.hitTime || '-' }}</template>
        </el-table-column>
        <el-table-column label="操作" width="90" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openSource(row)">详情</el-button>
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
  </div>
</template>

<script setup>
import { ref, reactive, computed, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { listWorkorders } from '@/api/supervise'
import { PAGE_SIZES } from '@/lib/pagination'

const router = useRouter()
const list = ref([])
const total = ref(0)
const loading = ref(false)
const q = reactive({ keyword: '', sourceType: '', statusKey: '', page: 1, size: 10 })

const pending = computed(() => list.value.filter((x) => x.statusKey === 'pending').length)

const ROUTE_MAP = {
  mif_suspicion: '/supervise/suspicion',
  mif_fraud_clue: '/supervise/fraud',
  mif_precheck_result: '/supervise/precheck',
  mif_quality_result: '/supervise/quality',
}

function openSource(row) {
  const path = ROUTE_MAP[row.bizTable]
  if (!path) return
  router.push({ path, query: { id: row.bizId, bizNo: row.bizNo } })
}

async function load() {
  loading.value = true
  try {
    const res = await listWorkorders({ ...q })
    list.value = res.data.list
    total.value = res.data.total
  } finally {
    loading.value = false
  }
}
function search() { q.page = 1; load() }
function reset() { q.keyword = q.sourceType = q.statusKey = ''; q.page = 1; load() }

function fmt(n) {
  return (n ?? 0).toLocaleString('zh-CN', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
}
function statusType(k) {
  return { pending: 'warning', confirmed: 'danger', excluded: 'info', transferred: 'danger', done: 'success' }[k] || 'info'
}
function riskText(l) {
  return { 1: '低', 2: '中', 3: '高', 4: '极高' }[l] || '-'
}
function riskType(l) {
  return { 1: 'info', 2: 'primary', 3: 'warning', 4: 'danger' }[l] || 'info'
}

onMounted(load)
</script>
