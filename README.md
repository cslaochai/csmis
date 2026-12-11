<h1 align="center">CSMIS</h1>

<p align="center">医保结算经办与基金监管平台（局端模拟）</p>

<p align="center">
  <img alt="Java" src="https://img.shields.io/badge/Java-21-orange.svg">
  <img alt="Spring Boot" src="https://img.shields.io/badge/Spring%20Boot-3.2.5-6DB33F.svg">
  <img alt="Vue" src="https://img.shields.io/badge/Vue-3.5-42B883.svg">
  <img alt="MySQL" src="https://img.shields.io/badge/MySQL-8-4479A1.svg">
  <img alt="SM" src="https://img.shields.io/badge/国密-SM2%2FSM3%2FSM4-C8102E.svg">
  <img alt="License" src="https://img.shields.io/badge/License-Private-lightgrey.svg">
</p>

<p align="center">
  <a href="#项目简介">简介</a> ·
  <a href="#功能模块">功能模块</a> ·
  <a href="#技术栈">技术栈</a> ·
  <a href="#系统架构">架构</a> ·
  <a href="#目录结构">目录</a> ·
  <a href="#快速开始">快速开始</a> ·
  <a href="#医保网关">网关</a> ·
  <a href="#文档">文档</a>
</p>

## 项目简介

CSMIS 是医保局端的业务系统，独立部署：独立仓库、独立库 `mss_insurance`、后端 `8090`（context-path `/mss`）、前端 `3100`。

平台管两头：一头是参保人的待遇与钱——参保、备案、实时结算、结算清单、对账、月度拨付、零星报销；另一头是基金监管——规则、疑点、飞行检查、违规追回与信用管理。单病人逐笔收费、库房作业不属于平台职责。

定点机构侧请求经前置机接入，报文按国密信封收发：

```text
前置机（:8091 /mig）── CSSSL-SEC-V1 信封 ──▶ CSMIS（:8090 /mss）
```

| 维度 | 现状 |
|---|---|
| 后端 | 10 个 Maven 模块，600 余个 Java 文件，单进程部署 |
| 前端 | Vue 3 经办与监管端，60 余个 Vue 组件 |
| 数据库 | 308 张表，前缀 `sys_` / `mis_` / `mif_` |
| 接口 | 国标交易网关，覆盖 1xxx～9xxx 主要交易 |

## 功能模块

**结算经办**：参保登记、个人账户、职工与居民待遇、慢特病与长护、转移接续、生育津贴、异地就医备案（审核、到期失效、撤销）；结算单与结算清单的上传、撤回、质控、作废；实时结算与冲正、费用审核与申诉、清算对账、月度结算与年终清算、日拨付与回单、零星报销。

**基金监管**：规则中心（稽核、事前事中、质控、反欺诈四类规则）、疑点与线索工单、飞行检查、违规追回与核销、举报投诉与奖励、信用评价、结算清单质控、药品追溯码、双随机检查、自查自纠、进销存监测、DRG/DIP 支付监管。

**目录与定点**：医保目录与院内对照、限价、目录分表、定点机构与医师、协议考核、集采与价格监测。

**统计与门户**：工作台（今日 KPI、待办、最近结算单）、基金总览、险种与就诊类型分布、机构排名、趋势、监管成效，支持下钻明细。

**系统管理**：用户、角色（菜单授权）、菜单、机构、岗位、人员档案、字典、操作日志、待办中心。

## 技术栈

### 后端

| 技术 | 版本 | 用途 |
|---|---|---|
| Java | 21 | 运行时 |
| Spring Boot | 3.2.5 | Web、事务、配置 |
| MyBatis-Plus | 3.5.6 | ORM、分页、乐观锁 |
| MySQL | 8 | 业务库 |
| Knife4j | 4.4.0 | 接口文档（dev 开启） |
| JWT（jjwt） | 0.12.5 | 登录令牌 |
| BouncyCastle | 1.78.1 | SM2 / SM3 / SM4 国密运算 |

### 前端

| 技术 | 版本 | 用途 |
|---|---|---|
| Vue | 3.5.41 | 前端框架 |
| Vite | 8.2.2 | 构建与开发服务器 |
| Element Plus | 2.14.5 | 中后台组件库 |
| Tailwind CSS | 4.3.3 | 原子化样式 |
| Pinia / Vue Router | 4.0.3 / 5.3.1 | 状态与路由守卫 |
| ECharts | 6.1 | 统计图表 |
| Axios / sm-crypto | 1.7 / 0.3.13 | 请求封装、登录口令加密 |

## 系统架构

接入层负责交易码与报文安全，业务层按域切模块，启动层只有一个可部署单元。

