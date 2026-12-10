-- =====================================================================
-- csmis 初始化 DDL · 智能监管
-- 范围：事前事中 · 反欺诈 · DRG · 质控 · 追溯 · 双随机 · 自查
-- 库：mss_insurance    表数：20
-- 说明：事前提醒/事中拦截、反欺诈模型与线索、DRG/DIP、清单质控、追溯码、双随机、自查自纠。
-- 口径：MySQL 8.0 / InnoDB / utf8mb4；CREATE TABLE IF NOT EXISTS，无 DROP、无数据、无外键。
-- 来源：source/mis_backend/mis-web/src/main/resources/db/schema.sql
-- =====================================================================

-- ---------------------------------------------------------------------
-- mif_precheck_rule  事前提醒/事中拦截规则
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mif_precheck_rule (
    id            BIGINT       NOT NULL COMMENT '主键',
    rule_code     VARCHAR(64)  NOT NULL COMMENT '规则编码',
    rule_name     VARCHAR(128) NOT NULL COMMENT '规则名称',
    trigger_stage VARCHAR(16)  DEFAULT 'before_settle' COMMENT '触发阶段（before_settle-事前提醒 in_settle-事中拦截）',
    risk_level    INT          DEFAULT 2 COMMENT '风险等级（1-低 2-中 3-高）',
    prompt_text   VARCHAR(255) DEFAULT NULL COMMENT '提醒/拦截提示语',
    block_flag    INT          DEFAULT 0 COMMENT '是否阻断（1-阻断结算 0-仅提醒）',
    category      VARCHAR(32)  DEFAULT NULL COMMENT '类别（冒名/超量开药/超限价/重复收费等）',
    params        TEXT         COMMENT '规则参数（JSON，如 {"threshold":5,"windowDays":30}）',
    status        INT          DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    description   VARCHAR(500) DEFAULT NULL COMMENT '说明',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_precheck_rule_code (rule_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='事前提醒/事中拦截规则';

-- ---------------------------------------------------------------------
-- mif_precheck_result  事前/事中命中结果
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mif_precheck_result (
    id            BIGINT       NOT NULL COMMENT '主键',
    rule_id       BIGINT       DEFAULT NULL COMMENT '规则ID',
    rule_code     VARCHAR(64)  DEFAULT NULL COMMENT '规则编码',
    rule_name     VARCHAR(128) DEFAULT NULL COMMENT '规则名称',
    trigger_stage VARCHAR(16)  DEFAULT NULL COMMENT '触发阶段',
    biz_no        VARCHAR(64)  DEFAULT NULL COMMENT '业务单号',
    medins_code   VARCHAR(64)  DEFAULT NULL COMMENT '机构编码',
    medins_name   VARCHAR(128) DEFAULT NULL COMMENT '机构名称',
    insured_id_card VARCHAR(32) DEFAULT NULL COMMENT '参保人身份证',
    insured_name  VARCHAR(64)  DEFAULT NULL COMMENT '参保人姓名',
    prompt_text   VARCHAR(255) DEFAULT NULL COMMENT '提示语',
    block_flag    INT          DEFAULT 0 COMMENT '是否阻断（1-阻断 0-提醒）',
    risk_level    INT          DEFAULT 2 COMMENT '风险等级（1-低 2-中 3-高）',
    handle_status INT          DEFAULT 0 COMMENT '处理状态（0-待处理 1-已处理）',
    handle_opinion VARCHAR(255) DEFAULT NULL COMMENT '处理意见',
    hit_time      DATETIME     DEFAULT NULL COMMENT '命中时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_precheck_result_stage (trigger_stage),
    KEY idx_precheck_result_handle (handle_status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='事前/事中命中结果';

-- ---------------------------------------------------------------------
-- mif_fraud_model  大数据反欺诈模型
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mif_fraud_model (
    id            BIGINT       NOT NULL COMMENT '主键',
    model_code    VARCHAR(64)  NOT NULL COMMENT '模型编码',
    model_name    VARCHAR(128) NOT NULL COMMENT '模型名称',
    category      VARCHAR(16)  DEFAULT NULL COMMENT '欺诈类别（01-分解住院 02-虚假就医/冒名 03-串换药品 04-过度医疗 05-空刷医保卡 06-其他）',
    risk_level    INT          DEFAULT 2 COMMENT '风险等级（1-低 2-中 3-高）',
    algorithm     VARCHAR(255) DEFAULT NULL COMMENT '算法/规则描述',
    params        TEXT         COMMENT '模型参数（JSON）',
    status        INT          DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    description   VARCHAR(500) DEFAULT NULL COMMENT '说明',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_fraud_model_code (model_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='大数据反欺诈模型';

-- ---------------------------------------------------------------------
-- mif_fraud_clue  反欺诈线索
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mif_fraud_clue (
    id              BIGINT       NOT NULL COMMENT '主键',
    clue_no         VARCHAR(64)  NOT NULL COMMENT '线索编号',
    model_id        BIGINT       DEFAULT NULL COMMENT '来源模型ID',
    model_code      VARCHAR(64)  DEFAULT NULL COMMENT '来源模型编码',
    model_name      VARCHAR(128) DEFAULT NULL COMMENT '来源模型名称',
    medins_code     VARCHAR(64)  DEFAULT NULL COMMENT '涉及机构编码',
    medins_name     VARCHAR(128) DEFAULT NULL COMMENT '涉及机构名称',
    insured_id_card VARCHAR(32)  DEFAULT NULL COMMENT '涉及参保人身份证',
    insured_name    VARCHAR(64)  DEFAULT NULL COMMENT '涉及参保人姓名',
    biz_no          VARCHAR(64)  DEFAULT NULL COMMENT '关联业务单号',
    involve_amount  DECIMAL(14,2) DEFAULT 0 COMMENT '涉及金额',
    risk_level      INT          DEFAULT 2 COMMENT '风险等级（1-低 2-中 3-高）',
    clue_detail     TEXT         COMMENT '线索详情',
    status          INT          DEFAULT 1 COMMENT '状态（1-待核查 2-已确认 3-已排除 4-已移送）',
    handle_user     VARCHAR(64)  DEFAULT NULL COMMENT '核查人',
    handle_time     DATETIME     DEFAULT NULL COMMENT '核查时间',
    handle_opinion  VARCHAR(500) DEFAULT NULL COMMENT '核查/处置意见',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_fraud_clue_no (clue_no),
    KEY idx_fraud_clue_status (status),
    KEY idx_fraud_clue_medins (medins_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='反欺诈线索';

-- ---------------------------------------------------------------------
-- mif_clue_evidence  反欺诈线索证据
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mif_clue_evidence (
    id             BIGINT       NOT NULL COMMENT '主键',
    clue_id        BIGINT      NOT NULL  COMMENT '线索ID',
    clue_no        VARCHAR(64) DEFAULT NULL COMMENT '线索编号',
    evidence_type  VARCHAR(32) DEFAULT NULL COMMENT '证据类型（明细/日志/单据/说明）',
    evidence_desc  VARCHAR(500) DEFAULT NULL COMMENT '证据描述',
    evidence_url   VARCHAR(500) DEFAULT NULL COMMENT '附件地址',
    collect_time   DATETIME    DEFAULT NULL COMMENT '采集时间',
    collector      VARCHAR(64) DEFAULT NULL COMMENT '采集人',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_clue_evidence_clue (clue_id)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='反欺诈线索证据';

-- ---------------------------------------------------------------------
-- mif_clue_handle  反欺诈线索处理记录
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mif_clue_handle (
    id              BIGINT       NOT NULL COMMENT '主键',
    clue_id         BIGINT      NOT NULL  COMMENT '线索ID',
    clue_no         VARCHAR(64) DEFAULT NULL COMMENT '线索编号',
    handle_action   VARCHAR(32) NOT NULL  COMMENT '处理动作（确认/排除/移送）',
    handle_opinion  VARCHAR(500) DEFAULT NULL COMMENT '处理意见',
    handler         VARCHAR(64) DEFAULT NULL COMMENT '处理人',
    handle_dept     VARCHAR(64) DEFAULT NULL COMMENT '处理部门',
    transfer_to     VARCHAR(64) DEFAULT NULL COMMENT '移送对象',
    handle_time     DATETIME    DEFAULT NULL COMMENT '处理时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_clue_handle_clue (clue_id)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='反欺诈线索处理记录';

-- ---------------------------------------------------------------------
-- mif_fraud_model_run  反欺诈模型运行记录
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mif_fraud_model_run (
    id          BIGINT       NOT NULL COMMENT '主键',
    model_id    BIGINT      DEFAULT NULL COMMENT '模型ID',
    model_code  VARCHAR(64) DEFAULT NULL COMMENT '模型编码',
    run_no      VARCHAR(64) NOT NULL  COMMENT '运行批次号',
    run_type    TINYINT     DEFAULT 1 COMMENT '类型（1-定时 2-手动）',
    start_time  DATETIME    DEFAULT NULL COMMENT '开始时间',
    end_time    DATETIME    DEFAULT NULL COMMENT '结束时间',
    cost_ms     BIGINT      DEFAULT 0 COMMENT '耗时（毫秒）',
    scan_count  INT         DEFAULT 0 COMMENT '扫描数据量',
    hit_count   INT         DEFAULT 0 COMMENT '命中数',
    operator    VARCHAR(64) DEFAULT NULL COMMENT '执行人',
    run_result  TINYINT     DEFAULT 1 COMMENT '结果（1-成功 0-失败）',
    error_msg   VARCHAR(500) DEFAULT NULL COMMENT '错误信息',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_fraud_model_run_model (model_id)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='反欺诈模型运行记录';

-- ---------------------------------------------------------------------
-- mif_fraud_feature  反欺诈风险特征库
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mif_fraud_feature (
    id             BIGINT       NOT NULL COMMENT '主键',
    feature_code   VARCHAR(64) NOT NULL  COMMENT '特征编码',
    feature_name   VARCHAR(128) NOT NULL  COMMENT '特征名称',
    feature_type   VARCHAR(32) DEFAULT NULL COMMENT '类型（1-频次 2-金额 3-关联 4-时序 5-空间）',
    data_source    VARCHAR(64) DEFAULT NULL COMMENT '数据来源表',
    calc_expr      VARCHAR(500) DEFAULT NULL COMMENT '计算表达式',
    default_value  VARCHAR(128) DEFAULT NULL COMMENT '默认值',
    weight         DECIMAL(6,4) DEFAULT 0 COMMENT '风险权重',
    description    VARCHAR(500) DEFAULT NULL COMMENT '说明',
    status         TINYINT     DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_fraud_feature_code (feature_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='反欺诈风险特征库';

-- ---------------------------------------------------------------------
-- mif_drg_group  DRG病组/DIP病种分值池
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mif_drg_group (
    id            BIGINT       NOT NULL COMMENT '主键',
    group_code    VARCHAR(64)  NOT NULL COMMENT '病组/病种编码',
    group_name    VARCHAR(128) NOT NULL COMMENT '病组/病种名称',
    pay_type      INT          DEFAULT 1 COMMENT '支付方式（1-DRG按病组付费 2-DIP按病种分值付费）',
    weight        DECIMAL(10,2) DEFAULT 0 COMMENT 'DRG权重',
    rate          DECIMAL(12,2) DEFAULT 0 COMMENT 'DRG费率（元/权重）',
    point_value   DECIMAL(12,2) DEFAULT 0 COMMENT 'DIP分值',
    point_cost    DECIMAL(12,2) DEFAULT 0 COMMENT 'DIP每分值成本（元/分）',
    avg_cost      DECIMAL(12,2) DEFAULT 0 COMMENT '组均次费用（入组匹配依据）',
    case_count    INT          DEFAULT 0 COMMENT '病例数',
    status        INT          DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    description   VARCHAR(500) DEFAULT NULL COMMENT '说明',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_drg_group_code (group_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DRG病组/DIP病种分值池';

-- ---------------------------------------------------------------------
-- mif_drg_case  DRG/DIP病例入组与支付监管
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mif_drg_case (
    id               BIGINT       NOT NULL COMMENT '主键',
    case_no          VARCHAR(64)  NOT NULL COMMENT '病例号（结算单号）',
    bill_id          BIGINT       DEFAULT NULL COMMENT '关联结算单ID',
    bill_no          VARCHAR(64)  DEFAULT NULL COMMENT '结算单号',
    patient_name     VARCHAR(64)  DEFAULT NULL COMMENT '患者姓名',
    id_card_mask     VARCHAR(32)  DEFAULT NULL COMMENT '身份证掩码',
    insurance_type   VARCHAR(32)  DEFAULT NULL COMMENT '险种',
    pay_type         INT          DEFAULT 1 COMMENT '支付方式（1-DRG 2-DIP）',
    group_code       VARCHAR(64)  DEFAULT NULL COMMENT '病组/病种编码',
    group_name       VARCHAR(128) DEFAULT NULL COMMENT '病组/病种名称',
    weight           DECIMAL(12,2) DEFAULT 0 COMMENT '权重/分值',
    est_cost         DECIMAL(12,2) DEFAULT 0 COMMENT '预估支付标准',
    actual_cost      DECIMAL(12,2) DEFAULT 0 COMMENT '实际费用',
    deviation_rate   DECIMAL(10,4) DEFAULT 0 COMMENT '偏差率（实际/预估-1）',
    status           INT          DEFAULT 1 COMMENT '状态（1-正常 2-偏差预警 3-费用超支 4-特例单议）',
    deviation_reason VARCHAR(500) DEFAULT NULL COMMENT '偏差原因/监管意见',
    case_date        DATE         DEFAULT NULL COMMENT '结算日期',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_drg_case_no (case_no),
    KEY idx_drg_case_status (status),
    KEY idx_drg_case_group (group_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DRG/DIP病例入组与支付监管';

-- ---------------------------------------------------------------------
-- mif_drg_special  特例单议记录
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mif_drg_special (
    id              BIGINT       NOT NULL COMMENT '主键',
    case_id         BIGINT      DEFAULT NULL COMMENT '病例ID',
    case_no         VARCHAR(64) DEFAULT NULL COMMENT '病例号',
    apply_reason    VARCHAR(500) DEFAULT NULL COMMENT '申请理由',
    apply_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '申请金额',
    approve_amount  DECIMAL(14,2) DEFAULT 0 COMMENT '核准金额',
    status          TINYINT     DEFAULT 0 COMMENT '状态（0-待审 1-已核准 2-已驳回）',
    reviewer        VARCHAR(64) DEFAULT NULL COMMENT '评审人',
    review_opinion  VARCHAR(500) DEFAULT NULL COMMENT '评审意见',
    review_time     DATETIME    DEFAULT NULL COMMENT '评审时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_drg_special_case (case_id)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='特例单议记录';

-- ---------------------------------------------------------------------
-- mif_drg_group_detail  病组明细（组内病种与入组条件）
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mif_drg_group_detail (
    id            BIGINT       NOT NULL COMMENT '主键',
    group_code    VARCHAR(64) NOT NULL  COMMENT '病组编码',
    detail_seq    INT         DEFAULT 0 COMMENT '序号',
    icd_code      VARCHAR(32) DEFAULT NULL COMMENT 'ICD编码',
    icd_name      VARCHAR(128) DEFAULT NULL COMMENT 'ICD名称',
    weight        DECIMAL(10,2) DEFAULT 0 COMMENT '权重',
    age_limit     VARCHAR(64) DEFAULT NULL COMMENT '年龄限制',
    gender_limit  VARCHAR(8)  DEFAULT NULL COMMENT '性别限制',
    cost_low      DECIMAL(14,2) DEFAULT 0 COMMENT '费用下限',
    cost_high     DECIMAL(14,2) DEFAULT 0 COMMENT '费用上限',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_drg_group_detail_code (group_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='病组明细（组内病种与入组条件）';

-- ---------------------------------------------------------------------
-- mif_quality_rule  结算清单质控规则
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mif_quality_rule (
    id            BIGINT       NOT NULL COMMENT '主键',
    rule_code     VARCHAR(64)  NOT NULL COMMENT '规则编码',
    rule_name     VARCHAR(128) NOT NULL COMMENT '规则名称',
    rule_type     VARCHAR(32)  NOT NULL COMMENT '校验类型（required_field/not_mapped/over_limit_price/invalid_qty/pay_class_missing/duplicate_report/amount_mismatch/catalog_disabled/self_ratio_missing/gender_limit）',
    severity      INT          DEFAULT 2 COMMENT '严重程度（1-提示 2-警示 3-严重）',
    deduct_ratio  DECIMAL(6,4) DEFAULT 0 COMMENT '扣款比例（0-1）',
    deduct_type   INT          DEFAULT 1 COMMENT '扣款方式（1-按比例 2-固定金额）',
    deduct_amount DECIMAL(12,2) DEFAULT 0 COMMENT '固定扣款金额',
    params        TEXT         COMMENT '规则参数（JSON）',
    status        INT          DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    description   VARCHAR(500) DEFAULT NULL COMMENT '说明',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_quality_rule_code (rule_code),
    KEY idx_quality_rule_type (rule_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算清单质控规则';

-- ---------------------------------------------------------------------
-- mif_quality_result  结算清单质控结果
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mif_quality_result (
    id             BIGINT       NOT NULL COMMENT '主键',
    bill_id        BIGINT       DEFAULT NULL COMMENT '结算单ID',
    bill_no        VARCHAR(64)  DEFAULT NULL COMMENT '结算单号',
    item_id        BIGINT       DEFAULT NULL COMMENT '费用明细ID',
    item_name      VARCHAR(128) DEFAULT NULL COMMENT '项目名称',
    yb_code        VARCHAR(64)  DEFAULT NULL COMMENT '医保编码',
    medins_code    VARCHAR(64)  DEFAULT NULL COMMENT '定点机构编码',
    medins_name    VARCHAR(128) DEFAULT NULL COMMENT '定点机构名称',
    rule_id        BIGINT       DEFAULT NULL COMMENT '规则ID',
    rule_code      VARCHAR(64)  DEFAULT NULL COMMENT '规则编码',
    rule_name      VARCHAR(128) DEFAULT NULL COMMENT '规则名称',
    rule_type      VARCHAR(32)  DEFAULT NULL COMMENT '校验类型',
    severity       INT          DEFAULT 2 COMMENT '严重程度（1-提示 2-警示 3-严重）',
    field_name     VARCHAR(64)  DEFAULT NULL COMMENT '质控字段',
    origin_value   VARCHAR(255) DEFAULT NULL COMMENT '原始值',
    quality_desc   VARCHAR(500) DEFAULT NULL COMMENT '质控说明',
    involve_amount DECIMAL(12,2) DEFAULT 0 COMMENT '涉及金额',
    deduct_amount  DECIMAL(12,2) DEFAULT 0 COMMENT '建议扣款金额',
    handle_status  INT          DEFAULT 0 COMMENT '处理状态（0-待处理 1-已确认 2-已整改 3-已忽略）',
    handle_opinion VARCHAR(500) DEFAULT NULL COMMENT '处理意见',
    handle_user    VARCHAR(64)  DEFAULT NULL COMMENT '处理人',
    handle_time    DATETIME     DEFAULT NULL COMMENT '处理时间',
    check_time     DATETIME     DEFAULT NULL COMMENT '质控时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_quality_result_bill (bill_id),
    KEY idx_quality_result_rule (rule_code),
    KEY idx_quality_result_status (handle_status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算清单质控结果';

-- ---------------------------------------------------------------------
-- mif_trace_code  药品追溯码台账
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mif_trace_code (
    id            BIGINT       NOT NULL COMMENT '主键',
    code          VARCHAR(64)  NOT NULL COMMENT '追溯码（唯一）',
    drug_name     VARCHAR(128) DEFAULT NULL COMMENT '药品名称',
    spec          VARCHAR(128) DEFAULT NULL COMMENT '规格',
    manufacturer  VARCHAR(128) DEFAULT NULL COMMENT '生产企业',
    batch_no      VARCHAR(64)  DEFAULT NULL COMMENT '批次号',
    expire_date   DATE         DEFAULT NULL COMMENT '有效期',
    status        INT          DEFAULT 1 COMMENT '状态（1-未使用 2-已使用 3-已作废 4-已退回）',
    bill_id       BIGINT       DEFAULT NULL COMMENT '关联结算单ID',
    bill_no       VARCHAR(64)  DEFAULT NULL COMMENT '关联结算单号',
    item_id       BIGINT       DEFAULT NULL COMMENT '关联费用明细ID',
    item_name     VARCHAR(128) DEFAULT NULL COMMENT '关联项目名称',
    scan_user     VARCHAR(64)  DEFAULT NULL COMMENT '扫码人',
    scan_time     DATETIME     DEFAULT NULL COMMENT '扫码核销时间',
    verify_count  INT          DEFAULT 0 COMMENT '核验次数',
    remark        VARCHAR(255) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_trace_code (code),
    KEY idx_trace_code_drug (drug_name),
    KEY idx_trace_code_status (status),
    KEY idx_trace_code_bill (bill_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='药品追溯码台账';

-- ---------------------------------------------------------------------
-- mif_trace_verify_log  追溯码核验日志
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mif_trace_verify_log (
    id            BIGINT       NOT NULL COMMENT '主键',
    code          VARCHAR(64)  DEFAULT NULL COMMENT '追溯码',
    bill_id       BIGINT       DEFAULT NULL COMMENT '关联结算单ID',
    bill_no       VARCHAR(64)  DEFAULT NULL COMMENT '关联结算单号',
    item_name     VARCHAR(128) DEFAULT NULL COMMENT '关联项目名称',
    drug_name     VARCHAR(128) DEFAULT NULL COMMENT '台账药品名称',
    verify_result INT          DEFAULT 1 COMMENT '核验结果（1-通过 2-不存在 3-重复使用 4-与项目不符 5-已过期 6-已作废）',
    problem_desc  VARCHAR(500) DEFAULT NULL COMMENT '问题描述',
    verifier      VARCHAR(64)  DEFAULT NULL COMMENT '核验人',
    verify_time   DATETIME     DEFAULT NULL COMMENT '核验时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_trace_log_result (verify_result),
    KEY idx_trace_log_bill (bill_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='追溯码核验日志';

-- ---------------------------------------------------------------------
-- mif_trace_batch  追溯码采集批次
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mif_trace_batch (
    id           BIGINT       NOT NULL COMMENT '主键',
    batch_no     VARCHAR(64) NOT NULL  COMMENT '批次号',
    medins_code  VARCHAR(64) DEFAULT NULL COMMENT '机构编码',
    medins_name  VARCHAR(128) DEFAULT NULL COMMENT '机构名称',
    code_count   INT         DEFAULT 0 COMMENT '码数量',
    upload_user  VARCHAR(64) DEFAULT NULL COMMENT '上传人',
    upload_time  DATETIME    DEFAULT NULL COMMENT '上传时间',
    status       TINYINT     DEFAULT 1 COMMENT '状态（1-已上传 2-已核验 3-部分异常）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_trace_batch_no (batch_no)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='追溯码采集批次';

-- ---------------------------------------------------------------------
-- mif_random_task  双随机抽查任务
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mif_random_task (
    id                BIGINT       NOT NULL COMMENT '主键',
    task_no           VARCHAR(64)  NOT NULL COMMENT '任务编号',
    task_name         VARCHAR(128) NOT NULL COMMENT '任务名称',
    check_type        INT          DEFAULT 1 COMMENT '检查类型（1-日常检查 2-专项检查 3-监督抽查）',
    plan_count        INT          DEFAULT 0 COMMENT '计划抽取机构数',
    plan_checker_count INT         DEFAULT 0 COMMENT '计划抽取检查人员数',
    draw_time         DATETIME     DEFAULT NULL COMMENT '抽取时间',
    status            INT          DEFAULT 1 COMMENT '状态（1-已发布 2-执行中 3-已完成）',
    dept_name         VARCHAR(64)  DEFAULT NULL COMMENT '负责部门',
    remark            VARCHAR(500) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_random_task_no (task_no),
    KEY idx_random_task_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='双随机抽查任务';

-- ---------------------------------------------------------------------
-- mif_random_result  双随机抽取结果与公开
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mif_random_result (
    id            BIGINT       NOT NULL COMMENT '主键',
    task_id       BIGINT       DEFAULT NULL COMMENT '任务ID',
    target_type   INT          DEFAULT 1 COMMENT '抽取对象类型（1-被检查机构 2-检查人员）',
    target_code   VARCHAR(64)  DEFAULT NULL COMMENT '对象编码',
    target_name   VARCHAR(128) DEFAULT NULL COMMENT '对象名称',
    org_name      VARCHAR(128) DEFAULT NULL COMMENT '所属机构/部门',
    draw_time     DATETIME     DEFAULT NULL COMMENT '抽取时间',
    result        INT          DEFAULT 1 COMMENT '检查结果（1-待检查 2-正常 3-存在问题 4-已整改）',
    check_result  VARCHAR(500) DEFAULT NULL COMMENT '检查情况说明',
    public_flag   INT          DEFAULT 0 COMMENT '是否公开（0-未公开 1-已公开）',
    public_time   DATETIME     DEFAULT NULL COMMENT '公开时间',
    remark        VARCHAR(500) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_random_result_task (task_id),
    KEY idx_random_result_type (target_type),
    KEY idx_random_result_public (public_flag)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='双随机抽取结果与公开';

-- ---------------------------------------------------------------------
-- mif_self_check  机构自查自纠任务
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mif_self_check (
    id              BIGINT       NOT NULL COMMENT '主键',
    task_no         VARCHAR(64)  NOT NULL COMMENT '任务编号',
    medins_code     VARCHAR(64)  DEFAULT NULL COMMENT '定点机构编码',
    medins_name     VARCHAR(128) NOT NULL COMMENT '定点机构名称',
    task_name       VARCHAR(128) NOT NULL COMMENT '任务名称',
    check_scope     VARCHAR(500) DEFAULT NULL COMMENT '自查范围',
    start_date      DATE         DEFAULT NULL COMMENT '下发日期',
    deadline        DATE         DEFAULT NULL COMMENT '整改截止日期',
    status          INT          DEFAULT 1 COMMENT '状态（1-待自查 2-自查中 3-已上报 4-整改中 5-已办结）',
    submit_content  TEXT         COMMENT '自查上报内容',
    submit_time     DATETIME     DEFAULT NULL COMMENT '上报时间',
    rectify_content TEXT         COMMENT '整改内容',
    rectify_time    DATETIME     DEFAULT NULL COMMENT '整改完成时间',
    reviewer        VARCHAR(64)  DEFAULT NULL COMMENT '复核人',
    review_opinion  VARCHAR(500) DEFAULT NULL COMMENT '复核意见',
    review_time     DATETIME     DEFAULT NULL COMMENT '复核时间',
    remark          VARCHAR(500) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_self_check_task_no (task_no),
    KEY idx_self_check_status (status),
    KEY idx_self_check_medins (medins_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='机构自查自纠任务';
-- ==================== 扩展：智能监管与支付方式 ====================

CREATE TABLE IF NOT EXISTS mif_precheck_log (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    trade_no         VARCHAR(64)  DEFAULT NULL COMMENT '交易流水号',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    check_stage      VARCHAR(8)   DEFAULT NULL COMMENT '校验阶段（1-事前提醒 2-事中审核）',
    rule_count       INT          DEFAULT 0 COMMENT '校验规则数',
    hit_count        INT          DEFAULT 0 COMMENT '命中数',
    block_flag       VARCHAR(8)   DEFAULT '0' COMMENT '是否拦截（1-是 0-否）',
    cost_ms          INT          DEFAULT NULL COMMENT '耗时（毫秒）',
    check_time       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '校验时间',
    PRIMARY KEY (id),
    KEY idx_prelog_trade (trade_no),
    KEY idx_prelog_time (check_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='事前事中校验日志';

CREATE TABLE IF NOT EXISTS mif_precheck_item (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    log_id           BIGINT       DEFAULT NULL COMMENT '校验日志ID',
    rule_id          BIGINT       DEFAULT NULL COMMENT '规则ID',
    rule_code        VARCHAR(32)  DEFAULT NULL COMMENT '规则编码',
    hit_flag         VARCHAR(8)   DEFAULT '0' COMMENT '是否命中（1-是 0-否）',
    hit_field        VARCHAR(64)  DEFAULT NULL COMMENT '命中字段',
    hit_value        VARCHAR(255) DEFAULT NULL COMMENT '命中值',
    tip_level        VARCHAR(8)   DEFAULT NULL COMMENT '提示级别（1-提示 2-警告 3-拦截）',
    tip_content      VARCHAR(500) DEFAULT NULL COMMENT '提示内容',
    feedback         VARCHAR(8)   DEFAULT NULL COMMENT '机构反馈（1-接受 2-申诉）',
    PRIMARY KEY (id),
    KEY idx_preitem_log (log_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='事前事中规则明细';

CREATE TABLE IF NOT EXISTS mif_fraud_sample (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    model_id         BIGINT       DEFAULT NULL COMMENT '模型ID（mif_fraud_model）',
    sample_no        VARCHAR(32)  NOT NULL COMMENT '样本编号',
    sample_type      VARCHAR(8)   DEFAULT NULL COMMENT '样本类型（1-正样本 2-负样本）',
    biz_no           VARCHAR(32)  DEFAULT NULL COMMENT '关联业务单号',
    label            VARCHAR(8)   DEFAULT NULL COMMENT '标注结果（1-欺诈 0-正常）',
    label_source     VARCHAR(8)   DEFAULT NULL COMMENT '标注来源（1-人工 2-案件结案 3-规则）',
    label_time       DATETIME     DEFAULT NULL COMMENT '标注时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_fsample_no (sample_no),
    KEY idx_fsample_model (model_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='反欺诈模型样本';

CREATE TABLE IF NOT EXISTS mif_fraud_feature_value (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    sample_id        BIGINT       DEFAULT NULL COMMENT '样本ID',
    feature_code     VARCHAR(32)  DEFAULT NULL COMMENT '特征编码',
    feature_name     VARCHAR(128) DEFAULT NULL COMMENT '特征名称',
    feature_value    DECIMAL(14,4) DEFAULT 0 COMMENT '特征值',
    calc_time        DATETIME     DEFAULT NULL COMMENT '计算时间',
    PRIMARY KEY (id),
    KEY idx_fvalue_sample (sample_id),
    KEY idx_fvalue_feature (feature_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='反欺诈特征值';

CREATE TABLE IF NOT EXISTS mif_fraud_alert (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    alert_no         VARCHAR(32)  NOT NULL COMMENT '预警编号',
    model_id         BIGINT       DEFAULT NULL COMMENT '模型ID',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    biz_no           VARCHAR(32)  DEFAULT NULL COMMENT '业务单号',
    risk_score       DECIMAL(8,4) DEFAULT 0 COMMENT '风险分值',
    risk_level       VARCHAR(8)   DEFAULT NULL COMMENT '风险等级（1-低 2-中 3-高）',
    hit_features     VARCHAR(500) DEFAULT NULL COMMENT '命中特征',
    handle_status    VARCHAR(8)   DEFAULT '0' COMMENT '处置状态（0-待核查 1-已核查 2-已排除）',
    alert_time       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '预警时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_falert_no (alert_no),
    KEY idx_falert_medins (medins_code),
    KEY idx_falert_status (handle_status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='反欺诈预警';

CREATE TABLE IF NOT EXISTS mif_drg_grouper (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    grouper_code     VARCHAR(32)  NOT NULL COMMENT '分组器编码',
    grouper_name     VARCHAR(128) DEFAULT NULL COMMENT '分组器名称',
    grouper_version  VARCHAR(32)  DEFAULT NULL COMMENT '版本号',
    drg_standard     VARCHAR(32)  DEFAULT NULL COMMENT '分组标准（CHS-DRG 2.0）',
    effective_date   DATE         DEFAULT NULL COMMENT '启用日期',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-启用 0-停用）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_grouper_code (grouper_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DRG 分组器版本';

CREATE TABLE IF NOT EXISTS mif_drg_weight (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    grouper_id       BIGINT       DEFAULT NULL COMMENT '分组器ID',
    drg_code         VARCHAR(16)  NOT NULL COMMENT 'DRG 编码',
    drg_name         VARCHAR(128) DEFAULT NULL COMMENT 'DRG 名称',
    weight           DECIMAL(10,4) DEFAULT 0 COMMENT '权重',
    year             VARCHAR(4)   DEFAULT NULL COMMENT '适用年度',
    PRIMARY KEY (id),
    UNIQUE KEY uk_drgweight (drg_code, year),
    KEY idx_drgweight_grouper (grouper_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DRG 权重';

CREATE TABLE IF NOT EXISTS mif_drg_rate (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    region           VARCHAR(64)  NOT NULL COMMENT '统筹区',
    year             VARCHAR(4)   NOT NULL COMMENT '年度',
    rate             DECIMAL(12,4) DEFAULT 0 COMMENT '费率（元/权重）',
    total_weight     DECIMAL(14,4) DEFAULT 0 COMMENT '总权重',
    total_fund       DECIMAL(16,2) DEFAULT 0 COMMENT '可分配基金',
    effective_date   DATE         DEFAULT NULL COMMENT '执行日期',
    PRIMARY KEY (id),
    UNIQUE KEY uk_drgrate (region, year)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DRG 费率';

CREATE TABLE IF NOT EXISTS mif_drg_coefficient (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    medins_level     VARCHAR(8)   DEFAULT NULL COMMENT '机构等级',
    coefficient      DECIMAL(6,4) DEFAULT 1 COMMENT '调节系数',
    year             VARCHAR(4)   DEFAULT NULL COMMENT '适用年度',
    reason           VARCHAR(255) DEFAULT NULL COMMENT '系数依据',
    PRIMARY KEY (id),
    UNIQUE KEY uk_drgcoef (medins_code, year)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DRG 调节系数';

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

CREATE TABLE IF NOT EXISTS mif_drg_deviation (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    case_id          BIGINT       DEFAULT NULL COMMENT '病例ID',
    drg_code         VARCHAR(16)  DEFAULT NULL COMMENT 'DRG 编码',
    deviation_type   VARCHAR(8)   DEFAULT NULL COMMENT '偏差类型（1-高倍率 2-低倍率 3-费用超支 4-住院日异常）',
    standard_amount  DECIMAL(12,2) DEFAULT 0 COMMENT '标准金额',
    actual_amount    DECIMAL(12,2) DEFAULT 0 COMMENT '实际金额',
    deviation_rate   DECIMAL(8,4) DEFAULT 0 COMMENT '偏差率',
    alert_flag       VARCHAR(8)   DEFAULT '0' COMMENT '是否预警（1-是 0-否）',
    PRIMARY KEY (id),
    KEY idx_drgdev_case (case_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DRG 偏差分析';

CREATE TABLE IF NOT EXISTS mif_drg_special_review (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    special_id       BIGINT       DEFAULT NULL COMMENT '特例单议ID（mif_drg_special）',
    review_no        VARCHAR(32)  DEFAULT NULL COMMENT '评审编号',
    review_round     INT          DEFAULT 1 COMMENT '评审轮次',
    reviewer         VARCHAR(64)  DEFAULT NULL COMMENT '评审专家',
    review_result    VARCHAR(8)   DEFAULT NULL COMMENT '评审结论（1-通过 0-不通过）',
    review_opinion   VARCHAR(500) DEFAULT NULL COMMENT '评审意见',
    review_time      DATETIME     DEFAULT NULL COMMENT '评审时间',
    PRIMARY KEY (id),
    KEY idx_drgrev_special (special_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DRG 特例评审';

CREATE TABLE IF NOT EXISTS mif_dip_disease (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    dip_code         VARCHAR(32)  NOT NULL COMMENT 'DIP 病种编码',
    dip_name         VARCHAR(128) DEFAULT NULL COMMENT '病种名称',
    core_diag        VARCHAR(32)  DEFAULT NULL COMMENT '核心诊断编码',
    core_oper        VARCHAR(32)  DEFAULT NULL COMMENT '核心手术编码',
    disease_type     VARCHAR(8)   DEFAULT NULL COMMENT '病种类型（1-核心病种 2-综合病种）',
    year             VARCHAR(4)   DEFAULT NULL COMMENT '适用年度',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-启用 0-停用）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_dipcode (dip_code, year)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DIP 病种目录';

CREATE TABLE IF NOT EXISTS mif_dip_score (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    dip_code         VARCHAR(32)  NOT NULL COMMENT 'DIP 病种编码',
    year             VARCHAR(4)   DEFAULT NULL COMMENT '适用年度',
    score            DECIMAL(10,4) DEFAULT 0 COMMENT '病种分值',
    avg_cost         DECIMAL(12,2) DEFAULT 0 COMMENT '历史平均费用',
    case_count       INT          DEFAULT 0 COMMENT '历史病例数',
    adjust_reason    VARCHAR(255) DEFAULT NULL COMMENT '调整说明',
    PRIMARY KEY (id),
    UNIQUE KEY uk_dipscore (dip_code, year)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DIP 病种分值';

CREATE TABLE IF NOT EXISTS mif_dip_result (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    case_id          BIGINT       DEFAULT NULL COMMENT '病例ID',
    dip_code         VARCHAR(32)  DEFAULT NULL COMMENT '入组病种',
    score            DECIMAL(10,4) DEFAULT 0 COMMENT '分值',
    point_value      DECIMAL(12,4) DEFAULT 0 COMMENT '点值',
    pay_amount       DECIMAL(12,2) DEFAULT 0 COMMENT '支付金额',
    group_time       DATETIME     DEFAULT NULL COMMENT '入组时间',
    PRIMARY KEY (id),
    KEY idx_dipresult_case (case_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DIP 入组结果';

CREATE TABLE IF NOT EXISTS mif_quality_rule_item (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    rule_id          BIGINT       DEFAULT NULL COMMENT '质控规则ID',
    rule_code        VARCHAR(32)  DEFAULT NULL COMMENT '规则编码',
    field_name       VARCHAR(64)  DEFAULT NULL COMMENT '校验字段',
    check_type       VARCHAR(8)   DEFAULT NULL COMMENT '校验类型（1-必填 2-格式 3-逻辑 4-关联）',
    check_expr       VARCHAR(500) DEFAULT NULL COMMENT '校验表达式',
    tip_level        VARCHAR(8)   DEFAULT '1' COMMENT '提示级别（1-提示 2-警告 3-错误）',
    PRIMARY KEY (id),
    KEY idx_qritem_rule (rule_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='质控规则项';

CREATE TABLE IF NOT EXISTS mif_quality_score (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    list_id          BIGINT       DEFAULT NULL COMMENT '清单ID',
    list_no          VARCHAR(32)  DEFAULT NULL COMMENT '清单编号',
    total_score      DECIMAL(8,2) DEFAULT 0 COMMENT '质控总分',
    error_count      INT          DEFAULT 0 COMMENT '错误数',
    warn_count       INT          DEFAULT 0 COMMENT '警告数',
    pass_flag        VARCHAR(8)   DEFAULT '0' COMMENT '是否通过（1-是 0-否）',
    score_time       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '评分时间',
    PRIMARY KEY (id),
    KEY idx_qscore_list (list_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='清单质控评分';

CREATE TABLE IF NOT EXISTS mif_trace_batch_detail (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    batch_id         BIGINT       DEFAULT NULL COMMENT '追溯批次ID',
    trace_code       VARCHAR(64)  DEFAULT NULL COMMENT '追溯码',
    drug_code        VARCHAR(32)  DEFAULT NULL COMMENT '药品编码',
    batch_no         VARCHAR(64)  DEFAULT NULL COMMENT '生产批号',
    verify_result    VARCHAR(8)   DEFAULT NULL COMMENT '核验结果（1-正常 2-重复 3-异常）',
    verify_time      DATETIME     DEFAULT NULL COMMENT '核验时间',
    PRIMARY KEY (id),
    KEY idx_tbatch_trace (trace_code),
    KEY idx_tbatch_batch (batch_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='追溯批次明细';

CREATE TABLE IF NOT EXISTS mif_self_check_item (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    check_id         BIGINT       DEFAULT NULL COMMENT '自查任务ID（mif_self_check）',
    item_code        VARCHAR(32)  DEFAULT NULL COMMENT '自查项编码',
    item_content     VARCHAR(500) DEFAULT NULL COMMENT '自查内容',
    self_result      VARCHAR(8)   DEFAULT NULL COMMENT '自查结果（1-合规 2-存在问题）',
    problem_desc     VARCHAR(500) DEFAULT NULL COMMENT '问题描述',
    involve_amount   DECIMAL(14,2) DEFAULT 0 COMMENT '涉及金额',
    PRIMARY KEY (id),
    KEY idx_scitem_check (check_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='自查明细项';

CREATE TABLE IF NOT EXISTS mif_self_check_rectify (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    check_id         BIGINT       DEFAULT NULL COMMENT '自查任务ID',
    item_id          BIGINT       DEFAULT NULL COMMENT '自查明细ID',
    rectify_no       VARCHAR(32)  DEFAULT NULL COMMENT '整改单号',
    rectify_measure  VARCHAR(500) DEFAULT NULL COMMENT '整改措施',
    rectify_amount   DECIMAL(14,2) DEFAULT 0 COMMENT '退款金额',
    rectify_deadline DATE         DEFAULT NULL COMMENT '整改期限',
    rectify_status   VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待整改 1-整改中 2-已完成）',
    finish_time      DATETIME     DEFAULT NULL COMMENT '完成时间',
    PRIMARY KEY (id),
    KEY idx_screct_check (check_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='自查整改';

CREATE TABLE IF NOT EXISTS mif_random_law (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    law_no           VARCHAR(32)  NOT NULL COMMENT '执法人员编号',
    law_name         VARCHAR(64)  DEFAULT NULL COMMENT '姓名',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    law_type         VARCHAR(8)   DEFAULT NULL COMMENT '执法类别（1-医保 2-卫健 3-市场监管）',
    cert_no          VARCHAR(64)  DEFAULT NULL COMMENT '执法证号',
    org_name         VARCHAR(128) DEFAULT NULL COMMENT '所属单位',
    phone            VARCHAR(32)  DEFAULT NULL COMMENT '联系电话',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-在库 0-停用）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_law_no (law_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='执法人员库';

CREATE TABLE IF NOT EXISTS mif_supervise_task (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    task_no          VARCHAR(32)  NOT NULL COMMENT '监管任务号',
    task_type        VARCHAR(8)   DEFAULT NULL COMMENT '任务类型（1-日常监管 2-专项治理 3-飞行检查 4-双随机）',
    task_name        VARCHAR(255) DEFAULT NULL COMMENT '任务名称',
    target_count     INT          DEFAULT 0 COMMENT '目标机构数',
    finish_count     INT          DEFAULT 0 COMMENT '完成数',
    start_date       DATE         DEFAULT NULL COMMENT '开始日期',
    end_date         DATE         DEFAULT NULL COMMENT '结束日期',
    task_status      VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-未开始 1-进行中 2-已完成）',
    owner            VARCHAR(64)  DEFAULT NULL COMMENT '负责人',
    PRIMARY KEY (id),
    UNIQUE KEY uk_suptask_no (task_no),
    KEY idx_suptask_status (task_status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='监管任务';
