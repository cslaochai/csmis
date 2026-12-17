-- =====================================================================
-- DRG 分组规则库 + 分组结算（医保端自行分组、自行算钱）
-- 背景：4101 结算清单上传后，医保端必须自己跑分组、自己算病组应付，
--       回执把「入组结果 + 病组应付」带回医院；医院侧只做预判，不做结算。
-- 说明：mif_drg_grouper / mif_drg_weight / mif_drg_rate / mif_drg_coefficient /
--       mif_drg_result / mis_drg_settle / mis_list_diag / mis_list_oper / mis_list_item
--       在 db/schema.sql 里已有定义，本文件按 IF NOT EXISTS 补齐到运行库；
--       mif_drg_mdc / mif_drg_adrg / mif_drg_drg / mif_drg_set / mif_drg_ccmcc
--       是本次新增的「分组规则三级目录 + 码集合 + 并发症目录」。
-- =====================================================================

-- ---------- 零、分组器登记 ----------

CREATE TABLE IF NOT EXISTS mif_drg_grouper (
  id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
  grouper_code     VARCHAR(32)  NOT NULL COMMENT '分组器编码',
  grouper_name     VARCHAR(128) DEFAULT NULL COMMENT '分组器名称',
  grouper_version  VARCHAR(32)  DEFAULT NULL COMMENT '版本号',
  drg_standard     VARCHAR(32)  DEFAULT NULL COMMENT '分组标准（CHS-DRG 2.0）',
  rule_source      VARCHAR(16)  DEFAULT NULL COMMENT '规则来源（OFFICIAL-官方 INFERRED-院内推导 LOCAL-本地自建）',
  verified         TINYINT      DEFAULT 0 COMMENT '是否已与官方分组器回归一致（1-是 0-否）',
  effective_date   DATE         DEFAULT NULL COMMENT '启用日期',
  status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-启用 0-停用）',
  PRIMARY KEY (id),
  UNIQUE KEY uk_grouper_code (grouper_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DRG 分组器登记';

-- ---------- 一、分组规则三级目录 ----------

CREATE TABLE IF NOT EXISTS mif_drg_mdc (
  id              BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
  version         VARCHAR(32)  NOT NULL COMMENT '分组方案版本',
  mdc_code        VARCHAR(8)   NOT NULL COMMENT 'MDC 编码',
  mdc_name        VARCHAR(100) DEFAULT NULL COMMENT 'MDC 名称',
  mdc_rule        VARCHAR(2000) DEFAULT NULL COMMENT 'MDC 入组规则原文',
  pre_group_flag  TINYINT      DEFAULT 0 COMMENT '是否先期分组（1-是 0-否）',
  group_step      TINYINT      DEFAULT 5 COMMENT '判定步序（1~4-先期分组 5-普通）',
  sort_no         INT          DEFAULT 0 COMMENT '排序',
  status          TINYINT      DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
  PRIMARY KEY (id),
  UNIQUE KEY uk_mif_mdc (version, mdc_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DRG 分组·MDC 目录';

CREATE TABLE IF NOT EXISTS mif_drg_adrg (
  id          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
  version     VARCHAR(32)  NOT NULL COMMENT '分组方案版本',
  adrg_code   VARCHAR(16)  NOT NULL COMMENT 'ADRG 编码',
  adrg_name   VARCHAR(200) DEFAULT NULL COMMENT 'ADRG 名称',
  mdc_code    VARCHAR(8)   DEFAULT NULL COMMENT '所属 MDC 编码',
  adrg_rule   VARCHAR(2000) DEFAULT NULL COMMENT 'ADRG 入组规则原文',
  sort_no     INT          DEFAULT 0 COMMENT 'MDC 内排序',
  row_kind    TINYINT      DEFAULT 0 COMMENT '行类型（0-正常入组 1-其他手术歧义组 2-未入组占位）',
  status      TINYINT      DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
  PRIMARY KEY (id),
  UNIQUE KEY uk_mif_adrg (version, adrg_code),
  KEY idx_mif_adrg_mdc (version, mdc_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DRG 分组·ADRG 目录';

CREATE TABLE IF NOT EXISTS mif_drg_drg (
  id          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
  version     VARCHAR(32)  NOT NULL COMMENT '分组方案版本',
  drg_code    VARCHAR(32)  NOT NULL COMMENT 'DRG 组编码',
  drg_name    VARCHAR(200) DEFAULT NULL COMMENT 'DRG 组名称',
  mdc_code    VARCHAR(8)   DEFAULT NULL COMMENT 'MDC 编码',
  adrg_code   VARCHAR(16)  DEFAULT NULL COMMENT 'ADRG 编码',
  drg_rule    VARCHAR(2000) DEFAULT NULL COMMENT '细分组规则原文',
  sort_no     INT          DEFAULT 0 COMMENT 'ADRG 内排序',
  row_kind    TINYINT      DEFAULT 0 COMMENT '行类型（0-正常入组 1-歧义组 2-未入组占位）',
  weight      DECIMAL(10,4) DEFAULT NULL COMMENT '权重（统筹区下发值，仅参考快照）',
  status      TINYINT      DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
  PRIMARY KEY (id),
  UNIQUE KEY uk_mif_drg (version, drg_code),
  KEY idx_mif_drg_adrg (version, adrg_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DRG 分组·DRG 细分组目录';

CREATE TABLE IF NOT EXISTS mif_drg_set (
  id          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
  version     VARCHAR(32)  NOT NULL COMMENT '分组方案版本',
  set_code    VARCHAR(24)  NOT NULL COMMENT '集合编号',
  icd_code    VARCHAR(32)  NOT NULL COMMENT 'ICD 编码（已归一：去点大写）',
  icd_name    VARCHAR(200) DEFAULT NULL COMMENT 'ICD 名称',
  set_type    VARCHAR(4)   DEFAULT NULL COMMENT '类型（OP-手术操作 DI-诊断 EX-CC排除组）',
  status      TINYINT      DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
  PRIMARY KEY (id),
  UNIQUE KEY uk_mif_set (version, set_code, icd_code),
  KEY idx_mif_set_code (version, set_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DRG 分组·规则引用码集合';

CREATE TABLE IF NOT EXISTS mif_drg_ccmcc (
  id          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
  version     VARCHAR(32)  NOT NULL COMMENT '分组方案版本',
  icd_code    VARCHAR(32)  NOT NULL COMMENT '诊断编码（已归一）',
  cc_level    VARCHAR(8)   DEFAULT 'CC' COMMENT '级别（MCC-严重并发症合并症 CC-并发症合并症）',
  excl_group  VARCHAR(24)  DEFAULT NULL COMMENT '排除组编号（主诊断落此组时不计本级）',
  status      TINYINT      DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
  PRIMARY KEY (id),
  UNIQUE KEY uk_mif_ccmcc (version, icd_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DRG 分组·并发症合并症目录';

-- ---------- 二、权重 / 费率 / 系数 / 入组结果 ----------

CREATE TABLE IF NOT EXISTS mif_drg_weight (
  id          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
  grouper_id  BIGINT       DEFAULT NULL COMMENT '分组器ID（mif_drg_grouper）',
  drg_code    VARCHAR(16)  NOT NULL COMMENT 'DRG 编码',
  drg_name    VARCHAR(128) DEFAULT NULL COMMENT 'DRG 名称',
  weight      DECIMAL(10,4) DEFAULT 0 COMMENT '权重',
  year        VARCHAR(4)   DEFAULT NULL COMMENT '适用年度',
  PRIMARY KEY (id),
  UNIQUE KEY uk_drgweight (drg_code, year)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DRG 权重（统筹区年度下发）';

CREATE TABLE IF NOT EXISTS mif_drg_rate (
  id              BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
  region          VARCHAR(64)  NOT NULL COMMENT '统筹区',
  year            VARCHAR(4)   NOT NULL COMMENT '年度',
  rate            DECIMAL(12,4) DEFAULT 0 COMMENT '费率（元/权重）',
  total_weight    DECIMAL(14,4) DEFAULT 0 COMMENT '总权重',
  total_fund      DECIMAL(16,2) DEFAULT 0 COMMENT '可分配基金',
  effective_date  DATE         DEFAULT NULL COMMENT '执行日期',
  PRIMARY KEY (id),
  UNIQUE KEY uk_drgrate (region, year)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DRG 费率（统筹区年度）';

CREATE TABLE IF NOT EXISTS mif_drg_coefficient (
  id            BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
  medins_code   VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
  medins_level  VARCHAR(8)   DEFAULT NULL COMMENT '机构等级',
  coefficient   DECIMAL(6,4) DEFAULT 1 COMMENT '调节系数',
  year          VARCHAR(4)   DEFAULT NULL COMMENT '适用年度',
  reason        VARCHAR(255) DEFAULT NULL COMMENT '系数依据',
  PRIMARY KEY (id),
  UNIQUE KEY uk_drgcoef (medins_code, year)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DRG 机构调节系数';

CREATE TABLE IF NOT EXISTS mif_drg_result (
  id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
  case_id          BIGINT       DEFAULT NULL COMMENT '病例ID（mif_drg_case）',
  grouper_id       BIGINT       DEFAULT NULL COMMENT '分组器ID',
  drg_code         VARCHAR(16)  DEFAULT NULL COMMENT '入组编码',
  drg_name         VARCHAR(128) DEFAULT NULL COMMENT '入组名称',
  weight           DECIMAL(10,4) DEFAULT 0 COMMENT '权重',
  rate             DECIMAL(12,4) DEFAULT 0 COMMENT '费率',
  coefficient      DECIMAL(6,4) DEFAULT 1 COMMENT '系数',
  standard_amount  DECIMAL(12,2) DEFAULT 0 COMMENT '支付标准',
  actual_amount    DECIMAL(12,2) DEFAULT 0 COMMENT '实际费用',
  group_time       DATETIME     DEFAULT NULL COMMENT '入组时间',
  PRIMARY KEY (id),
  KEY idx_drgresult_case (case_id),
  KEY idx_drgresult_code (drg_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DRG 入组结果';

-- ---------- 三、DRG 结算单 / 清单明细 ----------

CREATE TABLE IF NOT EXISTS mis_drg_settle (
  id                BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
  settle_no         VARCHAR(32)  NOT NULL COMMENT '结算单号',
  visit_id          BIGINT       DEFAULT NULL COMMENT '就诊ID',
  person_id         BIGINT       DEFAULT NULL COMMENT '参保人ID',
  medins_code       VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
  drg_code          VARCHAR(16)  DEFAULT NULL COMMENT 'DRG 分组编码',
  drg_name          VARCHAR(128) DEFAULT NULL COMMENT 'DRG 名称',
  grouper_version   VARCHAR(32)  DEFAULT NULL COMMENT '分组器版本',
  weight            DECIMAL(10,4) DEFAULT 0 COMMENT '权重',
  rate              DECIMAL(12,4) DEFAULT 0 COMMENT '费率',
  coefficient       DECIMAL(6,4) DEFAULT 1 COMMENT '机构系数',
  standard_amount   DECIMAL(12,2) DEFAULT 0 COMMENT '支付标准',
  actual_amount     DECIMAL(12,2) DEFAULT 0 COMMENT '实际费用',
  pay_amount        DECIMAL(12,2) DEFAULT 0 COMMENT '拨付金额',
  profit_loss       DECIMAL(12,2) DEFAULT 0 COMMENT '盈亏',
  status            VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待入组 1-已入组 2-已结算 3-已调整）',
  rule_note         VARCHAR(500) DEFAULT NULL COMMENT '分组依据说明',
  group_time        DATETIME     DEFAULT NULL COMMENT '入组时间',
  PRIMARY KEY (id),
  UNIQUE KEY uk_drgs_settle (settle_no),
  KEY idx_drgs_medins (medins_code),
  KEY idx_drgs_drg (drg_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DRG 病组结算单';

CREATE TABLE IF NOT EXISTS mis_list_diag (
  id              BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
  list_id         BIGINT       NOT NULL COMMENT '清单ID',
  list_no         VARCHAR(32)  DEFAULT NULL COMMENT '清单编号',
  diag_type       VARCHAR(8)   DEFAULT '1' COMMENT '诊断类型（1-主诊断 2-次诊断 3-院内感染 4-并发症）',
  diag_code       VARCHAR(32)  DEFAULT NULL COMMENT 'ICD-10 编码',
  diag_name       VARCHAR(128) DEFAULT NULL COMMENT '诊断名称',
  admit_condition VARCHAR(8)   DEFAULT NULL COMMENT '入院病情（1-有 2-临床未确定 3-情况不明 4-无）',
  PRIMARY KEY (id),
  KEY idx_ldiag_list (list_id),
  KEY idx_ldiag_code (diag_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算清单·诊断';

CREATE TABLE IF NOT EXISTS mis_list_oper (
  id         BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
  list_id    BIGINT       NOT NULL COMMENT '清单ID',
  list_no    VARCHAR(32)  DEFAULT NULL COMMENT '清单编号',
  oper_seq   INT          DEFAULT 1 COMMENT '手术序号（1-主手术）',
  oper_code  VARCHAR(32)  DEFAULT NULL COMMENT 'ICD-9-CM-3 编码',
  oper_name  VARCHAR(128) DEFAULT NULL COMMENT '手术操作名称',
  oper_date  DATE         DEFAULT NULL COMMENT '手术日期',
  oper_level VARCHAR(8)   DEFAULT NULL COMMENT '手术级别',
  surgeon    VARCHAR(64)  DEFAULT NULL COMMENT '主刀医师',
  anesthesia VARCHAR(32)  DEFAULT NULL COMMENT '麻醉方式',
  PRIMARY KEY (id),
  KEY idx_loper_list (list_id),
  KEY idx_loper_code (oper_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算清单·手术操作';

CREATE TABLE IF NOT EXISTS mis_list_item (
  id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
  list_id          BIGINT       NOT NULL COMMENT '清单ID（mis_settle_list）',
  list_no          VARCHAR(32)  DEFAULT NULL COMMENT '清单编号',
  item_seq         INT          DEFAULT 1 COMMENT '清单内序号',
  item_type        VARCHAR(8)   DEFAULT NULL COMMENT '项目类型（1-药品 2-诊疗 3-耗材 4-检查 5-检验 6-手术 7-护理 8-床位）',
  item_code        VARCHAR(32)  DEFAULT NULL COMMENT '医保项目编码',
  item_name        VARCHAR(128) DEFAULT NULL COMMENT '项目名称',
  his_code         VARCHAR(32)  DEFAULT NULL COMMENT '院内项目编码',
  spec             VARCHAR(64)  DEFAULT NULL COMMENT '规格',
  unit             VARCHAR(16)  DEFAULT NULL COMMENT '单位',
  quantity         DECIMAL(12,2) DEFAULT 0 COMMENT '数量',
  unit_price       DECIMAL(12,4) DEFAULT 0 COMMENT '单价',
  amount           DECIMAL(12,2) DEFAULT 0 COMMENT '金额',
  self_ratio       DECIMAL(6,4) DEFAULT 0 COMMENT '自付比例',
  self_amount      DECIMAL(12,2) DEFAULT 0 COMMENT '自付金额',
  insurance_amount DECIMAL(12,2) DEFAULT 0 COMMENT '医保支付金额',
  pay_class        VARCHAR(8)   DEFAULT NULL COMMENT '支付类别（甲/乙/丙）',
  use_date         DATE         DEFAULT NULL COMMENT '使用日期',
  doctor           VARCHAR(64)  DEFAULT NULL COMMENT '开单医师',
  trace_code       VARCHAR(64)  DEFAULT NULL COMMENT '追溯码',
  PRIMARY KEY (id),
  KEY idx_litem_list (list_id),
  KEY idx_litem_code (item_code),
  KEY idx_litem_type (item_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算清单·费用明细';