```mermaid
flowchart LR
    MIG["前置机<br/>:8091 /mig"]
    FRONT["经办端 front_mis<br/>:3100"]

    subgraph CSMIS["CSMIS :8090 /mss"]
        AGENT["mis-agent<br/>医保前置 · 国标交易 · 国密信封"]
        SETTLE["mis-ms-settle<br/>结算 / 清单 / 对账 / 拨付"]
        INSURE["mis-ms-insure<br/>参保 / 账户 / 待遇 / 备案"]
        SUP["mis-ms-supervise<br/>规则 / 疑点 / 飞检 / 追回"]
        CAT["mis-ms-catalog<br/>目录 / 对照 / 定点"]
        SYS["mis-ms-sys · mis-ms-stats<br/>平台域与统计"]
    end

    MIG -->|CSSSL-SEC-V1| AGENT
    AGENT --> SETTLE
    AGENT --> INSURE
    FRONT --> SYS
    FRONT --> SETTLE
    FRONT --> SUP
    SETTLE --> CAT
    SETTLE --> SYS
    SUP --> SYS
```

模块命名与 cslk 的 `his-core-*` / `his-ms-*` / `his-web` 对齐：`core-*` 是底座，`ms-*` 是业务域，`agent` 是对外接口层，`web` 是唯一可执行单元。

| 模块 | 领域 | 核心内容 |
|---|---|---|
| `mis-core-common` | 公共底座 | 统一响应、分页、异常、JWT、登录态、MyBatis-Plus 配置 |
| `mis-core-domain` | 跨域共享 | 结算单、票据、目录、参保人等共享实体、Mapper 与结算引擎 |
| `mis-ms-catalog` | 目录与定点 | 医保目录、院内对照、限价、厂商、定点协议、目录分表 |
| `mis-ms-insure` | 参保与待遇 | 参保档案、个人账户、慢特病、转移接续、备案、生育、缴费 |
| `mis-ms-settle` | 结算经办 | 结算单、清单、日拨付、月度结算、对账、零星报销、DRG、政策引擎 |
| `mis-ms-supervise` | 基金监管 | 事前事中、疑点、飞检、追回、举报、信用、知识库、追溯、费用审核、反欺诈 |
| `mis-ms-sys` | 平台域 | 用户、角色、菜单、机构、岗位、人员、字典、日志、待办、鉴权 |
| `mis-ms-stats` | 统计 | 基金总览、趋势、机构排名、监管成效、工作台 |
| `mis-agent` | 对外接口 | 医保前置接入：国标交易编号路由、国密报文信封 |
| `mis-web` | 启动层 | 启动类、`application*.yml`、建表与铺底脚本、证书、可执行打包 |

## 目录结构

```text
csmis/
├── source/
│   ├── mis_backend/                # 10 个 Maven 模块，打包产物 mis-backend.jar
│   │   ├── mis-core-common/        #   统一响应 / 分页 / 异常 / JWT / 登录态
│   │   ├── mis-core-domain/        #   跨域共享实体、Mapper 与结算引擎
│   │   ├── mis-ms-catalog/         #   目录、对照、限价、定点协议
│   │   ├── mis-ms-insure/          #   参保、账户、待遇、备案、生育、缴费
│   │   ├── mis-ms-settle/          #   结算、清单、对账、拨付、报销
│   │   ├── mis-ms-supervise/       #   规则、疑点、飞检、追回、信用、专项监管
│   │   ├── mis-ms-sys/             #   用户、角色、菜单、组织、字典、日志、待办
│   │   ├── mis-ms-stats/           #   基金与监管统计
│   │   ├── mis-agent/              #   医保前置接入与国密信封
│   │   └── mis-web/                #   启动层、配置、db 脚本、证书
│   └── front_mis/                  # Vue 3 经办与监管端（api / views / components / router / stores）
├── docker/                         # Compose、前后端 Dockerfile、nginx
├── docs/                           # 建表 SQL、铺底数据、E-R 图
└── README.md
```

## 快速开始

### 环境要求

| 组件 | 版本 | 说明 |
|---|---|---|
| JDK | 21+ | 后端编译与运行 |
| Maven | 3.9+ | 多模块构建 |
| MySQL | 8.0+ | 业务库，字符集 utf8mb4 |
| Node.js | 20+ | 前端构建 |

### 1. 初始化数据库

启动不自动建表（`spring.sql.init.mode=never`），建表与铺底脚本需手工执行一次：

```bash
mysql -uroot -p -e "CREATE DATABASE IF NOT EXISTS mss_insurance DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;"
mysql -uroot -p mss_insurance < source/mis_backend/mis-web/src/main/resources/db/schema.sql
mysql -uroot -p mss_insurance < source/mis_backend/mis-web/src/main/resources/db/data.sql
```

