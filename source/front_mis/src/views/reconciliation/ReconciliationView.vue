<template>
  <div class="space-y-3">
    <div class="his-card p-4">
      <div class="font-semibold text-[15px] mb-1 text-[#0B3B66]">医保清算对账</div>
      <div class="text-[12px] text-gray-500">
        按医保平台 3201/3202 口径：先对总账（平台台账 vs 机构结算清单），不平再对明细账；存在差异需核实确认后才能申报月度结算。
      </div>
      <div class="flex items-center gap-2 mt-3">
        <el-date-picker v-model="newPeriod" type="month" value-format="YYYY-MM" placeholder="选择账期" style="width: 150px" />
        <el-button type="primary" size="small" @click="reconcilePeriod">执行账期对账</el-button>
        <el-button size="small" plain @click="backfill">补传缺失清单</el-button>
        <span class="text-[12px] text-gray-400">账期未建档时自动创建；对账后可直接去月度申报</span>
      </div>
    </div>

    <div class="his-card p-3">
      <el-table :data="list" size="small" v-loading="loading">
        <el-table-column prop="period" label="清算账期" width="110" />
        <el-table-column label="平台台账笔数" align="right" width="110">
          <template #default="{ row }">{{ (row.billCount ?? 0).toLocaleString() }}</template>
        </el-table-column>
        <el-table-column label="机构清单笔数" align="right" width="110">
          <template #default="{ row }">{{ (row.listCount ?? 0).toLocaleString() }}</template>
        </el-table-column>
        <el-table-column label="平台核定统筹" align="right" width="130">
          <template #default="{ row }"><span class="text-[#7C3AED]">{{ fmt(row.insurancePay) }}</span></template>
        </el-table-column>
        <el-table-column label="机构申报统筹" align="right" width="130">
          <template #default="{ row }"><span class="text-[#0E9488]">{{ fmt(row.receivedFromFund) }}</span></template>
        </el-table-column>
        <el-table-column label="差额" align="right" width="110">
          <template #default="{ row }">
            <span :class="Math.abs(row.diff) < 0.01 ? 'text-gray-400' : 'text-[#DC2626] font-semibold'">{{ fmt(row.diff) }}</span>
          </template>
        </el-table-column>
        <el-table-column label="差异笔数" align="right" width="90">
          <template #default="{ row }">
            <span :class="(row.diffCount ?? 0) > 0 ? 'text-[#DC2626] font-semibold' : 'text-gray-400'">{{ row.diffCount ?? 0 }}</span>
          </template>
        </el-table-column>
        <el-table-column label="状态" width="110">
          <template #default="{ row }"><el-tag size="small" :type="statusType(row.status)">{{ row.status }}</el-tag></template>
        </el-table-column>
        <el-table-column label="操作" width="230" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" :disabled="row.status === '已对账'" @click="reconcile(row)">执行对账</el-button>
            <el-button link type="primary" @click="openDetail(row)">对明细账</el-button>
            <el-button v-if="row.status === '存在差异'" link type="warning" @click="confirmDiff(row)">差异确认</el-button>
          </template>
        </el-table-column>
      </el-table>
      <div class="flex justify-end mt-2">
        <el-pagination :page-sizes="PAGE_SIZES" :page-size="q.size" :current-page="q.page" :total="total"
          layout="total, sizes, prev, pager, next" @current-change="(p)=>{q.page=p;load()}" @size-change="(s)=>{q.size=s;q.page=1;load()}" />
      </div>
    </div>

    <!-- 对明细账 -->
    <el-dialog v-model="detailVisible" :title="`对明细账 · ${detailPeriod}`" width="920px">
      <div class="text-[12px] text-gray-500 mb-2">
        按清单号逐笔比对：平台台账核定统筹 vs 机构清单申报统筹；差一笔就要查一笔，不能只对总数。
      </div>
      <el-table :data="detailRows" size="small" border stripe max-height="440">
        <el-table-column prop="listNo" label="清单号/受理流水" width="180" show-overflow-tooltip />
        <el-table-column prop="billNo" label="结算单号" width="150" show-overflow-tooltip />
        <el-table-column prop="patientName" label="患者" width="90" />
        <el-table-column prop="encounterType" label="类型" width="70" />
        <el-table-column label="机构申报统筹" width="120" align="right">
          <template #default="{ row }">{{ row.listPay == null ? '-' : fmt(row.listPay) }}</template>
        </el-table-column>
        <el-table-column label="平台核定统筹" width="120" align="right">
          <template #default="{ row }">{{ row.ledgerPay == null ? '-' : fmt(row.ledgerPay) }}</template>
        </el-table-column>
        <el-table-column label="差额" width="110" align="right">
          <template #default="{ row }">
            <span :class="row.matchStatus === '一致' ? 'text-gray-400' : 'text-[#DC2626] font-semibold'">{{ fmt(row.diff) }}</span>
          </template>
        </el-table-column>
        <el-table-column label="比对结果" width="130">
          <template #default="{ row }">
            <el-tag size="small" :type="row.matchStatus === '一致' ? 'success' : 'danger'">{{ row.matchStatus }}</el-tag>
          </template>
        </el-table-column>
      </el-table>
      <template #footer>
        <el-button @click="detailVisible = false">关闭</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { listReconciliation, doReconcile, reconDetail, confirmDiff as confirmReconDiff, backfillLists } from '@/api/insurance'
