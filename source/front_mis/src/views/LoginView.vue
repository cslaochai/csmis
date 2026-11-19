<template>
  <div class="login-page">
    <div class="login-shell">
      <aside class="login-aside">
        <div class="aside-decor">
          <span class="orb orb-a"></span>
          <span class="orb orb-b"></span>
          <span class="orb orb-c"></span>
          <BrandMark class="aside-watermark" :size="230" tone="light" />
        </div>

        <div class="aside-body">
          <div class="aside-head">
            <BrandMark :size="80" tone="light" />
            <div>
              <div class="brand-title">医保结算经办平台</div>
              <div class="brand-sub">Medical Insurance Settlement Platform</div>
            </div>
          </div>

          <ul class="aside-list">
            <li v-for="item in highlights" :key="item.title">
              <span class="aside-icon"><el-icon :size="21"><component :is="item.icon" /></el-icon></span>
              <div>
                <div class="aside-item-title">{{ item.title }}</div>
                <div class="aside-item-desc">{{ item.desc }}</div>
              </div>
            </li>
          </ul>
        </div>

        <div class="aside-foot">
          <el-icon :size="14"><Checked /></el-icon>
          <span>数据内网隔离 · 操作留痕可追溯</span>
        </div>
      </aside>

      <section class="login-main">
        <div class="login-card">
          <div class="card-brand">
            <BrandMark :size="56" tone="brand" />
            <div>
              <div class="card-brand-title">医保结算经办平台</div>
              <div class="card-brand-sub">Medical Insurance Settlement</div>
            </div>
          </div>

          <div class="card-head">
            <h2>账号登录</h2>
            <p>请使用经办系统分配的账号进入</p>
          </div>

          <el-form ref="formRef" :model="form" :rules="rules" size="large" @keyup.enter="onSubmit">
            <el-form-item prop="username">
              <el-input v-model="form.username" placeholder="用户名" :prefix-icon="User" clearable />
            </el-form-item>
            <el-form-item prop="password">
              <el-input
                v-model="form.password"
                type="password"
                placeholder="密码"
                :prefix-icon="Lock"
                show-password
              />
            </el-form-item>
            <el-button type="primary" class="login-btn" :loading="loading" @click="onSubmit">
              <el-icon v-if="!loading" class="btn-icon"><Promotion /></el-icon>
              <span>登 录</span>
            </el-button>
            <!-- 测试账号凭据：前端写死，仅用于演示，不查后端（账号再多也只是往 credRows 里加行，不占登录卡宽度） -->
            <el-form-item class="cred-item">
              <el-button class="cred-button" plain size="large" @click="credVisible = true">
                <el-icon class="btn-icon"><Key /></el-icon>
                <span>登录凭据</span>
              </el-button>
            </el-form-item>
          </el-form>
        </div>
      </section>
    </div>

    <!-- 登录凭据弹框：列账号 / 口令 / 角色 / 科室 / 能做什么，支持关键词筛选、复制账号、一键填入并登录 -->
    <el-dialog v-model="credVisible" title="登录凭据（演示环境）" width="900px" top="8vh">
      <div class="cred-body">
        <el-input
          v-model="credKeyword"
          class="cred-filter"
          clearable
          placeholder="按角色 / 科室 / 账号 / 能做什么筛选（模糊匹配）"
          :prefix-icon="Search"
        />
        <el-table :data="filteredCredRows" border max-height="60vh" size="small">
          <el-table-column label="角色" min-width="120" prop="role" />
          <el-table-column label="科室" min-width="110" prop="dept" />
          <el-table-column label="账号" min-width="110">
            <template #default="{ row }">
              <div class="cred-account">
                <span class="cred-account-text">{{ row.account }}</span>
                <button class="copy-btn" type="button" title="复制账号" @click="copyAccount(row)">
                  <el-icon class="copy-icon"><CopyDocument /></el-icon>
                </button>
              </div>
            </template>
          </el-table-column>
          <el-table-column label="口令" min-width="100">
            <template #default="{ row }"><span class="cred-pass">{{ row.password }}</span></template>
          </el-table-column>
          <el-table-column label="能做什么" min-width="320" prop="ability" />
          <el-table-column align="center" label="操作" width="104">
            <template #default="{ row }">
              <el-button link type="primary" @click="fillAndLogin(row)">填入并登录</el-button>
            </template>
          </el-table-column>
        </el-table>
        <div class="cred-foot">
          口令区分大小写 · 角色取自员工主岗位（sys_employee_post），改岗后需重新登录 · 口令不进剪贴板，只提供复制账号
        </div>
      </div>
    </el-dialog>
  </div>
</template>

