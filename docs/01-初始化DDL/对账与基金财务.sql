-- =====================================================================
-- csmis 初始化 DDL · 对账与基金财务
-- 范围：对账 · 拨付 · 月度结算 · 基金账户
-- 库：mss_insurance    表数：11
-- 说明：月度结算、扣款拒付、拨付、对账、基金账户与流水、凭证、保证金与计提。
-- 口径：MySQL 8.0 / InnoDB / utf8mb4；CREATE TABLE IF NOT EXISTS，无 DROP、无数据、无外键。
-- 来源：source/mis_backend/mis-web/src/main/resources/db/schema.sql
-- =====================================================================

-- ---------------------------------------------------------------------
-- mis_recon  结算对账
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_recon (
    id               BIGINT       NOT NULL COMMENT '主键',
    period           VARCHAR(8)   DEFAULT NULL COMMENT '对账账期（yyyy-MM）',
    bill_count       INT          DEFAULT 0 COMMENT '平台台账笔数',
    list_count       INT          DEFAULT 0 COMMENT '机构清单笔数',
    diff_count       INT          DEFAULT 0 COMMENT '对账差异笔数',
    settle_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '结算总额',
    insurance_pay    DECIMAL(14,2) DEFAULT 0 COMMENT '机构申报统筹（台账申报汇总）',
    pool_amount      DECIMAL(14,2) DEFAULT 0 COMMENT '平台核定统筹',
    received_from_fund DECIMAL(14,2) DEFAULT 0 COMMENT '基金实际到账（财务回单）',
    diff             DECIMAL(14,2) DEFAULT 0 COMMENT '核定-申报差额（正常业务差异）',
    status           VARCHAR(16)  DEFAULT '待对账' COMMENT '状态（待对账/存在差异/已对账）',
    remark           VARCHAR(500) DEFAULT NULL COMMENT '差异核实结论',
    confirm_by       VARCHAR(64)  DEFAULT NULL COMMENT '差异确认人',
    confirm_time     DATETIME     DEFAULT NULL COMMENT '差异确认时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_recon_period (period)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算对账';

-- ---------------------------------------------------------------------
-- mis_daily_alloc  日拨付（按笔）批次
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_daily_alloc (
    id           BIGINT       NOT NULL COMMENT '主键',
    biz_date     VARCHAR(10)  DEFAULT NULL COMMENT '业务日期（yyyy-MM-dd）',
    batch_no     VARCHAR(32)  DEFAULT NULL COMMENT '日拨付批次号（YBD + yyyyMMdd）',
    settle_count INT          DEFAULT 0 COMMENT '当日结算笔数',
    total_fund   DECIMAL(12,2) DEFAULT 0 COMMENT '当日医保基金支付总额（申报统筹）',
    pay_amount   DECIMAL(12,2) DEFAULT 0 COMMENT '本次按笔拨付金额（total_fund * 日拨付比例）',
    remit_status INT          DEFAULT 0 COMMENT '回单状态（0-待拨付 1-已回单）',
    receipt_no   VARCHAR(64)  DEFAULT NULL COMMENT '银行电子回单编号',
    remark       VARCHAR(255) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_daily_batch (batch_no),
    KEY idx_daily_bizdate (biz_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='日拨付（按笔）批次';

-- ---------------------------------------------------------------------
-- mis_monthly  月度结算单
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_monthly (
    id               BIGINT       NOT NULL COMMENT '主键',
    month            VARCHAR(7)   DEFAULT NULL COMMENT '账期（yyyy-MM）',
    fix_medins_code  VARCHAR(32)  DEFAULT NULL COMMENT '定点机构编码',
    declare_count    INT          DEFAULT 0 COMMENT '申报结算单笔数',
    declare_amount   DECIMAL(12,2) DEFAULT 0 COMMENT '申报统筹合计',
    deduct_amount    DECIMAL(12,2) DEFAULT 0 COMMENT '审核扣款/拒付合计',
    reserve_amount   DECIMAL(12,2) DEFAULT 0 COMMENT '质量保证金预留',
    payable_amount   DECIMAL(12,2) DEFAULT 0 COMMENT '本月应拨付',
    allocated_amount DECIMAL(12,2) DEFAULT 0 COMMENT '已拨付',
    status           INT          DEFAULT 1 COMMENT '状态（1-已申报 2-已审核 3-已拨付 4-已清算）',
    declare_time     DATETIME     DEFAULT NULL COMMENT '申报时间',
    audit_time       DATETIME     DEFAULT NULL COMMENT '审核时间',
    allocate_time    DATETIME     DEFAULT NULL COMMENT '拨付时间',
    settle_time      DATETIME     DEFAULT NULL COMMENT '年终清算时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_monthly_month (month)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='月度结算单';

-- ---------------------------------------------------------------------
-- mis_monthly_deduct  月度扣款/拒付明细
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_monthly_deduct (
    id               BIGINT       NOT NULL COMMENT '主键',
    month            VARCHAR(7)   DEFAULT NULL COMMENT '账期（yyyy-MM）',
    trade_no         VARCHAR(64)  DEFAULT NULL COMMENT 'HIS 侧流水号',
    settlement_no    VARCHAR(64)  DEFAULT NULL COMMENT '结算清单号',
    deduct_type      INT          DEFAULT 1 COMMENT '扣款类型（1-拒付 2-审核扣款）',
    deduct_amount    DECIMAL(12,2) DEFAULT 0 COMMENT '扣款金额',
    reason           VARCHAR(255) DEFAULT NULL COMMENT '扣款原因',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_deduct_month (month)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='月度扣款/拒付明细';

-- ---------------------------------------------------------------------
-- mis_allocation  医保拨付单
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_allocation (
    id               BIGINT       NOT NULL COMMENT '主键',
    month            VARCHAR(7)   DEFAULT NULL COMMENT '账期（yyyy-MM）',
    alloc_no         VARCHAR(64)  DEFAULT NULL COMMENT '拨付单号',
    alloc_type       INT          DEFAULT 1 COMMENT '拨付类型（1-月度拨付 2-质保金返还/年清算）',
    amount           DECIMAL(12,2) DEFAULT 0 COMMENT '拨付金额',
    remark           VARCHAR(255) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_alloc_month (month)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='医保拨付单';

-- ---------------------------------------------------------------------
-- mis_carry_balance  结转余额（跨年度/跨统筹区结转）
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_carry_balance (
    id            BIGINT       NOT NULL COMMENT '主键',
    id_card       VARCHAR(32) NOT NULL  COMMENT '身份证号',
    person_name   VARCHAR(64) DEFAULT NULL COMMENT '姓名',
    carry_type    VARCHAR(32) DEFAULT NULL COMMENT '类型（1-年度结转 2-跨区转移 3-退休冻结）',
    carry_amount  DECIMAL(14,2) DEFAULT 0 COMMENT '结转金额',
    from_period   VARCHAR(16) DEFAULT NULL COMMENT '来源期间',
    to_period     VARCHAR(16) DEFAULT NULL COMMENT '去向期间',
    status        TINYINT     DEFAULT 0 COMMENT '状态（0-待结转 1-已结转 2-已退回）',
    carry_time    DATETIME    DEFAULT NULL COMMENT '结转时间',
    operator      VARCHAR(64) DEFAULT NULL COMMENT '经办人',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_carry_balance_idcard (id_card)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结转余额（跨年度/跨统筹区结转）';

-- ---------------------------------------------------------------------
-- mis_fund_account  医保基金账户
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_fund_account (
    id            BIGINT       NOT NULL COMMENT '主键',
    account_code  VARCHAR(64) NOT NULL  COMMENT '账户编码',
    account_name  VARCHAR(128) NOT NULL  COMMENT '账户名称',
    account_type  TINYINT     DEFAULT 1 COMMENT '类型（1-统筹基金 2-个人账户 3-风险金 4-保证金）',
    balance       DECIMAL(16,2) DEFAULT 0 COMMENT '账户余额',
    region        VARCHAR(64) DEFAULT NULL COMMENT '所属统筹区',
    currency      VARCHAR(8)  DEFAULT 'CNY' COMMENT '币种',
    status        TINYINT     DEFAULT 1 COMMENT '状态（1-正常 2-冻结 3-注销）',
    open_date     DATE        DEFAULT NULL COMMENT '开户日期',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_fund_account_code (account_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='医保基金账户';

-- ---------------------------------------------------------------------
-- mis_fund_txn  基金收支流水
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_fund_txn (
    id             BIGINT       NOT NULL COMMENT '主键',
    txn_no         VARCHAR(64) NOT NULL  COMMENT '流水号',
    account_code   VARCHAR(64) DEFAULT NULL COMMENT '账户编码',
    txn_type       TINYINT     DEFAULT 0 COMMENT '类型（1-收入 2-支出 3-拨入 4-拨出 5-调拨）',
    txn_direction  TINYINT     DEFAULT 1 COMMENT '方向（1-收入 2-支出）',
    amount         DECIMAL(16,2) DEFAULT 0 COMMENT '金额',
    balance_after  DECIMAL(16,2) DEFAULT 0 COMMENT '交易后余额',
    ref_type       VARCHAR(32) DEFAULT NULL COMMENT '来源单据类型',
    ref_no         VARCHAR(64) DEFAULT NULL COMMENT '来源单据号',
    summary        VARCHAR(255) DEFAULT NULL COMMENT '摘要',
    txn_date       DATE        DEFAULT NULL COMMENT '业务日期',
    operator       VARCHAR(64) DEFAULT NULL COMMENT '经办人',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_fund_txn_account (account_code),
    KEY idx_fund_txn_date (txn_date)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='基金收支流水';

-- ---------------------------------------------------------------------
-- mis_invoice  结算凭证
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_invoice (
    id            BIGINT       NOT NULL COMMENT '主键',
    invoice_no    VARCHAR(64) NOT NULL  COMMENT '凭证号',
    month         VARCHAR(8)  DEFAULT NULL COMMENT '账期（yyyy-MM）',
    medins_code   VARCHAR(64) DEFAULT NULL COMMENT '机构编码',
    medins_name   VARCHAR(128) DEFAULT NULL COMMENT '机构名称',
    bill_count    INT         DEFAULT 0 COMMENT '结算笔数',
    amount        DECIMAL(16,2) DEFAULT 0 COMMENT '金额',
    invoice_type  TINYINT     DEFAULT 1 COMMENT '类型（1-拨付 2-拒付 3-扣款 4-清算）',
    status        TINYINT     DEFAULT 0 COMMENT '状态（0-待生成 1-已生成 2-已回单）',
    receipt_no    VARCHAR(64) DEFAULT NULL COMMENT '回单号',
    create_time   DATETIME    DEFAULT NULL COMMENT '生成时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_invoice_no (invoice_no)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结算凭证';

-- ---------------------------------------------------------------------
-- mis_deposit  定点机构保证金
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_deposit (
    id                BIGINT       NOT NULL COMMENT '主键',
    medins_code       VARCHAR(64) NOT NULL  COMMENT '机构编码',
    medins_name       VARCHAR(128) DEFAULT NULL COMMENT '机构名称',
    deposit_amount    DECIMAL(16,2) DEFAULT 0 COMMENT '保证金金额',
    frozen_amount     DECIMAL(16,2) DEFAULT 0 COMMENT '已冻结金额',
    available_amount  DECIMAL(16,2) DEFAULT 0 COMMENT '可用余额',
    ratio             DECIMAL(6,4) DEFAULT 0 COMMENT '预留比例',
    status            TINYINT     DEFAULT 1 COMMENT '状态（1-正常 2-冻结 3-退回）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_deposit_medins (medins_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='定点机构保证金';

-- ---------------------------------------------------------------------
-- mis_accumulate  基金计提
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS mis_accumulate (
    id                 BIGINT       NOT NULL COMMENT '主键',
    accumulate_no      VARCHAR(64) NOT NULL  COMMENT '计提单号',
    month              VARCHAR(8)  DEFAULT NULL COMMENT '账期',
    insure_type        VARCHAR(32) DEFAULT NULL COMMENT '险种',
    base_amount        DECIMAL(16,2) DEFAULT 0 COMMENT '计提基数（缴费收入）',
    accumulate_amount  DECIMAL(16,2) DEFAULT 0 COMMENT '计提金额',
    risk_amount        DECIMAL(16,2) DEFAULT 0 COMMENT '风险金提取',
    accumulate_date    DATE        DEFAULT NULL COMMENT '计提日期',
    status             TINYINT     DEFAULT 0 COMMENT '状态（0-待计提 1-已计提）',
    operator           VARCHAR(64) DEFAULT NULL COMMENT '经办人',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_accumulate_month (month)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='基金计提';

-- ==================== 扩展：基金财务核算 ====================

CREATE TABLE IF NOT EXISTS mis_fin_subject (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    subject_code     VARCHAR(32)  NOT NULL COMMENT '科目编码',
    subject_name     VARCHAR(128) NOT NULL COMMENT '科目名称',
    parent_code      VARCHAR(32)  DEFAULT NULL COMMENT '上级科目编码',
    subject_level    INT          DEFAULT 1 COMMENT '科目级次',
    subject_type     VARCHAR(8)   DEFAULT NULL COMMENT '科目类型（1-资产 2-负债 3-净资产 4-收入 5-支出）',
    direction        VARCHAR(8)   DEFAULT '1' COMMENT '余额方向（1-借 2-贷）',
    is_leaf          VARCHAR(8)   DEFAULT '1' COMMENT '是否末级（1-是 0-否）',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-启用 0-停用）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_fin_subject (subject_code),
    KEY idx_fin_subject_parent (parent_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='会计科目';

CREATE TABLE IF NOT EXISTS mis_fin_period (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    period           VARCHAR(7)   NOT NULL COMMENT '会计期间（yyyy-MM）',
    start_date       DATE         DEFAULT NULL COMMENT '期间起',
    end_date         DATE         DEFAULT NULL COMMENT '期间止',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-开放 1-已结账 2-已年结）',
    close_by         VARCHAR(64)  DEFAULT NULL COMMENT '结账人',
    close_time       DATETIME     DEFAULT NULL COMMENT '结账时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_fin_period (period)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='会计期间';

CREATE TABLE IF NOT EXISTS mis_fin_voucher (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    voucher_no       VARCHAR(32)  NOT NULL COMMENT '凭证号',
    voucher_word     VARCHAR(8)   DEFAULT '记' COMMENT '凭证字',
    period           VARCHAR(7)   NOT NULL COMMENT '会计期间（yyyy-MM）',
    voucher_date     DATE         DEFAULT NULL COMMENT '凭证日期',
    biz_type         VARCHAR(32)  DEFAULT NULL COMMENT '业务类型（拨付/追回/计提/利息/上解）',
    biz_no           VARCHAR(32)  DEFAULT NULL COMMENT '业务单号',
    summary          VARCHAR(255) DEFAULT NULL COMMENT '摘要',
    debit_total      DECIMAL(14,2) DEFAULT 0 COMMENT '借方合计',
    credit_total     DECIMAL(14,2) DEFAULT 0 COMMENT '贷方合计',
    attach_count     INT          DEFAULT 0 COMMENT '附单据数',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-草稿 1-已审核 2-已记账 3-已作废）',
    audit_by         VARCHAR(64)  DEFAULT NULL COMMENT '审核人',
    audit_time       DATETIME     DEFAULT NULL COMMENT '审核时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_voucher_no (period, voucher_word, voucher_no),
    KEY idx_voucher_biz (biz_no),
    KEY idx_voucher_period (period)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='记账凭证';

CREATE TABLE IF NOT EXISTS mis_fin_voucher_entry (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    voucher_id       BIGINT       NOT NULL COMMENT '凭证ID',
    entry_seq        INT          DEFAULT 1 COMMENT '分录序号',
    subject_code     VARCHAR(32)  NOT NULL COMMENT '科目编码',
    subject_name     VARCHAR(128) DEFAULT NULL COMMENT '科目名称',
    summary          VARCHAR(255) DEFAULT NULL COMMENT '摘要',
    debit_amount     DECIMAL(14,2) DEFAULT 0 COMMENT '借方金额',
    credit_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '贷方金额',
    dept_code        VARCHAR(32)  DEFAULT NULL COMMENT '核算部门',
    fund_type        VARCHAR(8)   DEFAULT NULL COMMENT '基金类型（1-统筹 2-个账 3-大病 4-救助）',
    PRIMARY KEY (id),
    KEY idx_ventry_voucher (voucher_id),
    KEY idx_ventry_subject (subject_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='凭证分录';

CREATE TABLE IF NOT EXISTS mis_fin_balance (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    period           VARCHAR(7)   NOT NULL COMMENT '会计期间',
    subject_code     VARCHAR(32)  NOT NULL COMMENT '科目编码',
    begin_debit      DECIMAL(14,2) DEFAULT 0 COMMENT '期初借方',
    begin_credit     DECIMAL(14,2) DEFAULT 0 COMMENT '期初贷方',
    period_debit     DECIMAL(14,2) DEFAULT 0 COMMENT '本期借方',
    period_credit    DECIMAL(14,2) DEFAULT 0 COMMENT '本期贷方',
    end_debit        DECIMAL(14,2) DEFAULT 0 COMMENT '期末借方',
    end_credit       DECIMAL(14,2) DEFAULT 0 COMMENT '期末贷方',
    calc_time        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '计算时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_fin_balance (period, subject_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='科目余额';

CREATE TABLE IF NOT EXISTS mis_fin_voucher_template (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    template_code    VARCHAR(32)  NOT NULL COMMENT '模板编码',
    template_name    VARCHAR(128) DEFAULT NULL COMMENT '模板名称',
    biz_type         VARCHAR(32)  DEFAULT NULL COMMENT '适用业务类型',
    entries          TEXT         DEFAULT NULL COMMENT '分录模板（科目/借贷方向/取数规则）',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-启用 0-停用）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_vtpl_code (template_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='凭证模板';

CREATE TABLE IF NOT EXISTS mis_fin_bank_account (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    account_code     VARCHAR(32)  NOT NULL COMMENT '账户编码',
    account_name     VARCHAR(128) DEFAULT NULL COMMENT '账户名称',
    bank_name        VARCHAR(128) DEFAULT NULL COMMENT '开户银行',
    bank_account     VARCHAR(64)  DEFAULT NULL COMMENT '银行账号',
    account_type     VARCHAR(8)   DEFAULT NULL COMMENT '账户类型（1-基金支出户 2-基金收入户 3-财政专户）',
    fund_type        VARCHAR(8)   DEFAULT NULL COMMENT '基金类型',
    balance          DECIMAL(14,2) DEFAULT 0 COMMENT '账户余额',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-正常 0-停用）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_fin_account (account_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='基金银行账户';

CREATE TABLE IF NOT EXISTS mis_fin_special_account (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    account_code     VARCHAR(32)  NOT NULL COMMENT '专户编码',
    account_name     VARCHAR(128) DEFAULT NULL COMMENT '专户名称',
    fund_type        VARCHAR(8)   DEFAULT NULL COMMENT '基金类型',
    balance          DECIMAL(14,2) DEFAULT 0 COMMENT '专户余额',
    last_in_date     DATE         DEFAULT NULL COMMENT '最近入账日期',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-正常 0-销户）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_special_acct (account_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='基金财政专户';

CREATE TABLE IF NOT EXISTS mis_pay_order (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    order_no         VARCHAR(32)  NOT NULL COMMENT '支付指令号',
    pay_type         VARCHAR(8)   DEFAULT NULL COMMENT '支付类型（1-月度拨付 2-日拨付 3-手工报销 4-退费 5-救助 6-质保金返还）',
    payee_type       VARCHAR(8)   DEFAULT NULL COMMENT '收款方类型（1-定点机构 2-参保人 3-其他）',
    payee_code       VARCHAR(32)  DEFAULT NULL COMMENT '收款方编码',
    payee_name       VARCHAR(128) DEFAULT NULL COMMENT '收款方名称',
    payee_account    VARCHAR(64)  DEFAULT NULL COMMENT '收款账号',
    payee_bank       VARCHAR(128) DEFAULT NULL COMMENT '收款银行',
    amount           DECIMAL(14,2) DEFAULT 0 COMMENT '支付金额',
    biz_no           VARCHAR(32)  DEFAULT NULL COMMENT '关联业务单号',
    pay_status       VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待发送 1-已发送 2-已成功 3-已失败 4-已撤销）',
    send_time        DATETIME     DEFAULT NULL COMMENT '发送时间',
    finish_time      DATETIME     DEFAULT NULL COMMENT '完成时间',
    fail_reason      VARCHAR(255) DEFAULT NULL COMMENT '失败原因',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_payorder_no (order_no),
    KEY idx_payorder_status (pay_status),
    KEY idx_payorder_biz (biz_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='基金支付指令';

CREATE TABLE IF NOT EXISTS mis_pay_receipt (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    order_id         BIGINT       DEFAULT NULL COMMENT '支付指令ID',
    order_no         VARCHAR(32)  DEFAULT NULL COMMENT '支付指令号',
    bank_serial      VARCHAR(64)  DEFAULT NULL COMMENT '银行流水号',
    amount           DECIMAL(14,2) DEFAULT 0 COMMENT '回单金额',
    receipt_date     DATE         DEFAULT NULL COMMENT '回单日期',
    receipt_status   VARCHAR(8)   DEFAULT '1' COMMENT '回单状态（1-成功 2-失败 3-退票）',
    file_id          BIGINT       DEFAULT NULL COMMENT '回单附件ID',
    PRIMARY KEY (id),
    KEY idx_payrcpt_order (order_no),
    KEY idx_payrcpt_serial (bank_serial)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='支付回单';

CREATE TABLE IF NOT EXISTS mis_fin_fund_daily (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    stat_date        DATE         NOT NULL COMMENT '统计日期',
    fund_type        VARCHAR(8)   DEFAULT NULL COMMENT '基金类型',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '险种',
    begin_balance    DECIMAL(14,2) DEFAULT 0 COMMENT '期初余额',
    income_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '收入合计',
    expense_amount   DECIMAL(14,2) DEFAULT 0 COMMENT '支出合计',
    end_balance      DECIMAL(14,2) DEFAULT 0 COMMENT '期末余额',
    calc_time        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '生成时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_fund_daily (stat_date, fund_type, insurance_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='基金收支日报';

CREATE TABLE IF NOT EXISTS mis_fin_fund_monthly (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    period           VARCHAR(7)   NOT NULL COMMENT '账期（yyyy-MM）',
    fund_type        VARCHAR(8)   DEFAULT NULL COMMENT '基金类型',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '险种',
    begin_balance    DECIMAL(14,2) DEFAULT 0 COMMENT '期初余额',
    income_total     DECIMAL(14,2) DEFAULT 0 COMMENT '收入合计',
    expense_total    DECIMAL(14,2) DEFAULT 0 COMMENT '支出合计',
    end_balance      DECIMAL(14,2) DEFAULT 0 COMMENT '期末余额',
    calc_time        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '生成时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_fund_monthly (period, fund_type, insurance_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='基金收支月报';

CREATE TABLE IF NOT EXISTS mis_fin_budget (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    budget_year      VARCHAR(4)   NOT NULL COMMENT '预算年度',
    budget_type      VARCHAR(8)   DEFAULT NULL COMMENT '预算类型（1-收入 2-支出）',
    fund_type        VARCHAR(8)   DEFAULT NULL COMMENT '基金类型',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '险种',
    budget_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '预算金额',
    approve_status   VARCHAR(8)   DEFAULT '0' COMMENT '审批状态（0-编制 1-已审批）',
    approve_by       VARCHAR(64)  DEFAULT NULL COMMENT '审批人',
    approve_time     DATETIME     DEFAULT NULL COMMENT '审批时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_budget (budget_year, budget_type, fund_type, insurance_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='基金预算';

CREATE TABLE IF NOT EXISTS mis_fin_budget_exec (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    budget_id        BIGINT       DEFAULT NULL COMMENT '预算ID',
    period           VARCHAR(7)   NOT NULL COMMENT '期间（yyyy-MM）',
    plan_amount      DECIMAL(14,2) DEFAULT 0 COMMENT '计划金额',
    actual_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '实际金额',
    exec_rate        DECIMAL(8,4) DEFAULT 0 COMMENT '执行率',
    diff_amount      DECIMAL(14,2) DEFAULT 0 COMMENT '差额',
    PRIMARY KEY (id),
    KEY idx_bexec_budget (budget_id),
    KEY idx_bexec_period (period)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='预算执行';

CREATE TABLE IF NOT EXISTS mis_fin_interest (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    interest_no      VARCHAR(32)  NOT NULL COMMENT '利息单号',
    account_code     VARCHAR(32)  DEFAULT NULL COMMENT '账户编码',
    interest_period  VARCHAR(7)   DEFAULT NULL COMMENT '计息期间',
    rate             DECIMAL(8,4) DEFAULT 0 COMMENT '利率',
    principal        DECIMAL(14,2) DEFAULT 0 COMMENT '计息本金',
    interest_amount  DECIMAL(14,2) DEFAULT 0 COMMENT '利息金额',
    in_date          DATE         DEFAULT NULL COMMENT '入账日期',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待入账 1-已入账）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_interest_no (interest_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='基金利息收入';

CREATE TABLE IF NOT EXISTS mis_fin_reserve (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    reserve_no       VARCHAR(32)  NOT NULL COMMENT '质保金单号',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    medins_name      VARCHAR(128) DEFAULT NULL COMMENT '机构名称',
    period           VARCHAR(7)   DEFAULT NULL COMMENT '账期',
    base_amount      DECIMAL(14,2) DEFAULT 0 COMMENT '计提基数',
    reserve_ratio    DECIMAL(6,4) DEFAULT 0 COMMENT '预留比例',
    reserve_amount   DECIMAL(14,2) DEFAULT 0 COMMENT '预留金额',
    returned_amount  DECIMAL(14,2) DEFAULT 0 COMMENT '已返还金额',
    balance          DECIMAL(14,2) DEFAULT 0 COMMENT '结余',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-预留中 1-部分返还 2-已返还）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_reserve_no (reserve_no),
    KEY idx_reserve_medins (medins_code, period)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='质量保证金台账';

CREATE TABLE IF NOT EXISTS mis_fin_reserve_return (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    return_no        VARCHAR(32)  NOT NULL COMMENT '返还单号',
    reserve_id       BIGINT       DEFAULT NULL COMMENT '质保金台账ID',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    return_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '返还金额',
    deduct_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '扣减金额',
    return_reason    VARCHAR(255) DEFAULT NULL COMMENT '返还/扣减原因',
    audit_status     VARCHAR(8)   DEFAULT '0' COMMENT '审批状态（0-待审 1-已批 2-已付）',
    return_time      DATETIME     DEFAULT NULL COMMENT '返还时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_rreturn_no (return_no),
    KEY idx_rreturn_reserve (reserve_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='质保金返还';

CREATE TABLE IF NOT EXISTS mis_fin_year_clear (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    clear_no         VARCHAR(32)  NOT NULL COMMENT '清算单号',
    clear_year       VARCHAR(4)   NOT NULL COMMENT '清算年度',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    medins_name      VARCHAR(128) DEFAULT NULL COMMENT '机构名称',
    payable_amount   DECIMAL(14,2) DEFAULT 0 COMMENT '应付清算金额',
    reserved_amount  DECIMAL(14,2) DEFAULT 0 COMMENT '预留返还',
    deduct_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '扣减金额',
    final_amount     DECIMAL(14,2) DEFAULT 0 COMMENT '最终清算金额',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待清算 1-已清算 2-已拨付）',
    clear_time       DATETIME     DEFAULT NULL COMMENT '清算时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_yclear_no (clear_no),
    KEY idx_yclear_year (clear_year, medins_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='年终清算';

CREATE TABLE IF NOT EXISTS mis_fin_transfer_in (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    transfer_no      VARCHAR(32)  NOT NULL COMMENT '上解单号',
    transfer_type    VARCHAR(8)   DEFAULT '1' COMMENT '上解类型（1-市级上解省级 2-区县上解市级）',
    from_region      VARCHAR(64)  DEFAULT NULL COMMENT '上解方',
    to_region        VARCHAR(64)  DEFAULT NULL COMMENT '接收方',
    amount           DECIMAL(14,2) DEFAULT 0 COMMENT '上解金额',
    period           VARCHAR(7)   DEFAULT NULL COMMENT '所属期',
    transfer_date    DATE         DEFAULT NULL COMMENT '上解日期',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待上解 1-已上解）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_tin_no (transfer_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='基金上解';

CREATE TABLE IF NOT EXISTS mis_fin_transfer_out (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    transfer_no      VARCHAR(32)  NOT NULL COMMENT '下拨单号',
    from_region      VARCHAR(64)  DEFAULT NULL COMMENT '拨出方',
    to_region        VARCHAR(64)  DEFAULT NULL COMMENT '接收方',
    amount           DECIMAL(14,2) DEFAULT 0 COMMENT '下拨金额',
    period           VARCHAR(7)   DEFAULT NULL COMMENT '所属期',
    transfer_date    DATE         DEFAULT NULL COMMENT '下拨日期',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待下拨 1-已下拨）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_tout_no (transfer_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='基金下拨';

CREATE TABLE IF NOT EXISTS mis_fin_advance (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    advance_no       VARCHAR(32)  NOT NULL COMMENT '预付单号',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    medins_name      VARCHAR(128) DEFAULT NULL COMMENT '机构名称',
    advance_type     VARCHAR(8)   DEFAULT '1' COMMENT '预付类型（1-总额预付 2-单病种预付）',
    amount           DECIMAL(14,2) DEFAULT 0 COMMENT '预付金额',
    offset_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '已抵扣金额',
    balance          DECIMAL(14,2) DEFAULT 0 COMMENT '预付余额',
    pay_date         DATE         DEFAULT NULL COMMENT '预付日期',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待付 1-已付 2-已抵扣完）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_advance_no (advance_no),
    KEY idx_advance_medins (medins_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='基金预付金';

CREATE TABLE IF NOT EXISTS mis_fin_advance_offset (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    advance_id       BIGINT       DEFAULT NULL COMMENT '预付金ID',
    period           VARCHAR(7)   DEFAULT NULL COMMENT '抵扣账期',
    offset_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '抵扣金额',
    settle_batch     VARCHAR(32)  DEFAULT NULL COMMENT '结算批次号',
    offset_time      DATETIME     DEFAULT NULL COMMENT '抵扣时间',
    PRIMARY KEY (id),
    KEY idx_aoffset_advance (advance_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='预付金抵扣';

CREATE TABLE IF NOT EXISTS mis_fin_recovery (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    recovery_no      VARCHAR(32)  NOT NULL COMMENT '追回入账单号',
    recover_id       BIGINT       DEFAULT NULL COMMENT '追回单ID（mif_recover）',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    amount           DECIMAL(14,2) DEFAULT 0 COMMENT '追回金额',
    account_date     DATE         DEFAULT NULL COMMENT '入账日期',
    voucher_id       BIGINT       DEFAULT NULL COMMENT '凭证ID',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待入账 1-已入账）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_frecovery_no (recovery_no),
    KEY idx_frecovery_recover (recover_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='基金追回入账';

CREATE TABLE IF NOT EXISTS mis_fund_flow (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    stat_date        DATE         NOT NULL COMMENT '统计日期',
    region           VARCHAR(64)  DEFAULT NULL COMMENT '统筹区',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '险种',
    fund_type        VARCHAR(8)   DEFAULT NULL COMMENT '基金类型',
    inflow           DECIMAL(14,2) DEFAULT 0 COMMENT '流入',
    outflow          DECIMAL(14,2) DEFAULT 0 COMMENT '流出',
    net_flow         DECIMAL(14,2) DEFAULT 0 COMMENT '净流量',
    calc_time        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '生成时间',
    PRIMARY KEY (id),
    KEY idx_flow_date (stat_date),
    KEY idx_flow_medins (medins_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='基金流量分析';

CREATE TABLE IF NOT EXISTS mis_fin_report_def (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    report_code      VARCHAR(32)  NOT NULL COMMENT '报表编码',
    report_name      VARCHAR(128) DEFAULT NULL COMMENT '报表名称',
    report_type      VARCHAR(8)   DEFAULT NULL COMMENT '报表类型（1-资产负债表 2-收支表 3-基金报表）',
    period_type      VARCHAR(8)   DEFAULT '2' COMMENT '周期（1-日 2-月 3-季 4-年）',
    sql_template     TEXT         DEFAULT NULL COMMENT '取数 SQL 模板',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-启用 0-停用）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_finreport_code (report_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='财务报表定义';

-- ==================== 扩展：对账与拨付 ====================

CREATE TABLE IF NOT EXISTS mis_recon_bill (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    bill_no          VARCHAR(32)  NOT NULL COMMENT '账单号',
    recon_type       VARCHAR(8)   NOT NULL COMMENT '对账类型（1-总账 3201 2-明细账 3202）',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    medins_name      VARCHAR(128) DEFAULT NULL COMMENT '机构名称',
    period           VARCHAR(7)   DEFAULT NULL COMMENT '账期（yyyy-MM）',
    bill_count       INT          DEFAULT 0 COMMENT '账单笔数',
    bill_amount      DECIMAL(14,2) DEFAULT 0 COMMENT '账单金额',
    upload_time      DATETIME     DEFAULT NULL COMMENT '上传时间',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待对账 1-对账中 2-已对账 3-有差异）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_recon_bill_no (bill_no),
    KEY idx_rbill_medins (medins_code, period)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='对账账单（3201/3202）';

CREATE TABLE IF NOT EXISTS mis_recon_task (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    task_no          VARCHAR(32)  NOT NULL COMMENT '对账任务号',
    bill_id          BIGINT       DEFAULT NULL COMMENT '账单ID',
    period           VARCHAR(7)   DEFAULT NULL COMMENT '账期',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    platform_count   INT          DEFAULT 0 COMMENT '平台笔数',
    platform_amount  DECIMAL(14,2) DEFAULT 0 COMMENT '平台金额',
    medins_count     INT          DEFAULT 0 COMMENT '机构笔数',
    medins_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '机构金额',
    diff_count       INT          DEFAULT 0 COMMENT '差异笔数',
    diff_amount      DECIMAL(14,2) DEFAULT 0 COMMENT '差异金额',
    task_status      VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待对账 1-对账中 2-已对账 3-差异待确认）',
    task_time        DATETIME     DEFAULT NULL COMMENT '对账时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_recon_task_no (task_no),
    KEY idx_rtask_period (period, medins_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='对账任务';

CREATE TABLE IF NOT EXISTS mis_recon_detail (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    task_id          BIGINT       DEFAULT NULL COMMENT '对账任务ID',
    settle_no        VARCHAR(32)  DEFAULT NULL COMMENT '结算单号',
    bill_no          VARCHAR(32)  DEFAULT NULL COMMENT '账单号',
    trade_no         VARCHAR(64)  DEFAULT NULL COMMENT '交易流水号',
    platform_amount  DECIMAL(14,2) DEFAULT 0 COMMENT '平台金额',
    medins_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '机构金额',
    diff_amount      DECIMAL(14,2) DEFAULT 0 COMMENT '差异金额',
    diff_type        VARCHAR(8)   DEFAULT NULL COMMENT '差异类型（1-平台多 2-平台少 3-单边账）',
    match_status     VARCHAR(8)   DEFAULT '0' COMMENT '匹配状态（0-未匹配 1-已匹配 2-差异）',
    PRIMARY KEY (id),
    KEY idx_rdetail_task (task_id),
    KEY idx_rdetail_settle (settle_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='对账明细';

CREATE TABLE IF NOT EXISTS mis_recon_confirm (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    task_id          BIGINT       DEFAULT NULL COMMENT '对账任务ID',
    diff_id          BIGINT       DEFAULT NULL COMMENT '对账明细ID',
    confirm_result   VARCHAR(8)   DEFAULT NULL COMMENT '确认结果（1-认可平台 2-认可机构 3-双方调整）',
    confirm_opinion  VARCHAR(255) DEFAULT NULL COMMENT '确认意见',
    confirm_by       VARCHAR(64)  DEFAULT NULL COMMENT '确认人',
    confirm_time     DATETIME     DEFAULT NULL COMMENT '确认时间',
    PRIMARY KEY (id),
    KEY idx_rconfirm_task (task_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='对账差异确认';

CREATE TABLE IF NOT EXISTS mis_recon_summary (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    period           VARCHAR(7)   NOT NULL COMMENT '账期',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    total_count      INT          DEFAULT 0 COMMENT '总笔数',
    matched_count    INT          DEFAULT 0 COMMENT '匹配笔数',
    diff_count       INT          DEFAULT 0 COMMENT '差异笔数',
    match_rate       DECIMAL(8,4) DEFAULT 0 COMMENT '匹配率',
    calc_time        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '生成时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_recon_sum (period, medins_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='对账汇总';

CREATE TABLE IF NOT EXISTS mis_recon_diff (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    diff_no          VARCHAR(32)  NOT NULL COMMENT '差异单号',
    task_id          BIGINT       DEFAULT NULL COMMENT '对账任务ID',
    settle_no        VARCHAR(32)  DEFAULT NULL COMMENT '结算单号',
    diff_type        VARCHAR(8)   DEFAULT NULL COMMENT '差异原因（1-金额不符 2-明细缺失 3-重复上传）',
    diff_amount      DECIMAL(14,2) DEFAULT 0 COMMENT '差异金额',
    handle_status    VARCHAR(8)   DEFAULT '0' COMMENT '处理状态（0-待处理 1-已处理 2-已忽略）',
    handle_opinion   VARCHAR(255) DEFAULT NULL COMMENT '处理意见',
    handle_by        VARCHAR(64)  DEFAULT NULL COMMENT '处理人',
    handle_time      DATETIME     DEFAULT NULL COMMENT '处理时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_recon_diff_no (diff_no),
    KEY idx_rdiff_task (task_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='对账差异明细';

CREATE TABLE IF NOT EXISTS mis_urge_report (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    urge_no          VARCHAR(32)  NOT NULL COMMENT '催报单号',
    period           VARCHAR(7)   DEFAULT NULL COMMENT '账期',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    medins_name      VARCHAR(128) DEFAULT NULL COMMENT '机构名称',
    urge_reason      VARCHAR(255) DEFAULT NULL COMMENT '催报原因（未报盘/差异未确认/清单缺失）',
    urge_count       INT          DEFAULT 1 COMMENT '催报次数',
    last_urge_time   DATETIME     DEFAULT NULL COMMENT '最近催报时间',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待反馈 1-已反馈 2-已关闭）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_urge_no (urge_no),
    KEY idx_urge_medins (medins_code, period)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='催报清单';

CREATE TABLE IF NOT EXISTS mis_alloc_apply (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    apply_no         VARCHAR(32)  NOT NULL COMMENT '拨付申请号',
    alloc_type       VARCHAR(8)   DEFAULT NULL COMMENT '拨付类型（1-月度拨付 2-日拨付 3-年终清算 4-预付）',
    period           VARCHAR(7)   DEFAULT NULL COMMENT '账期',
    medins_count     INT          DEFAULT 0 COMMENT '涉及机构数',
    apply_amount     DECIMAL(14,2) DEFAULT 0 COMMENT '申请金额',
    deduct_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '扣减金额',
    net_amount       DECIMAL(14,2) DEFAULT 0 COMMENT '申请净额',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待审批 1-已审批 2-已拨付 3-已驳回）',
    apply_by         VARCHAR(64)  DEFAULT NULL COMMENT '申请人',
    apply_time       DATETIME     DEFAULT NULL COMMENT '申请时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_allocapply_no (apply_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='拨付申请';

CREATE TABLE IF NOT EXISTS mis_alloc_approve (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    apply_id         BIGINT       DEFAULT NULL COMMENT '拨付申请ID',
    node_no          INT          DEFAULT 1 COMMENT '审批节点',
    node_name        VARCHAR(64)  DEFAULT NULL COMMENT '节点名称',
    approve_result   VARCHAR(8)   DEFAULT NULL COMMENT '审批结果（1-同意 0-驳回）',
    approve_opinion  VARCHAR(255) DEFAULT NULL COMMENT '审批意见',
    approve_by       VARCHAR(64)  DEFAULT NULL COMMENT '审批人',
    approve_time     DATETIME     DEFAULT NULL COMMENT '审批时间',
    PRIMARY KEY (id),
    KEY idx_aapprove_apply (apply_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='拨付审批';

CREATE TABLE IF NOT EXISTS mis_alloc_detail (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    apply_id         BIGINT       DEFAULT NULL COMMENT '拨付申请ID',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    medins_name      VARCHAR(128) DEFAULT NULL COMMENT '机构名称',
    settle_count     INT          DEFAULT 0 COMMENT '结算笔数',
    total_amount     DECIMAL(14,2) DEFAULT 0 COMMENT '费用总额',
    pay_amount       DECIMAL(14,2) DEFAULT 0 COMMENT '应拨金额',
    deduct_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '扣减金额',
    net_amount       DECIMAL(14,2) DEFAULT 0 COMMENT '实拨金额',
    PRIMARY KEY (id),
    KEY idx_adetail_apply (apply_id),
    KEY idx_adetail_medins (medins_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='拨付明细';
