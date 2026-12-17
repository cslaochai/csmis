<template>
  <div class="space-y-3">
    <div class="grid grid-cols-4 gap-3">
      <div
        v-for="s in stats" :key="s.sourceType"
        class="his-card p-3 cursor-pointer transition"
        :class="q.sourceType === s.sourceType ? 'ring-2 ring-[#0B3B66]' : ''"
        @click="pickSource(s.sourceType)"
      >
        <div class="text-[13px] text-[#5b6b7c]">{{ s.sourceName }}</div>
        <div class="text-[20px] font-semibold text-[#0B3B66] leading-tight">
          {{ s.total }} <span class="text-[12px] font-normal text-[#7a8a99]">条</span>
        </div>
        <div class="text-[12px] text-[#7a8a99]">启用 {{ s.enabled }} / 停用 {{ s.total - s.enabled }}</div>
      </div>
    </div>

    <div class="his-card p-3">
      <div class="query-grid-wrap">
        <div class="query-grid">
          <div class="q-item">
            <el-input v-model="q.keyword" placeholder="编码/名称/类型/说明" clearable @keyup.enter="search" />
          </div>
          <div class="q-item">
            <el-select v-model="q.status" placeholder="状态" clearable style="width:100%">
              <el-option label="启用" :value="1" />
              <el-option label="停用" :value="0" />
            </el-select>
          </div>
          <div class="q-item">
            <el-select v-model="q.riskLevel" placeholder="风险等级" clearable style="width:100%">
              <el-option label="低/一般" :value="1" />
              <el-option label="中/较重" :value="2" />
              <el-option label="高/严重" :value="3" />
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
      <div class="flex items-center justify-between mb-2">
        <div class="font-semibold text-[15px] text-[#0B3B66]">
          规则中心
          <el-tag size="small" type="info" class="ml-1">共 {{ total }} 条</el-tag>
        </div>
        <div class="text-[12px] text-[#7a8a99]">四类规则/模型统一查看，新增与编辑回各自专页维护</div>
      </div>
      <el-table :data="list" size="small" v-loading="loading">
        <el-table-column label="来源" min-width="110" align="center">
          <template #default="{ row }">
            <el-tag size="small" :type="sourceTagType(row.sourceType)">{{ row.sourceName }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="ruleCode" label="编码" min-width="150" show-overflow-tooltip />
        <el-table-column prop="ruleName" label="名称" min-width="160" show-overflow-tooltip />
        <el-table-column prop="typeLabel" label="类型" min-width="120" show-overflow-tooltip />
        <el-table-column label="风险" min-width="90" align="center">
          <template #default="{ row }">
            <el-tag size="small" :type="riskType(row.riskLevel)">{{ row.riskLevelText }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="params" label="参数" min-width="180" show-overflow-tooltip>
          <template #default="{ row }">
            <span class="text-[12px] text-[#5b6b7c]">{{ row.params || '-' }}</span>
          </template>
        </el-table-column>
        <el-table-column prop="extra" label="附加" min-width="180" show-overflow-tooltip>
          <template #default="{ row }">
            <span class="text-[12px] text-[#5b6b7c]">{{ row.extra || '-' }}</span>
          </template>
        </el-table-column>
        <el-table-column label="状态" min-width="90" align="center">
          <template #default="{ row }">
            <el-switch
              :model-value="row.status" :active-value="1" :inactive-value="0"
              :loading="row._switching" @change="(v) => toggle(row, v)"
            />
          </template>
        </el-table-column>
        <el-table-column label="更新时间" min-width="160" align="center">
          <template #default="{ row }">{{ fmtTime(row.updateTime) }}</template>
        </el-table-column>
        <el-table-column label="操作" width="80" fixed="right" align="center">
          <template #default="{ row }">
            <el-button link type="primary" @click="openEditor(row)">编辑</el-button>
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
import { ref, reactive, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import { ruleCenterListPage, ruleCenterSummary, ruleCenterChangeStatus } from '@/api/supervise'
import { PAGE_SIZES } from '@/lib/pagination'

const router = useRouter()
const list = ref([])
const total = ref(0)
const loading = ref(false)
const stats = ref([])
const q = reactive({ keyword: '', sourceType: '', status: '', riskLevel: '', page: 1, size: 10 })

async function load() {
  loading.value = true
  try {
    const res = await ruleCenterListPage({ ...q })
    list.value = res.data.list
    total.value = res.data.total
  } finally {
    loading.value = false
  }
}

async function loadSummary() {
  const res = await ruleCenterSummary()
  stats.value = res.data
}

function search() { q.page = 1; load() }
function reset() { q.keyword = q.status = q.riskLevel = ''; q.sourceType = ''; q.page = 1; load() }

function pickSource(t) {
  q.sourceType = q.sourceType === t ? '' : t
  q.page = 1
  load()
}

async function toggle(row, v) {
  row._switching = true
  try {
    await ruleCenterChangeStatus(row.sourceType, row.ruleId, v)
    row.status = v
    ElMessage.success(v === 1 ? '已启用' : '已停用')
    loadSummary()
  } catch (e) {
    ElMessage.error('状态切换失败')
  } finally {
    row._switching = false
  }
}

function openEditor(row) {
  if (!row.editorRoute) return
  router.push({ path: row.editorRoute, query: { id: row.ruleId } })
}

function fmtTime(s) {
  if (!s) return '-'
  return String(s).replace('T', ' ').slice(0, 19)
}
function sourceTagType(t) {
  return { 1: 'primary', 2: 'warning', 3: 'success', 4: 'danger' }[t] || 'info'
}
function riskType(l) {
  return { 1: 'info', 2: 'warning', 3: 'danger' }[l] || 'info'
}

onMounted(() => { load(); loadSummary() })
</script>
