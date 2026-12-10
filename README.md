# 医保结算经办与基金监管平台（CSMIS）

医保局端模拟平台，与主 HIS（兄弟仓库 `../cslk`）独立部署：独立仓库、独立库 `mss_insurance`、后端 `8090`（context-path `/mss`）、前端 `3100`。

HIS 不直连局端，统一走前置机：`HIS → csmig(8091/mig) → csmis(8090/mss)`。局端负责参保待遇、实时结算、结算清单与平台台账、对账、月度拨付，以及基金监管的规则、疑点、飞检和追回。

## 技术栈

| 层 | 选型 |
|---|---|
| 后端 | Spring Boot 3.2.5 / Java 21 / Maven 多模块；MyBatis-Plus 3.5.6、MySQL 8、Knife4j 4.4.0、jjwt 0.12.5 + BCrypt、BouncyCastle 1.78.1 |
| 前端 | Node 20+、Vue 3.5、Vite 8、Element Plus 2.14、Tailwind CSS 4、Pinia 4、Vue Router 5、ECharts 6、axios、sm-crypto |
| 报文安全 | CSSSL-SEC-V1：SM4 加密 + SM3withSM2 签名 + SM2 证书链验签，支持 SM2 数字信封 |

## 目录结构

```
csmis/
├── source/
│   ├── mis_backend/              # 后端聚合工程（com.mis）
│   │   ├── mis-common/           # 返回体、分页、异常、JWT、登录态、MyBatis-Plus 配置
│   │   ├── mis-domain/           # 跨域共享实体与 Mapper（结算单、票据、目录、参保人等）
│   │   ├── mis-catalog/          # 医保目录、院内对照、限价、厂商、定点协议、目录分表
│   │   ├── mis-insure/           # 参保档案、个人账户、慢特病、转移接续、备案、生育、缴费
│   │   ├── mis-settle/           # 结算单、日拨付、月结算、对账、手工报销、DRG、政策引擎
│   │   ├── mis-supervise/        # 事前事中、疑点、飞检、追回、举报、信用、知识库、追溯、费用审核、反欺诈
│   │   ├── mis-stock/            # 药械库存台账、盘点
│   │   ├── mis-sys/              # 用户、角色、菜单、机构、岗位、人员、字典、日志、待办、鉴权
│   │   ├── mis-stats/            # 基金总览、趋势、机构排名、监管成效、工作台
│   │   ├── mis-gateway/          # 国标交易网关、国密报文信封
│   │   └── mis-web/              # 启动类、application*.yml、证书、db 脚本、可执行打包
│   └── front_mis/                # Vue3 经办与监管前端
├── docker/                       # Compose、前后端 Dockerfile、nginx
├── docs/                         # 01 初始化 DDL、02 铺底数据、10 ER 关系图
├── scripts/                      # 菜单迁移 SQL、E2E、截图、数据迁移工具
└── README.md
```

工程与包名是 `com.mis`，运行时服务名与 context-path 仍沿用 `mss`（历史命名），库名仍是 `mss_insurance`；表前缀已统一为 `mis_` / `mif_` / `sys_`，不再使用 `mss_`。

## 快速开始

### 1. 数据库

MySQL 8，库 `mss_insurance`。启动不再自动建表：`spring.sql.init.mode=never`，建表与种子脚本需手工执行。

```bash
mysql -uroot -p -e "CREATE DATABASE IF NOT EXISTS mss_insurance DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;"
mysql -uroot -p mss_insurance < source/mis_backend/mis-web/src/main/resources/db/schema.sql
mysql -uroot -p mss_insurance < source/mis_backend/mis-web/src/main/resources/db/data.sql
```

`schema.sql` 共 324 张表，全部 `CREATE TABLE IF NOT EXISTS`；`data.sql` 以 `INSERT IGNORE` / `NOT EXISTS` 写入，可重复执行。

> `source/mis_backend/src/main/resources/db/` 下是拆分前的旧副本，表数少 2 张，不要用。

### 2. 后端

`application-dev.yml` 未入库（`.gitignore` 排除了 `*-dev.yml`）。本地按 `application-pro.yml` 的键位新建 `mis-web/src/main/resources/application-dev.yml`，补齐：

