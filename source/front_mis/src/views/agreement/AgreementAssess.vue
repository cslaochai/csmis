<template>
  <el-dialog
    :model-value="modelValue"
    :title="`年度考核 · ${vo.medinsName || ''}（${vo.assessYear || year} 年度）`"
    width="1020px"
    append-to-body
    @update:model-value="(v) => emit('update:modelValue', v)"
  >
    <div v-loading="loading">
      <div class="assess-head">
        <div class="assess-code">
          {{ vo.medinsCode }}
          <span v-if="vo.ruleVersion" class="ver">考核办法版本 {{ vo.ruleVersion }}</span>
        </div>
        <div class="assess-total">
          <span class="num">{{ vo.totalScore ?? '—' }}</span>
          <span class="unit">分</span>
          <el-tag v-if="vo.grade" size="small" :type="gradeType(vo.grade)" class="ml-2">
            {{ vo.grade }} · {{ vo.gradeText }}
          </el-tag>
        </div>
        <div class="assess-meta">
          基础分 {{ vo.baseScore ?? 100 }} − 扣分 {{ vo.deductScore ?? 0 }} + 加分 {{ vo.bonusScore ?? 0 }}
          <span v-if="vo.assessTime"> · 上次出具 {{ vo.assessTime }}（{{ vo.assessBy }}）</span>
        </div>
      </div>

      <el-table :data="vo.items || []" size="small" border class="mt-2" :span-method="spanMethod">
        <el-table-column prop="category" label="指标大类" width="112">
          <template #default="{ row }">
            <span class="cat">{{ row.category }}</span>
          </template>
        </el-table-column>
        <el-table-column label="考核项" min-width="148">
          <template #default="{ row }">
            <span>{{ row.itemName }}</span>
            <el-tag v-if="row.onsite" size="small" type="info" class="tag">现场</el-tag>
            <el-tag v-else-if="row.noData" size="small" type="warning" class="tag">未开展</el-tag>
            <el-tag v-else-if="row.calcType === 'VETO'" size="small" type="danger" class="tag">否决项</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="分值" width="54" align="center">
          <template #default="{ row }">{{ row.maxDeduct }}</template>
        </el-table-column>
        <el-table-column label="扣分" width="54" align="center">
          <template #default="{ row }">
            <span :class="row.deduct > 0 ? 'minus' : 'zero'">{{ row.deduct }}</span>
          </template>
        </el-table-column>
        <el-table-column prop="sample" label="本期样本" width="186" show-overflow-tooltip />
        <el-table-column prop="basis" label="评分标准" min-width="250" show-overflow-tooltip />
        <el-table-column prop="source" label="数据来源" width="150" show-overflow-tooltip />
      </el-table>

      <div v-if="vo.bonusItems && vo.bonusItems.length" class="assess-bonus">
        <div class="label">加分事项（已认定 {{ vo.bonusScore }} 分，合计上限 5 分）</div>
        <div v-for="b in vo.bonusItems" :key="b.bonusType + b.reason" class="bonus-row">
          <el-tag size="small" type="success">{{ b.bonusType }}</el-tag>
          <span class="reason">{{ b.reason }}</span>
          <span class="score">+{{ b.score }}</span>
        </div>
      </div>

      <div class="assess-conclusion">
        <span class="label">考核结论</span>
        <span>{{ vo.conclusion || '—' }}</span>
      </div>
      <div class="assess-tip">
        <div v-if="vo.dataNote">{{ vo.dataNote }}</div>
        <div>分数由本年度业务数据按指标规则表计算，不提供手工改分；现场考核项需考核组实地核查后补录。</div>
      </div>
    </div>
    <template #footer>
      <el-button @click="emit('update:modelValue', false)">关闭</el-button>
      <el-button type="primary" :loading="running" :disabled="vo.agreementStatus !== 1" @click="run">
        出具考核结论
      </el-button>
    </template>
  </el-dialog>
</template>

<script setup>
import { ref, watch } from 'vue'
import { ElMessage } from 'element-plus'
import { agreementAssessDetail, agreementAssessRun } from '@/api/insurance'

const props = defineProps({ modelValue: Boolean, row: Object })
const emit = defineEmits(['update:modelValue', 'done'])

const loading = ref(false)
const running = ref(false)
const year = String(new Date().getFullYear())
const vo = ref({})

function gradeType(g) {
  return { A: 'success', B: 'primary', C: 'warning', D: 'danger', N: 'info' }[g] || 'info'
}

/** 同一大类合并单元格 */
function spanMethod({ row, columnIndex }) {
  if (columnIndex !== 0) return
  const items = vo.value.items || []
  const same = items.filter((x) => x.category === row.category)
  if (items.indexOf(row) !== items.findIndex((x) => x.category === row.category)) {
    return { rowspan: 0, colspan: 0 }
  }
  return { rowspan: same.length, colspan: 1 }
}

async function load() {
  if (!props.row?.medinsCode) return
  loading.value = true
  try {
    const res = await agreementAssessDetail(props.row.medinsCode, year)
    vo.value = { ...(res.data || {}), agreementStatus: props.row.agreementStatus }
  } finally {
    loading.value = false
  }
}

async function run() {
  running.value = true
  try {
    const res = await agreementAssessRun(props.row.id, year)
    if (res.data.ok) {
      ElMessage.success(res.data.message || '考核结论已出具')
      await load()
      emit('done')
    } else {
      ElMessage.warning(res.data.error || '出具失败')
    }
  } finally {
    running.value = false
  }
}

watch(() => [props.modelValue, props.row], ([v]) => { if (v) load() }, { immediate: true })
</script>

<style scoped>
.assess-head {
  border: 1px solid #e4ecf4;
  background: #f7fafd;
  border-radius: 4px;
  padding: 10px 14px;
}
.assess-code {
  font-size: 12px;
  color: #6b8199;
  letter-spacing: 0.4px;
}
.assess-code .ver {
  margin-left: 10px;
  color: #98a9b8;
}
.assess-total {
  display: flex;
  align-items: baseline;
  gap: 4px;
  margin: 2px 0 2px;
}
.assess-total .num {
  font-size: 26px;
  font-weight: 600;
  color: #0b4f8a;
  line-height: 1.1;
}
.assess-total .unit {
  font-size: 13px;
  color: #6b8199;
}
.assess-meta {
  font-size: 12px;
  color: #6b8199;
}
.cat {
  color: #1f2d3d;
  font-weight: 600;
}
.tag {
  margin-left: 4px;
  transform: scale(0.92);
}
.minus {
  color: #c45656;
  font-weight: 600;
}
.zero {
  color: #98a9b8;
}
.assess-bonus {
  margin-top: 10px;
  padding: 8px 12px;
  background: #f4faf6;
  border: 1px solid #dcefe2;
  border-radius: 4px;
}
.assess-bonus .label {
  font-size: 12px;
  color: #1f6b3f;
  font-weight: 600;
}
.bonus-row {
  display: flex;
  align-items: center;
  gap: 8px;
  margin-top: 4px;
  font-size: 12px;
  color: #1f2d3d;
}
.bonus-row .reason {
  flex: 1;
  color: #4a5b6b;
}
.bonus-row .score {
  color: #1f6b3f;
  font-weight: 600;
}
.assess-conclusion {
  margin-top: 10px;
  font-size: 13px;
  color: #1f2d3d;
}
.assess-conclusion .label {
  font-weight: 600;
  margin-right: 8px;
  color: #0b4f8a;
}
.assess-tip {
  margin-top: 6px;
  font-size: 12px;
  color: #98a9b8;
  line-height: 1.6;
}
</style>
