<template>
  <div class="space-y-3">
    <div class="his-card p-3">
      <div class="query-grid-wrap">
        <div class="query-grid">
          <div class="q-item">
            <el-input v-model="q.keyword" placeholder="清单号/结算单号/患者" clearable @keyup.enter="search" />
          </div>
          <div class="q-item">
            <el-input v-model="q.billNo" placeholder="结算单号" clearable @keyup.enter="search" />
          </div>
          <div class="q-item">
            <el-input v-model="q.medinsCode" placeholder="定点机构编码" clearable @keyup.enter="search" />
          </div>
          <div class="q-item">
            <el-date-picker
              v-model="q.dateRange"
              type="daterange"
              value-format="YYYY-MM-DD"
              start-placeholder="上传起日"
              end-placeholder="上传止日"
              style="width:100%" />
          </div>
          <div class="q-item">
            <el-select v-model="q.insuranceType" placeholder="险种" clearable style="width:100%">
              <el-option label="职工医保" value="职工医保" />
              <el-option label="居民医保" value="居民医保" />
            </el-select>
          </div>
          <div class="q-item">
            <el-select v-model="q.encounterType" placeholder="就诊类型" clearable style="width:100%">
              <el-option label="门诊" value="门诊" />
              <el-option label="住院" value="住院" />
            </el-select>
          </div>
          <div class="q-item">
            <el-select v-model="q.checkStatus" placeholder="质控状态" clearable style="width:100%">
              <el-option label="未质控" :value="0" />
              <el-option label="质控通过" :value="1" />
              <el-option label="质控异常" :value="2" />
              <el-option label="已作废" :value="3" />
            </el-select>
          </div>
        </div>
        <div class="flex gap-2 mt-2">
          <el-button type="primary" @click="search">查询</el-button>
          <el-button @click="reset">重置</el-button>
        </div>
      </div>
    </div>

    <div class="his-card p-3">
      <el-table :data="rows" v-loading="loading" size="small" border stripe>
        <el-table-column prop="listNo" label="清单号" min-width="160" />
        <el-table-column label="结算单号" min-width="160">
          <template #default="{ row }">
            <el-button link type="primary" @click="openBill(row)">{{ row.billNo }}</el-button>
          </template>
        </el-table-column>
        <el-table-column prop="patientName" label="患者" min-width="90" />
        <el-table-column prop="idCardMask" label="证件号" min-width="160" />
        <el-table-column prop="insuranceType" label="险种" min-width="90" />
        <el-table-column prop="encounterType" label="就诊" min-width="70" />
        <el-table-column prop="itemCount" label="项目数" min-width="80" align="right" />
        <el-table-column label="总费用" min-width="110" align="right">
          <template #default="{ row }">{{ fmt(row.totalAmount) }}</template>
        </el-table-column>
        <el-table-column label="基金支付" min-width="110" align="right">
          <template #default="{ row }">{{ fmt(row.insurancePay) }}</template>
        </el-table-column>
        <el-table-column prop="listVersion" label="版本" min-width="70" align="center" />
        <el-table-column prop="uploadBatchNo" label="上传批次" min-width="120" />
        <el-table-column label="质控状态" min-width="100" align="center">
          <template #default="{ row }">
            <el-tag size="small" :type="checkTag(row.checkStatus)">{{ checkText(row.checkStatus) }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="uploadTime" label="上传时间" min-width="160" />
        <el-table-column label="操作" width="132" fixed="right">
          <template #default="{ row }">
            <template v-if="row.checkStatus === 0 || row.checkStatus === 2">
              <el-button link type="success" @click="doCheck(row, 1)">质控通过</el-button>
              <el-button link type="warning" @click="doCheck(row, 2)">退回</el-button>
            </template>
            <span v-else class="text-[12px] text-gray-400">已完成</span>
          </template>
        </el-table-column>
      </el-table>

      <div class="mt-3 flex justify-end">
        <el-pagination
          v-model:current-page="q.page"
          v-model:page-size="q.size"
          :page-sizes="[10, 20, 50, 100]"
          :total="total"
          layout="total, sizes, prev, pager, next"
          @current-change="load"
          @size-change="search" />
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage, ElMessageBox } from 'element-plus'
import { listSettleLists, checkSettleList } from '@/api/system'

const route = useRoute()
const router = useRouter()
const rows = ref([])
const total = ref(0)
const loading = ref(false)
const q = reactive({
  keyword: '', billNo: '', medinsCode: '', dateRange: [],
  insuranceType: '', encounterType: '', checkStatus: null, page: 1, size: 20,
})

function fmt(n) {
  return (n ?? 0).toLocaleString('zh-CN', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
}
function checkText(s) { return { 0: '未质控', 1: '质控通过', 2: '质控异常', 3: '已作废' }[s] || '未质控' }
function checkTag(s) { return { 0: 'info', 1: 'success', 2: 'danger', 3: 'warning' }[s] || 'info' }

async function load() {
  loading.value = true
  // 日期区间是 UI 上的一个控件，拆成后端的 startDate / endDate 两个参数
  const params = {
    keyword: q.keyword,
    billNo: q.billNo,
    medinsCode: q.medinsCode,
    insuranceType: q.insuranceType,
    encounterType: q.encounterType,
    checkStatus: q.checkStatus,
    startDate: q.dateRange?.[0] || '',
    endDate: q.dateRange?.[1] || '',
    page: q.page,
    size: q.size,
  }
  const res = await listSettleLists(params)
  rows.value = res.data?.list || []
  total.value = res.data?.total || 0
  loading.value = false
}

function search() {
  q.page = 1
  load()
}

function reset() {
  Object.assign(q, { keyword: '', billNo: '', medinsCode: '', dateRange: [], insuranceType: '', encounterType: '', checkStatus: null })
  search()
}

function openBill(row) {
  // 下钻进来的场景，把返回统计报表所需的上下文一并带走，避免再进一层后返回入口消失
  const carry = {}
  ;['from', 'tab', 'rangeDays', 'drill'].forEach((k) => {
    if (route.query[k]) carry[k] = route.query[k]
  })
  router.push({ path: '/settlement/bill', query: { bizNo: row.billNo, ...carry } })
}

async function doCheck(row, status) {
  let reason = ''
  if (status === 1) {
    await ElMessageBox.confirm(`确认清单 ${row.listNo} 质控通过？`, '清单质控', { type: 'success' })
  } else {
    const { value } = await ElMessageBox.prompt(`退回清单 ${row.listNo}，请填写退回原因`, '清单退回整改', {
      type: 'warning',
      inputPlaceholder: '如：诊断编码与费用明细不符，请修正后重传',
    })
    reason = value || ''
  }
  const res = await checkSettleList(row.id, status, reason)
  if (res.data?.ok) {
    ElMessage.success('质控结论已回写，待办已同步')
    load()
  }
}

onMounted(() => {
  // 统计报表下钻带入的条件：结算单号 / 机构 / 日期区间 / 险种 / 就诊类型
  const rq = route.query
  if (rq.bizNo) q.billNo = String(rq.bizNo)
  if (rq.medinsCode) q.medinsCode = String(rq.medinsCode)
  if (rq.insuranceType) q.insuranceType = String(rq.insuranceType)
  if (rq.encounterType) q.encounterType = String(rq.encounterType)
  if (rq.startDate && rq.endDate) q.dateRange = [String(rq.startDate), String(rq.endDate)]
  load()
})
</script>