- `spring.datasource.url / username / password`
- `jwt.secret`
- `mis.security.sm2.private-key`（登录口令解密私钥，64 位 hex）
- `jinb.crypto.sm4-key`（32 位 hex）、`jinb.crypto.peer-public-key`（可选，配置后回执走数字信封）

```bash
cd source/mis_backend
mvn -DskipTests clean package
java -jar mis-web/target/mis-backend.jar
```

也可以在 IDE 直接运行 `com.mis.MisApplication`。

- Base URL：`http://localhost:8090/mss`
- Knife4j：`http://localhost:8090/mss/doc.html`（dev 开启，pro 关闭）
- 生产 profile 从环境变量取真值：`MIS_DB_URL`、`MIS_DB_USERNAME`、`MIS_DB_PASSWORD`、`JWT_SECRET`、`MSS_SM4_KEY`、`MSS_CRYPTO_ENABLED`

### 3. 前端

```bash
cd source/front_mis
npm install
npm run dev          # http://localhost:3100
```

Vite 将 `/mss` 代理到 `http://localhost:8090`，全部走真实接口，无 mock。构建 `npm run build`；若按门户子路径部署，构建时注入 `VITE_BASE=/mss/`、`VITE_API_PREFIX=/mss-api`。

### 4. 演示账号

| 账号 | 口令 | 角色 | 科室 |
|---|---|---|---|
| `admin` | `admin123` | 经办管理员（`MSS_ADMIN`） | 综合管理科 |
| `yb001` | `123456` | 经办员（`MSS_OPERATOR`） | 结算经办科 |
| `yb002` | `123456` | 审核员（`MSS_AUDITOR`） | 审核稽核科 |

口令在浏览器端先用 `/auth/publicKey` 下发的 SM2 公钥加密，后端解密后再做 BCrypt 校验；角色取员工主岗位（`sys_employee_post.is_primary=1`，无主岗位取第一条），改岗后需重新登录。

> `data.sql` 不含 `sys_user` 用户种子，上述账号来自既有演示库。全新库需要先建用户并配岗位，否则无法登录。

## 功能结构

菜单由后端 `/auth/menus` 下发，当前为 4 个顶级域 / 17 个分组 / 43 个页面。

**门户**

- 工作台：今日 KPI、待办、最近结算单、业务主线入口
- 统计报表：基金总览、险种/就诊类型/支付类别/目录分类、机构排名、趋势、月度拨付、监管成效，支持下钻明细

**医保结算经办**

- 参保与账户：参保人管理（新增、同步、停保恢复）、转移接续 / 个人账户 / 慢特病
- 待遇与备案：跨省异地就医备案（审核、到期失效、撤销、重复备案校验）
- 审核与结算：医保结算清单（上传 / 撤回 / 查询 / 质控 / 统计、作废）、结算单据（明细、退费冲正）、费用审核（通过 / 驳回 / 申诉 / 复审 / 合议）、报盘与接口台账
- 清算与对账：清算对账（3201/3202、逐笔明细、差异确认、催报清单）
- 个人报销：零星报销（受理、审核、拨付）
- 定点与目录：定点协议管理、医保目录与对照、目录分表
- 结算与拨付：月度结算（申报 / 审核 / 拨付 / 年终清算）、日拨付（按日生成批次、回单）

**医保基金监管**

- 监管总览：监管工作台、举报投诉与奖励
- 规则与知识：规则中心（稽核 / 事前事中 / 质控 / 反欺诈四类聚合）、规则配置、知识库
- 稽核核查：监管工单（疑点 / 线索 / 事前事中 / 质控四类聚合）、疑点稽核、飞检任务、违规追回
- 智能监管：事前提醒与事中审核、反欺诈模型、DRG/DIP 支付监管
- 专项监管：结算清单质控、药品追溯码监管、双随机检查、自查自纠、药品耗材进销存监测
- 信用管理：信用评价、奖惩明细

**系统管理**

- 用户与权限：用户、角色（菜单授权）、菜单
- 组织与岗位：岗位、内设机构、人员档案（含资质）
- 基础配置：字典
- 审计与待办：操作日志、待办中心

> 门诊/住院窗口结算、库存盘点已从局端菜单下线：这些是院内收费窗口和库房的作业，局端不做单病人逐笔结算，相关接口仍保留供联调。

## 业务主线

### 结算经办