import { PAGE_SIZES } from '@/lib/pagination'

const list = ref([])
const total = ref(0)
const loading = ref(false)
const q = reactive({ page: 1, size: 10 })

const detailVisible = ref(false)
const detailRows = ref([])
const detailPeriod = ref('')
const newPeriod = ref(currentMonth())

function currentMonth() {
  const d = new Date()
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`
}

function fmt(n) {
  return (n ?? 0).toLocaleString('zh-CN', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
}
function statusType(s) {
  return { 已对账: 'success', 待对账: 'warning', 存在差异: 'danger' }[s] || 'info'
}
async function load() {
  loading.value = true
  const res = await listReconciliation({ ...q })
  loading.value = false
  list.value = res.data.list
  total.value = res.data.total
}
async function reconcile(row) {
  await runReconcile(row.period)
}

async function reconcilePeriod() {
  if (!newPeriod.value) {
    ElMessage.warning('请选择账期')
    return
  }
  await runReconcile(newPeriod.value)
}

/** 机构补传清单：按平台台账补建缺失清单（清单号=受理流水） */
async function backfill() {
  if (!newPeriod.value) {
    ElMessage.warning('请选择账期')
    return
  }
  const res = await backfillLists(newPeriod.value)
  ElMessage.success(`已补建 ${res.data?.matched ?? 0} 张结算清单，请重新执行对账`)
  load()
}

async function runReconcile(period) {
  await ElMessageBox.confirm(`对 ${period} 账期执行「平台台账 vs 机构清单」对总账？`, '清算对账', { type: 'info' })
  try {
    const res = await doReconcile(period)
    if (res.data?.ok) {
      ElMessage.success(`${period} 对账一致，可以申报月度结算`)
    } else {
      ElMessage.warning(res.data?.error || '对账存在差异，请对明细账后确认')
    }
  } catch (e) {
    // 接口层已提示差异信息
  }
  load()
}

async function openDetail(row) {
  detailPeriod.value = row.period
  const res = await reconDetail(row.period)
  detailRows.value = res.data || []
  detailVisible.value = true
}

async function confirmDiff(row) {
  const { value } = await ElMessageBox.prompt(
    `${row.period} 差异 ${fmt(row.diff)} 元，请填写核实结论（差异原因/处理方式）`,
    '差异核实确认',
    { inputPlaceholder: '如：3 笔清单未上传，已通知机构补传；2 笔金额差异为项目对照错误，已调整', type: 'warning' }
  )
  const res = await confirmReconDiff(row.period, value || '差异核实完毕')
  if (res.data?.ok) {
    ElMessage.success('已确认，账期状态更新为已对账')
    load()
  }
}
onMounted(load)
</script>
