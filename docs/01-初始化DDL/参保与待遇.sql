-- =====================================================================
-- csmis 初始化 DDL · 参保与待遇
-- 范围：参保人 · 缴费 · 备案 · 慢特病 · 转移 · 生育
-- 库：mss_insurance    表数：19
-- 说明：参保人主档、单位与缴费、异地备案、慢特病认定、转移接续、个人账户、救助与生育待遇。
-- 口径：MySQL 8.0 / InnoDB / utf8mb4；CREATE TABLE IF NOT EXISTS，无 DROP、无数据、无外键。
-- 来源：source/mis_backend/mis-web/src/main/resources/db/schema.sql
-- =====================================================================

-- ---------------------------------------------------------------------
-- mis_insured_person  参保人（医保侧参保库）
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_insured_person (
    id               BIGINT       NOT NULL COMMENT '主键',
    person_no        VARCHAR(32)  DEFAULT NULL COMMENT '人员编号（医保业务编码）',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    insurance_no     VARCHAR(64)  DEFAULT NULL COMMENT '医保卡号/医保电子凭证号',
    name             VARCHAR(64)  DEFAULT NULL COMMENT '姓名',
    gender           VARCHAR(8)   DEFAULT NULL COMMENT '性别（1-男 2-女 9-未知）',
    birth_date       DATE         DEFAULT NULL COMMENT '出生日期',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '险种（2-城镇职工医保 3-城乡居民医保）',
    person_type      VARCHAR(8)   DEFAULT NULL COMMENT '人员类别（11-在职职工 12-退休人员 13-灵活就业 31-居民成年 32-居民学生 33-居民儿童）',
    person_status    INT          DEFAULT 1 COMMENT '参保状态（1-正常参保 0-停保）',
    status_remark    VARCHAR(255) DEFAULT NULL COMMENT '停保/恢复原因留痕',
    insured_date     DATE         DEFAULT NULL COMMENT '首次参保日期',
    unit_name        VARCHAR(128) DEFAULT NULL COMMENT '参保单位/学校/社区',
    pay_base         DECIMAL(12,2) DEFAULT 0 COMMENT '缴费基数',
    pay_months       INT          DEFAULT 0 COMMENT '累计缴费月数',
    treat_status     INT          DEFAULT 1 COMMENT '待遇享受状态（1-正常享受 0-暂停享受）',
    phone            VARCHAR(32)  DEFAULT NULL COMMENT '联系电话',
    address          VARCHAR(255) DEFAULT NULL COMMENT '联系地址',
    account_balance  DECIMAL(12,2) DEFAULT 0 COMMENT '个人账户余额',
    region           VARCHAR(64)  DEFAULT '长沙市' COMMENT '参保地',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_person_idcard (id_card),
    KEY idx_person_no (person_no),
    KEY idx_person_update (update_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='参保人（医保侧参保库）';

-- ---------------------------------------------------------------------
-- mis_insure_group  参保单位
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_insure_group (
    id                  BIGINT       NOT NULL COMMENT '主键',
    group_code          VARCHAR(64) NOT NULL  COMMENT '单位编码',
    group_name          VARCHAR(128) NOT NULL  COMMENT '单位名称',
    group_type          TINYINT     DEFAULT 1 COMMENT '类型（1-机关事业 2-企业 3-个体户 4-居民）',
    social_credit_code  VARCHAR(64) DEFAULT NULL COMMENT '统一社会信用代码',
    contact_name        VARCHAR(64) DEFAULT NULL COMMENT '联系人',
    contact_phone       VARCHAR(32) DEFAULT NULL COMMENT '联系电话',
    region              VARCHAR(64) DEFAULT NULL COMMENT '所属统筹区',
    insured_count       INT         DEFAULT 0 COMMENT '参保人数',
    status              TINYINT     DEFAULT 1 COMMENT '状态（1-正常 2-停保 3-注销）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_insure_group_code (group_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='参保单位';

-- ---------------------------------------------------------------------
-- mis_insure_pay_record  参保缴费记录
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_insure_pay_record (
    id              BIGINT       NOT NULL COMMENT '主键',
    person_id       BIGINT      DEFAULT NULL COMMENT '参保人ID',
    id_card         VARCHAR(32) NOT NULL  COMMENT '身份证号',
    person_name     VARCHAR(64) DEFAULT NULL COMMENT '参保人姓名',
    group_code      VARCHAR(64) DEFAULT NULL COMMENT '参保单位编码',
    pay_year        VARCHAR(16) DEFAULT NULL COMMENT '缴费年度（yyyy）',
    pay_month       VARCHAR(8)  DEFAULT NULL COMMENT '缴费月份（yyyy-MM）',
    pay_level_code  VARCHAR(32) DEFAULT NULL COMMENT '缴费档次编码',
    pay_base        DECIMAL(14,2) DEFAULT 0 COMMENT '缴费基数',
    pay_amount      DECIMAL(14,2) DEFAULT 0 COMMENT '缴费金额',
    account_amount  DECIMAL(14,2) DEFAULT 0 COMMENT '划入个人账户金额',
    pay_type        TINYINT     DEFAULT 1 COMMENT '类型（1-单位缴 2-个人缴 3-财政补助 4-补缴）',
    pay_status      TINYINT     DEFAULT 1 COMMENT '状态（1-已到账 2-待到账 3-已退费）',
    pay_time        DATETIME    DEFAULT NULL COMMENT '到账时间',
    source_no       VARCHAR(64) DEFAULT NULL COMMENT '来源单号',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_pay_record_idcard (id_card),
    KEY idx_pay_record_month (pay_month)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='参保缴费记录';

-- ---------------------------------------------------------------------
-- mis_insure_change  参保关系变更历史
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_insure_change (
    id              BIGINT       NOT NULL COMMENT '主键',
    id_card         VARCHAR(32) NOT NULL  COMMENT '身份证号',
    person_name     VARCHAR(64) DEFAULT NULL COMMENT '参保人姓名',
    change_type     VARCHAR(32) NOT NULL  COMMENT '变更类型（参保/停保/恢复/终止/转移/信息变更）',
    before_value    VARCHAR(500) DEFAULT NULL COMMENT '变更前值',
    after_value     VARCHAR(500) DEFAULT NULL COMMENT '变更后值',
    change_reason   VARCHAR(255) DEFAULT NULL COMMENT '变更原因',
    effective_date  DATE        DEFAULT NULL COMMENT '生效日期',
    operator        VARCHAR(64) DEFAULT NULL COMMENT '经办人',
    oper_time       DATETIME    DEFAULT NULL COMMENT '经办时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_insure_change_idcard (id_card)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='参保关系变更历史';

-- ---------------------------------------------------------------------
-- mis_transfer  医保关系转移接续
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_transfer (
    id             BIGINT       NOT NULL COMMENT '主键',
    transfer_no    VARCHAR(64)  NOT NULL COMMENT '转移单号',
    person_name    VARCHAR(64)  NOT NULL COMMENT '参保人姓名',
    id_card        VARCHAR(32)  NOT NULL COMMENT '身份证号',
    insurance_no   VARCHAR(64)  DEFAULT NULL COMMENT '医保卡号',
    transfer_type  INT          DEFAULT 1 COMMENT '转移类型（1-省内转移 2-跨省转移 3-转出 4-转入）',
    from_region    VARCHAR(64)  DEFAULT NULL COMMENT '转出统筹区',
    to_region      VARCHAR(64)  DEFAULT NULL COMMENT '转入统筹区',
    apply_date     DATE         DEFAULT NULL COMMENT '申请日期',
    status         INT          DEFAULT 1 COMMENT '状态（1-待受理 2-已受理 3-已转出 4-已转入 5-已完成）',
    pay_years      DECIMAL(6,1) DEFAULT 0 COMMENT '累计缴费年限（核定）',
    fund_balance   DECIMAL(12,2) DEFAULT 0 COMMENT '结转个人账户余额',
    transfer_time  DATETIME     DEFAULT NULL COMMENT '转移完成时间',
    handler        VARCHAR(64)  DEFAULT NULL COMMENT '经办人',
    handle_opinion VARCHAR(500) DEFAULT NULL COMMENT '经办意见',
    remark         VARCHAR(500) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_transfer_no (transfer_no),
    KEY idx_transfer_idcard (id_card),
    KEY idx_transfer_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='医保关系转移接续';

-- ---------------------------------------------------------------------
-- mis_account_txn  个人账户流水
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_account_txn (
    id             BIGINT       NOT NULL COMMENT '主键',
    txn_no         VARCHAR(64)  NOT NULL COMMENT '流水号',
    id_card        VARCHAR(32)  NOT NULL COMMENT '身份证号',
    person_name    VARCHAR(64)  DEFAULT NULL COMMENT '参保人姓名',
    txn_type       INT          NOT NULL COMMENT '交易类型（1-划入 2-结算划扣 3-一次性支取 4-转移出 5-转移入 6-清退 7-退保冲回）',
    amount         DECIMAL(12,2) DEFAULT 0 COMMENT '发生金额（支取为负）',
    balance_after  DECIMAL(12,2) DEFAULT 0 COMMENT '交易后余额',
    txn_time       DATETIME     DEFAULT NULL COMMENT '交易时间',
    reason         VARCHAR(255) DEFAULT NULL COMMENT '事由',
    ref_no         VARCHAR(64)  DEFAULT NULL COMMENT '关联单号',
    status         INT          DEFAULT 1 COMMENT '状态（1-正常 2-已冻结）',
    remark         VARCHAR(255) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_account_txn_no (txn_no),
    KEY idx_account_txn_idcard (id_card),
    KEY idx_account_txn_type (txn_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='个人账户流水';

-- ---------------------------------------------------------------------
-- mis_chronic  门诊慢特病待遇认定
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_chronic (
    id             BIGINT       NOT NULL COMMENT '主键',
    record_no      VARCHAR(64)  NOT NULL COMMENT '认定单号',
    person_name    VARCHAR(64)  NOT NULL COMMENT '参保人姓名',
    id_card        VARCHAR(32)  NOT NULL COMMENT '身份证号',
    insurance_no   VARCHAR(64)  DEFAULT NULL COMMENT '医保卡号',
    disease_code   VARCHAR(64)  DEFAULT NULL COMMENT '病种编码',
    disease_name   VARCHAR(128) NOT NULL COMMENT '病种名称',
    disease_level  INT          DEFAULT 2 COMMENT '待遇类别（1-门诊特殊病种 2-门诊慢特病）',
    apply_date     DATE         DEFAULT NULL COMMENT '申请日期',
    doctor         VARCHAR(64)  DEFAULT NULL COMMENT '申请医师',
    hospital       VARCHAR(128) DEFAULT NULL COMMENT '定点医疗机构',
    status         INT          DEFAULT 1 COMMENT '状态（1-待审核 2-已认定 3-不通过 4-已复审）',
    valid_from     DATE         DEFAULT NULL COMMENT '待遇有效期起',
    valid_to       DATE         DEFAULT NULL COMMENT '待遇有效期止',
    reviewer       VARCHAR(64)  DEFAULT NULL COMMENT '审核人',
    review_opinion VARCHAR(500) DEFAULT NULL COMMENT '审核意见',
    review_time    DATETIME     DEFAULT NULL COMMENT '审核时间',
    remark         VARCHAR(500) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_chronic_record_no (record_no),
    KEY idx_chronic_idcard (id_card),
    KEY idx_chronic_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='门诊慢特病待遇认定';

-- ---------------------------------------------------------------------
-- mis_filing  异地就医备案
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_filing (
    id               BIGINT       NOT NULL COMMENT '主键',
    name             VARCHAR(64)  DEFAULT NULL COMMENT '姓名',
    id_card_mask     VARCHAR(32)  DEFAULT NULL COMMENT '脱敏身份证号',
    certno           VARCHAR(32)  DEFAULT NULL COMMENT '证件号码（备案核对主键，同名不同人不串案）',
    insurance_area   VARCHAR(64)  DEFAULT NULL COMMENT '参保地（中文，展示/HIS 报文用）',
    insurance_area_code VARCHAR(32) DEFAULT NULL COMMENT '参保地行政区划代码（sys_area.area_code）',
    hospital         VARCHAR(128) DEFAULT NULL COMMENT '就医医院（名称，展示用）',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '异地定点医疗机构编码（mis_agreement.medins_code）',
    reason           VARCHAR(32)  DEFAULT NULL COMMENT '备案原因（中文，HIS 2201 filing_type 用）',
    reason_code      VARCHAR(8)   DEFAULT NULL COMMENT '备案原因码值（字典 mis_filing_reason）',
    from_area        VARCHAR(64)  DEFAULT NULL COMMENT '就医地（中文）',
    to_area_code     VARCHAR(32)  DEFAULT NULL COMMENT '就医地行政区划代码（sys_area.area_code）',
    valid_start      DATE         DEFAULT NULL COMMENT '生效日',
    valid_end        DATE         DEFAULT NULL COMMENT '失效日',
    status           TINYINT      NOT NULL DEFAULT 0 COMMENT '状态（0-审核中 1-已备案 2-已失效 3-已撤销 4-已驳回，字典 mis_filing_status）',
    apply_time       DATE         DEFAULT NULL COMMENT '申请日期',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_filing_status (status),
    KEY idx_filing_area (insurance_area_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='异地就医备案';

-- ---------------------------------------------------------------------
-- mis_insure_residence  长期居住备案证明
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_insure_residence (
    id              BIGINT       NOT NULL COMMENT '主键',
    id_card         VARCHAR(32) NOT NULL  COMMENT '身份证号',
    person_name     VARCHAR(64) DEFAULT NULL COMMENT '参保人姓名',
    residence_area  VARCHAR(64) DEFAULT NULL COMMENT '居住地',
    residence_type  VARCHAR(32) DEFAULT NULL COMMENT '类型（1-户籍 2-长期居住 3-工作居住）',
    valid_start     DATE        DEFAULT NULL COMMENT '有效期起',
    valid_end       DATE        DEFAULT NULL COMMENT '有效期止',
    cert_no         VARCHAR(64) DEFAULT NULL COMMENT '证明编号',
    status          TINYINT     DEFAULT 0 COMMENT '状态（0-待审核 1-已备案 2-已失效 3-已驳回）',
    reviewer        VARCHAR(64) DEFAULT NULL COMMENT '审核人',
    review_opinion  VARCHAR(500) DEFAULT NULL COMMENT '审核意见',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_residence_idcard (id_card)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='长期居住备案证明';

-- ---------------------------------------------------------------------
-- mis_insure_retire  退休人员认定
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_insure_retire (
    id              BIGINT       NOT NULL COMMENT '主键',
    id_card         VARCHAR(32) NOT NULL  COMMENT '身份证号',
    person_name     VARCHAR(64) DEFAULT NULL COMMENT '姓名',
    retire_date     DATE        DEFAULT NULL COMMENT '退休日期',
    retire_type     VARCHAR(32) DEFAULT NULL COMMENT '类型（1-职工退休 2-居民养老 3-特殊工种）',
    pay_years       DECIMAL(6,1) DEFAULT 0 COMMENT '累计缴费年限',
    status          TINYINT     DEFAULT 0 COMMENT '状态（0-待审核 1-已认定 2-不通过）',
    reviewer        VARCHAR(64) DEFAULT NULL COMMENT '审核人',
    review_opinion  VARCHAR(500) DEFAULT NULL COMMENT '审核意见',
    review_time     DATETIME    DEFAULT NULL COMMENT '审核时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_retire_idcard (id_card)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='退休人员认定';

-- ---------------------------------------------------------------------
-- mis_pay_level  缴费档次
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_pay_level (
    id               BIGINT       NOT NULL COMMENT '主键',
    level_code       VARCHAR(32) NOT NULL  COMMENT '档次编码',
    level_name       VARCHAR(64) NOT NULL  COMMENT '档次名称',
    insurance_type   VARCHAR(32) DEFAULT NULL COMMENT '适用险种',
    pay_base         DECIMAL(14,2) DEFAULT 0 COMMENT '缴费基数',
    pay_amount       DECIMAL(14,2) DEFAULT 0 COMMENT '缴费金额',
    account_ratio    DECIMAL(6,4) DEFAULT 0 COMMENT '个人账户划入比例',
    benefit_level    VARCHAR(32) DEFAULT NULL COMMENT '对应待遇档级',
    effective_start  DATE        DEFAULT NULL COMMENT '生效起',
    effective_end    DATE        DEFAULT NULL COMMENT '生效止',
    status           TINYINT     DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_pay_level_code (level_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='缴费档次';

-- ---------------------------------------------------------------------
-- mis_pay_base  缴费基数申报
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_pay_base (
    id              BIGINT       NOT NULL COMMENT '主键',
    group_code      VARCHAR(64) NOT NULL  COMMENT '单位编码',
    group_name      VARCHAR(128) DEFAULT NULL COMMENT '单位名称',
    pay_year        VARCHAR(16) NOT NULL  COMMENT '申报年度',
    declare_base    DECIMAL(16,2) DEFAULT 0 COMMENT '申报基数合计',
    person_count    INT         DEFAULT 0 COMMENT '申报人数',
    declare_amount  DECIMAL(16,2) DEFAULT 0 COMMENT '应缴金额',
    status          TINYINT     DEFAULT 0 COMMENT '状态（0-待申报 1-已申报 2-已审核 3-已缴费）',
    declare_time    DATETIME    DEFAULT NULL COMMENT '申报时间',
    reviewer        VARCHAR(64) DEFAULT NULL COMMENT '审核人',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_pay_base_group (group_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='缴费基数申报';

-- ---------------------------------------------------------------------
-- mis_benefit_config  待遇政策配置
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_benefit_config (
    id                BIGINT       NOT NULL COMMENT '主键',
    config_code       VARCHAR(64) NOT NULL  COMMENT '配置编码',
    config_name       VARCHAR(128) NOT NULL  COMMENT '配置名称',
    insurance_type    VARCHAR(32) DEFAULT NULL COMMENT '适用险种',
    encounter_type    VARCHAR(32) DEFAULT NULL COMMENT '适用就诊类型（门诊/住院）',
    deductible        DECIMAL(12,2) DEFAULT 0 COMMENT '起付线',
    deductible_level  VARCHAR(32) DEFAULT NULL COMMENT '起付线档级（按年度/住院次数）',
    cap_amount        DECIMAL(14,2) DEFAULT 0 COMMENT '封顶线',
    pay_ratio         DECIMAL(6,4) DEFAULT 0 COMMENT '报销比例',
    account_ratio     DECIMAL(6,4) DEFAULT 0 COMMENT '个人账户划入/支付比例',
    effective_start   DATE        DEFAULT NULL COMMENT '生效起',
    effective_end     DATE        DEFAULT NULL COMMENT '生效止',
    status            TINYINT     DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_benefit_config_code (config_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='待遇政策配置';

-- ---------------------------------------------------------------------
-- mis_disease_catalog  病种目录
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_disease_catalog (
    id             BIGINT       NOT NULL COMMENT '主键',
    disease_code   VARCHAR(32) NOT NULL  COMMENT '病种编码',
    disease_name   VARCHAR(128) NOT NULL  COMMENT '病种名称',
    icd_code       VARCHAR(32) DEFAULT NULL COMMENT '对应ICD编码',
    disease_level  TINYINT     DEFAULT 2 COMMENT '类别（1-门诊特殊病种 2-门诊慢特病 3-住院病组）',
    pay_ratio      DECIMAL(6,4) DEFAULT 0 COMMENT '支付比例',
    deductible     DECIMAL(12,2) DEFAULT 0 COMMENT '起付线',
    cap_amount     DECIMAL(14,2) DEFAULT 0 COMMENT '封顶线',
    limit_days     INT         DEFAULT 0 COMMENT '年度支付限额天数',
    status         TINYINT     DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_disease_catalog_code (disease_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='病种目录';

-- ---------------------------------------------------------------------
-- mis_special_drug  特殊/双通道药品目录
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_special_drug (
    id            BIGINT       NOT NULL COMMENT '主键',
    drug_code     VARCHAR(64) NOT NULL  COMMENT '药品编码',
    drug_name     VARCHAR(128) NOT NULL  COMMENT '药品名称',
    spec          VARCHAR(128) DEFAULT NULL COMMENT '规格',
    dual_channel  TINYINT     DEFAULT 0 COMMENT '是否双通道（0-否 1-是）',
    pay_source    VARCHAR(32) DEFAULT NULL COMMENT '支付渠道（1-统筹 2-个账 3-民政 4-慈善）',
    max_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '年度最高支付限额',
    status        TINYINT     DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_special_drug_code (drug_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='特殊/双通道药品目录';

-- ---------------------------------------------------------------------
-- mis_aid_person  医疗救助对象
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_aid_person (
    id            BIGINT       NOT NULL COMMENT '主键',
    id_card       VARCHAR(32) NOT NULL  COMMENT '身份证号',
    person_name   VARCHAR(64) DEFAULT NULL COMMENT '姓名',
    aid_type      TINYINT     DEFAULT 1 COMMENT '救助类型（1-低保 2-特困 3-低保边缘 4-临时救助）',
    aid_level     VARCHAR(32) DEFAULT NULL COMMENT '救助档次',
    deduct_ratio  DECIMAL(6,4) DEFAULT 0 COMMENT '资助比例',
    start_date    DATE        DEFAULT NULL COMMENT '救助起',
    end_date      DATE        DEFAULT NULL COMMENT '救助止',
    status        TINYINT     DEFAULT 1 COMMENT '状态（1-有效 0-失效）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_aid_person_idcard (id_card)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='医疗救助对象';

-- ---------------------------------------------------------------------
-- mis_aid_claim  医疗救助报销
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_aid_claim (
    id             BIGINT       NOT NULL COMMENT '主键',
    claim_no       VARCHAR(64) NOT NULL  COMMENT '报销单号',
    id_card        VARCHAR(32) NOT NULL  COMMENT '身份证号',
    person_name    VARCHAR(64) DEFAULT NULL COMMENT '姓名',
    aid_type       TINYINT     DEFAULT 1 COMMENT '救助类型',
    total_amount   DECIMAL(14,2) DEFAULT 0 COMMENT '医疗费用总额',
    insurance_pay  DECIMAL(14,2) DEFAULT 0 COMMENT '医保支付金额',
    aid_amount     DECIMAL(14,2) DEFAULT 0 COMMENT '救助金额',
    self_pay       DECIMAL(14,2) DEFAULT 0 COMMENT '个人自付',
    claim_date     DATE        DEFAULT NULL COMMENT '申请日期',
    status         TINYINT     DEFAULT 0 COMMENT '状态（0-待审核 1-已审核 2-已支付 3-已驳回）',
    reviewer       VARCHAR(64) DEFAULT NULL COMMENT '审核人',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_aid_claim_idcard (id_card)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='医疗救助报销';

-- ---------------------------------------------------------------------
-- mis_maternity_claim  生育待遇申报
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_maternity_claim (
    id              BIGINT       NOT NULL COMMENT '主键',
    claim_no        VARCHAR(64) NOT NULL  COMMENT '申报单号',
    id_card         VARCHAR(32) NOT NULL  COMMENT '身份证号',
    person_name     VARCHAR(64) DEFAULT NULL COMMENT '姓名',
    delivery_date   DATE        DEFAULT NULL COMMENT '分娩日期',
    delivery_type   TINYINT     DEFAULT 1 COMMENT '类型（1-顺产 2-剖宫产 3-难产）',
    baby_count      INT         DEFAULT 1 COMMENT '新生儿数量',
    apply_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '申报金额',
    pay_amount      DECIMAL(14,2) DEFAULT 0 COMMENT '核准支付金额',
    status          TINYINT     DEFAULT 0 COMMENT '状态（0-待审核 1-已核准 2-已支付 3-已驳回）',
    reviewer        VARCHAR(64) DEFAULT NULL COMMENT '审核人',
    review_opinion  VARCHAR(500) DEFAULT NULL COMMENT '审核意见',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_maternity_claim_idcard (id_card)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='生育待遇申报';

-- ---------------------------------------------------------------------
-- mis_maternity_settle  生育待遇核准结算
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_maternity_settle (
    id             BIGINT       NOT NULL COMMENT '主键',
    claim_no       VARCHAR(64) NOT NULL  COMMENT '申报单号',
    pay_date       DATE        DEFAULT NULL COMMENT '支付日期',
    pay_amount     DECIMAL(14,2) DEFAULT 0 COMMENT '支付金额',
    pay_source     VARCHAR(32) DEFAULT NULL COMMENT '资金来源',
    bank_account   VARCHAR(64) DEFAULT NULL COMMENT '银行账号',
    settle_status  TINYINT     DEFAULT 0 COMMENT '结算状态（0-待结算 1-已结算）',
    settle_time    DATETIME    DEFAULT NULL COMMENT '结算时间',
    operator       VARCHAR(64) DEFAULT NULL COMMENT '经办人',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_maternity_settle_claim (claim_no)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='生育待遇核准结算';

-- ==================== 扩展：参保登记与缴费征缴 ====================

CREATE TABLE IF NOT EXISTS mis_insure_apply (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    apply_no         VARCHAR(32)  NOT NULL COMMENT '申请单号',
    apply_type       VARCHAR(8)   NOT NULL COMMENT '申请类型（1-新参保 2-续保 3-停保 4-恢复 5-终止 6-信息变更）',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    id_card          VARCHAR(32)  NOT NULL COMMENT '身份证号',
    name             VARCHAR(64)  DEFAULT NULL COMMENT '姓名',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '险种（2-城镇职工 3-城乡居民）',
    group_id         BIGINT       DEFAULT NULL COMMENT '参保单位ID',
    region           VARCHAR(64)  DEFAULT '长沙市' COMMENT '参保地',
    apply_channel    VARCHAR(8)   DEFAULT '1' COMMENT '申请渠道（1-窗口 2-网办 3-单位代办 4-批量导入）',
    apply_time       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '申请时间',
    status           VARCHAR(16)  DEFAULT '待受理' COMMENT '状态（待受理/审核中/已办结/已退回）',
    audit_by         VARCHAR(64)  DEFAULT NULL COMMENT '审核人',
    audit_time       DATETIME     DEFAULT NULL COMMENT '审核时间',
    audit_opinion    VARCHAR(255) DEFAULT NULL COMMENT '审核意见',
    effective_date   DATE         DEFAULT NULL COMMENT '待遇生效日期',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    remark        VARCHAR(255) DEFAULT NULL COMMENT '备注',
    PRIMARY KEY (id),
    UNIQUE KEY uk_apply_no (apply_no),
    KEY idx_apply_person (person_id),
    KEY idx_apply_idcard (id_card),
    KEY idx_apply_status (status, apply_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='参保登记申请';

CREATE TABLE IF NOT EXISTS mis_insure_apply_material (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    apply_id         BIGINT       NOT NULL COMMENT '申请ID',
    material_type    VARCHAR(8)   NOT NULL COMMENT '材料类型（1-身份证 2-户口簿 3-劳动合同 4-居住证 5-单位证明 9-其他）',
    material_name    VARCHAR(128) DEFAULT NULL COMMENT '材料名称',
    file_id          BIGINT       DEFAULT NULL COMMENT '附件ID（sys_attachment）',
    verify_status    VARCHAR(8)   DEFAULT '0' COMMENT '核验状态（0-待核验 1-已核验 2-核验不通过）',
    verify_by        VARCHAR(64)  DEFAULT NULL COMMENT '核验人',
    verify_time      DATETIME     DEFAULT NULL COMMENT '核验时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_material_apply (apply_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='参保申请材料';

CREATE TABLE IF NOT EXISTS mis_insure_audit (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    biz_type         VARCHAR(16)  NOT NULL COMMENT '业务类型（INSURE_APPLY/CHRONIC_APPLY/AID_APPLY/TRANSFER）',
    biz_id           BIGINT       NOT NULL COMMENT '业务单据ID',
    node_no          INT          DEFAULT 1 COMMENT '审核环节序号',
    node_name        VARCHAR(64)  DEFAULT NULL COMMENT '环节名称（受理/初审/复核/审批）',
    action           VARCHAR(16)  DEFAULT NULL COMMENT '处理动作（提交/通过/退回/作废）',
    opinion          VARCHAR(500) DEFAULT NULL COMMENT '处理意见',
    operator         VARCHAR(64)  DEFAULT NULL COMMENT '处理人',
    operator_id      BIGINT       DEFAULT NULL COMMENT '处理人ID',
    operate_time     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '处理时间',
    cost_seconds     INT          DEFAULT NULL COMMENT '耗时（秒）',
    PRIMARY KEY (id),
    KEY idx_audit_biz (biz_type, biz_id),
    KEY idx_audit_time (operate_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='参保业务审核轨迹';

CREATE TABLE IF NOT EXISTS mis_group_change (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    change_no        VARCHAR(32)  NOT NULL COMMENT '变更单号',
    group_id         BIGINT       NOT NULL COMMENT '参保单位ID',
    change_type      VARCHAR(8)   NOT NULL COMMENT '变更类型（1-单位名称 2-统一社会信用代码 3-法人 4-缴费比例 5-注销）',
    before_value     VARCHAR(255) DEFAULT NULL COMMENT '变更前',
    after_value      VARCHAR(255) DEFAULT NULL COMMENT '变更后',
    effective_date   DATE         DEFAULT NULL COMMENT '生效日期',
    status           VARCHAR(16)  DEFAULT '待审核' COMMENT '状态（待审核/已生效/已作废）',
    audit_by         VARCHAR(64)  DEFAULT NULL COMMENT '审核人',
    audit_time       DATETIME     DEFAULT NULL COMMENT '审核时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    remark        VARCHAR(255) DEFAULT NULL COMMENT '备注',
    PRIMARY KEY (id),
    UNIQUE KEY uk_change_no (change_no),
    KEY idx_change_group (group_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='参保单位变更登记';

CREATE TABLE IF NOT EXISTS mis_group_member (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    group_id         BIGINT       NOT NULL COMMENT '参保单位ID',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    id_card          VARCHAR(32)  NOT NULL COMMENT '身份证号',
    name             VARCHAR(64)  DEFAULT NULL COMMENT '姓名',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '险种',
    join_date        DATE         DEFAULT NULL COMMENT '参保加入日期',
    quit_date        DATE         DEFAULT NULL COMMENT '减员日期',
    member_status    VARCHAR(8)   DEFAULT '1' COMMENT '在册状态（1-在册 0-已减员）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_group_person (group_id, id_card),
    KEY idx_member_person (person_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='单位参保人员名册';

CREATE TABLE IF NOT EXISTS mis_pay_verify (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    verify_no        VARCHAR(32)  NOT NULL COMMENT '核定单号',
    group_id         BIGINT       DEFAULT NULL COMMENT '参保单位ID',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID（个人参保时）',
    insurance_type   VARCHAR(16)  NOT NULL COMMENT '险种（2-城镇职工 3-城乡居民）',
    verify_month     VARCHAR(7)   NOT NULL COMMENT '核定所属期（yyyy-MM）',
    pay_base         DECIMAL(12,2) DEFAULT 0 COMMENT '缴费基数',
    unit_ratio       DECIMAL(6,4) DEFAULT 0 COMMENT '单位缴费比例',
    person_ratio     DECIMAL(6,4) DEFAULT 0 COMMENT '个人缴费比例',
    unit_amount      DECIMAL(12,2) DEFAULT 0 COMMENT '单位应缴',
    person_amount    DECIMAL(12,2) DEFAULT 0 COMMENT '个人应缴',
    account_amount   DECIMAL(12,2) DEFAULT 0 COMMENT '划入个人账户金额',
    total_amount     DECIMAL(12,2) DEFAULT 0 COMMENT '应缴合计',
    verify_status    VARCHAR(8)   DEFAULT '0' COMMENT '核定状态（0-待核定 1-已核定 2-已作废）',
    verify_by        VARCHAR(64)  DEFAULT NULL COMMENT '核定人',
    verify_time      DATETIME     DEFAULT NULL COMMENT '核定时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    remark        VARCHAR(255) DEFAULT NULL COMMENT '备注',
    PRIMARY KEY (id),
    UNIQUE KEY uk_verify_no (verify_no),
    KEY idx_verify_group_month (group_id, verify_month),
    KEY idx_verify_person (person_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='缴费核定单';

CREATE TABLE IF NOT EXISTS mis_pay_verify_detail (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    verify_id        BIGINT       NOT NULL COMMENT '核定单ID',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    name             VARCHAR(64)  DEFAULT NULL COMMENT '姓名',
    pay_base         DECIMAL(12,2) DEFAULT 0 COMMENT '个人缴费基数',
    unit_amount      DECIMAL(12,2) DEFAULT 0 COMMENT '单位应缴',
    person_amount    DECIMAL(12,2) DEFAULT 0 COMMENT '个人应缴',
    account_amount   DECIMAL(12,2) DEFAULT 0 COMMENT '划入个账金额',
    PRIMARY KEY (id),
    KEY idx_vdetail_verify (verify_id),
    KEY idx_vdetail_person (person_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='缴费核定明细';

CREATE TABLE IF NOT EXISTS mis_collect_plan (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    plan_no          VARCHAR(32)  NOT NULL COMMENT '征缴计划号',
    verify_id        BIGINT       DEFAULT NULL COMMENT '核定单ID',
    group_id         BIGINT       DEFAULT NULL COMMENT '参保单位ID',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '险种',
    period_start     VARCHAR(7)   DEFAULT NULL COMMENT '所属期起（yyyy-MM）',
    period_end       VARCHAR(7)   DEFAULT NULL COMMENT '所属期止（yyyy-MM）',
    receivable       DECIMAL(12,2) DEFAULT 0 COMMENT '应收金额',
    received         DECIMAL(12,2) DEFAULT 0 COMMENT '已收金额',
    due_date         DATE         DEFAULT NULL COMMENT '应缴费截止日',
    plan_status      VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待缴 1-部分到账 2-已缴清 3-已核销）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_plan_no (plan_no),
    KEY idx_plan_group (group_id, period_start),
    KEY idx_plan_status (plan_status, due_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='征缴计划（应收）';

CREATE TABLE IF NOT EXISTS mis_collect_plan_detail (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    plan_id          BIGINT       NOT NULL COMMENT '征缴计划ID',
    fee_type         VARCHAR(8)   NOT NULL COMMENT '费种（1-基本医疗 2-大病 3-生育 4-长护 5-滞纳金 6-利息）',
    period           VARCHAR(7)   DEFAULT NULL COMMENT '所属期（yyyy-MM）',
    amount           DECIMAL(12,2) DEFAULT 0 COMMENT '应收金额',
    PRIMARY KEY (id),
    KEY idx_pdetail_plan (plan_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='征缴计划明细';

CREATE TABLE IF NOT EXISTS mis_bank_receipt (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    receipt_no       VARCHAR(32)  NOT NULL COMMENT '银行回单号',
    account_code     VARCHAR(32)  DEFAULT NULL COMMENT '收款账户编码',
    payer_name       VARCHAR(128) DEFAULT NULL COMMENT '付款方名称',
    payer_account    VARCHAR(64)  DEFAULT NULL COMMENT '付款方账号',
    amount           DECIMAL(12,2) NOT NULL DEFAULT 0 COMMENT '到账金额',
    receipt_date     DATE         DEFAULT NULL COMMENT '到账日期',
    summary          VARCHAR(255) DEFAULT NULL COMMENT '摘要/用途',
    match_status     VARCHAR(8)   DEFAULT '0' COMMENT '匹配状态（0-未匹配 1-已匹配 2-部分匹配 3-挂账）',
    source           VARCHAR(8)   DEFAULT '1' COMMENT '来源（1-银行文件导入 2-手工录入）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_receipt_no (receipt_no),
    KEY idx_receipt_date (receipt_date),
    KEY idx_receipt_status (match_status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='银行到账流水';

CREATE TABLE IF NOT EXISTS mis_receipt_match (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    receipt_id       BIGINT       NOT NULL COMMENT '到账流水ID',
    plan_id          BIGINT       DEFAULT NULL COMMENT '征缴计划ID',
    matched_amount   DECIMAL(12,2) DEFAULT 0 COMMENT '匹配金额',
    match_type       VARCHAR(8)   DEFAULT '1' COMMENT '匹配方式（1-自动 2-手工）',
    match_by         VARCHAR(64)  DEFAULT NULL COMMENT '匹配人',
    match_time       DATETIME     DEFAULT NULL COMMENT '匹配时间',
    diff_reason      VARCHAR(255) DEFAULT NULL COMMENT '差异原因',
    PRIMARY KEY (id),
    KEY idx_match_receipt (receipt_id),
    KEY idx_match_plan (plan_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='到账匹配';

CREATE TABLE IF NOT EXISTS mis_arrears (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    arrears_no       VARCHAR(32)  NOT NULL COMMENT '欠费台账号',
    group_id         BIGINT       DEFAULT NULL COMMENT '参保单位ID',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '险种',
    arrears_type     VARCHAR(8)   DEFAULT '1' COMMENT '欠费类型（1-本金 2-滞纳金 3-利息）',
    period_start     VARCHAR(7)   DEFAULT NULL COMMENT '所属期起',
    period_end       VARCHAR(7)   DEFAULT NULL COMMENT '所属期止',
    arrears_amount   DECIMAL(12,2) DEFAULT 0 COMMENT '欠费金额',
    paid_amount      DECIMAL(12,2) DEFAULT 0 COMMENT '已缴金额',
    urge_count       INT          DEFAULT 0 COMMENT '催缴次数',
    last_urge_date   DATE         DEFAULT NULL COMMENT '最近催缴日期',
    arrears_status   VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-欠费 1-部分缴清 2-已缴清 3-已核销）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_arrears_no (arrears_no),
    KEY idx_arrears_group (group_id, period_start),
    KEY idx_arrears_status (arrears_status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='欠费台账';

CREATE TABLE IF NOT EXISTS mis_arrears_handle (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    arrears_id       BIGINT       NOT NULL COMMENT '欠费台账ID',
    handle_type      VARCHAR(8)   NOT NULL COMMENT '处理方式（1-催缴 2-补缴 3-核销 4-移交稽核）',
    handle_amount    DECIMAL(12,2) DEFAULT 0 COMMENT '处理金额',
    handle_result    VARCHAR(255) DEFAULT NULL COMMENT '处理结果',
    handle_by        VARCHAR(64)  DEFAULT NULL COMMENT '处理人',
    handle_time      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '处理时间',
    PRIMARY KEY (id),
    KEY idx_ahandle_arrears (arrears_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='欠费处理记录';

CREATE TABLE IF NOT EXISTS mis_supplement (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    supplement_no    VARCHAR(32)  NOT NULL COMMENT '补缴单号',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    name             VARCHAR(64)  DEFAULT NULL COMMENT '姓名',
    group_id         BIGINT       DEFAULT NULL COMMENT '参保单位ID',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '险种',
    reason_type      VARCHAR(8)   NOT NULL COMMENT '补缴原因（1-漏保 2-断保 3-基数调整 4-单位欠缴 5-政策性补缴）',
    period_start     VARCHAR(7)   DEFAULT NULL COMMENT '补缴起',
    period_end       VARCHAR(7)   DEFAULT NULL COMMENT '补缴止',
    pay_base         DECIMAL(12,2) DEFAULT 0 COMMENT '补缴基数',
    principal        DECIMAL(12,2) DEFAULT 0 COMMENT '补缴本金',
    late_fee         DECIMAL(12,2) DEFAULT 0 COMMENT '滞纳金',
    interest         DECIMAL(12,2) DEFAULT 0 COMMENT '利息',
    total_amount     DECIMAL(12,2) DEFAULT 0 COMMENT '补缴合计',
    status           VARCHAR(16)  DEFAULT '待审核' COMMENT '状态（待审核/已核定/已缴费/已作废）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    remark        VARCHAR(255) DEFAULT NULL COMMENT '备注',
    PRIMARY KEY (id),
    UNIQUE KEY uk_supplement_no (supplement_no),
    KEY idx_supp_person (person_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='补缴单';

CREATE TABLE IF NOT EXISTS mis_insure_refund (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    refund_no        VARCHAR(32)  NOT NULL COMMENT '退费单号',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    group_id         BIGINT       DEFAULT NULL COMMENT '参保单位ID',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '险种',
    refund_type      VARCHAR(8)   NOT NULL COMMENT '退费类型（1-重复缴费 2-多缴 3-政策性退费 4-终止参保退费）',
    refund_period    VARCHAR(7)   DEFAULT NULL COMMENT '退费所属期',
    refund_base      DECIMAL(12,2) DEFAULT 0 COMMENT '退费基数',
    refund_amount    DECIMAL(12,2) DEFAULT 0 COMMENT '退费金额',
    account_part     DECIMAL(12,2) DEFAULT 0 COMMENT '其中个人账户部分',
    pay_channel      VARCHAR(8)   DEFAULT '1' COMMENT '退付方式（1-原路退回 2-银行转账 3-冲抵欠费）',
    status           VARCHAR(16)  DEFAULT '待审核' COMMENT '状态（待审核/已审核/已退付/已作废）',
    audit_by         VARCHAR(64)  DEFAULT NULL COMMENT '审核人',
    audit_time       DATETIME     DEFAULT NULL COMMENT '审核时间',
    pay_time         DATETIME     DEFAULT NULL COMMENT '退付时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_irefund_no (refund_no),
    KEY idx_irefund_person (person_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='参保退费单';

-- ==================== 扩展：待遇政策与累计 ====================

CREATE TABLE IF NOT EXISTS mis_benefit_version (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    version_no       VARCHAR(32)  NOT NULL COMMENT '政策版本号',
    version_name     VARCHAR(128) DEFAULT NULL COMMENT '版本名称',
    insurance_type   VARCHAR(16)  NOT NULL COMMENT '险种（2-城镇职工 3-城乡居民）',
    region           VARCHAR(64)  DEFAULT '长沙市' COMMENT '统筹区',
    effective_start  DATE         NOT NULL COMMENT '生效起',
    effective_end    DATE         DEFAULT NULL COMMENT '生效止',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-草稿 1-已生效 2-已失效）',
    publish_by       VARCHAR(64)  DEFAULT NULL COMMENT '发布人',
    publish_time     DATETIME     DEFAULT NULL COMMENT '发布时间',
    doc_no           VARCHAR(64)  DEFAULT NULL COMMENT '政策文号',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_bver_no (version_no),
    KEY idx_bver_ins (insurance_type, effective_start)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='待遇政策版本';

CREATE TABLE IF NOT EXISTS mis_benefit_item (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    version_id       BIGINT       NOT NULL COMMENT '政策版本ID',
    item_code        VARCHAR(32)  NOT NULL COMMENT '待遇项编码',
    item_name        VARCHAR(64)  DEFAULT NULL COMMENT '待遇项名称（起付线/报销比例/封顶线/大病起付）',
    visit_type       VARCHAR(8)   DEFAULT NULL COMMENT '就诊类型（1-门诊 2-住院 3-门慢 4-门特）',
    medins_level     VARCHAR(8)   DEFAULT NULL COMMENT '机构等级（1-一级 2-二级 3-三级）',
    person_category  VARCHAR(8)   DEFAULT NULL COMMENT '人员类别（1-在职 2-退休 3-居民成人 4-学生儿童 5-老年居民）',
    value_type       VARCHAR(8)   DEFAULT '1' COMMENT '取值类型（1-金额 2-比例 3-次数）',
    item_value       DECIMAL(12,4) DEFAULT 0 COMMENT '取值',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_bitem_version (version_id),
    KEY idx_bitem_code (item_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='待遇项目配置';

CREATE TABLE IF NOT EXISTS mis_benefit_snapshot (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    settle_id        BIGINT       DEFAULT NULL COMMENT '结算单ID（mis_bill）',
    settle_no        VARCHAR(32)  DEFAULT NULL COMMENT '结算单号',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    version_id       BIGINT       DEFAULT NULL COMMENT '适用政策版本ID',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '险种',
    visit_type       VARCHAR(8)   DEFAULT NULL COMMENT '就诊类型',
    person_category  VARCHAR(8)   DEFAULT NULL COMMENT '人员类别',
    deductible       DECIMAL(12,2) DEFAULT 0 COMMENT '起付线',
    reimburse_ratio  DECIMAL(6,4) DEFAULT 0 COMMENT '报销比例',
    cap_amount       DECIMAL(12,2) DEFAULT 0 COMMENT '封顶线',
    base_pool        DECIMAL(12,2) DEFAULT 0 COMMENT '统筹计入基数',
    insurance_pay    DECIMAL(12,2) DEFAULT 0 COMMENT '统筹支付',
    calc_detail      TEXT         DEFAULT NULL COMMENT '计算过程（分段/逐项）',
    calc_time        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '计算时间',
    PRIMARY KEY (id),
    KEY idx_bsnap_settle (settle_no),
    KEY idx_bsnap_person (person_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='待遇计算快照';

CREATE TABLE IF NOT EXISTS mis_accumulate_detail (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    person_id        BIGINT       NOT NULL COMMENT '参保人ID',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '险种',
    acc_year         VARCHAR(4)   NOT NULL COMMENT '累计年度',
    acc_type         VARCHAR(8)   NOT NULL COMMENT '累计类型（1-起付线累计 2-统筹支付累计 3-大病支付累计 4-门诊次数）',
    acc_amount       DECIMAL(12,2) DEFAULT 0 COMMENT '累计金额/次数',
    last_biz_no      VARCHAR(32)  DEFAULT NULL COMMENT '最近业务单号',
    last_time        DATETIME     DEFAULT NULL COMMENT '最近更新时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_acc_person_type (person_id, acc_year, acc_type),
    KEY idx_acc_idcard (id_card)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='待遇累计明细';

-- ==================== 扩展：专项参保业务 ====================

CREATE TABLE IF NOT EXISTS mis_retire_apply (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    apply_no         VARCHAR(32)  NOT NULL COMMENT '申请单号',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    name             VARCHAR(64)  DEFAULT NULL COMMENT '姓名',
    retire_date      DATE         DEFAULT NULL COMMENT '退休日期',
    retire_type      VARCHAR(8)   DEFAULT NULL COMMENT '退休类型（1-正常退休 2-提前退休 3-特殊工种）',
    pay_years        INT          DEFAULT 0 COMMENT '累计缴费年限',
    is_enough        VARCHAR(8)   DEFAULT '1' COMMENT '年限是否达标（1-达标 0-不足需补缴）',
    supplement_id    BIGINT       DEFAULT NULL COMMENT '关联补缴单ID',
    status           VARCHAR(16)  DEFAULT '待审核' COMMENT '状态（待审核/已认定/已退回）',
    audit_by         VARCHAR(64)  DEFAULT NULL COMMENT '审核人',
    audit_time       DATETIME     DEFAULT NULL COMMENT '审核时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_retire_no (apply_no),
    KEY idx_retire_person (person_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='退休待遇认定申请';

CREATE TABLE IF NOT EXISTS mis_residence_year (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    id_card          VARCHAR(32)  NOT NULL COMMENT '身份证号',
    name             VARCHAR(64)  DEFAULT NULL COMMENT '姓名',
    acc_year         VARCHAR(4)   NOT NULL COMMENT '参保年度',
    pay_level_id     BIGINT       DEFAULT NULL COMMENT '缴费档次ID',
    pay_amount       DECIMAL(12,2) DEFAULT 0 COMMENT '个人缴费金额',
    subsidy_amount   DECIMAL(12,2) DEFAULT 0 COMMENT '财政补助金额',
    reg_date         DATE         DEFAULT NULL COMMENT '参保登记日期',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-正常参保 0-未参保 2-已退保）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_res_year_person (id_card, acc_year),
    KEY idx_res_year (acc_year)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='居民年度参保登记';

CREATE TABLE IF NOT EXISTS mis_aid_apply (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    apply_no         VARCHAR(32)  NOT NULL COMMENT '申请单号',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    name             VARCHAR(64)  DEFAULT NULL COMMENT '姓名',
    aid_type         VARCHAR(8)   NOT NULL COMMENT '救助类型（1-特困供养 2-低保 3-低保边缘 4-因病致贫 5-返贫致贫）',
    settle_id        BIGINT       DEFAULT NULL COMMENT '关联结算单ID',
    self_amount      DECIMAL(12,2) DEFAULT 0 COMMENT '政策内自付金额',
    apply_amount     DECIMAL(12,2) DEFAULT 0 COMMENT '申请救助金额',
    approve_amount   DECIMAL(12,2) DEFAULT 0 COMMENT '核定救助金额',
    status           VARCHAR(16)  DEFAULT '待受理' COMMENT '状态（待受理/审核中/已批准/已拨付/已退回）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_aidapply_no (apply_no),
    KEY idx_aidapply_person (person_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='医疗救助申请';

CREATE TABLE IF NOT EXISTS mis_aid_approve (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    apply_id         BIGINT       NOT NULL COMMENT '救助申请ID',
    approve_no       VARCHAR(32)  DEFAULT NULL COMMENT '审批单号',
    approve_level    VARCHAR(8)   DEFAULT '1' COMMENT '审批层级（1-经办初审 2-部门复审 3-联合审批）',
    approve_amount   DECIMAL(12,2) DEFAULT 0 COMMENT '批准金额',
    approve_opinion  VARCHAR(500) DEFAULT NULL COMMENT '审批意见',
    approve_by       VARCHAR(64)  DEFAULT NULL COMMENT '审批人',
    approve_time     DATETIME     DEFAULT NULL COMMENT '审批时间',
    pay_status       VARCHAR(8)   DEFAULT '0' COMMENT '拨付状态（0-待拨付 1-已拨付）',
    pay_time         DATETIME     DEFAULT NULL COMMENT '拨付时间',
    PRIMARY KEY (id),
    KEY idx_aidapp_apply (apply_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='医疗救助审批';

CREATE TABLE IF NOT EXISTS mis_chronic_apply (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    apply_no         VARCHAR(32)  NOT NULL COMMENT '申请单号',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    name             VARCHAR(64)  DEFAULT NULL COMMENT '姓名',
    disease_code     VARCHAR(32)  DEFAULT NULL COMMENT '病种编码',
    disease_name     VARCHAR(128)  DEFAULT NULL COMMENT '病种名称',
    apply_type       VARCHAR(8)   DEFAULT '1' COMMENT '申请类型（1-新增 2-增加病种 3-续办）',
    hospital_code    VARCHAR(32)  DEFAULT NULL COMMENT '认定医院编码',
    diag_date        DATE         DEFAULT NULL COMMENT '诊断日期',
    status           VARCHAR(16)  DEFAULT '待受理' COMMENT '状态（待受理/鉴定中/已通过/未通过）',
    valid_start      DATE         DEFAULT NULL COMMENT '待遇享受起',
    valid_end        DATE         DEFAULT NULL COMMENT '待遇享受止',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_chrapply_no (apply_no),
    KEY idx_chrapply_person (person_id),
    KEY idx_chrapply_disease (disease_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='慢特病认定申请';

CREATE TABLE IF NOT EXISTS mis_chronic_review (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    apply_id         BIGINT       NOT NULL COMMENT '慢特病申请ID',
    review_round     INT          DEFAULT 1 COMMENT '复审轮次',
    expert_name      VARCHAR(64)  DEFAULT NULL COMMENT '鉴定专家',
    review_result    VARCHAR(8)   DEFAULT NULL COMMENT '鉴定结论（1-通过 0-不通过）',
    review_opinion   VARCHAR(500) DEFAULT NULL COMMENT '鉴定意见',
    review_time      DATETIME     DEFAULT NULL COMMENT '鉴定时间',
    PRIMARY KEY (id),
    KEY idx_chreview_apply (apply_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='慢特病鉴定复审';

CREATE TABLE IF NOT EXISTS mis_referral (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    referral_no      VARCHAR(32)  NOT NULL COMMENT '转诊单号',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    name             VARCHAR(64)  DEFAULT NULL COMMENT '姓名',
    referral_type    VARCHAR(8)   DEFAULT '1' COMMENT '转诊类型（1-市内转诊 2-省内异地 3-跨省异地）',
    from_medins      VARCHAR(128) DEFAULT NULL COMMENT '转出机构',
    to_medins        VARCHAR(128) DEFAULT NULL COMMENT '转入机构',
    disease_code     VARCHAR(32)  DEFAULT NULL COMMENT '转诊病种',
    referral_date    DATE         DEFAULT NULL COMMENT '转诊日期',
    valid_start      DATE         DEFAULT NULL COMMENT '有效期起',
    valid_end        DATE         DEFAULT NULL COMMENT '有效期止',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-有效 0-已失效 2-已撤销）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_referral_no (referral_no),
    KEY idx_referral_person (person_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='转诊转院登记';

CREATE TABLE IF NOT EXISTS mis_ltc_apply (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    apply_no         VARCHAR(32)  NOT NULL COMMENT '申请单号',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    name             VARCHAR(64)  DEFAULT NULL COMMENT '姓名',
    care_type        VARCHAR(8)   DEFAULT NULL COMMENT '护理类型（1-机构护理 2-居家护理 3-社区护理）',
    disability_level VARCHAR(8)   DEFAULT NULL COMMENT '失能等级（1-轻度 2-中度 3-重度）',
    assess_id        BIGINT       DEFAULT NULL COMMENT '评估ID',
    status           VARCHAR(16)  DEFAULT '待受理' COMMENT '状态（待受理/评估中/已批准/未通过）',
    valid_start      DATE         DEFAULT NULL COMMENT '待遇享受起',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_ltc_no (apply_no),
    KEY idx_ltc_person (person_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='长期护理保险申请';

CREATE TABLE IF NOT EXISTS mis_ltc_assess (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    apply_id         BIGINT       NOT NULL COMMENT '长护申请ID',
    assess_no        VARCHAR(32)  DEFAULT NULL COMMENT '评估单号',
    assess_org       VARCHAR(128) DEFAULT NULL COMMENT '评估机构',
    assess_score     DECIMAL(6,2) DEFAULT 0 COMMENT '评估得分',
    disability_level VARCHAR(8)   DEFAULT NULL COMMENT '评定失能等级',
    assess_detail    TEXT         DEFAULT NULL COMMENT '评估项目明细',
    assess_by        VARCHAR(64)  DEFAULT NULL COMMENT '评估人',
    assess_time      DATETIME     DEFAULT NULL COMMENT '评估时间',
    PRIMARY KEY (id),
    KEY idx_ltcassess_apply (apply_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='长护失能评估';

CREATE TABLE IF NOT EXISTS mis_maternity_reg (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    reg_no           VARCHAR(32)  NOT NULL COMMENT '生育登记号',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    name             VARCHAR(64)  DEFAULT NULL COMMENT '姓名',
    reg_type         VARCHAR(8)   DEFAULT '1' COMMENT '登记类型（1-生育 2-终止妊娠 3-计划生育手术）',
    expect_date      DATE         DEFAULT NULL COMMENT '预产期',
    reg_date         DATE         DEFAULT NULL COMMENT '登记日期',
    fetus_count      INT          DEFAULT 1 COMMENT '胎儿数',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-有效 0-已注销）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_matreg_no (reg_no),
    KEY idx_matreg_person (person_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='生育登记';

CREATE TABLE IF NOT EXISTS mis_maternity_allowance (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    allowance_no     VARCHAR(32)  NOT NULL COMMENT '津贴核定单号',
    reg_id           BIGINT       DEFAULT NULL COMMENT '生育登记ID',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    name             VARCHAR(64)  DEFAULT NULL COMMENT '姓名',
    allowance_type   VARCHAR(8)   DEFAULT '1' COMMENT '津贴类型（1-生育津贴 2-护理津贴 3-一次性补助）',
    leave_days       INT          DEFAULT 0 COMMENT '产假天数',
    avg_wage         DECIMAL(12,2) DEFAULT 0 COMMENT '月平均缴费工资',
    allowance_amount DECIMAL(12,2) DEFAULT 0 COMMENT '核定金额',
    status           VARCHAR(16)  DEFAULT '待核定' COMMENT '状态（待核定/已核定/已拨付）',
    pay_time         DATETIME     DEFAULT NULL COMMENT '拨付时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_allow_no (allowance_no),
    KEY idx_allow_person (person_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='生育津贴核定';

CREATE TABLE IF NOT EXISTS mis_filing_material (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    filing_id        BIGINT       NOT NULL COMMENT '备案ID（mis_filing）',
    material_type    VARCHAR(8)   DEFAULT NULL COMMENT '材料类型（1-转诊证明 2-居住证明 3-工作证明 4-承诺书 9-其他）',
    material_name    VARCHAR(128) DEFAULT NULL COMMENT '材料名称',
    file_id          BIGINT       DEFAULT NULL COMMENT '附件ID',
    verify_status    VARCHAR(8)   DEFAULT '0' COMMENT '核验状态（0-待核验 1-通过 2-不通过）',
    PRIMARY KEY (id),
    KEY idx_fmat_filing (filing_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='异地备案材料';

CREATE TABLE IF NOT EXISTS mis_filing_change (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    filing_id        BIGINT       NOT NULL COMMENT '备案ID',
    change_type      VARCHAR(8)   DEFAULT NULL COMMENT '变更类型（1-延期 2-变更就医地 3-变更备案类型 4-撤销）',
    before_value     VARCHAR(255) DEFAULT NULL COMMENT '变更前',
    after_value      VARCHAR(255) DEFAULT NULL COMMENT '变更后',
    change_time      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '变更时间',
    operator         VARCHAR(64)  DEFAULT NULL COMMENT '操作人',
    PRIMARY KEY (id),
    KEY idx_fchange_filing (filing_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='异地备案变更';

-- ==================== 扩展：个人账户 ====================

CREATE TABLE IF NOT EXISTS mis_account_open (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    person_id        BIGINT       NOT NULL COMMENT '参保人ID',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    account_no       VARCHAR(32)  NOT NULL COMMENT '个人账户号',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '险种',
    open_date       DATE         DEFAULT NULL COMMENT '开户日期',
    balance          DECIMAL(12,2) DEFAULT 0 COMMENT '账户余额',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-正常 0-冻结 2-销户）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_account_no (account_no),
    KEY idx_acc_person (person_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='个人账户开户';

CREATE TABLE IF NOT EXISTS mis_account_interest (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    account_no       VARCHAR(32)  NOT NULL COMMENT '个人账户号',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    interest_year    VARCHAR(4)   DEFAULT NULL COMMENT '计息年度',
    avg_balance      DECIMAL(12,2) DEFAULT 0 COMMENT '年均余额',
    rate             DECIMAL(6,4) DEFAULT 0 COMMENT '年利率',
    interest_amount  DECIMAL(12,2) DEFAULT 0 COMMENT '计息金额',
    calc_date        DATE         DEFAULT NULL COMMENT '计息日期',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待入账 1-已入账）',
    PRIMARY KEY (id),
    KEY idx_accint_account (account_no),
    KEY idx_accint_year (interest_year)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='个人账户计息';

CREATE TABLE IF NOT EXISTS mis_account_family (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    account_person   BIGINT       NOT NULL COMMENT '授权人（账户所有人）ID',
    account_id_card  VARCHAR(32)  DEFAULT NULL COMMENT '授权人身份证号',
    member_person    BIGINT       DEFAULT NULL COMMENT '使用人ID',
    member_id_card   VARCHAR(32)  DEFAULT NULL COMMENT '使用人身份证号',
    member_name      VARCHAR(64)  DEFAULT NULL COMMENT '使用人姓名',
    relation         VARCHAR(8)   DEFAULT NULL COMMENT '关系（1-配偶 2-父母 3-子女 4-其他）',
    bind_date        DATE         DEFAULT NULL COMMENT '绑定日期',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-有效 0-已解绑）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_family_pair (account_id_card, member_id_card),
    KEY idx_family_member (member_person)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='个人账户家庭共济';
