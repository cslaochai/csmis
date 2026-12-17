<template>
  <div class="space-y-3">
    <!-- 参保概况 -->
    <div class="grid grid-cols-2 md:grid-cols-3 xl:grid-cols-5 gap-3">
      <StatCard label="参保人数" :value="stats.total" icon="User" color="#1269B5" :sub="'正常参保 ' + stats.active" />
      <StatCard label="城镇职工" :value="stats.employee" icon="Suitcase" color="#0E9488" sub="含在职与退休" />
      <StatCard label="城乡居民" :value="stats.resident" icon="HomeFilled" color="#7C3AED" sub="不设个人账户" />
      <StatCard label="个人账户余额合计(元)" :value="fmt(stats.balanceSum)" icon="Wallet" color="#D97706"
                :sub="'本月划入 ' + fmt(stats.monthIn)" />
      <StatCard label="停保人数" :value="stats.suspended" icon="CircleClose" color="#DC2626" sub="待遇暂停" />
    </div>

    <!-- 查询条件 -->
    <div class="his-card p-3">
      <div class="query-grid-wrap">
        <div class="query-grid">
          <div class="q-item">
            <el-input v-model="q.keyword" placeholder="姓名/身份证/医保卡号/人员编号/单位" clearable @keyup.enter="search" />
          </div>
          <div class="q-item">
            <el-select v-model="q.insuranceType" placeholder="险种" clearable style="width:100%">
              <el-option label="城镇职工医保" value="2" />
              <el-option label="城乡居民医保" value="3" />
              <el-option label="公费医疗" value="4" />
              <el-option label="商业医疗保险" value="0" />
            </el-select>
          </div>
          <div class="q-item">
            <el-select v-model="q.personType" placeholder="人员类别" clearable style="width:100%">
              <el-option v-for="o in PERSON_TYPES" :key="o.value" :label="o.label" :value="o.value" />
            </el-select>
          </div>
          <div class="q-item">
            <el-select v-model="q.personStatus" placeholder="参保状态" clearable style="width:100%">
              <el-option label="正常参保" :value="1" />
              <el-option label="停保" :value="0" />
            </el-select>
          </div>
        </div>
        <div class="query-grid-ops">
          <el-button type="primary" @click="search">查询</el-button>
          <el-button @click="reset">重置</el-button>
          <el-button type="primary" plain @click="openAdd">新增参保人</el-button>
        </div>
      </div>
    </div>

    <!-- 参保人档案 -->
    <div class="his-card p-3">
      <div class="flex items-center justify-between mb-2">
        <div class="font-semibold text-[15px] text-[#0B3B66]">参保人档案（医保侧参保库）</div>
        <div class="text-[12px] text-[#6B8AA6]">共 {{ total }} 人 · 余额随缴费划入实时变化</div>
      </div>
      <el-table :data="list" size="small" v-loading="loading" stripe>
        <el-table-column prop="personNo" label="人员编号" min-width="140" show-overflow-tooltip />
        <el-table-column prop="name" label="姓名" min-width="84" show-overflow-tooltip />
        <el-table-column label="性别" min-width="56" align="center">
          <template #default="{ row }">{{ genderText(row.gender) }}</template>
        </el-table-column>
        <el-table-column prop="age" label="年龄" min-width="56" align="right" />
        <el-table-column prop="idCard" label="身份证号" min-width="168" show-overflow-tooltip />
        <el-table-column label="险种" min-width="96">
          <template #default="{ row }">
            <el-tag size="small" :type="row.insuranceType === '2' ? 'primary' : 'success'">
              {{ row.insuranceType === '2' ? '城镇职工' : row.insuranceType === '3' ? '城乡居民' : row.insuranceType }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column label="人员类别" min-width="96">
          <template #default="{ row }">{{ personTypeText(row.personType) }}</template>
        </el-table-column>
        <el-table-column label="参保状态" min-width="90" align="center">
          <template #default="{ row }">
            <el-tag size="small" :type="row.personStatus === 1 ? 'success' : 'info'">
              {{ row.personStatus === 1 ? '正常参保' : '停保' }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="unitName" label="参保单位" min-width="168" show-overflow-tooltip />
        <el-table-column label="缴费基数" min-width="100" align="right">
          <template #default="{ row }">{{ row.payBase ? fmt(row.payBase) : '—' }}</template>
        </el-table-column>
        <el-table-column label="累计缴费(月)" min-width="100" align="right">
          <template #default="{ row }">{{ row.payMonths ?? 0 }}</template>
        </el-table-column>
        <el-table-column label="个账余额" min-width="112" align="right">
          <template #default="{ row }">
            <span :class="row.accountBalance > 0 ? 'amount text-[#0B4F8A]' : 'text-[#98A9B8]'">
              {{ fmt(row.accountBalance) }}
            </span>
          </template>
        </el-table-column>
        <el-table-column prop="updateTime" label="最近变动" min-width="146" />
        <el-table-column label="操作" width="165" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openDetail(row)">详情</el-button>
            <el-button link type="primary" @click="openEdit(row)">变更</el-button>
            <el-button v-if="row.personStatus === 1" link type="danger" @click="suspend(row)">停保</el-button>
            <el-button v-else link type="success" @click="resume(row)">恢复</el-button>
          </template>
        </el-table-column>
      </el-table>
      <div class="flex justify-end mt-3">
        <el-pagination
          :page-sizes="PAGE_SIZES" :page-size="q.size" :current-page="q.page" :total="total"
          layout="total, sizes, prev, pager, next, jumper"
          @current-change="(p) => { q.page = p; load() }"
          @size-change="(s) => { q.size = s; q.page = 1; load() }"
        />
      </div>
    </div>

    <!-- 参保档案 + 个人账户 -->
    <el-drawer v-model="detailVisible" :title="'参保档案 · ' + (detail.name || '')" size="920px" destroy-on-close>
      <div v-loading="detailLoading" class="space-y-3">
        <div class="detail-head">
          <div class="flex items-center gap-2">
            <span class="text-[18px] font-semibold text-[#0B3B66]">{{ detail.name }}</span>
            <el-tag size="small" :type="detail.insuranceType === '2' ? 'primary' : 'success'">
              {{ insuranceTypeText(detail.insuranceType) }}
            </el-tag>
            <el-tag size="small" type="info" v-if="detail.personType">{{ personTypeText(detail.personType) }}</el-tag>
            <el-tag size="small" :type="detail.personStatus === 1 ? 'success' : 'danger'">
              {{ detail.personStatus === 1 ? '正常参保' : '停保' }}
            </el-tag>
            <el-tag size="small" :type="detail.treatStatus === 1 ? 'success' : 'warning'">
              {{ detail.treatStatus === 1 ? '待遇正常' : '待遇暂停' }}
            </el-tag>
          </div>
          <div class="text-[12px] text-[#6B8AA6] mt-1">
            人员编号 {{ detail.personNo || '—' }} · 参保地 {{ detail.region || '—' }}
          </div>
        </div>

        <el-descriptions :column="3" border size="small">
          <el-descriptions-item label="身份证号">{{ detail.idCard }}</el-descriptions-item>
          <el-descriptions-item label="医保卡号">{{ detail.insuranceNo || '—' }}</el-descriptions-item>
          <el-descriptions-item label="性别">{{ genderText(detail.gender) }}</el-descriptions-item>
          <el-descriptions-item label="出生日期">{{ detail.birthDate || '—' }}</el-descriptions-item>
          <el-descriptions-item label="年龄">{{ detail.age ?? '—' }}</el-descriptions-item>
          <el-descriptions-item label="参保日期">{{ detail.insuredDate || '—' }}</el-descriptions-item>
          <el-descriptions-item label="参保单位" :span="2">{{ detail.unitName || '—' }}</el-descriptions-item>
          <el-descriptions-item label="联系电话">{{ detail.phone || '—' }}</el-descriptions-item>
          <el-descriptions-item label="缴费基数">{{ fmt(detail.payBase) }}</el-descriptions-item>
          <el-descriptions-item label="累计缴费月数">{{ detail.payMonths ?? 0 }}</el-descriptions-item>
          <el-descriptions-item label="个人账户余额">
            <span class="amount text-[#0B4F8A]">{{ fmt(detail.accountBalance) }}</span>
          </el-descriptions-item>
          <el-descriptions-item label="联系地址" :span="2">{{ detail.address || '—' }}</el-descriptions-item>
          <el-descriptions-item label="登记时间">{{ detail.createTime || '—' }}</el-descriptions-item>
          <el-descriptions-item label="最近变动" :span="3">{{ detail.updateTime || '—' }}</el-descriptions-item>
          <el-descriptions-item label="停保/恢复说明" :span="3">{{ detail.statusRemark || '—' }}</el-descriptions-item>
        </el-descriptions>

        <div class="his-card p-3">
          <div class="flex items-center justify-between mb-2">
            <div class="font-semibold text-[14px] text-[#0B3B66]">个人账户</div>
            <el-button link type="primary" @click="loadAccount">刷新</el-button>
          </div>
          <div class="grid grid-cols-4 gap-3 mb-3">
            <div class="acct-cell">
              <div class="acct-label">当前余额</div>
              <div class="acct-value text-[#0B4F8A]">{{ fmt(account.balance) }}</div>
            </div>
            <div class="acct-cell">
              <div class="acct-label">累计划入</div>
              <div class="acct-value text-[#059669]">{{ fmt(account.totalIn) }}</div>
            </div>
            <div class="acct-cell">
              <div class="acct-label">累计支出</div>
              <div class="acct-value text-[#DC2626]">{{ fmt(account.totalOut) }}</div>
            </div>
            <div class="acct-cell">
              <div class="acct-label">流水笔数</div>
              <div class="acct-value">{{ account.txnCount ?? 0 }}</div>
            </div>
          </div>
          <el-table :data="account.txns || []" size="small" max-height="280" empty-text="暂无账户流水">
            <el-table-column prop="txnTime" label="交易时间" min-width="156" />
            <el-table-column label="类型" min-width="90">
              <template #default="{ row }">{{ txnTypeText(row.txnType) }}</template>
            </el-table-column>
            <el-table-column label="发生金额" min-width="110" align="right">
              <template #default="{ row }">
                <span :class="row.amount > 0 ? 'amount text-[#059669]' : 'amount text-[#DC2626]'">
                  {{ row.amount > 0 ? '+' : '' }}{{ fmt(row.amount) }}
                </span>
              </template>
            </el-table-column>
            <el-table-column label="交易后余额" min-width="110" align="right">
              <template #default="{ row }">{{ fmt(row.balanceAfter) }}</template>
            </el-table-column>
            <el-table-column prop="reason" label="事由" min-width="220" show-overflow-tooltip />
            <el-table-column prop="txnNo" label="流水号" min-width="200" show-overflow-tooltip />
          </el-table>
        </div>
      </div>
    </el-drawer>

    <!-- 新增/变更参保人 -->
    <el-dialog v-model="formVisible" :title="editId ? '变更参保人' : '新增参保人'" width="760px" append-to-body>
      <div class="dialog-scroll">
        <el-form ref="formRef" :model="form" :rules="rules" label-width="104px" class="form-grid">
          <el-form-item label="姓名" prop="name">
            <el-input v-model="form.name" />
          </el-form-item>
          <el-form-item label="身份证号" prop="idCard">
            <el-input v-model="form.idCard" placeholder="18 位身份证号" :disabled="!!editId" @blur="onIdCardBlur" />
          </el-form-item>
          <el-form-item label="医保卡号">
            <el-input v-model="form.insuranceNo" placeholder="缺省与身份证一致" />
          </el-form-item>
          <el-form-item label="性别">
            <el-select v-model="form.gender" style="width:100%">
              <el-option v-for="o in GENDER_OPTIONS" :key="o.value" :label="o.label" :value="o.value" />
            </el-select>
          </el-form-item>
          <el-form-item label="出生日期">
            <el-date-picker v-model="form.birthDate" type="date" value-format="YYYY-MM-DD" style="width:100%" />
          </el-form-item>
          <el-form-item label="险种">
            <el-select v-model="form.insuranceType" style="width:100%">
              <el-option label="城镇职工医保" value="2" />
              <el-option label="城乡居民医保" value="3" />
              <el-option label="公费医疗" value="4" />
              <el-option label="商业医疗保险" value="0" />
            </el-select>
          </el-form-item>
          <el-form-item label="人员类别">
            <el-select v-model="form.personType" style="width:100%" clearable placeholder="留空按险种与年龄判断">
              <el-option v-for="o in PERSON_TYPES" :key="o.value" :label="o.label" :value="o.value" />
            </el-select>
          </el-form-item>
          <el-form-item label="参保状态">
            <el-select v-model="form.personStatus" style="width:100%">
              <el-option label="正常参保" :value="1" />
              <el-option label="停保" :value="0" />
            </el-select>
          </el-form-item>
          <el-form-item label="参保日期">
            <el-date-picker v-model="form.insuredDate" type="date" value-format="YYYY-MM-DD" style="width:100%" />
          </el-form-item>
          <el-form-item label="参保单位">
            <el-input v-model="form.unitName" placeholder="用人单位 / 学校 / 社区" />
          </el-form-item>
          <el-form-item label="缴费基数">
            <el-input-number v-model="form.payBase" :min="0" :precision="2" :controls="false" style="width:100%" />
          </el-form-item>
          <el-form-item label="累计缴费月数">
            <el-input-number v-model="form.payMonths" :min="0" :precision="0" :controls="false" style="width:100%" />
          </el-form-item>
          <el-form-item label="待遇状态">
            <el-select v-model="form.treatStatus" style="width:100%">
              <el-option label="正常享受" :value="1" />
              <el-option label="暂停享受" :value="0" />
            </el-select>
          </el-form-item>
          <el-form-item label="参保地">
            <el-input v-model="form.region" placeholder="默认长沙市" />
          </el-form-item>
          <el-form-item label="联系电话">
            <el-input v-model="form.phone" />
          </el-form-item>
          <el-form-item label="联系地址" class="span-2">
            <el-input v-model="form.address" />
          </el-form-item>
          <el-form-item label="备注/说明" class="span-2">
            <el-input v-model="form.statusRemark" type="textarea" :rows="2" placeholder="变更说明 / 停保原因" />
          </el-form-item>
        </el-form>
      </div>
      <template #footer>
        <el-button @click="formVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="onSave">保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted, onUnmounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { personListPage, personStats, personSave, personStatusChange, accountInfo } from '@/api/insurance'
import StatCard from '@/components/StatCard.vue'
import { PAGE_SIZES } from '@/lib/pagination'
import { GENDER_OPTIONS, genderText, genderCode } from '@/lib/gender'
import { PERSON_TYPES, personTypeText, txnTypeText } from './insureMeta'

const list = ref([])
const total = ref(0)
const loading = ref(false)
const q = reactive({ keyword: '', insuranceType: '', personType: '', personStatus: '', page: 1, size: 10 })
const stats = reactive({ total: 0, active: 0, suspended: 0, employee: 0, resident: 0, balanceSum: 0, monthIn: 0 })

function insuranceTypeText(t) {
  return ({ '2': '城镇职工医保', '3': '城乡居民医保', '4': '公费医疗', '0': '商业医疗保险' })[String(t)] || '其他险种'
}

function fmt(n) {
  return Number(n ?? 0).toLocaleString('zh-CN', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
}

async function load() {
  loading.value = true
  const params = {
    pageNum: q.page, pageSize: q.size,
    keyword: q.keyword || undefined,
    insuranceType: q.insuranceType || undefined,
    personType: q.personType || undefined,
    personStatus: q.personStatus === '' ? undefined : q.personStatus,
  }
  const res = await personListPage(params)
  loading.value = false
  list.value = res.data.records || []
  total.value = res.data.total || 0
}
async function loadStats() {
  const res = await personStats()
  Object.assign(stats, res.data)
}
function search() { q.page = 1; load() }
function reset() {
  q.keyword = ''; q.insuranceType = ''; q.personType = ''; q.personStatus = ''; q.page = 1
  load()
}

// 概况条按 30 秒刷新：个账划入是背景任务在跑，数字要自己动
let statsTimer = null
onMounted(() => {
  load()
  loadStats()
  statsTimer = setInterval(loadStats, 30000)
})
onUnmounted(() => {
  if (statsTimer) clearInterval(statsTimer)
})

// ============ 详情抽屉 ============
const detailVisible = ref(false)
const detailLoading = ref(false)
const detail = ref({})
const account = ref({})

async function openDetail(row) {
  detail.value = { ...row }
  account.value = {}
  detailVisible.value = true
  await loadAccount()
}
async function loadAccount() {
  if (!detail.value.idCard) return
  detailLoading.value = true
  try {
    const res = await accountInfo(detail.value.idCard)
    account.value = res.data || {}
  } finally {
    detailLoading.value = false
  }
}

// ============ 新增 / 变更 ============
const formVisible = ref(false)
const saving = ref(false)
const editId = ref('')
const formRef = ref()
const initForm = {
  name: '', idCard: '', insuranceNo: '', gender: '1', birthDate: '', insuranceType: '2',
  personType: '', personStatus: 1, insuredDate: '', unitName: '', payBase: 0, payMonths: 0,
  treatStatus: 1, region: '长沙市', phone: '', address: '', statusRemark: '',
}
const form = reactive({ ...initForm })
const rules = {
  name: [{ required: true, message: '请输入姓名', trigger: 'blur' }],
  idCard: [{ required: true, message: '请输入身份证号', trigger: 'blur' }],
}
function openAdd() {
  Object.assign(form, initForm)
  editId.value = ''
  formVisible.value = true
}
function openEdit(row) {
  Object.assign(form, {
    name: row.name, idCard: row.idCard, insuranceNo: row.insuranceNo || '',
    gender: genderCode(row.gender), birthDate: row.birthDate || '', insuranceType: row.insuranceType,
    personType: row.personType || '', personStatus: row.personStatus, insuredDate: row.insuredDate || '',
    unitName: row.unitName || '', payBase: Number(row.payBase || 0), payMonths: row.payMonths ?? 0,
    treatStatus: row.treatStatus ?? 1, region: row.region || '长沙市', phone: row.phone || '',
    address: row.address || '', statusRemark: row.statusRemark || '',
  })
  editId.value = row.id
  formVisible.value = true
}
/** 身份证填完带出生日期与性别，减少经办手输（与 HIS 建卡一致） */
function onIdCardBlur() {
  const id = (form.idCard || '').trim()
  if (id.length !== 18) return
  const birth = id.substring(6, 10) + '-' + id.substring(10, 12) + '-' + id.substring(12, 14)
  if (!form.birthDate) form.birthDate = birth
  if (!form.insuranceNo) form.insuranceNo = id
  if (!form.gender) form.gender = Number(id.substring(16, 17)) % 2 === 1 ? '1' : '2'
}
async function onSave() {
  await formRef.value.validate()
  saving.value = true
  try {
    await personSave({ ...form })
    ElMessage.success(editId.value ? '变更已保存' : '保存成功')
    formVisible.value = false
    search()
    loadStats()
  } catch (e) {
    // 后端 message 已全局提示
  } finally {
    saving.value = false
  }
}

// ============ 停保 / 恢复 ============
async function suspend(row) {
  try {
    const { value } = await ElMessageBox.prompt('请输入停保原因', '停保', {
      inputType: 'textarea', inputValidator: (v) => !!v || '停保原因必填',
    })
    await personStatusChange({ id: row.id, personStatus: 0, remark: value })
    ElMessage.success('已停保')
    search(); loadStats()
  } catch (e) {
    if (e !== 'cancel') {/* 全局提示 */}
  }
}
async function resume(row) {
  try {
    const { value } = await ElMessageBox.prompt('请输入恢复（续保）原因', '恢复参保', { inputType: 'textarea' })
    await personStatusChange({ id: row.id, personStatus: 1, remark: value || '恢复参保' })
    ElMessage.success('已恢复参保')
    search(); loadStats()
  } catch (e) {
    if (e !== 'cancel') {/* 全局提示 */}
  }
}
</script>

<style scoped>
.dialog-scroll {
  max-height: 56vh;
  overflow-y: auto;
  padding-right: 6px;
}

.form-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  column-gap: 16px;
}

.form-grid .span-2 {
  grid-column: span 2 / span 2;
}

/* 经办表单标签不换行 */
.form-grid :deep(.el-form-item__label) {
  white-space: nowrap;
}

.detail-head {
  padding: 12px 14px;
  background: #F5F9FD;
  border: 1px solid var(--his-card-border);
  border-radius: var(--his-radius);
}

.acct-cell {
  padding: 10px 12px;
  background: #F7FAFD;
  border: 1px solid var(--his-card-border);
  border-radius: 8px;
}

.acct-label {
  font-size: 12px;
  color: #6B8AA6;
}

.acct-value {
  font-family: var(--font-mono);
  font-size: 18px;
  font-weight: 700;
  color: #0B3B66;
  margin-top: 2px;
}
</style>