1. **实时结算**：门诊 `2206/2207/2208`、住院 `2303/2304/2305`。`SettleEngine` 按目录类别分解：甲类全额计入、乙类按 `selfRatio` 先行自付、丙类全额自费；起付线职工 300 / 居民 500 / 其他 800，报销比例 0.85 / 0.70 / 0.60；职工个账按个人负担的 40% 划扣，上限 1500，不足转现金。同一 `tradeNo` 幂等，撤销原额退回个账。
2. **清单与台账**：`4101/4101A` 上传结算清单，落 `mis_settle_list` 与 `mis_message`；平台台账 `mis_settlement` 的 `settlement_no` 与清单号一致。`4102` 撤回时冲正台账、清单作废；`4104` 返回质控结果。
3. **对账**：按 `3201` 对总账、`3202` 对明细账。台账（报盘 + 窗口）与清单按账单号配对，差异逐笔核实并留结论；账期状态为「已对账」才允许月度申报，数据变动后回到「待对账」。
4. **月度结算**：状态 `1 已申报 → 2 已审核 → 3 已拨付 → 4 已清算`，只能顺序推进。审核时结算单号末位命中 `3` 或 `7` 判违规，按 `refuse-ratio=1.00` 全额拒付该笔统筹；净额按 `reserve-ratio=0.05` 预留质保金，年终清算返还。
5. **日拨付**：按日汇总有效结算单，按 60% 比例生成拨付批次，支持回单；同日不可重复生成。
6. **手工报销**：受理 → 审核（通过 / 驳回）→ 拨付。
7. **待办联动**：业务办结时推送/关闭 `sys_todo`，工作台与待办中心同源。

政策参数集中在 `application.yml` 的 `jinb.*`：`jinb.policy.*` 用于 `4101` 平台侧即时核定（职工门诊 0/70%、住院 800/85%；居民门诊 0/55%、住院 1000/70%），`jinb.audit.*` 用于月度审核与质保金。

### 基金监管

- **统一工单**：疑点稽核、欺诈线索、事前事中、清单质控四类待办聚合为「监管工单」，视图层归一状态，处置仍调原接口、写原表。
- **规则中心**：稽核规则、事前事中规则、质控规则、反欺诈模型四类配置聚合查询，启停分派回原状态接口。
- **事前事中**：`3101/3102/3103` 做目录外、超限价分析，结果落 `mif_precheck_result`，支持反馈回写。
- **DRG/DIP**：住院病例批量入组、偏差与超支预警、特例单议。
- **专项监管**：清单批量质控、药品追溯码核销与重复核验、双随机任务、自查自纠、进销存上传数据比对。
- **处置闭环**：疑点确认 / 线索移送自动生成追回单，追回单支持追回与核销。

## 医保网关

入口统一为 `/gateway/{交易编号}`，覆盖国标基线版主要交易：

| 编号段 | 用途 | 代表交易 |
|---|---|---|
| 1xxx | 基础信息与目录 | 1101 人员信息、1201 机构信息、1301-1307 目录下载（1306A 27 位耗材）、1901 字典 |
| 2xxx | 就医与结算 | 2001 待遇检查、2201/2202 挂号、2203-2208 门诊过程与结算、2301-2305 住院明细与结算、2401-2404 与 2406/2407 出入院及特殊属性、2501-2507 备案、2601 冲正 |
| 3xxx | 机构管理与审核 | 3101-3103 事前事中、3201/3202 对账、3301/3302 目录对照、3401-3403 科室 |
| 4xxx | 信息采集上传 | 4101/4101A 清单上传、4102 撤回、4103 查询、4104 质控、4105 统计、42xx-47xx 采集 |
| 5xxx / 9xxx | 查询与签到 | 5101/5102、5201-5204、5206、5301/5302、5401、9001 签到、9101/9102 文件（文件服务不在本网关，回 `infcode=1`） |

完整对照与已支持/不支持的交易见 [`docs/医保接口编号对照表.md`](docs/医保接口编号对照表.md)。

报文约定：

- HTTP 恒为 200，业务成败看 `infcode`：`0` 成功、`-1` 业务失败、`1` 已受理但不提供能力。
- 入参兼容 HIS 直传业务体或前置机 `{"infno":"2201","input":{...}}`，网关统一取 `input` → `data` → 根节点。
- 同一 `tradeNo` 重复上传回原回执；`2208/2305` 对已撤销单幂等成功。
- 结算、就诊、清单等关键写交易落 `mis_message` 台账，`msg_type` 与交易编号一致。