`schema.sql` 为 308 张表，全部 `CREATE TABLE IF NOT EXISTS`；`data.sql` 用 `INSERT IGNORE` 与 `NOT EXISTS`，可重复执行。

### 2. 启动后端

`application-dev.yml` 不入库。按 `application-pro.yml` 的键位在 `mis-web/src/main/resources/` 下自建一份，填数据库连接、`jwt.secret`、`mis.security.sm2.private-key`（登录口令解密私钥，64 位 hex）、`jinb.crypto.sm4-key`（32 位 hex）。

```bash
cd source/mis_backend
mvn -DskipTests clean package
java -jar mis-web/target/mis-backend.jar
```

- 业务接口：`http://localhost:8090/mss`
- 接口文档：`http://localhost:8090/mss/doc.html`（dev 开启，pro 关闭）

### 3. 启动前端

```bash
cd source/front_mis
npm install
npm run dev          # http://localhost:3100
```

Vite 把 `/mss` 代理到 `http://localhost:8090`，全部走真实接口。门户子路径部署时构建注入 `VITE_BASE=/mss/`、`VITE_API_PREFIX=/mss-api`。

### 4. 演示账号

| 账号 | 口令 | 角色 | 科室 |
|---|---|---|---|
| `admin001` | `123456` | 系统管理员（`MSS_ADMIN`） | 综合管理科 |
| `zr001` | `123456` | 中心主任（`MSS_DIRECTOR`） | 综合管理科 |
| `js001` | `123456` | 结算经办员（`MSS_SETTLE_CLERK`） | 结算经办科 |

口令在浏览器端用 `/auth/publicKey` 下发的 SM2 公钥加密后传输，后端解密再做 BCrypt 比对；角色取员工主岗位，改岗后需重新登录。`data.sql` 播种 28 个账号：内部 24 人（工号小写，覆盖主任、受理、复核、财务、稽核、统计、集采、特病、长护各岗）加 4 个外部账号（`hosp001` 定点医院、`phar001` 定点药店、`unit001` 参保单位、`person001` 参保个人），口令统一 `123456`，完整清单见 `docs/02-铺底数据/01-系统基础/sys_user.sql`。

## 配置说明

生产 profile 从环境变量取真值，最少需要以下几项：

| 变量 | 用途 | 必填 |
|---|---|---|
| `MIS_DB_URL` | JDBC 连接串 | 是 |
| `MIS_DB_USERNAME` / `MIS_DB_PASSWORD` | 数据库账号 | 是 |
| `JWT_SECRET` | 登录令牌签名密钥 | 是 |
| `MSS_SM4_KEY` | 报文 SM4 预共享密钥（32 位 hex） | 国密开启时必填 |
| `MSS_CRYPTO_ENABLED` | 国密开关，`true` 验签解密、`false` 明文透传 | 否，默认 `true` |

政策参数在 `application.yml` 的 `jinb.*` 下：`jinb.policy.*` 供平台侧即时核定，`jinb.audit.*` 供月度审核与质保金。真实凭据只放本地 profile 或环境变量，不入库。

## 医保网关

入口统一为 `/gateway/{交易编号}`，按《定点医药机构接口规范（基线版）》组织：

| 编号段 | 用途 | 代表交易 |
|---|---|---|
| 1xxx | 基础信息与目录 | 1101 人员信息、1201 机构信息、1301-1307 目录下载、1901 字典 |
| 2xxx | 就医与结算 | 2001 待遇检查、2201-2208 门诊过程与结算、2301-2305 住院、2401-2404 出入院、2501-2507 备案、2601 冲正 |
| 3xxx | 机构管理与审核 | 3101-3103 事前事中、3201/3202 对账、3301/3302 目录对照 |
| 4xxx | 信息采集上传 | 4101/4101A 清单上传、4102 撤回、4103 查询、4104 质控、4105 统计 |
| 5xxx / 9xxx | 查询与签到 | 5101/5102、5201-5204、5301/5302、9001 签到 |

报文约定：

- HTTP 恒为 200，业务成败看 `infcode`：`0` 成功、`-1` 业务失败、`1` 已受理但不提供能力。
- 入参兼容业务体直传或前置机 `{"infno":"2201","input":{...}}` 包装，网关统一取 `input` → `data` → 根节点。
- 同一 `tradeNo` 重复上传回原回执；`2208/2305` 对已撤销单据幂等成功。
- 结算、就诊、清单等关键写交易落 `mis_message` 台账。

### 国密报文

`GatewayCryptoFilter` 对 `/gateway/*`（`dayBill` 除外）与 `/insure/person/query` 做「验签 + 解密 → 业务处理 → 签名 + 加密」，由 `jinb.crypto.enabled` 控制，关闭时明文透传。

