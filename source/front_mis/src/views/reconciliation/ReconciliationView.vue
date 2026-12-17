<template>
  <div class="space-y-3">
    <div class="his-card p-4">
      <div class="font-semibold text-[15px] mb-1 text-[#0B3B66]">结算对账（申报前置校验）</div>
      <div class="text-[12px] text-gray-500 leading-5">
        按两定接口 3201 对总账 / 3202 对明细账口径：先比「台账申报 vs 清单申报」，不平再逐笔对明细。
        差异须逐笔核实并留结论后，账期才可作为月度申报的前置条件；
        「平台核定 − 机构申报」的金额差是审核扣款、政策核定的正常结果，不计入对账差异。
      </div>
      <div class="flex items-center gap-2 mt-3">
        <el-date-picker v-model="newPeriod" type="month" value-format="YYYY-MM" placeholder="选择账期" style="width: 150px" />
        <el-button type="primary" @click="reconcilePeriod">执行对账校验</el-button>
        <el-button plain @click="openMissing">催报清单</el-button>
        <span class="text-[12px] text-gray-400">账期未建档时自动创建；结果为「已对账」才能申报月度结算</span>
      </div>
    </div>

    <div class="his-card p-3">
      <el-table :data="list" size="small" v-loading="loading">
        <el-table-column prop="period" label="对账账期" min-width="100" />
        <el-table-column label="台账笔数" align="right" min-width="90">
          <template #default="{ row }">{{ row.billCount ?? 0 }}</template>
        </el-table-column>
        <el-table-column label="清单笔数" align="right" min-width="90">
          <template #default="{ row }">{{ row.listCount ?? 0 }}</template>
        </el-table-column>
        <el-table-column label="平台核定统筹" align="right" min-width="125">
          <template #default="{ row }"><span class="text-[#7C3AED]">{{ fmt(row.poolAmount) }}</span></template>
        </el-table-column>
        <el-table-column label="机构申报统筹" align="right" min-width="125">
          <template #default="{ row }"><span class="text-[#0E9488]">{{ fmt(row.insurancePay) }}</span></template>
        </el-table-column>
        <el-table-column label="核定-申报差" align="right" min-width="110">
          <template #default="{ row }"><span class="text-gray-500">{{ fmt(row.diff) }}</span></template>
        </el-table-column>
        <el-table-column label="对账差异" align="right" min-width="90">
          <template #default="{ row }">
            <span :class="(row.diffCount ?? 0) > 0 ? 'text-[#DC2626] font-semibold' : 'text-gray-400'">{{ row.diffCount ?? 0 }}</span>
          </template>
        </el-table-column>
        <el-table-column label="状态" min-width="100">
          <template #default="{ row }"><el-tag size="small" :type="statusType(row.status)">{{ row.status }}</el-tag></template>
        </el-table-column>
        <el-table-column label="核实结论" min-width="180" show-overflow-tooltip>
          <template #default="{ row }">
            <span v-if="row.remark" class="text-[12px] text-gray-600">{{ row.remark }}</span>
            <span v-else class="text-[12px] text-gray-300">-</span>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="230" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openDetail(row)">对明细账</el-button>
            <el-button v-if="row.status === '存在差异'" link type="warning" @click="confirmDiffRow(row)">差异确认</el-button>
            <el-button link type="primary" @click="reconcileRow(row)">重新校验</el-button>
          </template>
        </el-table-column>
      </el-table>
      <div class="flex justify-end mt-2">
        <el-pagination :page-sizes="PAGE_SIZES" :page-size="q.size" :current-page="q.page" :total="total"
          layout="total, sizes, prev, pager, next" @current-change="(p)=>{q.page=p;load()}" @size-change="(s)=>{q.size=s;q.page=1;load()}" />
      </div>
    </div>

    <!-- 对明细账 -->
    <el-dialog v-model="detailVisible" :title="`对明细账 · ${detailPeriod}`" width="1080px">
      <div class="text-[12px] text-gray-500 mb-2">
        按账单号逐笔配对：台账申报 vs 清单申报必须一致。差一笔查一笔，缺清单的单据在这里可直接转催报。
      </div>
      <el-table :data="detailPaged" size="small" border stripe max-height="440">
        <el-table-column prop="billNo" label="账单号" min-width="160" show-overflow-tooltip />
        <el-table-column prop="settlementNo" label="受理流水" min-width="160" show-overflow-tooltip />
        <el-table-column prop="listNo" label="清单号" min-width="160" show-overflow-tooltip />
        <el-table-column prop="patientName" label="患者" min-width="80" />
        <el-table-column prop="encounterType" label="类型" min-width="64" />
        <el-table-column label="台账申报" min-width="110" align="right">
          <template #default="{ row }">{{ row.ledgerPay == null ? '-' : fmt(row.ledgerPay) }}</template>
        </el-table-column>
        <el-table-column label="清单申报" min-width="110" align="right">
          <template #default="{ row }">{{ row.listPay == null ? '-' : fmt(row.listPay) }}</template>
        </el-table-column>
        <el-table-column label="平台核定" min-width="110" align="right">
          <template #default="{ row }">{{ row.poolPay == null ? '-' : fmt(row.poolPay) }}</template>
        </el-table-column>
        <el-table-column label="台账-清单" min-width="110" align="right">
          <template #default="{ row }">
            <span :class="row.matchStatus === '一致' ? 'text-gray-400' : 'text-[#DC2626] font-semibold'">{{ fmt(row.diff) }}</span>
          </template>
        </el-table-column>
        <el-table-column label="比对结果" min-width="110">
          <template #default="{ row }">
            <el-tag size="small" :type="matchType(row.matchStatus)">{{ row.matchStatus }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="periodTag" label="账期" min-width="90" />
      </el-table>
      <template #footer>
        <div class="flex items-center justify-between">
          <el-pagination size="small" layout="total, prev, pager, next" :page-size="detailSize"
            :current-page="detailPage" :total="detailRows.length"
            @current-change="(p)=>{detailPage=p}" />
          <el-button @click="detailVisible = false">关闭</el-button>
        </div>
      </template>
    </el-dialog>

    <!-- 催报清单 -->
    <el-dialog v-model="missingVisible" :title="`催报清单 · ${missingPeriod}`" width="820px">
      <div class="text-[12px] text-gray-500 mb-2">
        以下是平台台账已落账、机构尚未上传结算清单的单据。清单是机构申报凭据（4101A），
        平台不代造；请生成催报通知交机构补传，未补传前该账期不能申报。
      </div>
      <el-table :data="missingPaged" size="small" border stripe max-height="380">
        <el-table-column prop="billNo" label="账单号" min-width="170" show-overflow-tooltip />
        <el-table-column prop="settlementNo" label="受理流水" min-width="170" show-overflow-tooltip />
        <el-table-column prop="patientName" label="患者" min-width="90" />
        <el-table-column prop="encounterType" label="类型" min-width="70" />
        <el-table-column label="应报统筹" min-width="120" align="right">
          <template #default="{ row }">{{ fmt(row.ledgerPay) }}</template>
        </el-table-column>
      </el-table>
      <template #footer>
        <div class="flex items-center justify-between">
          <div class="flex items-center gap-3">
            <span class="text-[12px] text-gray-400">共 {{ missingRows.length }} 笔待催报</span>
            <el-pagination size="small" layout="prev, pager, next" :page-size="missingSize"
              :current-page="missingPage" :total="missingRows.length"
              @current-change="(p)=>{missingPage=p}" />
          </div>
          <el-button @click="missingVisible = false">关闭</el-button>
        </div>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, reactive, computed, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { listReconciliation, doReconcile, reconDetail, confirmDiff as confirmReconDiff, missingLists } from '@/api/insurance'
import { PAGE_SIZES } from '@/lib/pagination'

const list = ref([])
const total = ref(0)
const loading = ref(false)
const q = reactive({ page: 1, size: 10 })

const detailVisible = ref(false)
const detailRows = ref([])
const detailPeriod = ref('')
const detailPage = ref(1)
const detailSize = ref(50)
const detailPaged = computed(() => {
  const from = (detailPage.value - 1) * detailSize.value
  return detailRows.value.slice(from, from + detailSize.value)
})
const missingVisible = ref(false)
const missingRows = ref([])
const missingPeriod = ref('')
const missingPage = ref(1)
const missingSize = ref(50)
const missingPaged = computed(() => {
  const from = (missingPage.value - 1) * missingSize.value
  return missingRows.value.slice(from, from + missingSize.value)
})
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
function matchType(s) {
  if (s === '一致') return 'success'
  if (s === '缺清单' || s === '台账已撤销') return 'warning'
  return 'danger'
}
async function load() {
  loading.value = true
  const res = await listReconciliation({ ...q })
  loading.value = false
  list.value = res.data.list
  total.value = res.data.total
}

async function reconcileRow(row) {
  await runReconcile(row.period)
}
async function reconcilePeriod() {
  if (!newPeriod.value) {
    ElMessage.warning('请选择账期')
    return
  }
  await runReconcile(newPeriod.value)
}

async function runReconcile(period) {
  try {
    await ElMessageBox.confirm(
      `对 ${period} 账期执行「台账申报 vs 清单申报」对账校验？校验按当前数据重算，已有结论不保留。`,
      '结算对账',
      { type: 'info' }
    )
  } catch {
    return
  }
  const res = await doReconcile(period)
  if (res.data?.ok) {
    ElMessage.success(`${period} 对账一致，可申报月度结算`)
  } else {
    await ElMessageBox.alert(res.data?.error || '对账存在差异，请对明细账后确认', '对账结果', { type: 'warning' })
  }
  load()
}

async function openDetail(row) {
  detailPeriod.value = row.period
  detailPage.value = 1
  const res = await reconDetail(row.period)
  detailRows.value = res.data || []
  detailVisible.value = true
}

async function openMissing() {
  const period = newPeriod.value
  if (!period) {
    ElMessage.warning('请选择账期')
    return
  }
  const res = await missingLists(period)
  missingPeriod.value = period
  missingRows.value = res.data || []
  missingPage.value = 1
  missingVisible.value = true
}

async function confirmDiffRow(row) {
  const { value } = await ElMessageBox.prompt(
    `${row.period} 共有 ${row.diffCount ?? 0} 笔对账差异，请填写核实结论（差异原因与处理方式，将随账期留痕）`,
    '差异核实确认',
    {
      inputPlaceholder: '如：1 笔住院清单未上传，已通知机构补传；2 笔申报金额不一致，经核为项目对照错误，已按核定金额结算',
      inputValidator: (v) => (!!v && v.trim().length >= 5) || '核实结论至少 5 个字',
      type: 'warning'
    }
  )
  const res = await confirmReconDiff(row.period, value)
  if (res.data?.ok) {
    ElMessage.success('已确认，账期状态更新为已对账')
    load()
  } else {
    ElMessage.error(res.data?.error || '确认失败')
  }
}
onMounted(load)
</script>