### 国密报文

`GatewayCryptoFilter` 对 `/gateway/*`（`dayBill` 除外）与 `/insure/person/query` 做「验签 + 解密 → 业务处理 → 签名 + 加密」，开关为 `jinb.crypto.enabled`，关闭时明文透传。

信封格式 `CSSSL-SEC-V1`：

- 字段：`version`、`encData`（SM4 密文）、`sign`（SM3withSM2）、`certSerial`、`timeStamp`、`certPem`，数字信封模式额外带 `keyEnc`、`keyAlg=SM2`。
- 校验：时间窗（默认 300s）→ 证书序列号一致 → 叶子证书由 Sub CA 签发、Sub CA 由根 CA 签发 → 有效期 → SM2 验签 → 解密。
- 发送方证书链随报文携带；回执按同样格式加密签名返回。验签失败返回 `code=500` 的 JSON，不抛 HTTP 5xx。
- 证书位于 `classpath:crypto/`（`csmis-private.pem`、`csmis-cert.pem`、`root-ca.pem`、`sub-ca.pem`、`csmig-public.pem`）。
- dev 配置了前置机公钥，回执走 SM2 数字信封（一次一密 SM4 会话密钥）；pro 目前用 `MSS_SM4_KEY` 预共享密钥。

HIS 侧配置见 `../cslk/source/back_end/his-web/src/main/resources/application-dev.yml`：

```yaml
his:
  insurance:
    channel:
      mode: remote
      base-url: http://localhost:8091/mig
```

HIS 只发院内可信域明文，国密加签加密由前置机在「前置 ↔ 局端」段完成；直连 `8090/mss` 会绕过前置机，参保、报盘、对账都会失败。

## 鉴权与权限

`AuthFilter` 承担认证，未引入 Spring Security：

- 白名单：`/auth/login`、`/auth/publicKey`、`/gateway/`、`/insure/person/query`、Knife4j/Swagger 资源、`/error`。
- 其余请求必须带 `Authorization: Bearer <token>`，否则 HTTP 401 + `{code:401,message:"未登录或登录已过期"}`。
- token 为 HS256，claims 含 `userId/username/roleCode/deptId/deptName`（id 一律字符串），有效期 24h。
- 权限码由 `/auth/info` 返回，前端 `v-perm` 控制按钮显隐；菜单由 `/auth/menus` 按角色授权树下发。
- `OperLogFilter` 记录 POST/PUT/DELETE 写操作（`/gateway/`、登录、文档等路径除外），异步落 `sys_oper_log`，口令、证件号脱敏。

**授权边界**：后端只做认证，没有接口级授权（无 `@PreAuthorize`、无权限拦截器）；`v-perm` 只控前端显隐，绕过前端仍可调接口。`/gateway/` 与 `/insure/person/query` 全开放且不校验 `jinb.medins.app-secret`，跨域也全开。当前定位是内网演示环境，不能直接暴露公网。

前端 401（HTTP 或业务码）会清 `localStorage` 并跳 `/login`；业务码非 200 统一 `ElMessage.error`，请求可传 `silent` 关闭提示。

## 数据模型

`mis-web/src/main/resources/db/schema.sql` 共 324 张表，全部 `InnoDB` / `utf8mb4`：

| 前缀 | 数量 | 范围 |
|---|---|---|
| `sys_` | 46 | 用户、角色（含数据权限）、菜单、机构、员工、岗位、资质、字典与码值对照、参数、配置、日志、待办、流程、通知、区域、接口模板、CA 证书与验签、电子档案、单号序列 |
| `mis_` | 189 | 参保登记与申请、单位与名册、缴费核定/征缴/到账/欠费/补缴/退费、待遇政策版本与快照、慢特病与长护、生育、个人账户与共济；结算单与费用分解、冲正、拒付、清单项目行/诊断/手术、DRG/DIP、特病与日间手术；会计科目与凭证、支付指令与回单、基金预决算、专户、质保金、年终清算；对账账单/任务/明细/差异、拨付申请与审批；目录版本、定点机构与医师、协议考核、集采与配送、进销存、价格监测；指标与运行监测 |
| `mif_` | 89 | 稽核规则与表达式、执行批次与命中、稽核案件与证据笔录、飞检批次/抽样/专家/底稿、处罚与文书执行、听证复议诉讼、追回与分期、举报处理与奖励、信用指标评分修复黑名单；事前事中、反欺诈模型样本与预警、DRG 分组器/权重/费率/入组/偏差、DIP 病种与分值、清单质控、追溯码、双随机、自查整改、监管任务 |

