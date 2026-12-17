<template>
  <div class="space-y-3">
    <el-tabs v-model="tab" class="his-card px-3 pt-1 pb-3" @tab-change="onTabChange">
      <!-- ------------------------------------------------ 单位参保登记 -->
      <el-tab-pane label="单位参保登记" name="group">
        <div class="query-grid-wrap">
          <div class="query-grid">
            <div class="q-item">
              <el-input v-model="gq.keyword" placeholder="单位名称/编码/信用代码/联系人" clearable
                @keyup.enter="searchGroup" />
            </div>
            <div class="q-item">
              <el-select v-model="gq.groupType" placeholder="单位类型" clearable style="width:100%">
                <el-option v-for="(t, k) in GROUP_TYPES" :key="k" :label="t" :value="Number(k)" />
              </el-select>
            </div>
            <div class="q-item">
              <el-select v-model="gq.status" placeholder="参保状态" clearable style="width:100%">
                <el-option label="正常参保" :value="1" />
                <el-option label="停保" :value="2" />
                <el-option label="注销" :value="3" />
              </el-select>
            </div>
            <div class="q-item">
              <el-select v-model="gq.region" placeholder="所属统筹区" clearable style="width:100%">
                <el-option v-for="r in REGIONS" :key="r" :label="r" :value="r" />
              </el-select>
            </div>
          </div>
          <div class="query-grid-ops">
            <el-button type="primary" @click="searchGroup">查询</el-button>
            <el-button @click="resetGroup">重置</el-button>
            <el-button type="success" @click="openGroup()">单位登记</el-button>
          </div>
        </div>

        <div class="flex items-center justify-between mb-2 mt-1">
          <div class="section-title">参保单位</div>
          <div class="text-[12px] text-[#98A9B8]">
            共 {{ groupTotal }} 家 · 名称/法人/统筹区取自代码库
          </div>
        </div>
        <el-table :data="groups" size="small" v-loading="groupLoading" stripe>
          <el-table-column prop="groupCode" label="单位编码" min-width="92" />
          <el-table-column prop="groupName" label="单位名称" min-width="226" show-overflow-tooltip />
          <el-table-column prop="socialCreditCode" label="统一社会信用代码" min-width="176" show-overflow-tooltip />
          <el-table-column label="单位类型" min-width="94" align="center">
            <template #default="{ row }">{{ GROUP_TYPES[row.groupType] || '—' }}</template>
          </el-table-column>
          <el-table-column prop="legalPerson" label="法定代表人" min-width="96" show-overflow-tooltip />
          <el-table-column prop="region" label="统筹区" min-width="94" show-overflow-tooltip />
          <el-table-column prop="contactName" label="联系人" min-width="86" />
          <el-table-column prop="contactPhone" label="联系电话" min-width="118" />
          <el-table-column label="参保人数" min-width="94" align="right">
            <template #default="{ row }">{{ row.insuredCount ?? 0 }}</template>
          </el-table-column>
          <el-table-column label="状态" min-width="86" align="center">
            <template #default="{ row }">
              <el-tag size="small" :type="GROUP_STATUS_TYPE[row.status] || 'info'">
                {{ GROUP_STATUS[row.status] || '—' }}
              </el-tag>
            </template>
          </el-table-column>
          <el-table-column label="操作" width="230" fixed="right">
            <template #default="{ row }">
              <el-button link type="primary" @click="openGroup(row)">维护</el-button>
              <el-button link type="primary" @click="declareBase(row)">申报基数</el-button>
              <el-button v-if="row.status === 1" link type="danger" @click="changeGroupStatus(row, 2)">停保</el-button>
              <el-button v-else link type="success" @click="changeGroupStatus(row, 1)">恢复</el-button>
            </template>
          </el-table-column>
        </el-table>
        <div class="flex justify-end mt-3">
          <el-pagination :page-sizes="PAGE_SIZES" :page-size="gq.size" :current-page="gq.page"
            :total="groupTotal" layout="total, sizes, prev, pager, next"
            @current-change="(p) => { gq.page = p; loadGroups() }"
            @size-change="(s) => { gq.size = s; gq.page = 1; loadGroups() }" />
        </div>
      </el-tab-pane>

      <!-- ------------------------------------------------ 人员增减变更 -->
      <el-tab-pane label="人员增减变更" name="change">
        <div class="query-grid-wrap">
          <div class="query-grid">
            <div class="q-item">
              <el-input v-model="cq.keyword" placeholder="姓名/身份证/变更原因" clearable @keyup.enter="searchChange" />
            </div>
            <div class="q-item">
              <el-select v-model="cq.changeType" placeholder="变更类型" clearable style="width:100%">
                <el-option v-for="t in CHANGE_TYPES" :key="t" :label="t" :value="t" />
              </el-select>
            </div>
            <div class="q-item">
              <el-date-picker v-model="changeRange" type="daterange" value-format="YYYY-MM-DD"
                start-placeholder="生效起" end-placeholder="生效止" style="width:100%" />
            </div>
          </div>
          <div class="query-grid-ops">
            <el-button type="primary" @click="searchChange">查询</el-button>
            <el-button @click="resetChange">重置</el-button>
            <el-button type="success" @click="openChange()">办理变更</el-button>
          </div>
        </div>

        <div class="flex items-center justify-between mb-2 mt-1">
          <div class="section-title">参保变更台账</div>
          <div class="text-[12px] text-[#98A9B8]">
            增员建档、减员停保、单位停保都会在这里留痕，共 {{ changeTotal }} 条
          </div>
        </div>
        <el-table :data="changes" size="small" v-loading="changeLoading" stripe>
          <el-table-column label="经办时间" min-width="150">
            <template #default="{ row }">{{ row.operTime || row.createTime }}</template>
          </el-table-column>
          <el-table-column prop="idCard" label="身份证号" min-width="168" show-overflow-tooltip />
          <el-table-column prop="personName" label="姓名" min-width="110" show-overflow-tooltip />
          <el-table-column label="变更类型" min-width="92" align="center">
            <template #default="{ row }">
              <el-tag size="small" :type="changeTagType(row.changeType)">{{ row.changeType }}</el-tag>
            </template>
          </el-table-column>
          <el-table-column prop="beforeValue" label="变更前" min-width="190" show-overflow-tooltip />
          <el-table-column prop="afterValue" label="变更后" min-width="250" show-overflow-tooltip />
          <el-table-column prop="changeReason" label="变更原因" min-width="184" show-overflow-tooltip />
          <el-table-column label="生效日期" min-width="104" align="center">
            <template #default="{ row }">{{ row.effectiveDate || '—' }}</template>
          </el-table-column>
          <el-table-column prop="operator" label="经办人" min-width="96" show-overflow-tooltip />
        </el-table>
        <div class="flex justify-end mt-3">
          <el-pagination :page-sizes="PAGE_SIZES" :page-size="cq.size" :current-page="cq.page"
            :total="changeTotal" layout="total, sizes, prev, pager, next"
            @current-change="(p) => { cq.page = p; loadChanges() }"
            @size-change="(s) => { cq.size = s; cq.page = 1; loadChanges() }" />
        </div>
      </el-tab-pane>

      <!-- ------------------------------------------------ 缴费基数申报 -->
      <el-tab-pane label="缴费基数申报" name="base">
        <div class="query-grid-wrap">
          <div class="query-grid">
            <div class="q-item">
              <el-input v-model="bq.keyword" placeholder="单位名称/编码" clearable @keyup.enter="searchBase" />
            </div>
            <div class="q-item">
              <el-select v-model="bq.payYear" placeholder="申报年度" clearable style="width:100%">
                <el-option v-for="y in YEARS" :key="y" :label="y + ' 年度'" :value="y" />
              </el-select>
            </div>
            <div class="q-item">
              <el-select v-model="bq.status" placeholder="申报状态" clearable style="width:100%">
                <el-option v-for="(t, k) in BASE_STATUS" :key="k" :label="t" :value="Number(k)" />
              </el-select>
            </div>
          </div>
          <div class="query-grid-ops">
            <el-button type="primary" @click="searchBase">查询</el-button>
            <el-button @click="resetBase">重置</el-button>
          </div>
        </div>

        <div class="flex items-center justify-between mb-2 mt-1">
          <div class="section-title">基数申报记录</div>
          <div class="text-[12px] text-[#98A9B8]">
            基数合计取单位在保职工当前基数之和，审核通过后按统一基数写回参保档案，共 {{ baseTotal }} 条
          </div>
        </div>
        <el-table :data="bases" size="small" v-loading="baseLoading" stripe>
          <el-table-column prop="groupCode" label="单位编码" min-width="92" />
          <el-table-column prop="groupName" label="单位名称" min-width="290" show-overflow-tooltip />
          <el-table-column prop="payYear" label="申报年度" min-width="90" align="center" />
          <el-table-column label="申报人数" min-width="94" align="right">
            <template #default="{ row }">{{ row.personCount ?? 0 }}</template>
          </el-table-column>
          <el-table-column label="申报基数合计" min-width="140" align="right">
            <template #default="{ row }">{{ fmt(row.declareBase) }}</template>
          </el-table-column>
          <el-table-column label="应缴金额" min-width="130" align="right">
            <template #default="{ row }">
              <span class="text-[#0B4F8A]">{{ fmt(row.declareAmount) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="状态" min-width="92" align="center">
            <template #default="{ row }">
              <el-tag size="small" :type="baseTagType(row.status)">{{ BASE_STATUS[row.status] || '—' }}</el-tag>
            </template>
          </el-table-column>
          <el-table-column label="申报时间" min-width="150">
            <template #default="{ row }">{{ row.declareTime || '—' }}</template>
          </el-table-column>
          <el-table-column label="审核人" min-width="96">
            <template #default="{ row }">{{ row.reviewer || '—' }}</template>
          </el-table-column>
          <el-table-column label="操作" width="110" fixed="right">
            <template #default="{ row }">
              <el-button v-if="row.status === 1" link type="success" @click="auditBase(row)">审核</el-button>
              <span v-else class="text-[12px] text-[#98A9B8]">—</span>
            </template>
          </el-table-column>
        </el-table>
        <div class="flex justify-end mt-3">
          <el-pagination :page-sizes="PAGE_SIZES" :page-size="bq.size" :current-page="bq.page"
            :total="baseTotal" layout="total, sizes, prev, pager, next"
            @current-change="(p) => { bq.page = p; loadBases() }"
            @size-change="(s) => { bq.size = s; bq.page = 1; loadBases() }" />
        </div>
      </el-tab-pane>

      <!-- ------------------------------------------------ 统一社会信用代码库 -->
      <el-tab-pane label="统一社会信用代码库" name="credit">
        <div class="query-grid-wrap">
          <div class="query-grid">
            <div class="q-item">
              <el-input v-model="credq.keyword" placeholder="信用代码/单位名称/法定代表人" clearable
                @keyup.enter="searchCredit" />
            </div>
            <div class="q-item">
              <el-select v-model="credq.groupType" placeholder="单位类型" clearable style="width:100%">
                <el-option v-for="(t, k) in GROUP_TYPES" :key="k" :label="t" :value="Number(k)" />
              </el-select>
            </div>
            <div class="q-item">
              <el-select v-model="credq.region" placeholder="所属统筹区" clearable style="width:100%">
                <el-option v-for="r in REGIONS" :key="r" :label="r" :value="r" />
              </el-select>
            </div>
            <div class="q-item">
              <el-select v-model="credq.source" placeholder="数据来源" clearable style="width:100%">
                <el-option v-for="s in CREDIT_SOURCES" :key="s" :label="s" :value="s" />
              </el-select>
            </div>
          </div>
          <div class="query-grid-ops">
            <el-button type="primary" @click="searchCredit">查询</el-button>
            <el-button @click="resetCredit">重置</el-button>
            <el-button type="success" @click="openCredit()">维护代码</el-button>
          </div>
        </div>

        <div class="flex items-center justify-between mb-2 mt-1">
          <div class="section-title">信用代码库</div>
          <div class="text-[12px] text-[#98A9B8]">
            单位名称、类型、法定代表人、注册地址、统筹区以此为准，单位参保登记只读取本库，共 {{ creditTotal }} 条
          </div>
        </div>
        <el-table :data="credits" size="small" v-loading="creditLoading" stripe>
          <el-table-column prop="socialCreditCode" label="统一社会信用代码" min-width="180" />
          <el-table-column prop="groupName" label="单位名称" min-width="260" show-overflow-tooltip />
          <el-table-column label="单位类型" min-width="94" align="center">
            <template #default="{ row }">{{ GROUP_TYPES[row.groupType] || '—' }}</template>
          </el-table-column>
          <el-table-column prop="legalPerson" label="法定代表人" min-width="100" show-overflow-tooltip />
          <el-table-column prop="address" label="注册地址" min-width="230" show-overflow-tooltip />
          <el-table-column prop="region" label="统筹区" min-width="96" show-overflow-tooltip />
          <el-table-column prop="source" label="数据来源" min-width="120" show-overflow-tooltip />
          <el-table-column label="登记状态" min-width="100" align="center">
            <template #default="{ row }">
              <el-tag size="small" :type="registeredCodes.has(row.socialCreditCode) ? 'success' : 'info'">
                {{ registeredCodes.has(row.socialCreditCode) ? '已登记' : '未登记' }}
              </el-tag>
            </template>
          </el-table-column>
          <el-table-column label="操作" width="150" fixed="right">
            <template #default="{ row }">
              <el-button link type="primary" @click="openCredit(row)">维护</el-button>
              <el-button link type="danger" :disabled="registeredCodes.has(row.socialCreditCode)"
                @click="removeCredit(row)">删除</el-button>
            </template>
          </el-table-column>
        </el-table>
        <div class="flex justify-end mt-3">
          <el-pagination :page-sizes="PAGE_SIZES" :page-size="credq.size" :current-page="credq.page"
            :total="creditTotal" layout="total, sizes, prev, pager, next"
            @current-change="(p) => { credq.page = p; loadCredits() }"
            @size-change="(s) => { credq.size = s; credq.page = 1; loadCredits() }" />
        </div>
      </el-tab-pane>
    </el-tabs>

    <!-- 单位登记/编辑：只填信用代码，其余带出 -->
    <el-dialog v-model="groupVisible" :title="gform.id ? '单位信息维护' : '单位参保登记'"
      width="620px" append-to-body>
      <el-form ref="gformRef" :model="gform" :rules="grules" label-width="150px">
        <el-form-item label="统一社会信用代码" prop="socialCreditCode">
          <div class="flex gap-2 w-full">
            <el-input v-model="gform.socialCreditCode" maxlength="18" placeholder="输入 18 位统一社会信用代码"
              :disabled="!!gform.id" @keyup.enter="lookup" />
            <el-button v-if="!gform.id" :loading="looking" @click="lookup">查询</el-button>
          </div>
        </el-form-item>
        <el-form-item label="单位名称" prop="groupName">
          <el-input v-model="gform.groupName" disabled placeholder="按信用代码自动带出" />
        </el-form-item>
        <el-form-item label="单位类型">
          <el-select v-model="gform.groupType" disabled style="width:100%">
            <el-option v-for="(t, k) in GROUP_TYPES" :key="k" :label="t" :value="Number(k)" />
          </el-select>
        </el-form-item>
        <el-form-item label="法定代表人">
          <el-input v-model="gform.legalPerson" placeholder="按信用代码自动带出" />
        </el-form-item>
        <el-form-item label="所属统筹区">
          <el-select v-model="gform.region" style="width:100%" placeholder="按注册地址带出">
            <el-option v-for="r in REGIONS" :key="r" :label="r" :value="r" />
          </el-select>
        </el-form-item>
        <el-form-item label="注册地址">
          <el-input v-model="gform.address" placeholder="按信用代码自动带出" />
        </el-form-item>
        <el-form-item label="联系人">
          <el-input v-model="gform.contactName" maxlength="20" />
        </el-form-item>
        <el-form-item label="联系电话">
          <el-input v-model="gform.contactPhone" maxlength="11" />
        </el-form-item>
        <el-form-item v-if="gform.creditTip" label=" ">
          <el-alert :title="gform.creditTip" :type="gform.creditOk ? 'success' : 'warning'"
            :closable="false" show-icon />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="groupVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" :disabled="!gform.creditOk && !gform.id"
          @click="submitGroup">保存</el-button>
      </template>
    </el-dialog>

    <!-- 办理人员增减变更：身份证带出档案 -->
    <el-dialog v-model="changeVisible" title="办理人员增减变更" width="620px" append-to-body>
      <el-form ref="cformRef" :model="cform" :rules="crules" label-width="104px">
        <el-form-item label="变更类型" prop="changeType">
          <el-select v-model="cform.changeType" style="width:100%">
            <el-option label="参保（增员）" value="参保" />
            <el-option label="停保（减员）" value="停保" />
            <el-option label="恢复参保" value="恢复" />
            <el-option label="终止参保" value="终止" />
            <el-option label="信息变更" value="信息变更" />
          </el-select>
        </el-form-item>
        <el-form-item label="身份证号" prop="idCard">
          <el-input v-model="cform.idCard" placeholder="输入后自动带出参保档案" maxlength="18"
            @blur="loadBrief" @keyup.enter="loadBrief" />
        </el-form-item>
        <el-form-item v-if="brief" label="现有档案">
          <div class="flex items-center gap-2 text-[13px]">
            <el-tag size="small" :type="brief.personStatus === 1 ? 'success' : 'warning'">
              {{ brief.personStatus === 1 ? '正常参保' : '已停保' }}
            </el-tag>
            <span class="text-[#1f2d3d]">{{ brief.name }}</span>
            <span class="text-[#5b6b7b]">{{ brief.unitName || '无单位' }}</span>
            <span class="text-[#5b6b7b]">基数 {{ fmt(brief.payBase) }}</span>
          </div>
        </el-form-item>
        <el-form-item v-if="cform.changeType === '参保' && !brief" label="姓名" prop="personName">
          <el-input v-model="cform.personName" placeholder="新参保人需录入姓名" maxlength="20" />
        </el-form-item>
        <el-form-item v-if="['参保', '信息变更'].includes(cform.changeType)" label="参保单位">
          <el-select v-model="cform.unitName" filterable clearable style="width:100%"
            placeholder="选择已登记的单位">
            <el-option v-for="g in groupOptions" :key="g.groupCode" :label="g.groupName" :value="g.groupName" />
          </el-select>
        </el-form-item>
        <el-form-item v-if="['参保', '信息变更'].includes(cform.changeType)" label="缴费基数">
          <el-input-number v-model="cform.payBase" :min="0" :precision="2" :step="100" style="width:100%"
            placeholder="留空按险种默认基数" />
        </el-form-item>
        <el-form-item v-if="cform.changeType === '信息变更'" label="联系电话">
          <el-input v-model="cform.phone" maxlength="11" :placeholder="brief?.phone || '原号码'" />
        </el-form-item>
        <el-form-item v-if="cform.changeType === '信息变更'" label="联系地址">
          <el-input v-model="cform.address" :placeholder="brief?.address || '原地址'" />
        </el-form-item>
        <el-form-item label="生效日期">
          <el-date-picker v-model="cform.effectiveDate" type="date" value-format="YYYY-MM-DD"
            style="width:100%" placeholder="缺省当天生效" />
        </el-form-item>
        <el-form-item label="变更原因">
          <el-input v-model="cform.changeReason" type="textarea" :rows="2"
            placeholder="单位新入职 / 离职减员 / 单位停保同步…" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="changeVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="submitChange">提交</el-button>
      </template>
    </el-dialog>
    <!-- 信用代码库维护：名称/类型/法人/地址/统筹区以此为准 -->
    <el-dialog v-model="creditVisible" :title="cform2.id ? '维护信用代码库条目' : '新增信用代码库条目'"
      width="620px" append-to-body>
      <el-form ref="cform2Ref" :model="cform2" :rules="crules2" label-width="150px">
        <el-form-item label="统一社会信用代码" prop="socialCreditCode">
          <el-input v-model="cform2.socialCreditCode" maxlength="18" placeholder="18 位统一社会信用代码" />
        </el-form-item>
        <el-form-item label="单位名称" prop="groupName">
          <el-input v-model="cform2.groupName" maxlength="128" placeholder="市场监管核定名称" />
        </el-form-item>
        <el-form-item label="单位类型">
          <el-select v-model="cform2.groupType" style="width:100%">
            <el-option v-for="(t, k) in GROUP_TYPES" :key="k" :label="t" :value="Number(k)" />
          </el-select>
        </el-form-item>
        <el-form-item label="法定代表人">
          <el-input v-model="cform2.legalPerson" maxlength="64" />
        </el-form-item>
        <el-form-item label="所属统筹区">
          <el-select v-model="cform2.region" style="width:100%">
            <el-option v-for="r in REGIONS" :key="r" :label="r" :value="r" />
          </el-select>
        </el-form-item>
        <el-form-item label="注册地址">
          <el-input v-model="cform2.address" maxlength="255" />
        </el-form-item>
        <el-form-item label="备注">
          <el-input v-model="cform2.remark" maxlength="255" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="creditVisible = false">取消</el-button>
        <el-button type="primary" :loading="creditSaving" @click="submitCredit">保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, reactive, computed, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import {
  groupListPage, groupSave, groupStatus, groupCreditLookup,
  changeListPage, changeApply, changePersonBrief,
  payBaseListPage, payBaseDeclare, payBaseAudit,
  creditListPage, creditSave, creditDelete,
} from '@/api/insurance'
import { PAGE_SIZES } from '@/lib/pagination'

const tab = ref('group')
const saving = ref(false)

const GROUP_TYPES = { 1: '机关事业', 2: '企业', 3: '个体户', 4: '居民' }
const GROUP_STATUS = { 1: '正常参保', 2: '停保', 3: '注销' }
const GROUP_STATUS_TYPE = { 1: 'success', 2: 'warning', 3: 'info' }
const BASE_STATUS = { 0: '待申报', 1: '已申报', 2: '已审核', 3: '已缴费' }
const CHANGE_TYPES = ['参保', '停保', '恢复', '终止', '信息变更', '单位停保', '单位恢复', '单位注销']
const YEARS = ['2026', '2025', '2024', '2023']
/** 长沙市统筹区（市级 + 区县市） */
const REGIONS = ['长沙市本级', '芙蓉区', '天心区', '岳麓区', '开福区', '雨花区', '望城区', '长沙县', '浏阳市', '宁乡市']

function fmt(n) {
  return (n ?? 0).toLocaleString('zh-CN', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
}
function changeTagType(t) {
  return { 参保: 'success', 恢复: 'success', 单位恢复: 'success', 停保: 'warning', 单位停保: 'warning',
    终止: 'danger', 单位注销: 'danger', 信息变更: 'primary' }[t] || 'info'
}
function baseTagType(s) {
  return { 1: 'warning', 2: 'success', 3: 'primary' }[s] || 'info'
}

// ---------------------------------------------------------------- 单位
const groups = ref([])
const groupTotal = ref(0)
const groupOptions = ref([])
const groupLoading = ref(false)
const gq = reactive({ keyword: '', groupType: '', status: '', region: '', page: 1, size: 10 })

async function loadGroups() {
  groupLoading.value = true
  try {
    const res = await groupListPage({
      page: gq.page, size: gq.size,
      keyword: gq.keyword || undefined,
      groupType: gq.groupType === '' ? undefined : gq.groupType,
      status: gq.status === '' ? undefined : gq.status,
      region: gq.region || undefined,
    })
    groups.value = res.data.list
    groupTotal.value = res.data.total
  } finally {
    groupLoading.value = false
  }
}
function searchGroup() { gq.page = 1; loadGroups() }
function resetGroup() {
  gq.keyword = ''
  gq.groupType = ''
  gq.status = ''
  gq.region = ''
  gq.page = 1
  loadGroups()
}
async function loadGroupOptions() {
  const res = await groupListPage({ page: 1, size: 200 })
  groupOptions.value = res.data.list
}

const groupVisible = ref(false)
const gformRef = ref()
const looking = ref(false)
const gform = reactive({
  id: null, socialCreditCode: '', groupName: '', groupType: 2, legalPerson: '',
  address: '', contactName: '', contactPhone: '', region: '长沙市本级',
  creditTip: '', creditOk: false,
})
const grules = {
  socialCreditCode: [
    { required: true, message: '请输入统一社会信用代码', trigger: 'blur' },
    { len: 18, message: '统一社会信用代码为 18 位', trigger: 'blur' },
  ],
  groupName: [{ required: true, message: '请先按信用代码查询单位', trigger: 'change' }],
}

function openGroup(row) {
  groupVisible.value = true
  Object.assign(gform, {
    id: row?.id || null,
    socialCreditCode: row?.socialCreditCode || '',
    groupName: row?.groupName || '',
    groupType: row?.groupType ?? 2,
    legalPerson: row?.legalPerson || '',
    address: row?.address || '',
    contactName: row?.contactName || '',
    contactPhone: row?.contactPhone || '',
    region: row?.region || '长沙市本级',
    creditTip: row ? `已登记：医保单位编码 ${row.groupCode}` : '',
    creditOk: !!row,
  })
}

/** 按统一社会信用代码查企业信息（名称、法人、地址、统筹区不手工填） */
async function lookup() {
  if (!gform.socialCreditCode || gform.socialCreditCode.length !== 18) {
    ElMessage.warning('请先输入 18 位统一社会信用代码')
    return
  }
  looking.value = true
  try {
    const res = await groupCreditLookup(gform.socialCreditCode)
    const d = res.data
    gform.creditTip = d.tip || ''
    gform.creditOk = !!d.found && !d.registered
    if (d.found) {
      gform.groupName = d.groupName || ''
      gform.groupType = d.groupType ?? 2
      gform.legalPerson = d.legalPerson || ''
      gform.address = d.address || ''
      gform.region = d.region || '长沙市本级'
      if (d.registered) {
        ElMessage.warning(d.tip || '该单位已登记')
      }
    } else {
      ElMessage.warning(d.tip || '信用代码库未查得该单位')
    }
  } finally {
    looking.value = false
  }
}

async function submitGroup() {
  await gformRef.value.validate()
  saving.value = true
  try {
    const res = await groupSave({
      id: gform.id || undefined,
      socialCreditCode: gform.socialCreditCode,
      groupName: gform.groupName,
      groupType: gform.groupType,
      legalPerson: gform.legalPerson,
      address: gform.address,
      contactName: gform.contactName,
      contactPhone: gform.contactPhone,
      region: gform.region,
    })
    if (res.data.ok) {
      ElMessage.success(res.data.message || '已保存')
      groupVisible.value = false
      loadGroups(); loadGroupOptions()
    } else {
      ElMessage.warning(res.data.error || '保存失败')
    }
  } finally {
    saving.value = false
  }
}

async function changeGroupStatus(row, status) {
  const label = status === 1 ? '恢复参保' : '停保'
  await ElMessageBox.confirm(
    status === 1
      ? `将「${row.groupName}」恢复为正常参保，单位下停保人员同步恢复，确认继续？`
      : `「${row.groupName}」当前在保 ${row.insuredCount ?? 0} 人，停保会同步中止这些人的参保与待遇，确认继续？`,
    `${label}确认`, { type: 'warning', confirmButtonText: '确认' + label, cancelButtonText: '取消' })
  const res = await groupStatus(row.id, status)
  if (res.data.ok) {
    ElMessage.success(res.data.message || '已更新')
    loadGroups()
  } else {
    ElMessage.warning(res.data.error || '操作失败')
  }
}

async function declareBase(row) {
  const res = await payBaseDeclare({ groupCode: row.groupCode, payYear: String(new Date().getFullYear()) })
  if (res.data.ok) {
    ElMessage.success(res.data.message || '已申报')
    tab.value = 'base'
    bq.payYear = String(new Date().getFullYear())
    bq.page = 1
    loadBases()
  } else {
    ElMessage.warning(res.data.error || '申报失败')
  }
}

// ---------------------------------------------------------------- 变更
const changes = ref([])
const changeTotal = ref(0)
const changeLoading = ref(false)
const changeRange = ref([])
const cq = reactive({ keyword: '', changeType: '', page: 1, size: 10 })

async function loadChanges() {
  changeLoading.value = true
  try {
    const res = await changeListPage({
      page: cq.page, size: cq.size,
      keyword: cq.keyword || undefined,
      changeType: cq.changeType || undefined,
      beginDate: changeRange.value?.[0] || undefined,
      endDate: changeRange.value?.[1] || undefined,
    })
    changes.value = res.data.list
    changeTotal.value = res.data.total
  } finally {
    changeLoading.value = false
  }
}
function searchChange() { cq.page = 1; loadChanges() }
function resetChange() {
  cq.keyword = ''
  cq.changeType = ''
  changeRange.value = []
  cq.page = 1
  loadChanges()
}

const changeVisible = ref(false)
const cformRef = ref()
const brief = ref(null)
const cform = reactive({
  changeType: '参保', idCard: '', personName: '', unitName: '', payBase: undefined,
  phone: '', address: '', effectiveDate: '', changeReason: '',
})
const crules = {
  changeType: [{ required: true, message: '请选择变更类型', trigger: 'change' }],
  idCard: [{ required: true, message: '请输入身份证号', trigger: 'blur' }],
  personName: [{ required: true, message: '请输入姓名', trigger: 'blur' }],
}
function openChange() {
  changeVisible.value = true
  brief.value = null
  Object.assign(cform, {
    changeType: '参保', idCard: '', personName: '', unitName: '', payBase: undefined,
    phone: '', address: '', effectiveDate: '', changeReason: '',
  })
}

/** 身份证带出参保档案：姓名、单位、基数不用重新录 */
async function loadBrief() {
  brief.value = null
  if (!cform.idCard || cform.idCard.length !== 18) return
  const res = await changePersonBrief(cform.idCard)
  const d = res.data
  if (d) {
    brief.value = d
    cform.personName = d.name || ''
    cform.unitName = d.unitName || ''
    cform.payBase = d.payBase || undefined
    if (d.personStatus === 1 && cform.changeType === '参保') {
      cform.changeType = '停保'
    }
  }
}

async function submitChange() {
  await cformRef.value.validate()
  saving.value = true
  try {
    const payload = { ...cform }
    if (!payload.effectiveDate) delete payload.effectiveDate
    if (!payload.personName) delete payload.personName
    if (payload.payBase == null) delete payload.payBase
    const res = await changeApply(payload)
    if (res.data.ok) {
      ElMessage.success(res.data.message || '办理成功')
      changeVisible.value = false
      loadChanges(); loadGroups()
    } else {
      ElMessage.warning(res.data.error || '办理失败')
    }
  } finally {
    saving.value = false
  }
}

// ---------------------------------------------------------------- 基数
const bases = ref([])
const baseTotal = ref(0)
const baseLoading = ref(false)
const bq = reactive({ keyword: '', payYear: '', status: '', page: 1, size: 10 })

async function loadBases() {
  baseLoading.value = true
  try {
    const res = await payBaseListPage({
      page: bq.page, size: bq.size,
      keyword: bq.keyword || undefined,
      payYear: bq.payYear || undefined,
      status: bq.status === '' ? undefined : bq.status,
    })
    bases.value = res.data.list
    baseTotal.value = res.data.total
  } finally {
    baseLoading.value = false
  }
}
function searchBase() { bq.page = 1; loadBases() }
function resetBase() {
  bq.keyword = ''
  bq.payYear = ''
  bq.status = ''
  bq.page = 1
  loadBases()
}
async function auditBase(row) {
  await ElMessageBox.confirm(
    `审核通过「${row.groupName}」${row.payYear} 年度基数申报（${row.personCount} 人，合计 ${fmt(row.declareBase)}），` +
    '通过后会按统一基数写回在保职工参保档案，确认继续？',
    '基数申报审核', { type: 'warning', confirmButtonText: '审核通过', cancelButtonText: '取消' })
  const res = await payBaseAudit(row.id)
  if (res.data.ok) {
    ElMessage.success(res.data.message || '审核通过')
    loadBases()
  } else {
    ElMessage.warning(res.data.error || '审核失败')
  }
}

function onTabChange(name) {
  if (name === 'group' && !groups.value.length) loadGroups()
  if (name === 'change' && !changes.value.length) loadChanges()
  if (name === 'base' && !bases.value.length) loadBases()
  if (name === 'credit' && !credits.value.length) loadCredits()
}

// ---------------------------------------------------------------- 信用代码库
const CREDIT_SOURCES = ['省信用代码库', 'CA 系统', '医保登记回灌', '医保登记收档', '手工维护']
const credits = ref([])
const creditTotal = ref(0)
const creditLoading = ref(false)
const credq = reactive({ keyword: '', groupType: '', region: '', source: '', page: 1, size: 10 })
/** 已登记单位的信用代码集合，用于标识库内条目是否已被使用 */
const registeredCodes = computed(() => new Set(groupOptions.value.map((g) => g.socialCreditCode).filter(Boolean)))

async function loadCredits() {
  creditLoading.value = true
  try {
    const res = await creditListPage({
      page: credq.page, size: credq.size,
      keyword: credq.keyword || undefined,
      groupType: credq.groupType === '' ? undefined : credq.groupType,
      region: credq.region || undefined,
      source: credq.source || undefined,
    })
    credits.value = res.data.list
    creditTotal.value = res.data.total
  } finally {
    creditLoading.value = false
  }
}
function searchCredit() { credq.page = 1; loadCredits() }
function resetCredit() {
  credq.keyword = ''
  credq.groupType = ''
  credq.region = ''
  credq.source = ''
  credq.page = 1
  loadCredits()
}

const creditVisible = ref(false)
const creditSaving = ref(false)
const cform2Ref = ref()
const cform2 = reactive({
  id: null, socialCreditCode: '', groupName: '', groupType: 2, legalPerson: '',
  address: '', region: '长沙市本级', remark: '',
})
const crules2 = {
  socialCreditCode: [
    { required: true, message: '请输入统一社会信用代码', trigger: 'blur' },
    { len: 18, message: '统一社会信用代码为 18 位', trigger: 'blur' },
  ],
  groupName: [{ required: true, message: '请输入单位名称', trigger: 'blur' }],
}

function openCredit(row) {
  creditVisible.value = true
  Object.assign(cform2, {
    id: row?.id || null,
    socialCreditCode: row?.socialCreditCode || '',
    groupName: row?.groupName || '',
    groupType: row?.groupType ?? 2,
    legalPerson: row?.legalPerson || '',
    address: row?.address || '',
    region: row?.region || '长沙市本级',
    remark: row?.remark || '',
  })
}

async function submitCredit() {
  await cform2Ref.value.validate()
  creditSaving.value = true
  try {
    const res = await creditSave({ ...cform2, id: cform2.id || undefined })
    if (res.data.ok) {
      ElMessage.success(res.data.message || '已保存')
      creditVisible.value = false
      loadCredits()
    } else {
      ElMessage.warning(res.data.error || '保存失败')
    }
  } finally {
    creditSaving.value = false
  }
}

async function removeCredit(row) {
  await ElMessageBox.confirm(`从信用代码库删除「${row.groupName}」（${row.socialCreditCode}）？删除后不能再按该代码登记单位。`,
    '删除确认', { type: 'warning', confirmButtonText: '删除', cancelButtonText: '取消' })
  const res = await creditDelete(row.id)
  if (res.data.ok) {
    ElMessage.success(res.data.message || '已删除')
    loadCredits()
  } else {
    ElMessage.warning(res.data.error || '删除失败')
  }
}

onMounted(() => {
  loadGroups()
  loadGroupOptions()
  loadChanges()
  loadBases()
  loadCredits()
})
</script>

<style scoped>
.section-title {
  font-size: 14px;
  font-weight: 600;
  color: #1f2d3d;
}
</style>





