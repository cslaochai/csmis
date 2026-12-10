-- =====================================================================
-- csmis 初始化 DDL · 结算与清单
-- 范围：结算单 · 清单 · 明细 · 审核 · 退费
-- 库：mss_insurance    表数：12
-- 说明：HIS 上传结算单、待结算业务、费用明细、审核申诉、清单与批次、退费、手工报销、就医登记。
-- 口径：MySQL 8.0 / InnoDB / utf8mb4；CREATE TABLE IF NOT EXISTS，无 DROP、无数据、无外键。
-- 来源：source/mis_backend/mis-web/src/main/resources/db/schema.sql
-- =====================================================================

-- ---------------------------------------------------------------------
-- mis_settlement  平台侧结算单（对方账）
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_settlement (
    id               BIGINT       NOT NULL COMMENT '主键',
    trade_no         VARCHAR(64)  DEFAULT NULL COMMENT 'HIS 侧流水号',
    settlement_no    VARCHAR(64)  DEFAULT NULL COMMENT '医保结算清单号',
    orig_trade_no    VARCHAR(64)  DEFAULT NULL COMMENT '被撤销流水号（2305）',
    fix_medins_code  VARCHAR(32)  DEFAULT NULL COMMENT '定点机构编码',
    bill_no          VARCHAR(64)  DEFAULT NULL COMMENT 'HIS 账单号',
    encounter_type   VARCHAR(16)  DEFAULT NULL COMMENT '就诊类型（门诊/住院）',
    patient_name     VARCHAR(64)  DEFAULT NULL COMMENT '患者姓名',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    insurance_no     VARCHAR(64)  DEFAULT NULL COMMENT '医保卡号',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '险种',
    total_amount     DECIMAL(12,2) DEFAULT 0 COMMENT '总费用',
    insurance_pay    DECIMAL(12,2) DEFAULT 0 COMMENT '院方申报统筹支付',
    personal_pay     DECIMAL(12,2) DEFAULT 0 COMMENT '院方申报个人账户支付',
    self_pay         DECIMAL(12,2) DEFAULT 0 COMMENT '院方申报现金自付',
    pool_confirm     DECIMAL(12,2) DEFAULT 0 COMMENT '平台核定统筹支付',
    account_deduct   DECIMAL(12,2) DEFAULT 0 COMMENT '2301个账实扣（撤销冲正退回个账）',
    status           INT          DEFAULT 1 COMMENT '状态（1-已接收有效 2-已撤销冲正）',
    bill_date        DATE         DEFAULT NULL COMMENT '账期日期',
    receipt_no       VARCHAR(64)  DEFAULT NULL COMMENT '医保端回执编号',
    warn_msg         VARCHAR(500) DEFAULT NULL COMMENT '平台告警（非阻断）',
    raw_payload      TEXT COMMENT '2304 原始报文',
    cancel_time      DATETIME     DEFAULT NULL COMMENT '撤销时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_sett_trade (trade_no),
    UNIQUE KEY uk_sett_settlementno (settlement_no),
    KEY idx_sett_billdate (bill_date),
    KEY idx_sett_month (fix_medins_code, bill_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='平台侧结算单（对方账）';

-- ---------------------------------------------------------------------
-- mis_pending_settle  待结算业务
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_pending_settle (
    id               BIGINT       NOT NULL COMMENT '主键',
    biz_type         INT          DEFAULT 1 COMMENT '业务类型（1-门诊 2-住院）',
    biz_no           VARCHAR(32)  DEFAULT NULL COMMENT '业务号（门诊就诊号/住院号）',
    patient_name     VARCHAR(64)  DEFAULT NULL COMMENT '患者姓名',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    id_card_mask     VARCHAR(32)  DEFAULT NULL COMMENT '脱敏身份证号',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '参保类型（职工医保/居民医保/异地就医）',
    dept             VARCHAR(64)  DEFAULT NULL COMMENT '科室',
    doctor           VARCHAR(64)  DEFAULT NULL COMMENT '医师',
    admit_days       INT          DEFAULT NULL COMMENT '住院天数',
    biz_time         DATETIME     DEFAULT NULL COMMENT '就诊/出院时间',
    status           INT          DEFAULT 1 COMMENT '状态（1-待结算 2-已结算）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_pending_biz (biz_no),
    KEY idx_pending_type (biz_type, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='待结算业务';

-- ---------------------------------------------------------------------
-- mis_bill  经办结算单
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_bill (
    id               BIGINT       NOT NULL COMMENT '主键',
    bill_no          VARCHAR(32)  DEFAULT NULL COMMENT '结算单号',
    pending_id       BIGINT       DEFAULT NULL COMMENT '来源待结算业务id',
    biz_no           VARCHAR(32)  DEFAULT NULL COMMENT '业务号（就诊号/住院号）',
    admit_days       INT          DEFAULT NULL COMMENT '住院天数',
    patient_name     VARCHAR(64)  DEFAULT NULL COMMENT '患者姓名',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    id_card_mask     VARCHAR(32)  DEFAULT NULL COMMENT '脱敏身份证号',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '参保类型',
    settle_type      VARCHAR(8)   DEFAULT NULL COMMENT '结算类型（门诊/住院）',
    dept             VARCHAR(64)  DEFAULT NULL COMMENT '科室',
    doctor           VARCHAR(64)  DEFAULT NULL COMMENT '医师',
    settle_time      DATETIME     DEFAULT NULL COMMENT '结算时间',
    status           VARCHAR(16)  DEFAULT '已结算' COMMENT '状态（已结算/待审核/已退费/异常）',
    total_amount     DECIMAL(12,2) DEFAULT 0 COMMENT '费用总额',
    insurance_pay    DECIMAL(12,2) DEFAULT 0 COMMENT '统筹支付',
    personal_account DECIMAL(12,2) DEFAULT 0 COMMENT '个人账户支付',
    cash_pay         DECIMAL(12,2) DEFAULT 0 COMMENT '现金支付',
    self_pay         DECIMAL(12,2) DEFAULT 0 COMMENT '个人自付合计',
    deductible       DECIMAL(12,2) DEFAULT 0 COMMENT '起付线',
    base_pool        DECIMAL(12,2) DEFAULT 0 COMMENT '统筹计入基数',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_bill_no (bill_no),
    KEY idx_bill_time (settle_time),
    KEY idx_bill_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='经办结算单';

-- ---------------------------------------------------------------------
-- mis_fee_item  费用明细
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_fee_item (
    id               BIGINT       NOT NULL COMMENT '主键',
    owner_type       INT          DEFAULT 1 COMMENT '归属类型（1-待结算 2-结算单）',
    owner_id         BIGINT       DEFAULT NULL COMMENT '归属单id',
    name             VARCHAR(128) DEFAULT NULL COMMENT '项目名称',
    category         VARCHAR(32)  DEFAULT NULL COMMENT '类别',
    spec             VARCHAR(64)  DEFAULT NULL COMMENT '规格',
    unit             VARCHAR(16)  DEFAULT NULL COMMENT '单位',
    yb_code          VARCHAR(32)  DEFAULT NULL COMMENT '医保编码',
    pay_class        VARCHAR(8)   DEFAULT NULL COMMENT '支付类别（甲/乙/丙）',
    self_ratio       DECIMAL(5,2) DEFAULT 0 COMMENT '乙类先行自付比例',
    insurance_ratio  DECIMAL(5,2) DEFAULT 0 COMMENT '政策报销比例',
    qty              INT          DEFAULT 1 COMMENT '数量',
    price            DECIMAL(12,2) DEFAULT 0 COMMENT '单价',
    amount           DECIMAL(12,2) DEFAULT 0 COMMENT '金额',
    reversed         TINYINT(1)   DEFAULT 0 COMMENT '是否已冲正（1-是 0-否）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_item_owner (owner_type, owner_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='费用明细';

-- ---------------------------------------------------------------------
-- mis_fee_audit  费用审核任务
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_fee_audit (
    id               BIGINT       NOT NULL COMMENT '主键',
    bill_id          BIGINT       DEFAULT NULL COMMENT '结算单id',
    bill_no          VARCHAR(32)  DEFAULT NULL COMMENT '结算单号',
    patient_name     VARCHAR(64)  DEFAULT NULL COMMENT '患者姓名',
    item_name        VARCHAR(128) DEFAULT NULL COMMENT '费用项目',
    category         VARCHAR(32)  DEFAULT NULL COMMENT '类别',
    pay_class        VARCHAR(8)   DEFAULT NULL COMMENT '支付类别（甲/乙/丙）',
    amount           DECIMAL(12,2) DEFAULT 0 COMMENT '金额',
    reason           VARCHAR(255) DEFAULT NULL COMMENT '审核要点',
    status           VARCHAR(16)  DEFAULT '待审核' COMMENT '状态（待审核/已通过/已驳回/已申诉/复审通过/复审维持/已合议）',
    appeal_reason    VARCHAR(255) DEFAULT NULL COMMENT '申诉理由（机构对被驳回费用提起申诉）',
    review_result    VARCHAR(16)  DEFAULT NULL COMMENT '复审结论（复审通过/复审维持）',
    review_opinion   VARCHAR(255) DEFAULT NULL COMMENT '复审意见',
    confer_opinion   VARCHAR(255) DEFAULT NULL COMMENT '合议意见（终裁）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_audit_bill (bill_id),
    KEY idx_audit_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='费用审核任务';

-- ---------------------------------------------------------------------
-- mis_settle_list  结算清单（医疗机构上传的清单主表）
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_settle_list (
    id               BIGINT       NOT NULL COMMENT '主键',
    list_no          VARCHAR(64) NOT NULL  COMMENT '清单编号',
    bill_id          BIGINT      DEFAULT NULL COMMENT '关联结算单ID',
    bill_no          VARCHAR(64) DEFAULT NULL COMMENT '结算单号',
    medins_code      VARCHAR(64) DEFAULT NULL COMMENT '医疗机构编码',
    medins_name      VARCHAR(128) DEFAULT NULL COMMENT '医疗机构名称',
    patient_name     VARCHAR(64) DEFAULT NULL COMMENT '患者姓名',
    id_card_mask     VARCHAR(32) DEFAULT NULL COMMENT '身份证掩码',
    insurance_type   VARCHAR(32) DEFAULT NULL COMMENT '险种',
    encounter_type   VARCHAR(32) DEFAULT NULL COMMENT '就诊类型',
    item_count       INT         DEFAULT 0 COMMENT '清单项目数',
    total_amount     DECIMAL(14,2) DEFAULT 0 COMMENT '费用总额',
    insurance_pay    DECIMAL(14,2) DEFAULT 0 COMMENT '统筹支付',
    list_version     VARCHAR(16) DEFAULT '1.0' COMMENT '清单版本',
    upload_batch_no  VARCHAR(64) DEFAULT NULL COMMENT '上传批次号',
    check_status     TINYINT     DEFAULT 0 COMMENT '质控状态（0-未质控 1-通过 2-有问题）',
    upload_time      DATETIME    DEFAULT NULL COMMENT '上传时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_settle_list_no (list_no),
    KEY idx_settle_list_bill (bill_id),
    KEY idx_settle_list_batch (upload_batch_no)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算清单（医疗机构上传的清单主表）';

-- ---------------------------------------------------------------------
-- mis_settle_batch  结算批次
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_settle_batch (
    id             BIGINT       NOT NULL COMMENT '主键',
    batch_no       VARCHAR(64) NOT NULL  COMMENT '批次号',
    batch_type     TINYINT     DEFAULT 1 COMMENT '类型（1-实时结算 2-日批 3-月度）',
    biz_date       DATE        DEFAULT NULL COMMENT '业务日期',
    month          VARCHAR(8)  DEFAULT NULL COMMENT '账期（yyyy-MM）',
    list_count     INT         DEFAULT 0 COMMENT '清单数',
    total_amount   DECIMAL(16,2) DEFAULT 0 COMMENT '费用总额',
    insurance_pay  DECIMAL(16,2) DEFAULT 0 COMMENT '统筹支付',
    status         TINYINT     DEFAULT 0 COMMENT '状态（0-上传中 1-已接收 2-已清算 3-异常）',
    upload_user    VARCHAR(64) DEFAULT NULL COMMENT '上传人',
    upload_time    DATETIME    DEFAULT NULL COMMENT '上传时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_settle_batch_no (batch_no)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算批次';

-- ---------------------------------------------------------------------
-- mis_settle_rule  结算规则（清算与扣减规则）
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_settle_rule (
    id               BIGINT       NOT NULL COMMENT '主键',
    rule_code        VARCHAR(64) NOT NULL  COMMENT '规则编码',
    rule_name        VARCHAR(128) NOT NULL  COMMENT '规则名称',
    rule_type        VARCHAR(32) DEFAULT NULL COMMENT '类型（1-扣减 2-拒付 3-加成 4-拒付比例）',
    apply_scope      VARCHAR(255) DEFAULT NULL COMMENT '适用范围',
    rule_value       DECIMAL(14,4) DEFAULT 0 COMMENT '规则值（比例或金额）',
    rule_desc        VARCHAR(500) DEFAULT NULL COMMENT '规则说明',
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
    KEY idx_settle_rule_code (rule_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算规则（清算与扣减规则）';

-- ---------------------------------------------------------------------
-- mis_refund_apply  退费申请
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_refund_apply (
    id              BIGINT       NOT NULL COMMENT '主键',
    apply_no        VARCHAR(64) NOT NULL  COMMENT '申请单号',
    bill_id         BIGINT      DEFAULT NULL COMMENT '结算单ID',
    bill_no         VARCHAR(64) DEFAULT NULL COMMENT '结算单号',
    patient_name    VARCHAR(64) DEFAULT NULL COMMENT '患者姓名',
    refund_amount   DECIMAL(14,2) DEFAULT 0 COMMENT '申请退费金额',
    refund_reason   VARCHAR(500) DEFAULT NULL COMMENT '退费原因',
    apply_user      VARCHAR(64) DEFAULT NULL COMMENT '申请人',
    apply_time      DATETIME    DEFAULT NULL COMMENT '申请时间',
    status          TINYINT     DEFAULT 0 COMMENT '状态（0-待审核 1-已通过 2-已驳回 3-已退费）',
    reviewer        VARCHAR(64) DEFAULT NULL COMMENT '审核人',
    review_opinion  VARCHAR(500) DEFAULT NULL COMMENT '审核意见',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_refund_apply_bill (bill_id)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='退费申请';

-- ---------------------------------------------------------------------
-- mis_manual_claim  手工（零星）报销
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_manual_claim (
    id               BIGINT       NOT NULL COMMENT '主键',
    claim_no         VARCHAR(64)  DEFAULT NULL COMMENT '报销单号',
    person_name      VARCHAR(64)  DEFAULT NULL COMMENT '姓名',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '险种（2-城镇职工医保 3-城乡居民医保）',
    claim_type       INT          DEFAULT 1 COMMENT '报销类型（1-门诊 2-住院 3-药店）',
    visit_date       DATE         DEFAULT NULL COMMENT '就诊日期',
    total_amount     DECIMAL(12,2) DEFAULT 0 COMMENT '费用总额',
    insurance_pay    DECIMAL(12,2) DEFAULT 0 COMMENT '统筹支付（审核核定）',
    personal_pay    DECIMAL(12,2) DEFAULT 0 COMMENT '个人自付',
    status           INT          DEFAULT 0 COMMENT '状态（0-待审核 1-已审核 2-已拨付 3-已退回）',
    apply_reason     VARCHAR(255) DEFAULT NULL COMMENT '申请事由',
    audit_opinion    VARCHAR(255) DEFAULT NULL COMMENT '审核意见',
    remark           VARCHAR(255) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_claim_status (status),
    KEY idx_claim_type (claim_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='手工（零星）报销';

-- ---------------------------------------------------------------------
-- mis_mdtrt_log  就医登记流水（2401/2402/2201）
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_mdtrt_log (
    id          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    mdtrt_id    VARCHAR(40)  NOT NULL COMMENT '就医登记号（2401 下发，结算/明细关联键）',
    psn_no      VARCHAR(64)  DEFAULT NULL COMMENT '人员编号（医保号）',
    certno      VARCHAR(32)  DEFAULT NULL COMMENT '证件号码',
    psn_name    VARCHAR(64)  DEFAULT NULL COMMENT '人员姓名',
    insutype    VARCHAR(8)   DEFAULT NULL COMMENT '险种（2职工/3居民）',
    adm_time    DATETIME     DEFAULT NULL COMMENT '入院时间',
    dchg_time   DATETIME     DEFAULT NULL COMMENT '出院时间',
    dept_name   VARCHAR(64)  DEFAULT NULL COMMENT '入院科室',
    bed_no      VARCHAR(32)  DEFAULT NULL COMMENT '床位号',
    dr_name     VARCHAR(64)  DEFAULT NULL COMMENT '主管医师',
    diag_code   VARCHAR(32)  DEFAULT NULL COMMENT '主诊断编码',
    med_type    VARCHAR(8)   DEFAULT '21' COMMENT '医疗类别（21普通住院）',
    status      INT          DEFAULT 1 COMMENT '1在院 2已出院',
    trade_no    VARCHAR(64)  DEFAULT NULL COMMENT '2401/2402 交易流水',
    create_time DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_mdtrt_id (mdtrt_id),
    KEY idx_mdtrt_certno (certno)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='就医登记流水（2401/2402/2201）';

-- ---------------------------------------------------------------------
-- mis_mdtrt_special  就医特殊属性（2406/2407）
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_mdtrt_special (
    id          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    mdtrt_id    VARCHAR(40)  NOT NULL COMMENT '就医登记号',
    certno      VARCHAR(32)  DEFAULT NULL COMMENT '证件号码',
    psn_name    VARCHAR(64)  DEFAULT NULL COMMENT '人员姓名',
    attr_type   VARCHAR(16)  NOT NULL COMMENT '住院人员就诊属性类型（地方扩展字典）',
    attr_value  VARCHAR(64)  DEFAULT NULL COMMENT '属性值',
    upload_time DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '上传时间',
    PRIMARY KEY (id),
    KEY idx_special_mdtrt (mdtrt_id),
    KEY idx_special_certno (certno)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='就医特殊属性（2406/2407）';

-- ==================== 扩展：结算分解与冲正 ====================

CREATE TABLE IF NOT EXISTS mis_settle_split (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    settle_id        BIGINT       DEFAULT NULL COMMENT '结算单ID（mis_bill）',
    settle_no        VARCHAR(32)  NOT NULL COMMENT '结算单号',
    split_type       VARCHAR(8)   NOT NULL COMMENT '分解维度（1-目录类别 2-费用类别 3-支付渠道）',
    category_code    VARCHAR(16)  DEFAULT NULL COMMENT '分类编码（甲类/乙类/丙类，药品/诊疗/耗材）',
    category_name    VARCHAR(64)  DEFAULT NULL COMMENT '分类名称',
    total_amount     DECIMAL(12,2) DEFAULT 0 COMMENT '该分类费用合计',
    base_amount      DECIMAL(12,2) DEFAULT 0 COMMENT '计入统筹基数',
    insurance_pay    DECIMAL(12,2) DEFAULT 0 COMMENT '统筹支付',
    account_pay      DECIMAL(12,2) DEFAULT 0 COMMENT '个人账户支付',
    cash_pay         DECIMAL(12,2) DEFAULT 0 COMMENT '现金支付',
    self_pay         DECIMAL(12,2) DEFAULT 0 COMMENT '个人自付',
    self_ratio       DECIMAL(6,4) DEFAULT 0 COMMENT '自付比例',
    PRIMARY KEY (id),
    KEY idx_split_settle (settle_no),
    KEY idx_split_type (split_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='费用分解明细';

CREATE TABLE IF NOT EXISTS mis_settle_reverse (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    reverse_no       VARCHAR(32)  NOT NULL COMMENT '冲正单号',
    settle_id        BIGINT       DEFAULT NULL COMMENT '原结算单ID',
    settle_no        VARCHAR(32)  DEFAULT NULL COMMENT '原结算单号',
    trade_no         VARCHAR(64)  DEFAULT NULL COMMENT '原交易流水号',
    reverse_type     VARCHAR(8)   DEFAULT '1' COMMENT '冲正类型（1-全额冲正 2-部分冲正）',
    reverse_amount   DECIMAL(12,2) DEFAULT 0 COMMENT '冲正金额',
    account_back     DECIMAL(12,2) DEFAULT 0 COMMENT '个账退回金额',
    reason           VARCHAR(255) DEFAULT NULL COMMENT '冲正原因',
    operator         VARCHAR(64)  DEFAULT NULL COMMENT '操作人',
    reverse_time     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '冲正时间',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-已冲正 0-冲正失败）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_reverse_no (reverse_no),
    KEY idx_reverse_settle (settle_no),
    KEY idx_reverse_trade (trade_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算冲正记录';

CREATE TABLE IF NOT EXISTS mis_settle_cancel (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    cancel_no        VARCHAR(32)  NOT NULL COMMENT '撤销单号',
    settle_id        BIGINT       DEFAULT NULL COMMENT '结算单ID',
    settle_no        VARCHAR(32)  DEFAULT NULL COMMENT '结算单号',
    cancel_reason    VARCHAR(255) DEFAULT NULL COMMENT '撤销原因',
    cancel_by        VARCHAR(64)  DEFAULT NULL COMMENT '撤销人',
    cancel_time      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '撤销时间',
    list_status      VARCHAR(8)   DEFAULT '0' COMMENT '清单联动状态（0-未处理 1-已作废）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_cancel_no (cancel_no),
    KEY idx_cancel_settle (settle_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算撤销记录';

CREATE TABLE IF NOT EXISTS mis_settle_adjust (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    adjust_no        VARCHAR(32)  NOT NULL COMMENT '调整单号',
    settle_id        BIGINT       DEFAULT NULL COMMENT '结算单ID',
    settle_no        VARCHAR(32)  DEFAULT NULL COMMENT '结算单号',
    adjust_type      VARCHAR(8)   DEFAULT NULL COMMENT '调整类型（1-政策补差 2-手工调账 3-差错更正）',
    adjust_field     VARCHAR(64)  DEFAULT NULL COMMENT '调整字段',
    before_amount    DECIMAL(12,2) DEFAULT 0 COMMENT '调整前',
    after_amount     DECIMAL(12,2) DEFAULT 0 COMMENT '调整后',
    diff_amount      DECIMAL(12,2) DEFAULT 0 COMMENT '差额',
    adjust_reason    VARCHAR(255) DEFAULT NULL COMMENT '调整原因',
    audit_by         VARCHAR(64)  DEFAULT NULL COMMENT '审核人',
    adjust_time      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '调整时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_adjust_no (adjust_no),
    KEY idx_adjust_settle (settle_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算调整';

CREATE TABLE IF NOT EXISTS mis_deduct_detail (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    deduct_no        VARCHAR(32)  NOT NULL COMMENT '扣款单号',
    settle_id        BIGINT       DEFAULT NULL COMMENT '结算单ID',
    settle_no        VARCHAR(32)  DEFAULT NULL COMMENT '结算单号',
    period           VARCHAR(7)   DEFAULT NULL COMMENT '账期（yyyy-MM）',
    deduct_type      VARCHAR(8)   NOT NULL COMMENT '扣款类型（1-违规拒付 2-审核扣减 3-质保金 4-追回抵扣）',
    rule_code        VARCHAR(32)  DEFAULT NULL COMMENT '命中规则编码',
    rule_name        VARCHAR(128) DEFAULT NULL COMMENT '命中规则名称',
    deduct_base      DECIMAL(12,2) DEFAULT 0 COMMENT '扣款基数',
    deduct_ratio     DECIMAL(6,4) DEFAULT 0 COMMENT '扣款比例',
    deduct_amount    DECIMAL(12,2) DEFAULT 0 COMMENT '扣款金额',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-已确认 0-已撤销）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_deduct_no (deduct_no),
    KEY idx_deduct_settle (settle_no),
    KEY idx_deduct_period (period)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='拒付扣款明细';

CREATE TABLE IF NOT EXISTS mis_pre_settle (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    pre_no           VARCHAR(32)  NOT NULL COMMENT '预结算单号',
    visit_id         BIGINT       DEFAULT NULL COMMENT '就诊ID',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    total_amount     DECIMAL(12,2) DEFAULT 0 COMMENT '费用总额',
    estimate_pay     DECIMAL(12,2) DEFAULT 0 COMMENT '预计统筹支付',
    estimate_self    DECIMAL(12,2) DEFAULT 0 COMMENT '预计个人负担',
    calc_time        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '试算时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_pre_no (pre_no),
    KEY idx_pre_visit (visit_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='预结算试算';

CREATE TABLE IF NOT EXISTS mis_settle_rule_param (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    rule_id          BIGINT       DEFAULT NULL COMMENT '规则ID（mis_settle_rule）',
    rule_code        VARCHAR(32)  DEFAULT NULL COMMENT '规则编码',
    param_key        VARCHAR(64)  NOT NULL COMMENT '参数键',
    param_value      VARCHAR(255) DEFAULT NULL COMMENT '参数值',
    param_type       VARCHAR(8)   DEFAULT '1' COMMENT '值类型（1-数值 2-比例 3-文本 4-枚举）',
    effective_start  DATE         DEFAULT NULL COMMENT '生效起',
    effective_end    DATE         DEFAULT NULL COMMENT '生效止',
    PRIMARY KEY (id),
    KEY idx_srparam_rule (rule_id),
    KEY idx_srparam_key (param_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算规则参数';

CREATE TABLE IF NOT EXISTS mis_policy_calc_log (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    trade_no         VARCHAR(64)  DEFAULT NULL COMMENT '交易流水号',
    settle_no        VARCHAR(32)  DEFAULT NULL COMMENT '结算单号',
    calc_stage       VARCHAR(32)  DEFAULT NULL COMMENT '计算阶段（目录匹配/待遇计算/分解）',
    input_snapshot   TEXT         DEFAULT NULL COMMENT '输入快照',
    output_snapshot  TEXT         DEFAULT NULL COMMENT '输出快照',
    rule_version     VARCHAR(32)  DEFAULT NULL COMMENT '规则版本',
    cost_ms          INT          DEFAULT NULL COMMENT '耗时（毫秒）',
    calc_time        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '计算时间',
    PRIMARY KEY (id),
    KEY idx_pcl_trade (trade_no),
    KEY idx_pcl_settle (settle_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='政策引擎计算日志';

-- ==================== 扩展：结算清单明细 ====================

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
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算清单项目行';

CREATE TABLE IF NOT EXISTS mis_list_diag (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    list_id          BIGINT       NOT NULL COMMENT '清单ID',
    list_no          VARCHAR(32)  DEFAULT NULL COMMENT '清单编号',
    diag_type        VARCHAR(8)   DEFAULT '1' COMMENT '诊断类型（1-主诊断 2-次诊断 3-院内感染 4-并发症）',
    diag_code        VARCHAR(32)  DEFAULT NULL COMMENT 'ICD-10 编码',
    diag_name        VARCHAR(128) DEFAULT NULL COMMENT '诊断名称',
    admit_condition  VARCHAR(8)   DEFAULT NULL COMMENT '入院病情（1-有 2-临床未确定 3-情况不明 4-无）',
    PRIMARY KEY (id),
    KEY idx_ldiag_list (list_id),
    KEY idx_ldiag_code (diag_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算清单诊断';

CREATE TABLE IF NOT EXISTS mis_list_oper (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    list_id          BIGINT       NOT NULL COMMENT '清单ID',
    list_no          VARCHAR(32)  DEFAULT NULL COMMENT '清单编号',
    oper_seq         INT          DEFAULT 1 COMMENT '手术序号',
    oper_code        VARCHAR(32)  DEFAULT NULL COMMENT 'ICD-9-CM-3 编码',
    oper_name        VARCHAR(128) DEFAULT NULL COMMENT '手术操作名称',
    oper_date        DATE         DEFAULT NULL COMMENT '手术日期',
    oper_level       VARCHAR(8)   DEFAULT NULL COMMENT '手术级别',
    surgeon          VARCHAR(64)  DEFAULT NULL COMMENT '主刀医师',
    anesthesia       VARCHAR(32)  DEFAULT NULL COMMENT '麻醉方式',
    PRIMARY KEY (id),
    KEY idx_loper_list (list_id),
    KEY idx_loper_code (oper_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算清单手术操作';

CREATE TABLE IF NOT EXISTS mis_list_version (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    list_id          BIGINT       NOT NULL COMMENT '清单ID',
    list_no          VARCHAR(32)  DEFAULT NULL COMMENT '清单编号',
    version_no       INT          DEFAULT 1 COMMENT '版本号',
    change_type      VARCHAR(8)   DEFAULT NULL COMMENT '变更类型（1-首次上传 2-修改重传 3-质控修正）',
    snapshot         LONGTEXT     DEFAULT NULL COMMENT '清单快照',
    operator         VARCHAR(64)  DEFAULT NULL COMMENT '操作人',
    change_time      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '变更时间',
    PRIMARY KEY (id),
    KEY idx_lver_list (list_id),
    UNIQUE KEY uk_lver_list_ver (list_id, version_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算清单版本';

CREATE TABLE IF NOT EXISTS mis_list_attach (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    list_id          BIGINT       NOT NULL COMMENT '清单ID',
    attach_type      VARCHAR(8)   DEFAULT NULL COMMENT '附件类型（1-病案首页 2-出院小结 3-费用明细 4-检查报告 9-其他）',
    file_id          BIGINT       DEFAULT NULL COMMENT '附件ID',
    file_name        VARCHAR(128) DEFAULT NULL COMMENT '文件名',
    upload_time      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '上传时间',
    PRIMARY KEY (id),
    KEY idx_latt_list (list_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算清单影像附件';

CREATE TABLE IF NOT EXISTS mis_list_qc_item (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    list_id          BIGINT       NOT NULL COMMENT '清单ID',
    result_id        BIGINT       DEFAULT NULL COMMENT '质控结果ID（mif_quality_result）',
    rule_code        VARCHAR(32)  DEFAULT NULL COMMENT '质控规则编码',
    rule_name        VARCHAR(128) DEFAULT NULL COMMENT '质控规则名称',
    qc_level         VARCHAR(8)   DEFAULT NULL COMMENT '质控级别（1-提示 2-警告 3-错误）',
    field_name       VARCHAR(64)  DEFAULT NULL COMMENT '问题字段',
    problem_desc     VARCHAR(500) DEFAULT NULL COMMENT '问题描述',
    fix_status       VARCHAR(8)   DEFAULT '0' COMMENT '修正状态（0-未修正 1-已修正 2-申诉中）',
    PRIMARY KEY (id),
    KEY idx_lqc_list (list_id),
    KEY idx_lqc_rule (rule_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='清单质控问题明细';

-- ==================== 扩展：支付方式与专项结算 ====================

CREATE TABLE IF NOT EXISTS mis_drg_settle (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    settle_no        VARCHAR(32)  NOT NULL COMMENT '结算单号',
    visit_id         BIGINT       DEFAULT NULL COMMENT '就诊ID',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    drg_code         VARCHAR(16)  DEFAULT NULL COMMENT 'DRG 分组编码',
    drg_name         VARCHAR(128) DEFAULT NULL COMMENT 'DRG 名称',
    grouper_version  VARCHAR(32)  DEFAULT NULL COMMENT '分组器版本',
    weight           DECIMAL(10,4) DEFAULT 0 COMMENT '权重',
    rate             DECIMAL(12,4) DEFAULT 0 COMMENT '费率',
    coefficient      DECIMAL(6,4) DEFAULT 1 COMMENT '机构系数',
    standard_amount  DECIMAL(12,2) DEFAULT 0 COMMENT '支付标准',
    actual_amount    DECIMAL(12,2) DEFAULT 0 COMMENT '实际费用',
    pay_amount       DECIMAL(12,2) DEFAULT 0 COMMENT '拨付金额',
    profit_loss      DECIMAL(12,2) DEFAULT 0 COMMENT '盈亏',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待入组 1-已入组 2-已结算 3-已调整）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_drgs_settle (settle_no),
    KEY idx_drgs_medins (medins_code),
    KEY idx_drgs_drg (drg_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='住院 DRG 结算';

CREATE TABLE IF NOT EXISTS mis_dip_settle (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    settle_no        VARCHAR(32)  NOT NULL COMMENT '结算单号',
    visit_id         BIGINT       DEFAULT NULL COMMENT '就诊ID',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    dip_code         VARCHAR(32)  DEFAULT NULL COMMENT 'DIP 病种分值编码',
    dip_name         VARCHAR(128) DEFAULT NULL COMMENT 'DIP 病种名称',
    score            DECIMAL(10,4) DEFAULT 0 COMMENT '病种分值',
    point_value      DECIMAL(12,4) DEFAULT 0 COMMENT '点值',
    pay_amount       DECIMAL(12,2) DEFAULT 0 COMMENT '拨付金额',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待入组 1-已入组 2-已结算）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_dips_settle (settle_no),
    KEY idx_dips_dip (dip_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='DIP 结算';

CREATE TABLE IF NOT EXISTS mis_special_drug_apply (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    apply_no         VARCHAR(32)  NOT NULL COMMENT '特药申请单号',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    name             VARCHAR(64)  DEFAULT NULL COMMENT '姓名',
    drug_code        VARCHAR(32)  DEFAULT NULL COMMENT '药品编码',
    drug_name        VARCHAR(128) DEFAULT NULL COMMENT '药品名称',
    indication       VARCHAR(255) DEFAULT NULL COMMENT '适应症',
    hospital_code    VARCHAR(32)  DEFAULT NULL COMMENT '责任医师所在医院',
    doctor           VARCHAR(64)  DEFAULT NULL COMMENT '责任医师',
    apply_date       DATE         DEFAULT NULL COMMENT '申请日期',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待审核 1-已批准 2-已驳回 3-已备案）',
    valid_start      DATE         DEFAULT NULL COMMENT '有效期起',
    valid_end        DATE         DEFAULT NULL COMMENT '有效期止',
    PRIMARY KEY (id),
    UNIQUE KEY uk_sdapply_no (apply_no),
    KEY idx_sdapply_person (person_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='特药使用申请';

CREATE TABLE IF NOT EXISTS mis_special_drug_use (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    apply_id         BIGINT       DEFAULT NULL COMMENT '特药申请ID',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    drug_code        VARCHAR(32)  DEFAULT NULL COMMENT '药品编码',
    use_date         DATE         DEFAULT NULL COMMENT '使用日期',
    quantity         DECIMAL(12,2) DEFAULT 0 COMMENT '数量',
    amount           DECIMAL(12,2) DEFAULT 0 COMMENT '金额',
    settle_no        VARCHAR(32)  DEFAULT NULL COMMENT '结算单号',
    pharmacy_code    VARCHAR(32)  DEFAULT NULL COMMENT '供药机构编码',
    PRIMARY KEY (id),
    KEY idx_sduse_apply (apply_id),
    KEY idx_sduse_person (person_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='特药使用登记';

CREATE TABLE IF NOT EXISTS mis_negotiation_drug (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    drug_code        VARCHAR(32)  NOT NULL COMMENT '谈判药编码',
    drug_name        VARCHAR(128) DEFAULT NULL COMMENT '药品名称',
    negotiation_year VARCHAR(4)   DEFAULT NULL COMMENT '谈判年度',
    price            DECIMAL(12,4) DEFAULT 0 COMMENT '谈判价格',
    channel_type     VARCHAR(8)   DEFAULT '1' COMMENT '供应渠道（1-医院 2-双通道药店 3-均可）',
    valid_start      DATE         DEFAULT NULL COMMENT '协议起',
    valid_end        DATE         DEFAULT NULL COMMENT '协议止',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-有效 0-已退出）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_neg_drug (drug_code, negotiation_year),
    KEY idx_neg_name (drug_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='谈判药双通道目录';

-- ==================== 扩展：票据与手工报销 ====================

CREATE TABLE IF NOT EXISTS mis_invoice_detail (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    invoice_id       BIGINT       DEFAULT NULL COMMENT '票据ID（mis_invoice）',
    invoice_no       VARCHAR(32)  DEFAULT NULL COMMENT '票据号',
    item_name        VARCHAR(128) DEFAULT NULL COMMENT '收费项目',
    quantity         DECIMAL(12,2) DEFAULT 0 COMMENT '数量',
    unit_price       DECIMAL(12,4) DEFAULT 0 COMMENT '单价',
    amount           DECIMAL(12,2) DEFAULT 0 COMMENT '金额',
    pay_type         VARCHAR(8)   DEFAULT NULL COMMENT '支付方式（1-统筹 2-个账 3-现金 4-银行卡）',
    PRIMARY KEY (id),
    KEY idx_invdet_invoice (invoice_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='票据明细';

CREATE TABLE IF NOT EXISTS mis_invoice_void (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    invoice_id       BIGINT       DEFAULT NULL COMMENT '票据ID',
    invoice_no       VARCHAR(32)  DEFAULT NULL COMMENT '票据号',
    void_reason      VARCHAR(255) DEFAULT NULL COMMENT '作废原因',
    void_by          VARCHAR(64)  DEFAULT NULL COMMENT '作废人',
    void_time        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '作废时间',
    reprint_count    INT          DEFAULT 0 COMMENT '重打次数',
    PRIMARY KEY (id),
    KEY idx_invvoid_invoice (invoice_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='票据作废';

CREATE TABLE IF NOT EXISTS mis_manual_claim_item (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    claim_id         BIGINT       NOT NULL COMMENT '手工报销ID（mis_manual_claim）',
    claim_no         VARCHAR(32)  DEFAULT NULL COMMENT '报销单号',
    item_type        VARCHAR(8)   DEFAULT NULL COMMENT '费用类型（1-药品 2-诊疗 3-材料 4-检查 5-检验）',
    item_code        VARCHAR(32)  DEFAULT NULL COMMENT '项目编码',
    item_name        VARCHAR(128) DEFAULT NULL COMMENT '项目名称',
    amount           DECIMAL(12,2) DEFAULT 0 COMMENT '金额',
    self_amount      DECIMAL(12,2) DEFAULT 0 COMMENT '自付金额',
    insurance_amount DECIMAL(12,2) DEFAULT 0 COMMENT '可报金额',
    PRIMARY KEY (id),
    KEY idx_mcitem_claim (claim_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='手工报销明细';

CREATE TABLE IF NOT EXISTS mis_manual_claim_material (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    claim_id         BIGINT       NOT NULL COMMENT '手工报销ID',
    material_type    VARCHAR(8)   DEFAULT NULL COMMENT '材料类型（1-发票 2-费用清单 3-出院小结 4-诊断证明 5-银行卡 9-其他）',
    file_id          BIGINT       DEFAULT NULL COMMENT '附件ID',
    file_name        VARCHAR(128) DEFAULT NULL COMMENT '文件名',
    verify_status    VARCHAR(8)   DEFAULT '0' COMMENT '核验状态（0-待核验 1-通过 2-不通过）',
    PRIMARY KEY (id),
    KEY idx_mcmat_claim (claim_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='手工报销材料';

-- ==================== 扩展：费用控制与批次 ====================

CREATE TABLE IF NOT EXISTS mis_settle_diff (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    diff_no          VARCHAR(32)  NOT NULL COMMENT '差异单号',
    settle_no        VARCHAR(32)  DEFAULT NULL COMMENT '结算单号',
    diff_type        VARCHAR(8)   DEFAULT NULL COMMENT '差异类型（1-金额差异 2-项目差异 3-状态差异）',
    source_amount    DECIMAL(12,2) DEFAULT 0 COMMENT '来源金额',
    target_amount    DECIMAL(12,2) DEFAULT 0 COMMENT '比对金额',
    diff_amount      DECIMAL(12,2) DEFAULT 0 COMMENT '差异金额',
    handle_status    VARCHAR(8)   DEFAULT '0' COMMENT '处理状态（0-待处理 1-已处理 2-已忽略）',
    handle_opinion   VARCHAR(255) DEFAULT NULL COMMENT '处理意见',
    PRIMARY KEY (id),
    UNIQUE KEY uk_sdiff_no (diff_no),
    KEY idx_sdiff_settle (settle_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算差异';

CREATE TABLE IF NOT EXISTS mis_fee_limit (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    limit_code       VARCHAR(32)  NOT NULL COMMENT '限额编码',
    item_code        VARCHAR(32)  DEFAULT NULL COMMENT '项目编码',
    limit_type       VARCHAR(8)   DEFAULT NULL COMMENT '限额类型（1-单次 2-日 3-月 4-年度）',
    limit_amount     DECIMAL(12,2) DEFAULT 0 COMMENT '限额金额',
    limit_times      INT          DEFAULT NULL COMMENT '限次',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '适用险种',
    effective_start  DATE         DEFAULT NULL COMMENT '生效起',
    effective_end    DATE         DEFAULT NULL COMMENT '生效止',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-启用 0-停用）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_fee_limit_code (limit_code),
    KEY idx_feelimit_item (item_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='费用限额控制';

CREATE TABLE IF NOT EXISTS mis_self_pay_ratio (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    item_code        VARCHAR(32)  NOT NULL COMMENT '项目编码',
    item_type        VARCHAR(8)   DEFAULT NULL COMMENT '项目类型（1-药品 2-诊疗 3-耗材）',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '险种',
    medins_level     VARCHAR(8)   DEFAULT NULL COMMENT '机构等级',
    self_ratio       DECIMAL(6,4) DEFAULT 0 COMMENT '自付比例',
    effective_start  DATE         DEFAULT NULL COMMENT '生效起',
    PRIMARY KEY (id),
    KEY idx_spr_item (item_code),
    KEY idx_spr_ins (insurance_type, medins_level)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='目录自付比例';

CREATE TABLE IF NOT EXISTS mis_settle_batch_detail (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    batch_id         BIGINT       NOT NULL COMMENT '批次ID（mis_settle_batch）',
    batch_no         VARCHAR(32)  DEFAULT NULL COMMENT '批次号',
    settle_no        VARCHAR(32)  DEFAULT NULL COMMENT '结算单号',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    total_amount     DECIMAL(12,2) DEFAULT 0 COMMENT '费用总额',
    pay_amount       DECIMAL(12,2) DEFAULT 0 COMMENT '拨付金额',
    deduct_amount    DECIMAL(12,2) DEFAULT 0 COMMENT '扣款金额',
    PRIMARY KEY (id),
    KEY idx_sbd_batch (batch_id),
    KEY idx_sbd_settle (settle_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算批次明细';

CREATE TABLE IF NOT EXISTS mis_settle_audit_log (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    settle_no        VARCHAR(32)  DEFAULT NULL COMMENT '结算单号',
    audit_node       VARCHAR(32)  DEFAULT NULL COMMENT '审核环节（机审/初审/复审/合议）',
    audit_result     VARCHAR(8)   DEFAULT NULL COMMENT '审核结果（1-通过 2-驳回 3-申诉 4-复审通过）',
    audit_opinion    VARCHAR(500) DEFAULT NULL COMMENT '审核意见',
    auditor          VARCHAR(64)  DEFAULT NULL COMMENT '审核人',
    audit_time       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '审核时间',
    PRIMARY KEY (id),
    KEY idx_salog_settle (settle_no),
    KEY idx_salog_time (audit_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算审核日志';

CREATE TABLE IF NOT EXISTS mis_medins_settle_summary (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    medins_code      VARCHAR(32)  NOT NULL COMMENT '机构编码',
    medins_name      VARCHAR(128) DEFAULT NULL COMMENT '机构名称',
    period           VARCHAR(7)   NOT NULL COMMENT '账期（yyyy-MM）',
    visit_count      INT          DEFAULT 0 COMMENT '结算笔数',
    person_count     INT          DEFAULT 0 COMMENT '结算人次',
    total_amount     DECIMAL(14,2) DEFAULT 0 COMMENT '费用总额',
    insurance_pay    DECIMAL(14,2) DEFAULT 0 COMMENT '统筹支付',
    account_pay      DECIMAL(14,2) DEFAULT 0 COMMENT '个账支付',
    cash_pay         DECIMAL(14,2) DEFAULT 0 COMMENT '现金支付',
    deduct_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '扣款合计',
    net_amount       DECIMAL(14,2) DEFAULT 0 COMMENT '应拨付净额',
    calc_time        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '汇总时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_mss_medins_period (medins_code, period),
    KEY idx_mss_period (period)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='机构结算汇总';