主键默认自增；金额用 `DECIMAL`，VO/实体的 Long id 用 `ToStringSerializer` 转字符串，避免前端精度丢失。统计口径：基金统筹收入 = 统筹支付 + 个人账户支付。

## 部署

Docker Compose 两个服务：后端 `8010 → 8090`，前端 `3200 → 80`；MySQL 为宿主机进程，容器通过 `host.docker.internal` 访问。

构建产物不打进镜像，先在本机打包再放入构建上下文：

1. `source/mis_backend` 执行 `mvn -DskipTests clean package`，将 `mis-web/target/mis-backend.jar` 放到 `docker/backend/mis-backend.jar`。
2. `source/front_mis` 执行 `npm run build`，将 `dist/` 放到 `docker/front/dist/`。
3. `docker/.env.example` 复制为 `docker/.env`，填 `MIS_DB_URL`、`MIS_DB_USERNAME`、`MIS_DB_PASSWORD`、`JWT_SECRET`、`MSS_SM4_KEY`。

```bash
cd docker
docker compose up -d --build
```

离线环境（基础镜像拉不到）叠加 `docker-compose.offline.yml`，复用本地 `his-backend:local` 基础层。

nginx 将 `/mss/` 原样转发到后端（不剥 context-path），history 路由回落 `index.html`，静态资源长缓存、入口不缓存。

## 文档与脚本

- `docs/01-初始化DDL/`：324 张表按 9 个业务域拆分的建表脚本（`系统基础.sql`、`参保与待遇.sql`、`结算与清单.sql` 等），文件头写明范围与口径；`00-数据表清单.md` 是逐表台账（表名、说明、原有/新增）
- `docs/02-铺底数据/`：48 张表、244 条语句（154 INSERT / 85 UPDATE / 5 DELETE）的分表铺底与全量导入脚本，按 7 个领域目录组织（尚未覆盖 2026-12 扩表的 218 张）
- `docs/10-ER关系图/index.html`：118 表 / 104 条推断关系的交互式 E-R 连线图（分域、全域总览、单表邻居）；尚未包含 2026-12 扩表
- `docs/10-ER关系图/er-by-domain.md`：按域拆分的 Mermaid ER 图；`relationships.csv`：逐条关系清单与证据
- `scripts/menu_v2_upgrade.sql` ~ `menu_v6_rule_center.sql`：幂等菜单迁移脚本
- `scripts/e2e-verify.js`、`scripts/menu-screenshot.js`：端到端校验与菜单截图
- `scripts/DbTool.java`、`scripts/MigrateTool.java`：数据检查与迁移工具

## 已知问题

- `source/mis_backend/src/` 是拆分前的单体副本（607 个 Java 文件），不在 reactor 构建内（根 pom 为 `packaging=pom`，只聚合 `mis-*` 模块）；其中的 `RoleFlowInitializer` 等不会执行，`db/` 脚本也落后于 `mis-web`。实际构建与运行以 `mis-*` 模块和 `mis-web` 资源为准，该目录待清理。
- `source/mis_backend/README.md` 内容已过期（仍写“不做任何登录鉴权”“只做结算经办、不涉及监管”、旧标题 `back_end_mss`），以本文件为准。
- `data.sql` 不含 `sys_user` 种子，早期启动时的用户/岗位播种逻辑已移除；新库首次部署需要手工建用户、员工与岗位。
- `logging.level.com.mss` 指向已不存在的包，SQL 调试日志不生效，应改为 `com.mis`。
- 后端没有 `src/test`；前端没有 lint / test 配置；`front_mis` 同时存在 `package-lock.json` 与 `pnpm-lock.yaml`，需要清掉一个。
- `4101` 报盘报文不带费用明细，由报盘补建的清单项目数为 0，质控只能做金额与基础信息级校验；退费发生在已申报月份时尚未生成“次月冲正”。