信封格式 `CSSSL-SEC-V1`：`version`、`encData`（SM4 密文）、`sign`（SM3withSM2）、`certSerial`、`timeStamp`、`certPem`，数字信封模式另带 `keyEnc` 与 `keyAlg=SM2`。校验顺序为时间窗（默认 300s）→ 证书序列号 → 证书链（叶子 → Sub CA → 根 CA）→ 有效期 → SM2 验签 → 解密；任一步失败返回 `code=500` 的 JSON，不抛 HTTP 5xx。证书文件在 `classpath:crypto/`，前置机公钥未配置时回执走 SM4 预共享密钥，配置后改走 SM2 数字信封。

## 鉴权与权限

- 认证由 `AuthFilter` 承担，未引入 Spring Security；白名单为登录、公钥、网关、参保核验、接口文档与 `/error`。
- 其余请求需 `Authorization: Bearer <token>`，令牌为 HS256，claims 含 `userId/username/roleCode/deptId/deptName`，有效期 24h。
- 菜单由 `/auth/menus` 按角色授权树下发，按钮由 `/auth/info` 的权限码配合前端 `v-perm` 控制显隐。
- 写操作异步落 `sys_oper_log`，口令与证件号脱敏。

后端只做认证，没有接口级授权；权限码只控前端显隐，绕过前端仍可调接口。当前定位是内网演示环境，不能直接暴露公网。

## 数据模型

`mis-web/src/main/resources/db/schema.sql` 共 308 张表，全部 InnoDB / utf8mb4：

| 前缀 | 数量 | 范围 |
|---|---|---|
| `sys_` | 46 | 用户、角色、菜单、机构、员工、岗位、字典、参数、日志、待办、流程、CA 证书、单号序列 |
| `mis_` | 176 | 参保与缴费、待遇政策、个人账户、结算与清单、DRG/DIP、会计凭证、拨付与清算、对账、目录与定点 |
| `mif_` | 86 | 稽核规则与命中、案件与文书、飞检、追回、举报、信用、事前事中、反欺诈、清单质控、追溯码、双随机 |

主键自增，金额用 `DECIMAL`；实体与 VO 的 Long 型 id 以字符串输出，避免前端精度丢失。

## 部署

Docker Compose 起两个服务：后端 `8010 → 8090`，前端 `3200 → 80`；MySQL 为宿主机进程，容器经 `host.docker.internal` 访问。

镜像只装运行时，jar 与前端产物先在本机构建再拷入构建上下文：

```bash
# 后端
cd source/mis_backend
mvn -DskipTests clean package
cp mis-web/target/mis-backend.jar ../../docker/backend/

# 前端
cd ../front_mis
npm run build
rm -rf ../../docker/front/dist && cp -r dist ../../docker/front/dist

# 启动
cd ../..
cp docker/.env.example docker/.env      # 填数据库与密钥，.env 不入库
docker compose -f docker/docker-compose.yml up -d --build
```

nginx 把 `/mss/` 原样转发到后端（不剥 context-path），history 路由回落 `index.html`。离线环境叠加 `docker-compose.offline.yml`。

## 文档

| 文档 | 内容 |
|---|---|
| [初始化 DDL](docs/01-初始化DDL/) | 308 张表按 9 个业务域拆分的建表脚本 |
| [数据表清单](docs/01-初始化DDL/00-数据表清单.md) | 逐表台账：表名、说明、来源 |
| [铺底数据](docs/02-铺底数据/) | 46 张表的分表铺底与全量导入脚本（`00_import_all.sql`） |
| [E-R 关系图](docs/10-ER关系图/index.html) | 可离线打开的交互式连线图 |
| [分域 ER 图](docs/10-ER关系图/er-by-domain.md) | Mermaid 分域关系与字段证据 |

## 常见问题

**建表后启动仍报表不存在**
启动不执行 DDL。先在 `mss_insurance` 里手工执行 `schema.sql` 与 `data.sql`。

**用演示账号登不进去**
`data.sql` 已播种账号与主岗位。若仍登不进，先查 `sys_user` 有没有该用户名，再查 `sys_employee_post` 是否存在 `is_primary=1` 的记录——登录按主岗位取角色，缺岗位会直接报“账号未配置岗位”。

**接口文档打不开**
Knife4j 只在 dev 开启，pro profile 关闭。

**清单上传后质控项目数为 0**
`4101` 报盘报文不带费用明细，平台补建的清单项目为空，质控只能校验金额与基础信息。

## 联系与许可

- **作者**：隔壁老柴（Gitea [@laochai](http://192.168.88.132:3000/laochai)、GitHub [@cslaochai](https://github.com/cslaochai)）
- **邮箱**：1043188782@qq.com
- **问题反馈**：优先提交 Issue，内部协作者可通过 Gitea 仓库联系
- **License**：私有项目，保留所有权利