<template>
  <div class="space-y-3">
    <div class="his-card p-3 flex items-center justify-between gap-3 flex-wrap">
      <div class="query-grid">
        <div class="q-item"><el-input v-model="q.keyword" placeholder="姓名/参保地/就医地/就医医院" clearable @keyup.enter="search" /></div>
        <div class="q-item">
          <el-select v-model="q.status" placeholder="备案状态" clearable style="width:100%">
            <el-option v-for="d in statusDict" :key="d.dictValue" :label="d.dictLabel" :value="Number(d.dictValue)" />
          </el-select>
        </div>
      </div>
      <div class="query-grid-ops">
        <el-button type="primary" @click="search">查询</el-button>
        <el-button @click="reset">重置</el-button>
        <el-button type="success" @click="openAdd">新增备案</el-button>
      </div>
    </div>

    <div class="his-card p-3">
      <el-table :data="list" size="small" v-loading="loading" :max-height="460">
        <el-table-column prop="name" label="姓名" min-width="65" />
        <el-table-column prop="idCardMask" label="身份证号" min-width="150" />
        <el-table-column label="参保地" min-width="95">
          <template #default="{ row }">
            <div>{{ row.insuranceArea || '—' }}</div>
            <div v-if="row.insuranceAreaCode" class="text-xs text-gray-400">{{ row.insuranceAreaCode }}</div>
          </template>
        </el-table-column>
        <el-table-column label="就医医院" min-width="125">
          <template #default="{ row }">
            <div>{{ row.hospital || '—' }}</div>
            <div v-if="row.medinsCode" class="text-xs text-gray-400">{{ row.medinsCode }}</div>
          </template>
        </el-table-column>
        <el-table-column prop="fromArea" label="就医地" min-width="80" />
        <el-table-column label="备案原因" min-width="95">
          <template #default="{ row }">{{ row.reasonLabel || row.reason || '—' }}</template>
        </el-table-column>
        <el-table-column label="有效期" min-width="125">
          <template #default="{ row }">
            <div class="text-xs">{{ row.validStart || '—' }}</div>
            <div class="text-xs text-gray-400">{{ row.validEnd || '—' }}</div>
          </template>
        </el-table-column>
        <el-table-column label="状态" min-width="75">
          <template #default="{ row }">
            <el-tag size="small" :type="statusTag(row.status)" disable-transitions>{{ row.statusLabel || statusLabel(row.status) }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="172" fixed="right">
          <template #default="{ row }">
            <el-button v-if="Number(row.status) === 0" link type="success" @click="audit(row, true)">通过</el-button>
            <el-button v-if="Number(row.status) === 0" link type="danger" @click="audit(row, false)">驳回</el-button>
            <el-button link type="primary" :disabled="isClosed(row.status)" @click="openEdit(row)">编辑</el-button>
            <el-button v-if="Number(row.status) !== 0" link type="danger" :disabled="isClosed(row.status)" @click="revoke(row)">撤销</el-button>
          </template>
        </el-table-column>
      </el-table>
      <div class="flex justify-end mt-2">
        <el-pagination :page-sizes="PAGE_SIZES" :page-size="q.size" :current-page="q.page" :total="total"
          layout="total, sizes, prev, pager, next" @current-change="(p)=>{q.page=p;load()}" @size-change="(s)=>{q.size=s;q.page=1;load()}" />
      </div>
    </div>

    <el-dialog v-model="visible" :title="form.id ? '编辑备案' : '新增跨省异地就医备案'" width="600px">
      <el-form :model="form" label-width="100px">
        <el-form-item label="姓名" required><el-input v-model="form.name" placeholder="参保人姓名" maxlength="64" /></el-form-item>
        <el-form-item label="身份证号" required>
          <el-input v-model="form.idCardMask" placeholder="新增填完整 18 位，编辑沿用脱敏号即可" maxlength="32" />
        </el-form-item>
        <el-form-item label="参保地" required>
          <el-cascader v-model="form.insuranceAreaCode" :options="areaTree" :props="cascaderProps"
            filterable clearable placeholder="选择参保地（省/市/区县）" style="width:100%"
            @change="(v)=>onAreaChange(v, 'insuranceAreaCode', 'insuranceArea')" />
        </el-form-item>
        <el-form-item label="就医地" required>
          <el-cascader v-model="form.toAreaCode" :options="areaTree" :props="cascaderProps"
            filterable clearable placeholder="选择就医地（跨省到地市）" style="width:100%"
            @change="(v)=>onAreaChange(v, 'toAreaCode', 'fromArea')" />
        </el-form-item>
        <el-form-item label="就医医院" required>
          <el-select v-model="form.medinsCode" filterable remote :remote-method="searchMedins"
            :loading="medinsLoading" placeholder="输入机构编码或名称搜索" style="width:100%"
            @change="onMedinsChange">
            <el-option v-for="m in medinsList" :key="m.medinsCode" :label="`${m.medinsName}（${m.medinsCode}）`" :value="m.medinsCode" />
          </el-select>
        </el-form-item>
        <el-form-item label="备案原因" required>
          <el-select v-model="form.reasonCode" style="width:100%">
            <el-option v-for="d in reasonDict" :key="d.dictValue" :label="d.dictLabel" :value="d.dictValue" />
          </el-select>
        </el-form-item>
        <el-form-item label="有效期" required>
          <el-date-picker v-model="validRange" type="daterange" range-separator="至" start-placeholder="生效日" end-placeholder="失效日"
            style="width:100%" value-format="YYYY-MM-DD" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="visible = false">取消</el-button>
        <el-button type="primary" @click="submit">提交备案</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { listFilings, upsertFiling, revokeFiling, auditFiling, medinsOptions } from '@/api/insurance'
import { getAreaTree } from '@/api/system'
import { loadDictDataMap, DICT_TYPE } from '@/lib/dict-cache'
import { PAGE_SIZES } from '@/lib/pagination'

// 字典拉取失败时的兜底（与 data.sql 铺底保持一致，保证页面不空窗）
const FALLBACK_REASON = [
  { dictLabel: '异地安置退休人员', dictValue: '1' },
  { dictLabel: '异地长期居住人员', dictValue: '2' },
  { dictLabel: '常驻异地工作人员', dictValue: '3' },
  { dictLabel: '异地转诊人员', dictValue: '4' },
  { dictLabel: '异地急诊抢救人员', dictValue: '5' },
  { dictLabel: '其他跨省临时外出就医人员', dictValue: '6' },
]
const FALLBACK_STATUS = [
  { dictLabel: '审核中', dictValue: '0', listClass: 'warning' },
  { dictLabel: '已备案', dictValue: '1', listClass: 'success' },
  { dictLabel: '已失效', dictValue: '2', listClass: 'info' },
  { dictLabel: '已撤销', dictValue: '3', listClass: 'info' },
  { dictLabel: '已驳回', dictValue: '4', listClass: 'danger' },
]

const list = ref([])
const total = ref(0)
const loading = ref(false)
const q = reactive({ keyword: '', status: null, page: 1, size: 10 })

const visible = ref(false)
const validRange = ref([])
const form = reactive({
  id: null, name: '', idCardMask: '',
  insuranceAreaCode: '', insuranceArea: '',
  toAreaCode: '', fromArea: '',
  medinsCode: '', hospital: '',
  reasonCode: '4', reason: '',
  validStart: '', validEnd: '',
})

const reasonDict = ref([])
const statusDict = ref([])
const areaTree = ref([])
const areaNameMap = ref({})
const medinsList = ref([])
const medinsLoading = ref(false)
// checkStrictly：跨省备案就医地存的是地市码（如 430100），默认只能选叶子会导致编辑回显空
const cascaderProps = { value: 'value', label: 'label', children: 'children', emitPath: false, checkStrictly: true }

function statusLabel(code) {
  const d = statusDict.value.find(x => Number(x.dictValue) === Number(code))
  return d ? d.dictLabel : '—'
}
function statusTag(code) {
  const d = statusDict.value.find(x => Number(x.dictValue) === Number(code))
  return d?.listClass || { 0: 'warning', 1: 'success', 2: 'info', 3: 'info', 4: 'danger' }[Number(code)] || 'info'
}
function isClosed(code) {
  return Number(code) === 2 || Number(code) === 3
}

async function loadDict() {
  const map = await loadDictDataMap([DICT_TYPE.MIS_FILING_REASON, DICT_TYPE.MIS_FILING_STATUS])
  reasonDict.value = map[DICT_TYPE.MIS_FILING_REASON]?.length ? map[DICT_TYPE.MIS_FILING_REASON] : FALLBACK_REASON
  statusDict.value = map[DICT_TYPE.MIS_FILING_STATUS]?.length ? map[DICT_TYPE.MIS_FILING_STATUS] : FALLBACK_STATUS
}

async function loadArea() {
  try {
    const res = await getAreaTree(3)
    areaTree.value = res.data || []
    const map = {}
    const walk = nodes => nodes.forEach(n => {
      map[n.value] = n.label
      if (n.children?.length) walk(n.children)
    })
    walk(areaTree.value)
    areaNameMap.value = map
  } catch (e) {
    areaTree.value = []
  }
}

function onAreaChange(val, codeKey, nameKey) {
  form[nameKey] = val ? (areaNameMap.value[val] || '') : ''
}

let medinsTimer = null
function searchMedins(keyword) {
  clearTimeout(medinsTimer)
  medinsTimer = setTimeout(async () => {
    medinsLoading.value = true
    try {
      const res = await medinsOptions({ keyword: keyword || '', limit: 20 })
      medinsList.value = res.data || []
    } finally {
      medinsLoading.value = false
    }
  }, 250)
}
function onMedinsChange(code) {
  const m = medinsList.value.find(x => x.medinsCode === code)
  form.hospital = m ? m.medinsName : ''
}

async function load() {
  loading.value = true
  const res = await listFilings({ ...q })
  loading.value = false
  list.value = res.data.list
  total.value = res.data.total
}
function search() { q.page = 1; load() }
function reset() { q.keyword = ''; q.status = null; q.page = 1; load() }

function openAdd() {
  Object.assign(form, {
    id: null, name: '', idCardMask: '',
    insuranceAreaCode: '', insuranceArea: '',
    toAreaCode: '', fromArea: '',
    medinsCode: '', hospital: '',
    reasonCode: '4', reason: '',
    validStart: '', validEnd: '',
  })
  medinsList.value = []
  validRange.value = []
  visible.value = true
}

function openEdit(row) {
  Object.assign(form, {
    id: row.id,
    name: row.name,
    idCardMask: row.idCardMask,
    insuranceAreaCode: row.insuranceAreaCode || '',
    insuranceArea: row.insuranceArea || '',
    toAreaCode: row.toAreaCode || '',
    fromArea: row.fromArea || '',
    medinsCode: row.medinsCode || '',
    hospital: row.hospital || '',
    reasonCode: row.reasonCode || '4',
    reason: row.reasonLabel || row.reason || '',
    validStart: row.validStart,
    validEnd: row.validEnd,
  })
  // 编辑回显：把当前机构放进下拉选项，否则只显示编码
  medinsList.value = row.medinsCode ? [{ medinsCode: row.medinsCode, medinsName: row.hospital }] : []
  validRange.value = row.validStart || row.validEnd ? [row.validStart, row.validEnd] : []
  visible.value = true
}

function idCardValid(v) {
  const s = String(v || '').trim()
  if (!s) return false
  if (s.includes('*')) return s.length >= 6 // 脱敏号只校验长度
  return /^[1-9]\d{5}(18|19|20)\d{2}(0[1-9]|1[0-2])(0[1-9]|[12]\d|3[01])\d{3}[\dXx]$/.test(s)
}

async function submit() {
  if (!form.name.trim()) return ElMessage.warning('请填写参保人姓名')
  if (!idCardValid(form.idCardMask)) return ElMessage.warning('请填写正确的身份证号（18 位）')
  if (!form.id && String(form.idCardMask).includes('*')) return ElMessage.warning('新增备案请填写完整 18 位身份证号，用于参保人核对')
  if (!form.insuranceAreaCode) return ElMessage.warning('请选择参保地')
  if (!form.toAreaCode) return ElMessage.warning('请选择就医地')
  if (!form.medinsCode && !form.hospital) return ElMessage.warning('请选择异地定点医疗机构')
  if (!form.reasonCode) return ElMessage.warning('请选择备案原因')
  if (validRange.value?.length !== 2) return ElMessage.warning('请选择备案有效期')

  if (validRange.value[0] >= validRange.value[1]) return ElMessage.warning('生效日必须早于失效日')
  form.validStart = validRange.value[0]
  form.validEnd = validRange.value[1]

  // 参保地与就医地同属一省，属省内异地，提示但不阻断（跨省与省内备案口径不同）
  if (form.insuranceAreaCode.slice(0, 2) === form.toAreaCode.slice(0, 2)) {
    await ElMessageBox.confirm('参保地与就医地同属一省，属省内异地就医，确认按跨省备案提交？', '提示', { type: 'warning' })
  }

  const res = await upsertFiling({ ...form })
  if (!res.data?.ok) return ElMessage.warning(res.data?.error || '备案提交失败')
  ElMessage.success(form.id ? '已更新备案' : '备案已提交，等待审核')
  visible.value = false
  load()
}

async function revoke(row) {
  await ElMessageBox.confirm(`确认撤销 ${row.name} 的异地就医备案？`, '撤销备案', { type: 'warning' })
  const res = await revokeFiling(row.id)
  if (!res.data?.ok) return ElMessage.warning(res.data?.error || '撤销失败')
  ElMessage.success('已撤销')
  load()
}

async function audit(row, approve) {
  const action = approve ? '通过' : '驳回'
  await ElMessageBox.confirm(`确认${action} ${row.name} 的异地就医备案？`, '备案审核',
    { type: approve ? 'success' : 'warning' })
  const res = await auditFiling(row.id, approve)
  if (!res.data?.ok) return ElMessage.warning(res.data?.error || '审核失败')
  ElMessage.success(`已${action}`)
  load()
}

onMounted(async () => {
  await Promise.all([loadDict(), loadArea()])
  load()
})
</script>
