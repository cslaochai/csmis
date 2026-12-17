<template>
  <div class="space-y-3">
    <!-- 查询条 -->
    <div class="his-card p-3">
      <div class="query-grid-wrap">
        <div class="query-grid">
          <div class="q-item">
            <el-input v-model="q.keyword" placeholder="姓名/身份证/来源单号" clearable @keyup.enter="search" />
          </div>
          <div class="q-item">
            <el-date-picker v-model="q.payMonth" type="month" value-format="YYYY-MM"
              placeholder="缴费月份" style="width:100%" />
          </div>
          <div class="q-item">
            <el-select v-model="q.payStatus" placeholder="到账状态" clearable style="width:100%">
              <el-option label="待到账" :value="2" />
              <el-option label="已到账" :value="1" />
              <el-option label="已退费" :value="3" />
            </el-select>
          </div>
        </div>
        <div class="query-grid-ops">
          <el-button type="primary" @click="search">查询</el-button>
          <el-button @click="reset">重置</el-button>
          <el-button type="success" @click="openDeclare">申报缴费</el-button>
        </div>
      </div>
    </div>

    <!-- 缴费记录 -->
    <div class="his-card p-3">
      <div class="flex items-center justify-between mb-2">
        <div class="section-title">参保缴费记录</div>
        <div class="text-[12px] text-[#98A9B8]">申报 → 基金到账 → 按基数 8% 划入个人账户，共 {{ total }} 笔</div>
      </div>
      <el-table :data="rows" size="small" v-loading="loading" stripe>
        <el-table-column prop="sourceNo" label="来源单号" min-width="210" show-overflow-tooltip />
        <el-table-column prop="personName" label="姓名" min-width="84" show-overflow-tooltip />
        <el-table-column prop="idCard" label="身份证号" min-width="168" show-overflow-tooltip />
        <el-table-column prop="payMonth" label="缴费月份" min-width="96" align="center" />
        <el-table-column label="缴费基数" min-width="104" align="right">
          <template #default="{ row }">{{ fmt(row.payBase) }}</template>
        </el-table-column>
        <el-table-column label="缴费金额" min-width="104" align="right">
          <template #default="{ row }">{{ fmt(row.payAmount) }}</template>
        </el-table-column>
        <el-table-column label="应划个账" min-width="104" align="right">
          <template #default="{ row }">
            <span class="text-[#0B4F8A]">{{ fmt(row.accountAmount) }}</span>
          </template>
        </el-table-column>
        <el-table-column label="到账状态" min-width="92" align="center">
          <template #default="{ row }">
            <el-tag size="small" :type="statusType(row.payStatus)">{{ statusText(row.payStatus) }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="到账时间" min-width="148">
          <template #default="{ row }">{{ row.payTime || '—' }}</template>
        </el-table-column>
        <el-table-column label="个账划入" min-width="96" align="center">
          <template #default="{ row }">
            <el-tag v-if="row.accrued" size="small" type="success">已划入</el-tag>
            <span v-else class="text-[12px] text-[#98A9B8]">未划入</span>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="150" fixed="right">
          <template #default="{ row }">
            <el-button v-if="row.payStatus === 2" link type="primary" @click="receive(row)">确认到账</el-button>
            <el-button v-if="row.payStatus === 1 && !row.accrued" link type="success" @click="accrue(row)">划入个账</el-button>
            <el-button v-if="row.payStatus === 1 && row.accrued" link type="primary" @click="viewAccount(row)">流水</el-button>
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

    <!-- 申报缴费 -->
    <el-dialog v-model="declareVisible" title="申报当月参保缴费" width="560px" append-to-body>
      <el-form ref="formRef" :model="form" :rules="rules" label-width="96px">
        <el-form-item label="身份证号" prop="idCard">
          <el-input v-model="form.idCard" placeholder="须为正常参保的职工医保人员" />
        </el-form-item>
        <el-form-item label="缴费月份" prop="payMonth">
          <el-date-picker v-model="form.payMonth" type="month" value-format="YYYY-MM" style="width:100%" />
        </el-form-item>
        <el-form-item label="缴费基数">
          <el-input-number v-model="form.payBase" :min="0" :precision="2" :step="100" style="width:100%"
            placeholder="留空取参保档案登记的基数" />
        </el-form-item>
        <el-form-item label="申报即到账">
          <el-switch v-model="form.autoReceive" />
          <span class="text-[12px] text-[#98A9B8] ml-2">开启后直接置为已到账，再手工划入个账</span>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="declareVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="submitDeclare">提交申报</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted } from 'vue'
import { ElMessage } from 'element-plus'
import { payListPage, payDeclare, payDeclareAndReceive, payReceive, accountAccrue } from '@/api/insurance'
import { PAGE_SIZES } from '@/lib/pagination'

const rows = ref([])
const total = ref(0)
const loading = ref(false)
const saving = ref(false)
const q = reactive({ keyword: '', payMonth: '', payStatus: '', page: 1, size: 10 })

const PAY_STATUS = { 1: '已到账', 2: '待到账', 3: '已退费' }
function statusText(s) { return PAY_STATUS[s] || s || '-' }
function statusType(s) { return { 1: 'success', 2: 'warning', 3: 'info' }[s] || 'info' }
function fmt(n) {
  return (n ?? 0).toLocaleString('zh-CN', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
}

async function load() {
  loading.value = true
  try {
    const res = await payListPage({
      page: q.page,
      size: q.size,
      keyword: q.keyword || undefined,
      payMonth: q.payMonth || undefined,
      payStatus: q.payStatus === '' ? undefined : q.payStatus,
    })
    rows.value = res.data.list
    total.value = res.data.total
  } finally {
    loading.value = false
  }
}
function search() { q.page = 1; load() }
function reset() {
  q.keyword = ''
  q.payMonth = ''
  q.payStatus = ''
  q.page = 1
  load()
}

const declareVisible = ref(false)
const formRef = ref()
const form = reactive({ idCard: '', payMonth: '', payBase: undefined, autoReceive: true })
const rules = {
  idCard: [{ required: true, message: '请输入身份证号', trigger: 'blur' }],
  payMonth: [{ required: true, message: '请选择缴费月份', trigger: 'change' }],
}
function openDeclare() {
  const d = new Date()
  form.idCard = ''
  form.payMonth = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}`
  form.payBase = undefined
  form.autoReceive = true
  declareVisible.value = true
}
async function submitDeclare() {
  await formRef.value.validate()
  saving.value = true
  try {
    const payload = { idCard: form.idCard, payMonth: form.payMonth, payBase: form.payBase || undefined }
    const res = form.autoReceive ? await payDeclareAndReceive(payload) : await payDeclare(payload)
    if (res.data.ok) {
      ElMessage.success(form.autoReceive ? '已申报并确认到账' : '已申报，待到账确认')
      declareVisible.value = false
      load()
    } else {
      ElMessage.warning(res.data.error || '申报失败')
    }
  } finally {
    saving.value = false
  }
}

async function receive(row) {
  const res = await payReceive(row.idCard, row.payMonth)
  if (res.data.ok) { ElMessage.success('已确认到账'); load() }
  else ElMessage.warning(res.data.error || '操作失败')
}

async function accrue(row) {
  const res = await accountAccrue(row.idCard)
  if (res.data.ok) { ElMessage.success(`已划入个人账户 ${res.data.matched ?? 1} 笔`); load() }
  else ElMessage.warning(res.data.error || '划入失败')
}

async function viewAccount(row) {
  q.keyword = row.idCard
  q.payStatus = ''
  q.page = 1
  ElMessage.info('已按该身份证筛选缴费记录；个账明细可在「个人账户流水」页查看')
  load()
}

onMounted(load)
</script>

<style scoped>
.section-title {
  font-size: 14px;
  font-weight: 600;
  color: #1f2d3d;
}
</style>