<script setup>
import { computed, reactive, ref } from 'vue'
import { useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import {
  Checked,
  CopyDocument,
  DataAnalysis,
  FirstAidKit,
  Key,
  Lock,
  Odometer,
  Promotion,
  Search,
  User,
} from '@element-plus/icons-vue'
import { useAuthStore } from '@/stores/auth'
import { encryptPassword } from '@/lib/password'
import { copyText } from '@/lib/clipboard'
import BrandMark from '@/components/BrandMark.vue'

const router = useRouter()
const auth = useAuthStore()

const highlights = [
  { icon: DataAnalysis, title: '结算清单经办', desc: '登记、审核、上传一体化流转' },
  { icon: Odometer, title: '费用智能审核', desc: '规则引擎拦截违规费用' },
  { icon: FirstAidKit, title: '医保目录管理', desc: '三大目录与对照维护' },
]

// ===== 登录凭据（前端写死，仅用于演示，不查后端）=====
// 数据来源：mss_insurance.sys_user 三行（admin / yb001 / yb002），口令用 BCrypt 反查确认过；
// role 取 sys_role.role_name（与登录后顶栏角色一致，别写成员工姓名那一列，否则顶栏对不上），
// dept 取 sys_employee.dept_name，「能做什么」按该角色的菜单授权（sys_role_menu）归纳。
// 账号变多时只往下面数组里追加行 —— 弹框里有搜索 + 固定表头滚动，不占登录卡版面。
const credVisible = ref(false)
const credKeyword = ref('')

const credRows = [
  {
    role: '经办管理员',
    dept: '综合管理科',
    account: 'admin',
    password: 'admin123',
    ability: '全部菜单（76 项）：结算经办 + 基金监管两条链路，外加系统管理（用户 / 角色 / 菜单 / 字典 / 员工岗位 / 日志审计）',
  },
  {
    role: '经办员',
    dept: '结算经办科',
    account: 'yb001',
    password: '123456',
    ability: '住院 / 门诊医保结算、机构报盘接收、日拨付、月度结算、清算对账、结算单与结算清单、三大目录与对照、定点协议、参保与账户、手工报销与异地备案、进销存、经办看板',
  },
  {
    role: '审核员',
    dept: '审核稽核科',
    account: 'yb002',
    password: '123456',
    ability: '费用审核、疑点稽核、违规追回、飞检任务、双随机、清单质控、自查自纠、DRG/DIP 支付监管、事前提醒与事中拦截、大数据反欺诈、追溯码监管、信用管理、规则配置与知识库',
  },
]

// 关键词筛选（纯前端）：角色 / 科室 / 账号 / 能做什么 模糊匹配，不查后端
const filteredCredRows = computed(() => {
  const kw = credKeyword.value.trim().toLowerCase()
  if (!kw) {
    return credRows
  }
  return credRows.filter((row) =>
    [row.role, row.dept, row.account, row.ability].join(' ').toLowerCase().includes(kw),
  )
})

// 复制账号：口令刻意不上剪贴板，避免误粘贴到聊天窗口或工单里
async function copyAccount(row) {
  const ok = await copyText(row.account)
  if (ok) {
    ElMessage.success(`已复制账号：${row.account}`)
  } else {
    ElMessage.error('复制失败，请手动选择文本')
  }
}

// 一键填入并登录：演示走查时不用手输口令（口令已内置在本表）
async function fillAndLogin(row) {
  if (loading.value) return
  form.username = row.account
  form.password = row.password
  try {
    await onSubmit()
  } catch (e) {
    // 校验/登录失败的提示已在 onSubmit 内部给出，这里只吞掉 reject
  }
}

const formRef = ref()
const loading = ref(false)
const form = reactive({ username: '', password: '' })
const rules = {
  username: [{ required: true, message: '请输入用户名', trigger: 'blur' }],
  password: [{ required: true, message: '请输入密码', trigger: 'blur' }],
}

async function onSubmit() {
  await formRef.value.validate()
  loading.value = true
  try {
    // 口令先 SM2 加密再上网（公钥来自 /auth/publicKey，后端解密后进 BCrypt 校验）
    const password = await encryptPassword(form.password)
    await auth.login(form.username.trim(), password)
    ElMessage.success('登录成功')
    router.replace('/')
  } catch (e) {
    // 登录失败提示由后端 message 决定（登录接口不弹全局提示，这里内联展示）
    ElMessage.error(e?.message || '登录失败')
  } finally {
    loading.value = false
  }
}
</script>

<style scoped>
.login-page {
  min-height: 100vh;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 24px;
  background: linear-gradient(135deg, #0b3b66 0%, #1269b5 55%, #0e9488 120%);
}
.login-shell {
  display: flex;
  width: 100%;
  max-width: 940px;
  min-height: 520px;
  border-radius: 16px;
  overflow: hidden;
  background: #fff;
  box-shadow: 0 20px 56px rgba(11, 59, 102, 0.38);
}

.login-aside {
  position: relative;
  flex: 1;
  min-width: 0;
  padding: 44px 40px;
  display: flex;
  flex-direction: column;
  gap: 32px;
  color: #eaf3fb;
  background: linear-gradient(160deg, #0b3b66 0%, #12609f 60%, #0e7f78 100%);
  overflow: hidden;
}
.aside-body {
  position: relative;
  flex: 1;
  display: flex;
  flex-direction: column;
  justify-content: center;
  gap: 30px;
}
.aside-decor {
  position: absolute;
  inset: 0;
  pointer-events: none;
}
.orb {
  position: absolute;
  border-radius: 50%;
  background: rgba(255, 255, 255, 0.08);
}
.orb-a {
  width: 220px;
  height: 220px;
  top: -70px;
  right: -60px;
}
.orb-b {
  width: 140px;
  height: 140px;
  bottom: -50px;
  left: -40px;
  background: rgba(255, 255, 255, 0.06);
}
.orb-c {
  width: 72px;
  height: 72px;
  top: 46%;
  right: 12%;
  background: rgba(14, 148, 136, 0.28);
}

.aside-watermark {
  position: absolute;
  right: -34px;
  bottom: -46px;
  opacity: 0.1;
}
.aside-head {
  position: relative;
  display: flex;
  align-items: center;
  gap: 14px;
}
.brand-title {
  font-size: 21px;
  font-weight: 700;
  letter-spacing: 1px;
  color: #fff;
}
.brand-sub {
  margin-top: 4px;
  font-size: 11.5px;
  letter-spacing: 0.4px;
  color: rgba(234, 243, 251, 0.7);
}

.aside-list {
  position: relative;
  list-style: none;
  margin: 0;
  padding: 0;
  display: flex;
  flex-direction: column;
  gap: 18px;
}
.aside-list li {
  display: flex;
  align-items: center;
  gap: 12px;
}
.aside-icon {
  flex: none;
  width: 42px;
  height: 42px;
  border-radius: 12px;
  display: flex;
  align-items: center;
  justify-content: center;
  background: #fff;
  color: #1269b5;
  box-shadow: 0 2px 8px rgba(4, 26, 45, 0.28);
}
.aside-item-title {
  font-size: 14px;
  font-weight: 600;
  color: #fff;
}
.aside-item-desc {
  margin-top: 2px;
  font-size: 12px;
  color: rgba(234, 243, 251, 0.66);
}

.aside-foot {
  position: relative;
  display: flex;
  align-items: center;
  gap: 6px;
  font-size: 12px;
  color: rgba(234, 243, 251, 0.75);
}

.login-main {
  flex: none;
  width: 420px;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 44px 40px;
}
.login-card {
  width: 100%;
}
.card-brand {
  display: none;
  align-items: center;
  gap: 10px;
  margin-bottom: 22px;
}
.card-brand-title {
  font-size: 15px;
  font-weight: 700;
  color: #0b3b66;
}
.card-brand-sub {
  margin-top: 2px;
  font-size: 10.5px;
  letter-spacing: 0.3px;
  color: #8aa0b8;
}
.card-head h2 {
  margin: 0;
  font-size: 20px;
  font-weight: 700;
  color: #0b3b66;
}
.card-head p {
  margin: 6px 0 26px;
  font-size: 12.5px;
  color: #8aa0b8;
}
.login-btn {
  width: 100%;
  margin-top: 4px;
  letter-spacing: 2px;
}
.btn-icon {
  margin-right: 6px;
}

/* 登录凭据按钮：与登录按钮同宽、次级样式，放在表单末尾（HIS 的「测试账号」同位置） */
.cred-item {
  margin-top: 10px;
  margin-bottom: 0;
}
.cred-button {
  width: 100%;
  border-radius: 8px;
  letter-spacing: 2px;
}

/* 弹框内：筛选条 + 固定表头表格，账号再多也只在表格里滚动 */
.cred-filter {
  margin-bottom: 10px;
}
.cred-account {
  display: flex;
  align-items: center;
  gap: 6px;
  line-height: 1.8;
  color: #33475b;
}
.cred-account-text {
  white-space: nowrap;
  font-family: Menlo, Consolas, monospace;
}
.cred-pass {
  font-family: Menlo, Consolas, monospace;
  color: #45627f;
}
.copy-btn {
  display: inline-flex;
  flex-shrink: 0;
  align-items: center;
  justify-content: center;
  width: 20px;
  height: 20px;
  padding: 0;
  border: none;
  border-radius: 4px;
  background: transparent;
  color: #94a3b8;
  cursor: pointer;
  transition: all 0.15s ease;
}
.copy-btn:hover {
  color: #1269b5;
  background: #e8f1fa;
}
.copy-icon {
  width: 14px;
  height: 14px;
}
.cred-foot {
  margin-top: 10px;
  font-size: 12px;
  color: #a0b3c6;
}

.login-main :deep(.el-input__prefix) {
  color: #1269b5;
}

@media (max-width: 860px) {
  .login-aside {
    display: none;
  }
  .login-shell {
    max-width: 420px;
    min-height: auto;
  }
  .login-main {
    width: 100%;
    padding: 40px 32px;
  }
  .card-brand {
    display: flex;
  }
}
</style>

