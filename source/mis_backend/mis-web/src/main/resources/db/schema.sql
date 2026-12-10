-- =====================================================================
-- 医保结算经办（医保局端）模拟平台 建表脚本（MySQL，独立库 mis_insurance）
-- 启动幂等执行，全部 IF NOT EXISTS。库本身由 JDBC URL createDatabaseIfNotExist 自动创建。
-- =====================================================================

-- 参保人（医保侧参保库）
CREATE TABLE IF NOT EXISTS mis_insured_person (
    id               BIGINT       NOT NULL COMMENT '主键',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    insurance_no     VARCHAR(64)  DEFAULT NULL COMMENT '医保卡号/医保电子凭证号',
    name             VARCHAR(64)  DEFAULT NULL COMMENT '姓名',
    gender           VARCHAR(8)   DEFAULT NULL COMMENT '性别',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '险种（2-城镇职工医保 3-城乡居民医保）',
    person_status    INT          DEFAULT 1 COMMENT '参保状态（1-正常参保 0-停保）',
    status_remark    VARCHAR(255) DEFAULT NULL COMMENT '停保/恢复原因留痕',
    account_balance  DECIMAL(12,2) DEFAULT 0 COMMENT '个人账户余额',
    region           VARCHAR(64)  DEFAULT '长沙市' COMMENT '参保地',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_person_idcard (id_card)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='参保人（医保侧参保库）';

-- 平台侧结算单（2304 接收后独立落库，即“对方账”）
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

-- 报文收发台账（2304/2305 全留痕）
CREATE TABLE IF NOT EXISTS mis_message (
    id               BIGINT       NOT NULL COMMENT '主键',
    msg_type         VARCHAR(16)  DEFAULT NULL COMMENT '报文类型（2304/2305）',
    trade_no         VARCHAR(64)  DEFAULT NULL COMMENT 'HIS 侧流水号',
    orig_trade_no    VARCHAR(64)  DEFAULT NULL COMMENT '被撤销流水号',
    success          INT          DEFAULT 1 COMMENT '是否成功（1-是 0-否）',
    receipt_no       VARCHAR(64)  DEFAULT NULL COMMENT '回执编号',
    err_msg          VARCHAR(500) DEFAULT NULL COMMENT '错误信息',
    payload          TEXT COMMENT '原始报文',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_msg_trade (trade_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='报文收发台账';

-- 月度结算单（申报→审核→拨付→清算）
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

-- 月度扣款/拒付明细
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

-- 拨付单（月度拨付 / 质保金返还）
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

-- =====================================================================
-- 经办业务（医保中心窗口 / 经办平台）表
-- =====================================================================

-- 医保三大目录（西药/中成药/中草药/诊疗项目/医用耗材）
CREATE TABLE IF NOT EXISTS mis_catalog (
    id               BIGINT       NOT NULL COMMENT '主键',
    yb_code          VARCHAR(32)  DEFAULT NULL COMMENT '医保编码',
    name             VARCHAR(128) DEFAULT NULL COMMENT '目录名称',
    category         VARCHAR(32)  DEFAULT NULL COMMENT '类别（西药/中成药/中草药/诊疗项目/医用耗材）',
    spec             VARCHAR(64)  DEFAULT NULL COMMENT '规格',
    unit             VARCHAR(16)  DEFAULT NULL COMMENT '单位',
    pay_class        VARCHAR(8)   DEFAULT NULL COMMENT '支付类别（甲/乙/丙）',
    self_ratio       DECIMAL(5,2) DEFAULT 0 COMMENT '乙类先行自付比例（0-1）',
    insurance_ratio  DECIMAL(5,2) DEFAULT 0 COMMENT '政策报销比例（0-1）',
    limit_price      DECIMAL(12,2) DEFAULT 0 COMMENT '医保限价',
    status           INT          DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_cat_name (name),
    KEY idx_cat_cat (category)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='医保三大目录';

-- 院内项目 ↔ 医保目录对照
CREATE TABLE IF NOT EXISTS mis_item_mapping (
    id               BIGINT       NOT NULL COMMENT '主键',
    hosp_item_code   VARCHAR(32)  DEFAULT NULL COMMENT '院内项目编码',
    hosp_item_name   VARCHAR(128) DEFAULT NULL COMMENT '院内项目名称',
    category         VARCHAR(32)  DEFAULT NULL COMMENT '类别',
    yb_code          VARCHAR(32)  DEFAULT NULL COMMENT '对照医保编码',
    yb_name          VARCHAR(128) DEFAULT NULL COMMENT '对照医保名称',
    pay_class        VARCHAR(8)   DEFAULT NULL COMMENT '支付类别（甲/乙/丙）',
    mapped           TINYINT(1)   DEFAULT 0 COMMENT '是否已对照（1-是 0-否）',
    updated_at       DATETIME     DEFAULT NULL COMMENT '对照时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_map_hosp (hosp_item_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='院内项目医保对照';

-- 待结算业务（门诊就诊 / 出院登记）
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

-- 经办结算单（窗口即时结算产生）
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

-- 费用明细（待结算 / 结算单共用：owner_type 1-待结算 2-结算单）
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

-- 费用审核任务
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

-- 异地就医备案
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

-- 结算对账（按月）：申报前置校验结果，差异须核实确认才能申报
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

-- =====================================================================
-- 系统基础（仿 HIS 01-系统基础：组织·用户·岗位·权限·参数·字典）
-- 独立库 mis_insurance 内使用 mss_ 前缀；删除均走软删（del_flag），
-- 岗位/角色/菜单这类唯一键不含 del_flag 的关联表删除走物理删。
-- =====================================================================

-- 经办科室（平台内部科室，岗位 = 角色 × 科室 中的“科室”）
CREATE TABLE IF NOT EXISTS sys_department (
    id               BIGINT       NOT NULL COMMENT '主键ID',
    dept_code        VARCHAR(32)  NOT NULL COMMENT '科室编码（唯一）',
    dept_name        VARCHAR(100) NOT NULL COMMENT '科室名称',
    dept_type        TINYINT      DEFAULT 1 COMMENT '科室类型（1-前台经办 2-审核稽核 3-基金财务 4-综合管理）',
    parent_id        BIGINT       NOT NULL DEFAULT 0 COMMENT '父科室ID',
    sort_order       INT          DEFAULT 0 COMMENT '排序号',
    dept_leader_id   BIGINT       DEFAULT NULL COMMENT '科室负责人（sys_employee.id）',
    phone            VARCHAR(20)  DEFAULT NULL COMMENT '联系电话',
    email            VARCHAR(100) DEFAULT NULL COMMENT '邮箱',
    status           TINYINT      DEFAULT 1 COMMENT '状态（0-停用 1-启用）',
    del_flag         TINYINT      NOT NULL DEFAULT 0 COMMENT '删除标志（0-正常 1-删除）',
    remark           VARCHAR(500) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_dept_code (dept_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='经办科室';

-- 角色
CREATE TABLE IF NOT EXISTS sys_role (
    id           BIGINT       NOT NULL COMMENT '主键ID',
    role_code    VARCHAR(32)  NOT NULL COMMENT '角色编码（唯一）',
    role_name    VARCHAR(100) NOT NULL COMMENT '角色名称',
    role_type    TINYINT      DEFAULT 1 COMMENT '角色类型（1-系统角色 2-自定义角色）',
    data_scope   TINYINT      DEFAULT 1 COMMENT '数据权限范围（1-全部数据 2-自定义数据 3-本部门数据 5-仅本人数据）',
    sort_order   INT          DEFAULT 0 COMMENT '排序号',
    status       TINYINT      DEFAULT 1 COMMENT '状态（0-停用 1-启用）',
    del_flag     TINYINT      NOT NULL DEFAULT 0 COMMENT '删除标志（0-正常 1-删除）',
    remark       VARCHAR(500) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_role_code (role_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='角色';

-- 菜单
CREATE TABLE IF NOT EXISTS sys_menu (
    id           BIGINT       NOT NULL COMMENT '主键ID',
    menu_name    VARCHAR(100) NOT NULL COMMENT '菜单名称',
    parent_id    BIGINT       DEFAULT 0 COMMENT '父菜单ID',
    sort_order   INT          DEFAULT 0 COMMENT '排序号',
    menu_type    TINYINT      DEFAULT 2 COMMENT '菜单类型（1-目录 2-菜单 3-按钮）',
    path         VARCHAR(200) DEFAULT NULL COMMENT '路由地址',
    component    VARCHAR(200) DEFAULT NULL COMMENT '组件路径',
    menu_key     VARCHAR(100) DEFAULT NULL COMMENT '菜单标识（唯一）',
    icon         VARCHAR(100) DEFAULT NULL COMMENT '图标',
    permission   VARCHAR(200) DEFAULT NULL COMMENT '权限标识',
    is_frame     TINYINT      DEFAULT 0 COMMENT '是否外链（0-否 1-是）',
    is_cache     TINYINT      DEFAULT 0 COMMENT '是否缓存（0-否 1-是）',
    is_visible   TINYINT      DEFAULT 1 COMMENT '是否可见（0-隐藏 1-显示）',
    status       TINYINT      DEFAULT 1 COMMENT '状态（0-停用 1-启用）',
    del_flag     TINYINT      NOT NULL DEFAULT 0 COMMENT '删除标志（0-正常 1-删除）',
    remark       VARCHAR(500) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_menu_key (menu_key),
    KEY idx_parent_id (parent_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='菜单';

-- 角色菜单关联（本表无 del_flag，删除走物理删）
CREATE TABLE IF NOT EXISTS sys_role_menu (
    id           BIGINT      NOT NULL COMMENT '主键ID',
    role_id      BIGINT      NOT NULL COMMENT '角色ID',
    menu_id      BIGINT      NOT NULL COMMENT '菜单ID',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_role_menu (role_id, menu_id),
    KEY idx_menu_id (menu_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='角色菜单关联';

-- 用户
CREATE TABLE IF NOT EXISTS sys_user (
    id                   BIGINT       NOT NULL COMMENT '主键ID',
    user_name            VARCHAR(64)  NOT NULL COMMENT '用户名（唯一）',
    password             VARCHAR(200) NOT NULL COMMENT '密码（BCrypt）',
    real_name            VARCHAR(64)  DEFAULT NULL COMMENT '真实姓名',
    emp_id               BIGINT       DEFAULT NULL COMMENT '关联员工ID',
    user_type            TINYINT      DEFAULT 1 COMMENT '用户类型（1-系统用户 2-外部用户）',
    avatar               VARCHAR(200) DEFAULT NULL COMMENT '头像地址',
    last_login_time      DATETIME     DEFAULT NULL COMMENT '最后登录时间',
    last_login_ip        VARCHAR(50)  DEFAULT NULL COMMENT '最后登录IP',
    login_count          INT          DEFAULT 0 COMMENT '登录次数',
    password_update_time DATETIME     DEFAULT NULL COMMENT '密码更新时间',
    status               TINYINT      DEFAULT 1 COMMENT '状态（0-停用 1-启用 2-锁定）',
    del_flag             TINYINT      NOT NULL DEFAULT 0 COMMENT '删除标志（0-正常 1-删除）',
    remark               VARCHAR(500) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_user_name (user_name),
    KEY idx_emp_id (emp_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户';

-- 经办人员（员工）
CREATE TABLE IF NOT EXISTS sys_employee (
    id           BIGINT      NOT NULL COMMENT '主键ID',
    emp_code     VARCHAR(32) NOT NULL COMMENT '员工编号（唯一）',
    emp_name     VARCHAR(50) NOT NULL COMMENT '员工姓名',
    emp_type     TINYINT     NOT NULL DEFAULT 1 COMMENT '员工类型（1-经办员 2-审核员 3-管理员 4-其他）',
    gender       TINYINT     DEFAULT NULL COMMENT '性别（1-男 2-女 3-未知）',
    birth_date   DATE        DEFAULT NULL COMMENT '出生日期',
    hire_date    DATE        DEFAULT NULL COMMENT '入职日期',
    id_card      VARCHAR(18) DEFAULT NULL COMMENT '身份证号',
    phone        VARCHAR(20) DEFAULT NULL COMMENT '手机号码',
    email        VARCHAR(100) DEFAULT NULL COMMENT '电子邮箱',
    dept_id      BIGINT      DEFAULT NULL COMMENT '科室ID',
    dept_name    VARCHAR(200) DEFAULT NULL COMMENT '科室名称（快照）',
    title        VARCHAR(50) DEFAULT NULL COMMENT '职称',
    position     VARCHAR(50) DEFAULT NULL COMMENT '职位',
    education    VARCHAR(20) DEFAULT NULL COMMENT '学历',
    status       TINYINT     DEFAULT 1 COMMENT '状态（0-停用 1-启用）',
    del_flag     TINYINT     NOT NULL DEFAULT 0 COMMENT '删除标志（0-正常 1-删除）',
    remark       VARCHAR(500) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_emp_code (emp_code),
    KEY idx_dept_id (dept_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='经办人员';

-- 员工岗位（角色 × 科室；本表无 del_flag，删除走物理删）
CREATE TABLE IF NOT EXISTS sys_employee_post (
    id             BIGINT      NOT NULL COMMENT '主键ID',
    employee_id    BIGINT      NOT NULL COMMENT '员工ID',
    role_id        BIGINT      NOT NULL COMMENT '角色ID',
    dept_id        BIGINT      NOT NULL COMMENT '科室ID',
    is_primary     TINYINT     DEFAULT 0 COMMENT '是否主岗位（0-否 1-是）',
    effective_date DATE        DEFAULT NULL COMMENT '岗位生效日期',
    expire_date    DATE        DEFAULT NULL COMMENT '岗位失效日期',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_emp_role_dept (employee_id, role_id, dept_id),
    KEY idx_employee_id (employee_id),
    KEY idx_dept_id (dept_id),
    KEY idx_role_id (role_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='员工岗位（角色×科室）';

-- 员工资格证书（仿 HIS biz_employee_qualification，经办员工执业/职业证书登记）
CREATE TABLE IF NOT EXISTS sys_employee_qualification (
    id          BIGINT       NOT NULL COMMENT '主键ID',
    employee_id BIGINT       NOT NULL COMMENT '员工ID',
    cert_type   VARCHAR(50)  NOT NULL COMMENT '证书类型（his_emp_cert_type 字典）',
    cert_no     VARCHAR(64)  NOT NULL COMMENT '证书编号',
    issue_org   VARCHAR(100) DEFAULT NULL COMMENT '发证机关（his_emp_cert_org 字典）',
    issue_date  DATE         DEFAULT NULL COMMENT '发证日期',
    valid_until DATE         DEFAULT NULL COMMENT '有效期至（空=长期有效）',
    remark      VARCHAR(200) DEFAULT NULL COMMENT '备注',
    del_flag    TINYINT      NOT NULL DEFAULT 0 COMMENT '删除标志（0-正常 1-删除）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_employee_id (employee_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='员工资格证书';

-- 系统参数
CREATE TABLE IF NOT EXISTS sys_config (
    config_id    BIGINT      NOT NULL COMMENT '配置ID',
    config_name  VARCHAR(64) NOT NULL COMMENT '配置名称',
    config_key   VARCHAR(64) NOT NULL COMMENT '配置键',
    config_value VARCHAR(500) DEFAULT NULL COMMENT '配置值',
    config_type  TINYINT     NOT NULL DEFAULT 1 COMMENT '类型（0-系统 1-业务）',
    is_system    TINYINT     NOT NULL DEFAULT 1 COMMENT '是否系统内置（0-否 1-是）',
    remark       VARCHAR(500) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (config_id),
    UNIQUE KEY uk_config_key (config_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='系统参数';

-- 字典类型
CREATE TABLE IF NOT EXISTS sys_dict_type (
    id           BIGINT       NOT NULL COMMENT '主键ID',
    dict_type    VARCHAR(100) NOT NULL COMMENT '字典类型（唯一）',
    dict_name    VARCHAR(100) NOT NULL COMMENT '字典名称',
    status       TINYINT      DEFAULT 1 COMMENT '状态（0-停用 1-启用）',
    dict_source  TINYINT      DEFAULT 1 COMMENT '来源（1-系统级 2-自定义）',
    del_flag     TINYINT      NOT NULL DEFAULT 0 COMMENT '删除标志（0-正常 1-删除）',
    remark       VARCHAR(500) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_dict_type (dict_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='字典类型';

-- 字典数据
CREATE TABLE IF NOT EXISTS sys_dict_data (
    id           BIGINT       NOT NULL COMMENT '主键ID',
    dict_type    VARCHAR(100) NOT NULL COMMENT '字典类型',
    dict_label   VARCHAR(100) NOT NULL COMMENT '字典标签',
    dict_value   VARCHAR(100) NOT NULL COMMENT '字典值',
    dict_sort    INT          DEFAULT 0 COMMENT '排序号',
    dict_class   VARCHAR(100) DEFAULT NULL COMMENT '样式属性',
    list_class   VARCHAR(100) DEFAULT NULL COMMENT '表格回显样式',
    is_default   TINYINT      DEFAULT 0 COMMENT '是否默认（0-否 1-是）',
    status       TINYINT      DEFAULT 1 COMMENT '状态（0-停用 1-启用）',
    dict_source  TINYINT      DEFAULT 1 COMMENT '来源（1-系统级 2-自定义）',
    del_flag     TINYINT      NOT NULL DEFAULT 0 COMMENT '删除标志（0-正常 1-删除）',
    remark       VARCHAR(500) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_dict_type (dict_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='字典数据';

-- =====================================================================
-- 基金监管（医保局端监管侧：规则引擎 / 疑点稽核 / 飞检 / 违规追回）
-- =====================================================================

-- 监管规则
CREATE TABLE IF NOT EXISTS mif_audit_rule (
    id            BIGINT       NOT NULL COMMENT '主键',
    rule_code     VARCHAR(32)  NOT NULL COMMENT '规则编码（唯一）',
    rule_name     VARCHAR(64)  NOT NULL COMMENT '规则名称',
    rule_type     VARCHAR(32)  NOT NULL COMMENT '规则类型（duplicate_charge-重复收费 over_limit_price-超限价收费 split_hospitalization-分解住院 bed_hanging-挂床住院 abnormal_cost-高额住院 payclass_c-丙类项目入统筹）',
    target        INT          DEFAULT 1 COMMENT '稽核对象（1-经办结算单 2-机构报盘）',
    severity      INT          DEFAULT 1 COMMENT '违规级别（1-一般 2-较重 3-严重）',
    params        VARCHAR(500) DEFAULT NULL COMMENT '规则参数（JSON）',
    description   VARCHAR(500) DEFAULT NULL COMMENT '规则说明',
    status        INT          DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_rule_code (rule_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='监管规则';

-- 疑点记录（规则引擎扫描结算数据产出）
CREATE TABLE IF NOT EXISTS mif_suspicion (
    id               BIGINT       NOT NULL COMMENT '主键',
    suspicion_no     VARCHAR(32)  NOT NULL COMMENT '疑点单号（唯一）',
    rule_id          BIGINT       DEFAULT NULL COMMENT '命中规则id',
    rule_name        VARCHAR(64)  DEFAULT NULL COMMENT '命中规则名称',
    rule_type        VARCHAR(32)  DEFAULT NULL COMMENT '规则类型',
    biz_source       INT          DEFAULT 1 COMMENT '疑点来源（1-经办结算单 2-机构报盘）',
    biz_id           BIGINT       DEFAULT NULL COMMENT '来源单据id',
    biz_no           VARCHAR(64)  DEFAULT NULL COMMENT '来源单据号',
    patient_name     VARCHAR(64)  DEFAULT NULL COMMENT '患者姓名',
    id_card_mask     VARCHAR(32)  DEFAULT NULL COMMENT '脱敏身份证号',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '参保类型',
    encounter_type   VARCHAR(16)  DEFAULT NULL COMMENT '就诊类型（门诊/住院）',
    dept             VARCHAR(64)  DEFAULT NULL COMMENT '科室',
    doctor           VARCHAR(64)  DEFAULT NULL COMMENT '医师',
    biz_date         DATE         DEFAULT NULL COMMENT '业务日期',
    involved_amount  DECIMAL(12,2) DEFAULT 0 COMMENT '疑点涉及金额',
    reason           VARCHAR(500) DEFAULT NULL COMMENT '疑点说明',
    status           VARCHAR(16)  DEFAULT '待核实' COMMENT '状态（待核实/已确认/已排除）',
    confirm_amount   DECIMAL(12,2) DEFAULT 0 COMMENT '确认违规金额',
    handle_user      VARCHAR(64)  DEFAULT NULL COMMENT '处置人',
    handle_time      DATETIME     DEFAULT NULL COMMENT '处置时间',
    remark           VARCHAR(500) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_susp_no (suspicion_no),
    UNIQUE KEY uk_susp_biz_rule (biz_source, biz_id, rule_id),
    KEY idx_susp_rule (rule_id),
    KEY idx_susp_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='疑点记录';

-- 飞检任务
CREATE TABLE IF NOT EXISTS mif_inspection (
    id             BIGINT       NOT NULL COMMENT '主键',
    inspection_no  VARCHAR(32)  NOT NULL COMMENT '任务单号（唯一）',
    title          VARCHAR(128) DEFAULT NULL COMMENT '任务名称',
    inspect_type   VARCHAR(16)  DEFAULT NULL COMMENT '检查类型（专项检查/日常巡查/举报核查）',
    target_org     VARCHAR(128) DEFAULT NULL COMMENT '被查机构',
    plan_start     DATE         DEFAULT NULL COMMENT '计划开始日',
    plan_end       DATE         DEFAULT NULL COMMENT '计划结束日',
    leader         VARCHAR(64)  DEFAULT NULL COMMENT '带队人',
    members        VARCHAR(200) DEFAULT NULL COMMENT '检查组成员',
    scope_desc     VARCHAR(500) DEFAULT NULL COMMENT '检查范围',
    status         VARCHAR(16)  DEFAULT '草稿' COMMENT '状态（草稿/待开展/检查中/已完成）',
    result_summary VARCHAR(1000) DEFAULT NULL COMMENT '检查结果小结',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_ins_no (inspection_no),
    KEY idx_ins_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='飞检任务';

-- 飞检发现问题明细
CREATE TABLE IF NOT EXISTS mif_inspection_item (
    id              BIGINT       NOT NULL COMMENT '主键',
    inspection_id   BIGINT       NOT NULL COMMENT '任务id',
    problem_type    VARCHAR(32)  DEFAULT NULL COMMENT '问题类型',
    problem_desc    VARCHAR(500) DEFAULT NULL COMMENT '问题描述',
    evidence        VARCHAR(500) DEFAULT NULL COMMENT '证据说明',
    involved_amount DECIMAL(12,2) DEFAULT 0 COMMENT '涉及金额',
    dispose         VARCHAR(16)  DEFAULT NULL COMMENT '处置方式（整改/追回/移交稽核）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_item_inspection (inspection_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='飞检发现问题明细';

-- 违规追回单
CREATE TABLE IF NOT EXISTS mif_recover (
    id               BIGINT       NOT NULL COMMENT '主键',
    recover_no       VARCHAR(32)  NOT NULL COMMENT '追回单号（唯一）',
    source_type      INT          DEFAULT 1 COMMENT '来源类型（1-疑点稽核 2-飞检）',
    source_no        VARCHAR(64)  DEFAULT NULL COMMENT '来源单号',
    target_org_code  VARCHAR(32)  DEFAULT NULL COMMENT '定点机构编码',
    target_org_name  VARCHAR(128) DEFAULT NULL COMMENT '定点机构名称',
    month            VARCHAR(7)   DEFAULT NULL COMMENT '所属账期（yyyy-MM）',
    recover_amount   DECIMAL(12,2) DEFAULT 0 COMMENT '追回金额',
    reason           VARCHAR(500) DEFAULT NULL COMMENT '追回原因',
    status           VARCHAR(16)  DEFAULT '待追回' COMMENT '状态（待追回/已追回/已核销）',
    recover_time     DATETIME     DEFAULT NULL COMMENT '追回时间',
    handler          VARCHAR(64)  DEFAULT NULL COMMENT '经办人',
    remark           VARCHAR(500) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_recover_no (recover_no),
    KEY idx_recover_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='违规追回单';

-- 基金监管知识库（两库之"知识库"：临床指南 / 医学知识 / 药品知识 / 政策依据）
CREATE TABLE IF NOT EXISTS mif_knowledge (
    id           BIGINT       NOT NULL COMMENT '主键',
    kb_code      VARCHAR(64)  DEFAULT NULL COMMENT '知识编码（唯一）',
    kb_name      VARCHAR(200) DEFAULT NULL COMMENT '知识标题',
    kb_type      VARCHAR(32)  DEFAULT NULL COMMENT '知识类型（clinical_guideline-临床指南 medical_knowledge-医学知识 drug_knowledge-药品知识 policy-政策依据）',
    content      TEXT         COMMENT '知识内容 / 规则要点',
    source       VARCHAR(200) DEFAULT NULL COMMENT '来源（临床诊疗规范 / 药品说明书 / 医保政策文件）',
    status       INT          DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_kb_code (kb_code),
    KEY idx_kb_type (kb_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='基金监管知识库（两库之知识库）';

-- 日拨付（按笔）批次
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

-- 定点医药机构协议
CREATE TABLE IF NOT EXISTS mis_agreement (
    id               BIGINT       NOT NULL COMMENT '主键',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '定点机构编码（唯一）',
    medins_name      VARCHAR(128) DEFAULT NULL COMMENT '定点机构名称',
    medins_type      INT          DEFAULT 1 COMMENT '机构类型（1-定点医院 2-定点药店）',
    agreement_no     VARCHAR(64)  DEFAULT NULL COMMENT '协议编号',
    agreement_status INT          DEFAULT 0 COMMENT '协议状态（0-申请中 1-已签订 2-已解除）',
    sign_date        DATE         DEFAULT NULL COMMENT '签订日期',
    expire_date      DATE         DEFAULT NULL COMMENT '到期日期',
    service_scope    VARCHAR(255) DEFAULT NULL COMMENT '服务范围',
    annual_score     INT          DEFAULT NULL COMMENT '年度考核得分',
    remark           VARCHAR(255) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_agreement_medins (medins_code),
    KEY idx_agreement_status (agreement_status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='定点医药机构协议';

-- 手工（零星）报销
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

-- 医保信用管理
CREATE TABLE IF NOT EXISTS mif_credit (
    id               BIGINT       NOT NULL COMMENT '主键',
    subject_type     INT          DEFAULT 1 COMMENT '主体类型（1-定点机构 2-医药从业人员）',
    subject_code     VARCHAR(64)  DEFAULT NULL COMMENT '主体编码（机构编码 / 人员工号）',
    subject_name     VARCHAR(128) DEFAULT NULL COMMENT '主体名称',
    credit_level     VARCHAR(8)   DEFAULT NULL COMMENT '信用等级（A-优秀 B-良好 C-一般 D-差）',
    score            INT          DEFAULT 0 COMMENT '信用评分',
    violation_count  INT          DEFAULT 0 COMMENT '违规记分次数',
    punish_type      INT          DEFAULT 0 COMMENT '奖惩类型（0-无 1-守信激励 2-失信惩戒）',
    remark           VARCHAR(255) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_credit_subject (subject_type, subject_code),
    KEY idx_credit_punish (punish_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='医保信用管理';

-- 大数据反欺诈模型库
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

-- 反欺诈线索（模型命中后生成）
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

-- 事前提醒 / 事中审核拦截规则（三道防线之前两道）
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

-- 事前/事中规则命中结果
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

-- 举报投诉与奖励
CREATE TABLE IF NOT EXISTS mif_report (
    id                  BIGINT       NOT NULL COMMENT '主键',
    report_no           VARCHAR(64)  NOT NULL COMMENT '举报编号',
    reporter_name       VARCHAR(64)  DEFAULT NULL COMMENT '举报人',
    reporter_contact    VARCHAR(64)  DEFAULT NULL COMMENT '举报人联系方式',
    reported_medins_code VARCHAR(64) DEFAULT NULL COMMENT '被举报机构编码',
    reported_medins_name VARCHAR(128) DEFAULT NULL COMMENT '被举报机构名称',
    reported_subject    VARCHAR(128) DEFAULT NULL COMMENT '被举报对象（人员）',
    problem_type        VARCHAR(32)  DEFAULT NULL COMMENT '问题类型（违规收费/欺诈骗保/服务态度/其他）',
    content             TEXT         COMMENT '举报内容',
    attach_url          VARCHAR(500) DEFAULT NULL COMMENT '附件URL',
    status              INT          DEFAULT 1 COMMENT '状态（1-待受理 2-核查中 3-已办结 4-已奖励发放）',
    handle_user         VARCHAR(64)  DEFAULT NULL COMMENT '经办人',
    handle_opinion      VARCHAR(500) DEFAULT NULL COMMENT '核查/处置意见',
    reward_amount       DECIMAL(12,2) DEFAULT 0 COMMENT '奖励金额',
    handle_time         DATETIME     DEFAULT NULL COMMENT '处置时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_report_no (report_no),
    KEY idx_report_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='举报投诉与奖励';

-- =====================================================================
-- DRG/DIP 支付方式监管
-- =====================================================================

-- 病组 / 病种分值池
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

-- 病例入组与支付监管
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

-- =====================================================================
-- 双随机一公开 / 机构自查自纠
-- =====================================================================

-- 双随机抽查任务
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

-- 双随机抽取结果（含公开状态）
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

-- 机构自查自纠任务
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

-- =====================================================================
-- 医保关系转移接续 / 个人账户管理 / 门诊慢特病认定
-- =====================================================================

-- 医保关系转移接续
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

-- 个人账户流水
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

-- 门诊慢特病待遇认定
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

-- =====================================================================
-- 结算清单质控 / 药品追溯码监管
-- =====================================================================

-- 结算清单质控规则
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

-- 结算清单质控结果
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

-- 药品追溯码台账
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

-- 追溯码核验日志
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

-- =====================================================================
-- 药品耗材进销存
-- =====================================================================

-- 库存主档
CREATE TABLE IF NOT EXISTS mis_stock_item (
    id            BIGINT       NOT NULL COMMENT '主键',
    item_code     VARCHAR(64)  NOT NULL COMMENT '品项编码',
    item_name     VARCHAR(128) NOT NULL COMMENT '品项名称',
    category      VARCHAR(32)  DEFAULT NULL COMMENT '类别（西药/中成药/中草药/医用耗材）',
    spec          VARCHAR(128) DEFAULT NULL COMMENT '规格',
    unit          VARCHAR(32)  DEFAULT NULL COMMENT '单位',
    yb_code       VARCHAR(64)  DEFAULT NULL COMMENT '医保编码',
    manufacturer  VARCHAR(128) DEFAULT NULL COMMENT '生产企业',
    stock_qty     DECIMAL(14,2) DEFAULT 0 COMMENT '当前库存数量',
    stock_amount  DECIMAL(16,2) DEFAULT 0 COMMENT '当前库存金额',
    avg_price     DECIMAL(14,4) DEFAULT 0 COMMENT '移动加权平均单价',
    warn_qty      DECIMAL(14,2) DEFAULT 0 COMMENT '库存预警下限',
    location      VARCHAR(64)  DEFAULT NULL COMMENT '库房/货位',
    status        INT          DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    remark        VARCHAR(500) DEFAULT NULL COMMENT '说明',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_stock_item_code (item_code),
    KEY idx_stock_item_ybcode (yb_code),
    KEY idx_stock_item_category (category)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='药品耗材库存主档';

-- 进销存流水
CREATE TABLE IF NOT EXISTS mis_stock_txn (
    id            BIGINT       NOT NULL COMMENT '主键',
    txn_no        VARCHAR(64)  NOT NULL COMMENT '流水号',
    item_id       BIGINT       DEFAULT NULL COMMENT '库存主档ID',
    item_code     VARCHAR(64)  DEFAULT NULL COMMENT '品项编码',
    item_name     VARCHAR(128) DEFAULT NULL COMMENT '品项名称',
    txn_type      INT          NOT NULL COMMENT '交易类型（1-采购入库 2-销售出库 3-退药入库 4-报损出库 5-盘点调整）',
    qty           DECIMAL(14,2) DEFAULT 0 COMMENT '数量（入库为正，出库为负）',
    price         DECIMAL(14,4) DEFAULT 0 COMMENT '单价',
    amount        DECIMAL(16,2) DEFAULT 0 COMMENT '金额（入库为正，出库为负）',
    before_qty    DECIMAL(14,2) DEFAULT 0 COMMENT '变动前库存',
    after_qty     DECIMAL(14,2) DEFAULT 0 COMMENT '变动后库存',
    batch_no      VARCHAR(64)  DEFAULT NULL COMMENT '批次号',
    expire_date   DATE         DEFAULT NULL COMMENT '有效期',
    ref_no        VARCHAR(64)  DEFAULT NULL COMMENT '关联单号（结算单号/入库单号）',
    biz_date      DATE         DEFAULT NULL COMMENT '业务日期',
    operator      VARCHAR(64)  DEFAULT NULL COMMENT '操作人',
    warn_msg      VARCHAR(500) DEFAULT NULL COMMENT '异常提示',
    remark        VARCHAR(500) DEFAULT NULL COMMENT '备注',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_stock_txn_no (txn_no),
    KEY idx_stock_txn_item (item_id),
    KEY idx_stock_txn_type (txn_type),
    KEY idx_stock_txn_ref (ref_no),
    KEY idx_stock_txn_date (biz_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='药品耗材进销存流水';

-- =====================================================================
-- 补齐表结构（mis_ 结算经办 / mif_ 基金监管 / sys_ 平台公共）
-- =====================================================================

-- 操作日志（审计留痕）
CREATE TABLE IF NOT EXISTS sys_oper_log (
    id              BIGINT       NOT NULL COMMENT '主键',
    oper_type       VARCHAR(32) NOT NULL  COMMENT '操作类型（登录/查询/新增/修改/删除/审核/导出/其他）',
    oper_module     VARCHAR(64) DEFAULT NULL COMMENT '功能模块',
    oper_desc       VARCHAR(255) DEFAULT NULL COMMENT '操作描述',
    oper_user       VARCHAR(64) DEFAULT NULL COMMENT '操作人',
    oper_user_id    BIGINT      DEFAULT NULL COMMENT '操作人ID',
    request_uri     VARCHAR(255) DEFAULT NULL COMMENT '请求地址',
    request_method  VARCHAR(16) DEFAULT NULL COMMENT '请求方式',
    request_params  TEXT        DEFAULT NULL COMMENT '请求参数',
    target_type     VARCHAR(32) DEFAULT NULL COMMENT '业务对象类型',
    target_id       BIGINT      DEFAULT NULL COMMENT '业务对象ID',
    target_no       VARCHAR(64) DEFAULT NULL COMMENT '业务对象编号',
    oper_ip         VARCHAR(64) DEFAULT NULL COMMENT '操作IP',
    cost_ms         BIGINT      DEFAULT NULL COMMENT '耗时（毫秒）',
    oper_result     TINYINT     DEFAULT 1 COMMENT '结果（1-成功 0-失败）',
    error_msg       VARCHAR(500) DEFAULT NULL COMMENT '错误信息',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_oper_log_user (oper_user),
    KEY idx_oper_log_target (target_id),
    KEY idx_oper_log_time (create_time)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='操作日志（审计留痕）';

-- 登录日志
CREATE TABLE IF NOT EXISTS sys_login_log (
    id            BIGINT       NOT NULL COMMENT '主键',
    username      VARCHAR(64) DEFAULT NULL COMMENT '登录账号',
    login_type    VARCHAR(16) DEFAULT 1 COMMENT '类型（1-登录 2-登出 3-失败）',
    login_ip      VARCHAR(64) DEFAULT NULL COMMENT '登录IP',
    browser       VARCHAR(64) DEFAULT NULL COMMENT '浏览器',
    os_info       VARCHAR(64) DEFAULT NULL COMMENT '操作系统',
    login_result  TINYINT     DEFAULT 1 COMMENT '结果（1-成功 0-失败）',
    error_msg     VARCHAR(255) DEFAULT NULL COMMENT '失败原因',
    login_time    DATETIME    DEFAULT NULL COMMENT '登录时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='登录日志';

-- 附件（与业务单据关联）
CREATE TABLE IF NOT EXISTS sys_attachment (
    id           BIGINT       NOT NULL COMMENT '主键',
    biz_type     VARCHAR(64) NOT NULL  COMMENT '业务类型（如 mif_report）',
    biz_id       BIGINT      DEFAULT NULL COMMENT '业务主键ID',
    biz_no       VARCHAR(64) DEFAULT NULL COMMENT '业务编号',
    file_name    VARCHAR(255) NOT NULL  COMMENT '原始文件名',
    file_path    VARCHAR(500) DEFAULT NULL COMMENT '存储路径',
    file_ext     VARCHAR(32) DEFAULT NULL COMMENT '扩展名',
    file_size    BIGINT      DEFAULT 0 COMMENT '文件大小（字节）',
    file_hash    VARCHAR(128) DEFAULT NULL COMMENT '文件哈希（防篡改/秒传）',
    uploader     VARCHAR(64) DEFAULT NULL COMMENT '上传人',
    upload_time  DATETIME    DEFAULT NULL COMMENT '上传时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_attachment_biz (biz_type)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='附件（与业务单据关联）';

-- 站内通知
CREATE TABLE IF NOT EXISTS sys_notice (
    id              BIGINT       NOT NULL COMMENT '主键',
    notice_title    VARCHAR(128) NOT NULL  COMMENT '通知标题',
    notice_type     VARCHAR(32) DEFAULT 1 COMMENT '类型（1-系统 2-业务 3-监管 4-预警）',
    notice_content  TEXT        DEFAULT NULL COMMENT '通知内容',
    biz_type        VARCHAR(64) DEFAULT NULL COMMENT '关联业务类型',
    biz_id          BIGINT      DEFAULT NULL COMMENT '关联业务ID',
    receiver        VARCHAR(64) DEFAULT NULL COMMENT '接收人',
    receiver_id     BIGINT      DEFAULT NULL COMMENT '接收人ID',
    read_flag       TINYINT     DEFAULT 0 COMMENT '是否已读（0-未读 1-已读）',
    read_time       DATETIME    DEFAULT NULL COMMENT '阅读时间',
    send_time       DATETIME    DEFAULT NULL COMMENT '发送时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_notice_receiver (receiver)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='站内通知';

-- 待办任务
CREATE TABLE IF NOT EXISTS sys_todo (
    id              BIGINT       NOT NULL COMMENT '主键',
    todo_type       VARCHAR(64) NOT NULL  COMMENT '待办类型（如 mis_bill / mif_suspicion）',
    todo_title      VARCHAR(128) NOT NULL  COMMENT '待办标题',
    biz_type        VARCHAR(64) DEFAULT NULL COMMENT '业务类型',
    biz_id          BIGINT      DEFAULT NULL COMMENT '业务主键ID',
    biz_no          VARCHAR(64) DEFAULT NULL COMMENT '业务编号',
    assignee        VARCHAR(64) DEFAULT NULL COMMENT '处理人',
    assignee_id     BIGINT      DEFAULT NULL COMMENT '处理人ID',
    assign_dept     VARCHAR(64) DEFAULT NULL COMMENT '处理部门',
    priority        TINYINT     DEFAULT 2 COMMENT '优先级（1-高 2-中 3-低）',
    status          TINYINT     DEFAULT 0 COMMENT '状态（0-待处理 1-处理中 2-已完成 3-已取消）',
    finish_time     DATETIME    DEFAULT NULL COMMENT '完成时间',
    finish_opinion  VARCHAR(500) DEFAULT NULL COMMENT '处理意见',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_todo_assignee (assignee),
    KEY idx_todo_status (status)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='待办任务';

-- 流程定义
CREATE TABLE IF NOT EXISTS sys_flow_def (
    id            BIGINT       NOT NULL COMMENT '主键',
    flow_code     VARCHAR(64) NOT NULL  COMMENT '流程编码',
    flow_name     VARCHAR(128) NOT NULL  COMMENT '流程名称',
    flow_type     VARCHAR(32) DEFAULT NULL COMMENT '适用业务类型',
    flow_version  VARCHAR(16) DEFAULT '1.0' COMMENT '版本',
    def_json      TEXT        DEFAULT NULL COMMENT '流程定义（JSON：节点与流转规则）',
    status        TINYINT     DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    remark        VARCHAR(500) DEFAULT NULL COMMENT '说明',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='流程定义';

-- 流程实例
CREATE TABLE IF NOT EXISTS sys_flow_instance (
    id                BIGINT       NOT NULL COMMENT '主键',
    flow_code         VARCHAR(64) NOT NULL  COMMENT '流程编码',
    flow_instance_no  VARCHAR(64) NOT NULL  COMMENT '实例编号',
    biz_type          VARCHAR(64) DEFAULT NULL COMMENT '业务类型',
    biz_id            BIGINT      DEFAULT NULL COMMENT '业务主键ID',
    biz_no            VARCHAR(64) DEFAULT NULL COMMENT '业务编号',
    current_node      VARCHAR(64) DEFAULT NULL COMMENT '当前节点编码',
    status            TINYINT     DEFAULT 0 COMMENT '状态（0-进行中 1-已完成 2-已终止）',
    start_time        DATETIME    DEFAULT NULL COMMENT '发起时间',
    end_time          DATETIME    DEFAULT NULL COMMENT '结束时间',
    starter           VARCHAR(64) DEFAULT NULL COMMENT '发起人',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_flow_instance_biz (biz_id)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='流程实例';

-- 流程节点记录
CREATE TABLE IF NOT EXISTS sys_flow_node (
    id                BIGINT       NOT NULL COMMENT '主键',
    flow_instance_no  VARCHAR(64) NOT NULL  COMMENT '实例编号',
    node_code         VARCHAR(64) NOT NULL  COMMENT '节点编码',
    node_name         VARCHAR(128) DEFAULT NULL COMMENT '节点名称',
    node_order        INT         DEFAULT 0 COMMENT '节点顺序',
    handler           VARCHAR(64) DEFAULT NULL COMMENT '处理人',
    node_result       VARCHAR(32) DEFAULT NULL COMMENT '处理结果',
    node_opinion      VARCHAR(500) DEFAULT NULL COMMENT '处理意见',
    node_time         DATETIME    DEFAULT NULL COMMENT '处理时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_flow_node_instance (flow_instance_no)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='流程节点记录';

-- 定时任务调度
CREATE TABLE IF NOT EXISTS sys_job (
    id                BIGINT       NOT NULL COMMENT '主键',
    job_name          VARCHAR(128) NOT NULL  COMMENT '任务名称',
    job_group         VARCHAR(64) DEFAULT 'default' COMMENT '任务分组',
    invoke_target     VARCHAR(255) NOT NULL  COMMENT '调用目标',
    cron_expr         VARCHAR(64) DEFAULT NULL COMMENT 'Cron 表达式',
    misfire_strategy  VARCHAR(32) DEFAULT 1 COMMENT '错过策略（1-立即执行 2-执行一次 3-放弃）',
    status            TINYINT     DEFAULT 0 COMMENT '状态（0-正常 1-暂停）',
    last_run_time     DATETIME    DEFAULT NULL COMMENT '上次执行时间',
    next_run_time     DATETIME    DEFAULT NULL COMMENT '下次执行时间',
    run_count         BIGINT      DEFAULT 0 COMMENT '累计执行次数',
    fail_count        BIGINT      DEFAULT 0 COMMENT '累计失败次数',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='定时任务调度';

-- 打印模板
CREATE TABLE IF NOT EXISTS sys_print_template (
    id                BIGINT       NOT NULL COMMENT '主键',
    template_code     VARCHAR(64) NOT NULL  COMMENT '模板编码',
    template_name     VARCHAR(128) NOT NULL  COMMENT '模板名称',
    biz_type          VARCHAR(64) DEFAULT NULL COMMENT '适用业务类型',
    template_content  TEXT        DEFAULT NULL COMMENT '模板内容（HTML/占位符）',
    paper_size        VARCHAR(32) DEFAULT 'A4' COMMENT '纸张规格',
    status            TINYINT     DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='打印模板';

-- 医保接口报文模板
CREATE TABLE IF NOT EXISTS sys_api_template (
    id             BIGINT       NOT NULL COMMENT '主键',
    api_code       VARCHAR(64) NOT NULL  COMMENT '接口编码（如 2301/2304/2305）',
    api_name       VARCHAR(128) NOT NULL  COMMENT '接口名称',
    api_direction  TINYINT     DEFAULT 1 COMMENT '方向（1-请求 2-响应）',
    message_type   VARCHAR(32) DEFAULT NULL COMMENT '报文类型',
    version        VARCHAR(16) DEFAULT '1.0' COMMENT '版本',
    template_json  TEXT        DEFAULT NULL COMMENT '报文样例（JSON）',
    status         TINYINT     DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_api_template_code (api_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='医保接口报文模板';

-- 接口字段映射
CREATE TABLE IF NOT EXISTS sys_api_field_mapping (
    id             BIGINT       NOT NULL COMMENT '主键',
    api_code       VARCHAR(64) NOT NULL  COMMENT '接口编码',
    local_field    VARCHAR(64) NOT NULL  COMMENT '本地字段',
    api_field      VARCHAR(64) NOT NULL  COMMENT '接口字段',
    field_type     VARCHAR(16) DEFAULT 'string' COMMENT '字段类型（string/int/decimal/date/datetime）',
    convert_rule   VARCHAR(255) DEFAULT NULL COMMENT '转换规则',
    required_flag  TINYINT     DEFAULT 0 COMMENT '是否必填（0-否 1-是）',
    remark         VARCHAR(255) DEFAULT NULL COMMENT '说明',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_api_field_api (api_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='接口字段映射';

-- 行政区划
CREATE TABLE IF NOT EXISTS sys_area (
    id           BIGINT       NOT NULL COMMENT '主键',
    area_code    VARCHAR(32) NOT NULL  COMMENT '区划代码',
    area_name    VARCHAR(64) NOT NULL  COMMENT '区划名称',
    parent_code  VARCHAR(32) DEFAULT NULL COMMENT '上级区划代码',
    area_level   TINYINT     DEFAULT 1 COMMENT '层级（1-省 2-市 3-区县 4-乡镇街道）',
    sort_order   INT         DEFAULT 0 COMMENT '排序号',
    status       TINYINT     DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_area_code (area_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='行政区划';

-- 参保单位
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

-- 参保缴费记录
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

-- 参保关系变更历史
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

-- 长期居住备案证明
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

-- 退休人员认定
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

-- 缴费档次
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

-- 缴费基数申报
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

-- 待遇政策配置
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

-- 病种目录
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

-- 特殊/双通道药品目录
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

-- 医疗救助对象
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

-- 医疗救助报销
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

-- 生育待遇申报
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

-- 生育待遇核准结算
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

-- 结算清单（医疗机构上传的清单主表）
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

-- 结算批次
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

-- 结算规则（清算与扣减规则）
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

-- 退费申请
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

-- 结转余额（跨年度/跨统筹区结转）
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

-- 药品目录（独立于诊疗/耗材）
CREATE TABLE IF NOT EXISTS mis_drug_catalog (
    id                 BIGINT       NOT NULL COMMENT '主键',
    drug_code          VARCHAR(64) NOT NULL  COMMENT '药品编码',
    drug_name          VARCHAR(128) NOT NULL  COMMENT '药品名称',
    generic_name       VARCHAR(128) DEFAULT NULL COMMENT '通用名',
    dosage_form        VARCHAR(64) DEFAULT NULL COMMENT '剂型',
    strength           VARCHAR(64) DEFAULT NULL COMMENT '规格',
    manufacturer_code  VARCHAR(64) DEFAULT NULL COMMENT '生产企业编码',
    yb_code            VARCHAR(64) DEFAULT NULL COMMENT '医保编码',
    pay_class          VARCHAR(8)  DEFAULT NULL COMMENT '支付类别（甲/乙/丙）',
    self_ratio         DECIMAL(6,4) DEFAULT 0 COMMENT '乙类先行自付比例',
    ins_ratio          DECIMAL(6,4) DEFAULT 0 COMMENT '政策报销比例',
    limit_price        DECIMAL(12,2) DEFAULT 0 COMMENT '医保限价',
    unit               VARCHAR(32) DEFAULT NULL COMMENT '单位',
    status             TINYINT     DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_drug_catalog_code (yb_code),
    KEY idx_drug_catalog_name (drug_name)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='药品目录（独立于诊疗/耗材）';

-- 医用耗材目录
CREATE TABLE IF NOT EXISTS mis_material_catalog (
    id             BIGINT       NOT NULL COMMENT '主键',
    material_code  VARCHAR(64) NOT NULL  COMMENT '耗材编码',
    material_name  VARCHAR(128) NOT NULL  COMMENT '耗材名称',
    material_type  VARCHAR(64) DEFAULT NULL COMMENT '耗材分类',
    spec           VARCHAR(128) DEFAULT NULL COMMENT '规格',
    unit           VARCHAR(32) DEFAULT NULL COMMENT '单位',
    yb_code        VARCHAR(64) DEFAULT NULL COMMENT '医保编码',
    pay_class      VARCHAR(8)  DEFAULT NULL COMMENT '支付类别',
    limit_price    DECIMAL(12,2) DEFAULT 0 COMMENT '限价',
    register_cert  VARCHAR(64) DEFAULT NULL COMMENT '注册证号',
    status         TINYINT     DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_material_catalog_code (material_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='医用耗材目录';

-- 诊疗项目目录
CREATE TABLE IF NOT EXISTS mis_treat_catalog (
    id               BIGINT       NOT NULL COMMENT '主键',
    treat_code       VARCHAR(64) NOT NULL  COMMENT '项目编码',
    treat_name       VARCHAR(128) NOT NULL  COMMENT '项目名称',
    treat_level      VARCHAR(64) DEFAULT NULL COMMENT '项目等级',
    unit             VARCHAR(32) DEFAULT NULL COMMENT '单位',
    yb_code          VARCHAR(64) DEFAULT NULL COMMENT '医保编码',
    pay_class        VARCHAR(8)  DEFAULT NULL COMMENT '支付类别',
    ins_ratio        DECIMAL(6,4) DEFAULT 0 COMMENT '报销比例',
    limit_price      DECIMAL(12,2) DEFAULT 0 COMMENT '限价',
    child_age_limit  INT         DEFAULT 0 COMMENT '年龄限制',
    status           TINYINT     DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_treat_catalog_code (treat_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='诊疗项目目录';

-- 药品规格字典
CREATE TABLE IF NOT EXISTS mis_drug_spec (
    id            BIGINT       NOT NULL COMMENT '主键',
    spec_name     VARCHAR(128) NOT NULL  COMMENT '规格名称',
    dosage_form   VARCHAR(64) DEFAULT NULL COMMENT '剂型',
    strength      VARCHAR(64) DEFAULT NULL COMMENT '含量',
    unit          VARCHAR(32) DEFAULT NULL COMMENT '单位',
    convert_rate  DECIMAL(10,4) DEFAULT 1 COMMENT '换算比例',
    status        TINYINT     DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_drug_spec_name (spec_name)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='药品规格字典';

-- 药品生产企业
CREATE TABLE IF NOT EXISTS mis_manufacturer (
    id                 BIGINT       NOT NULL COMMENT '主键',
    manufacturer_code  VARCHAR(64) NOT NULL  COMMENT '企业编码',
    manufacturer_name  VARCHAR(128) NOT NULL  COMMENT '企业名称',
    credit_code        VARCHAR(64) DEFAULT NULL COMMENT '统一社会信用代码',
    license_no         VARCHAR(64) DEFAULT NULL COMMENT '药品生产许可证号',
    contact            VARCHAR(64) DEFAULT NULL COMMENT '联系人',
    phone              VARCHAR(32) DEFAULT NULL COMMENT '联系电话',
    region             VARCHAR(64) DEFAULT NULL COMMENT '所在地',
    status             TINYINT     DEFAULT 1 COMMENT '状态（1-启用 0-停用）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_manufacturer_code (manufacturer_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='药品生产企业';

-- 限价与支付标准
CREATE TABLE IF NOT EXISTS mis_limit_price (
    id               BIGINT       NOT NULL COMMENT '主键',
    item_code        VARCHAR(64) NOT NULL  COMMENT '项目/药品编码',
    item_name        VARCHAR(128) DEFAULT NULL COMMENT '名称',
    price_type       TINYINT     DEFAULT 1 COMMENT '类型（1-限价 2-支付标准 3-谈判价 4-零加成）',
    limit_price      DECIMAL(12,2) DEFAULT 0 COMMENT '价格',
    region           VARCHAR(64) DEFAULT NULL COMMENT '适用统筹区',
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
    KEY idx_limit_price_item (item_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='限价与支付标准';

-- 医保基金账户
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

-- 基金收支流水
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

-- 结算凭证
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

-- 定点机构保证金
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

-- 基金计提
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

-- 监管规则参数
CREATE TABLE IF NOT EXISTS mif_rule_param (
    id           BIGINT       NOT NULL COMMENT '主键',
    rule_id      BIGINT      DEFAULT NULL COMMENT '规则ID',
    rule_code    VARCHAR(64) DEFAULT NULL COMMENT '规则编码',
    param_key    VARCHAR(64) NOT NULL  COMMENT '参数键',
    param_value  VARCHAR(255) DEFAULT NULL COMMENT '参数值',
    param_name   VARCHAR(128) DEFAULT NULL COMMENT '参数名称',
    value_type   VARCHAR(16) DEFAULT 'string' COMMENT '值类型（string/int/decimal/date）',
    remark       VARCHAR(255) DEFAULT NULL COMMENT '说明',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_rule_param_rule (rule_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='监管规则参数';

-- 监管规则版本
CREATE TABLE IF NOT EXISTS mif_rule_version (
    id              BIGINT       NOT NULL COMMENT '主键',
    rule_id         BIGINT      DEFAULT NULL COMMENT '规则ID',
    rule_code       VARCHAR(64) NOT NULL  COMMENT '规则编码',
    version         VARCHAR(16) NOT NULL  COMMENT '版本号',
    rule_snapshot   TEXT        DEFAULT NULL COMMENT '规则快照（JSON）',
    change_reason   VARCHAR(500) DEFAULT NULL COMMENT '变更原因',
    effective_time  DATETIME    DEFAULT NULL COMMENT '生效时间',
    operator        VARCHAR(64) DEFAULT NULL COMMENT '变更人',
    status          TINYINT     DEFAULT 1 COMMENT '状态（1-生效 0-历史）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_rule_version_code (rule_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='监管规则版本';

-- 疑点处理记录
CREATE TABLE IF NOT EXISTS mif_suspicion_handle (
    id              BIGINT       NOT NULL COMMENT '主键',
    suspicion_id    BIGINT      NOT NULL  COMMENT '疑点ID',
    suspicion_no    VARCHAR(64) DEFAULT NULL COMMENT '疑点编号',
    handle_action   VARCHAR(32) NOT NULL  COMMENT '处理动作（确认/排除/移送/转办）',
    handle_opinion  VARCHAR(500) DEFAULT NULL COMMENT '处理意见',
    handle_user     VARCHAR(64) DEFAULT NULL COMMENT '处理人',
    handle_dept     VARCHAR(64) DEFAULT NULL COMMENT '处理部门',
    handle_time     DATETIME    DEFAULT NULL COMMENT '处理时间',
    attach_url      VARCHAR(500) DEFAULT NULL COMMENT '证据附件',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_suspicion_handle_id (suspicion_id)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='疑点处理记录';

-- 飞检计划
CREATE TABLE IF NOT EXISTS mif_inspection_plan (
    id            BIGINT       NOT NULL COMMENT '主键',
    plan_no       VARCHAR(64) NOT NULL  COMMENT '计划编号',
    plan_name     VARCHAR(128) NOT NULL  COMMENT '计划名称',
    check_type    TINYINT     DEFAULT 1 COMMENT '检查类型（1-日常 2-专项 3-监督抽查）',
    plan_period   VARCHAR(32) DEFAULT NULL COMMENT '计划周期',
    target_count  INT         DEFAULT 0 COMMENT '计划检查机构数',
    start_date    DATE        DEFAULT NULL COMMENT '开始日期',
    end_date      DATE        DEFAULT NULL COMMENT '结束日期',
    dept_name     VARCHAR(64) DEFAULT NULL COMMENT '牵头部门',
    status        TINYINT     DEFAULT 1 COMMENT '状态（1-已发布 2-执行中 3-已完成）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_inspection_plan_no (plan_no)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='飞检计划';

-- 飞检组成员
CREATE TABLE IF NOT EXISTS mif_inspection_member (
    id               BIGINT       NOT NULL COMMENT '主键',
    task_id          BIGINT      NOT NULL  COMMENT '飞检任务ID',
    member_name      VARCHAR(64) NOT NULL  COMMENT '成员姓名',
    member_code      VARCHAR(64) DEFAULT NULL COMMENT '成员账号',
    member_role      VARCHAR(32) DEFAULT NULL COMMENT '角色（组长/成员/专家）',
    dept_name        VARCHAR(64) DEFAULT NULL COMMENT '所属部门',
    split_mediation  TINYINT     DEFAULT 0 COMMENT '是否回避',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_inspection_member_task (task_id)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='飞检组成员';

-- 反欺诈线索证据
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

-- 反欺诈线索处理记录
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

-- 反欺诈模型运行记录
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

-- 反欺诈风险特征库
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

-- 特例单议记录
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

-- 病组明细（组内病种与入组条件）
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

-- 信用记分明细
CREATE TABLE IF NOT EXISTS mif_credit_detail (
    id            BIGINT       NOT NULL COMMENT '主键',
    subject_type  TINYINT     DEFAULT 1 COMMENT '主体类型（1-机构 2-医师 3-参保人）',
    subject_code  VARCHAR(64) NOT NULL  COMMENT '主体编码',
    subject_name  VARCHAR(128) DEFAULT NULL COMMENT '主体名称',
    event_type    VARCHAR(32) NOT NULL  COMMENT '事件类型（违规扣分/守信加分/整改恢复）',
    score_change  DECIMAL(6,2) DEFAULT 0 COMMENT '分值变动（扣分为负）',
    score_after   DECIMAL(6,2) DEFAULT 0 COMMENT '变动后总分',
    source_type   VARCHAR(32) DEFAULT NULL COMMENT '来源类型',
    source_no     VARCHAR(64) DEFAULT NULL COMMENT '来源单号',
    reason        VARCHAR(500) DEFAULT NULL COMMENT '事由',
    occur_time    DATETIME    DEFAULT NULL COMMENT '发生时间',
    operator      VARCHAR(64) DEFAULT NULL COMMENT '操作人',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_credit_detail_subject (subject_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='信用记分明细';

-- 守信激励记录
CREATE TABLE IF NOT EXISTS mif_credit_reward (
    id               BIGINT       NOT NULL COMMENT '主键',
    subject_type     TINYINT     DEFAULT 1 COMMENT '主体类型',
    subject_code     VARCHAR(64) NOT NULL  COMMENT '主体编码',
    subject_name     VARCHAR(128) DEFAULT NULL COMMENT '主体名称',
    reward_type      VARCHAR(32) DEFAULT NULL COMMENT '激励类型（1-绿色通道 2-减免 3-授牌 4-优先拨付）',
    reward_desc      VARCHAR(500) DEFAULT NULL COMMENT '激励内容',
    reward_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '减免金额',
    effective_start  DATE        DEFAULT NULL COMMENT '生效起',
    effective_end    DATE        DEFAULT NULL COMMENT '生效止',
    status           TINYINT     DEFAULT 1 COMMENT '状态',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_credit_reward_subject (subject_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='守信激励记录';

-- 失信惩戒记录
CREATE TABLE IF NOT EXISTS mif_credit_punish (
    id               BIGINT       NOT NULL COMMENT '主键',
    subject_type     TINYINT     DEFAULT 1 COMMENT '主体类型',
    subject_code     VARCHAR(64) NOT NULL  COMMENT '主体编码',
    subject_name     VARCHAR(128) DEFAULT NULL COMMENT '主体名称',
    punish_type      VARCHAR(32) DEFAULT NULL COMMENT '惩戒类型（1-约谈 2-暂停 3-解除协议 4-限制结算）',
    punish_desc      VARCHAR(500) DEFAULT NULL COMMENT '惩戒内容',
    punish_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '涉及金额',
    effective_start  DATE        DEFAULT NULL COMMENT '生效起',
    effective_end    DATE        DEFAULT NULL COMMENT '生效止',
    status           TINYINT     DEFAULT 1 COMMENT '状态',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_credit_punish_subject (subject_code)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='失信惩戒记录';

-- 行政处罚
CREATE TABLE IF NOT EXISTS mif_penalty (
    id              BIGINT       NOT NULL COMMENT '主键',
    penalty_no      VARCHAR(64) NOT NULL  COMMENT '处罚决定书号',
    medins_code     VARCHAR(64) DEFAULT NULL COMMENT '被处罚机构编码',
    medins_name     VARCHAR(128) DEFAULT NULL COMMENT '被处罚机构名称',
    penalty_type    VARCHAR(32) DEFAULT NULL COMMENT '处罚种类（1-警告 2-罚款 3-暂停 4-解除）',
    penalty_reason  VARCHAR(500) DEFAULT NULL COMMENT '违法事实与理由',
    penalty_amount  DECIMAL(14,2) DEFAULT 0 COMMENT '罚款金额',
    penalty_date    DATE        DEFAULT NULL COMMENT '决定日期',
    decision_doc    VARCHAR(500) DEFAULT NULL COMMENT '决定书文号',
    status          TINYINT     DEFAULT 0 COMMENT '状态（0-拟稿 1-已决定 2-已送达 3-已执行）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_penalty_no (penalty_no)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='行政处罚';

-- 监管报表
CREATE TABLE IF NOT EXISTS mif_supervise_report (
    id            BIGINT       NOT NULL COMMENT '主键',
    report_no     VARCHAR(64) NOT NULL  COMMENT '报表编号',
    report_name   VARCHAR(128) NOT NULL  COMMENT '报表名称',
    report_type   VARCHAR(32) DEFAULT NULL COMMENT '报表类型（1-基金运行 2-违规统计 3-机构评价 4-风险画像）',
    period        VARCHAR(16) DEFAULT NULL COMMENT '统计期间',
    report_data   TEXT        DEFAULT NULL COMMENT '报表数据（JSON）',
    summary       VARCHAR(1000) DEFAULT NULL COMMENT '摘要结论',
    status        TINYINT     DEFAULT 1 COMMENT '状态（1-草稿 2-已发布）',
    publisher     VARCHAR(64) DEFAULT NULL COMMENT '发布人',
    publish_time  DATETIME    DEFAULT NULL COMMENT '发布时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_supervise_report_no (report_no)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='监管报表';

-- 追溯码采集批次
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

-- 库存盘点单
CREATE TABLE IF NOT EXISTS mif_stock_check (
    id           BIGINT       NOT NULL COMMENT '主键',
    check_no     VARCHAR(64) NOT NULL  COMMENT '盘点单号',
    medins_code  VARCHAR(64) DEFAULT NULL COMMENT '机构编码',
    medins_name  VARCHAR(128) DEFAULT NULL COMMENT '机构名称',
    check_date   DATE        DEFAULT NULL COMMENT '盘点日期',
    item_count   INT         DEFAULT 0 COMMENT '盘点品项数',
    diff_count   INT         DEFAULT 0 COMMENT '差异品项数',
    diff_amount  DECIMAL(16,2) DEFAULT 0 COMMENT '差异金额',
    status       TINYINT     DEFAULT 0 COMMENT '状态（0-待盘点 1-盘点中 2-已完成 3-已复核）',
    checker      VARCHAR(64) DEFAULT NULL COMMENT '盘点人',
    reviewer     VARCHAR(64) DEFAULT NULL COMMENT '复核人',
    review_time  DATETIME    DEFAULT NULL COMMENT '复核时间',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_stock_check_no (check_no)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='库存盘点单';

-- 库存盘点明细
CREATE TABLE IF NOT EXISTS mif_stock_check_item (
    id           BIGINT       NOT NULL COMMENT '主键',
    check_no     VARCHAR(64) NOT NULL  COMMENT '盘点单号',
    item_code    VARCHAR(64) NOT NULL  COMMENT '品项编码',
    item_name    VARCHAR(128) DEFAULT NULL COMMENT '品项名称',
    book_qty     DECIMAL(14,2) DEFAULT 0 COMMENT '账面数量',
    real_qty     DECIMAL(14,2) DEFAULT 0 COMMENT '实盘数量',
    diff_qty     DECIMAL(14,2) DEFAULT 0 COMMENT '差异数量',
    diff_amount  DECIMAL(14,2) DEFAULT 0 COMMENT '差异金额',
    diff_reason  VARCHAR(255) DEFAULT NULL COMMENT '差异原因',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    KEY idx_stock_check_item_no (check_no)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='库存盘点明细';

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

-- 2406/2407 就医特殊属性（住院特殊标识、优抚/工伤等，上传后待经办审核）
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

-- ==================== 扩展：目录版本与支付限定 ====================

CREATE TABLE IF NOT EXISTS mis_catalog_version (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    version_no       VARCHAR(32)  NOT NULL COMMENT '目录版本号',
    catalog_type     VARCHAR(8)   NOT NULL COMMENT '目录类型（1-药品 2-诊疗 3-耗材 4-服务设施）',
    source           VARCHAR(32)  DEFAULT NULL COMMENT '来源（国家目录/省级目录/本地增补）',
    item_count       INT          DEFAULT 0 COMMENT '条目数',
    effective_date   DATE         DEFAULT NULL COMMENT '执行日期',
    publish_time     DATETIME     DEFAULT NULL COMMENT '发布时间',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待执行 1-执行中 2-已终止）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_catver_no (version_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='目录版本';

CREATE TABLE IF NOT EXISTS mis_catalog_change (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    change_no        VARCHAR(32)  NOT NULL COMMENT '变更单号',
    version_id       BIGINT       DEFAULT NULL COMMENT '目录版本ID',
    yb_code          VARCHAR(32)  DEFAULT NULL COMMENT '医保编码',
    item_name        VARCHAR(128) DEFAULT NULL COMMENT '项目名称',
    change_type      VARCHAR(8)   DEFAULT NULL COMMENT '变更类型（1-新增 2-调价 3-支付类别调整 4-停用 5-限定调整）',
    before_value     VARCHAR(255) DEFAULT NULL COMMENT '变更前',
    after_value      VARCHAR(255) DEFAULT NULL COMMENT '变更后',
    effective_date   DATE         DEFAULT NULL COMMENT '生效日期',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待生效 1-已生效）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_catchange_no (change_no),
    KEY idx_catchange_code (yb_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='目录变更记录';

CREATE TABLE IF NOT EXISTS mis_catalog_rule (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    rule_code        VARCHAR(32)  NOT NULL COMMENT '规则编码',
    yb_code          VARCHAR(32)  DEFAULT NULL COMMENT '医保编码',
    rule_type        VARCHAR(8)   DEFAULT NULL COMMENT '限定类型（1-限适应症 2-限机构等级 3-限科室 4-限医师 5-限二线用药）',
    rule_content     VARCHAR(500) DEFAULT NULL COMMENT '限定内容',
    effective_start  DATE         DEFAULT NULL COMMENT '生效起',
    effective_end    DATE         DEFAULT NULL COMMENT '生效止',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-启用 0-停用）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_catrule_code (rule_code),
    KEY idx_catrule_ybcode (yb_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='目录支付限定规则';

-- ==================== 扩展：定点机构与协议 ====================

CREATE TABLE IF NOT EXISTS mis_medins_info (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    medins_code      VARCHAR(32)  NOT NULL COMMENT '定点机构编码',
    medins_name      VARCHAR(128) NOT NULL COMMENT '机构名称',
    medins_type      VARCHAR(8)   DEFAULT NULL COMMENT '机构类型（1-综合医院 2-专科医院 3-社区卫生 4-药店 5-门诊部）',
    medins_level     VARCHAR(8)   DEFAULT NULL COMMENT '机构等级（1-一级 2-二级 3-三级 9-未定级）',
    social_credit    VARCHAR(32)  DEFAULT NULL COMMENT '统一社会信用代码',
    region           VARCHAR(64)  DEFAULT NULL COMMENT '所属统筹区',
    address          VARCHAR(255) DEFAULT NULL COMMENT '地址',
    legal_person     VARCHAR(64)  DEFAULT NULL COMMENT '法定代表人',
    contact_phone    VARCHAR(32)  DEFAULT NULL COMMENT '联系电话',
    sign_status      VARCHAR(8)   DEFAULT '0' COMMENT '签约状态（0-未签约 1-已签约 2-已解约）',
    open_status      VARCHAR(8)   DEFAULT '1' COMMENT '开业状态（1-正常 0-停业）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_medins_code (medins_code),
    KEY idx_medins_region (region)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='定点医药机构信息';

CREATE TABLE IF NOT EXISTS mis_medins_dept (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    medins_code      VARCHAR(32)  NOT NULL COMMENT '机构编码',
    dept_code        VARCHAR(32)  NOT NULL COMMENT '科室编码（3401 上传）',
    dept_name        VARCHAR(128) DEFAULT NULL COMMENT '科室名称',
    dept_type        VARCHAR(8)   DEFAULT NULL COMMENT '科室类型（1-临床 2-医技 3-药剂 4-管理）',
    parent_code      VARCHAR(32)  DEFAULT NULL COMMENT '上级科室',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-启用 0-停用）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_medins_dept (medins_code, dept_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='定点机构科室';

CREATE TABLE IF NOT EXISTS mis_medins_doctor (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    medins_code      VARCHAR(32)  NOT NULL COMMENT '机构编码',
    doctor_code      VARCHAR(32)  NOT NULL COMMENT '医师编码（3402 上传）',
    doctor_name      VARCHAR(64)  DEFAULT NULL COMMENT '医师姓名',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    title            VARCHAR(32)  DEFAULT NULL COMMENT '职称',
    dept_code        VARCHAR(32)  DEFAULT NULL COMMENT '所属科室',
    practice_no      VARCHAR(64)  DEFAULT NULL COMMENT '执业证书编号',
    sign_status      VARCHAR(8)   DEFAULT '1' COMMENT '签约状态（1-已签约 0-未签约）',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-在职 0-离职）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_medins_doctor (medins_code, doctor_code),
    KEY idx_doctor_idcard (id_card)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='定点医师';

CREATE TABLE IF NOT EXISTS mis_medins_pharmacy (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    medins_code      VARCHAR(32)  NOT NULL COMMENT '药店编码',
    pharmacy_name    VARCHAR(128) DEFAULT NULL COMMENT '药店名称',
    chain_name       VARCHAR(128) DEFAULT NULL COMMENT '连锁品牌',
    region           VARCHAR(64)  DEFAULT NULL COMMENT '所属区域',
    address          VARCHAR(255) DEFAULT NULL COMMENT '地址',
    is_double_channel VARCHAR(8)  DEFAULT '0' COMMENT '是否双通道（1-是 0-否）',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-正常 0-停业）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_pharmacy_code (medins_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='定点零售药店';

CREATE TABLE IF NOT EXISTS mis_medins_qualification (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    medins_code      VARCHAR(32)  NOT NULL COMMENT '机构编码',
    qual_type        VARCHAR(8)   DEFAULT NULL COMMENT '资质类型（1-执业许可证 2-营业执照 3-GSP 认证 4-大型设备许可）',
    qual_no          VARCHAR(64)  DEFAULT NULL COMMENT '资质编号',
    issue_org        VARCHAR(128) DEFAULT NULL COMMENT '发证机关',
    valid_start      DATE         DEFAULT NULL COMMENT '有效期起',
    valid_end        DATE         DEFAULT NULL COMMENT '有效期止',
    file_id          BIGINT       DEFAULT NULL COMMENT '附件ID',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-有效 0-已过期）',
    PRIMARY KEY (id),
    KEY idx_qual_medins (medins_code),
    KEY idx_qual_valid (valid_end)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='定点机构资质';

CREATE TABLE IF NOT EXISTS mis_agreement_item (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    agreement_id     BIGINT       DEFAULT NULL COMMENT '协议ID（mis_agreement）',
    item_code        VARCHAR(32)  NOT NULL COMMENT '指标编码',
    item_name        VARCHAR(128) DEFAULT NULL COMMENT '指标名称（次均费用/药占比/目录内占比/自费率）',
    target_value     DECIMAL(12,4) DEFAULT 0 COMMENT '目标值',
    actual_value     DECIMAL(12,4) DEFAULT 0 COMMENT '实际值',
    compare_result   VARCHAR(8)   DEFAULT NULL COMMENT '达标情况（1-达标 0-未达标）',
    period           VARCHAR(7)   DEFAULT NULL COMMENT '考核期间',
    PRIMARY KEY (id),
    KEY idx_agritem_agreement (agreement_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='协议考核指标项';

CREATE TABLE IF NOT EXISTS mis_agreement_assess (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    assess_no        VARCHAR(32)  NOT NULL COMMENT '考核单号',
    agreement_id     BIGINT       DEFAULT NULL COMMENT '协议ID',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    assess_year      VARCHAR(4)   DEFAULT NULL COMMENT '考核年度',
    total_score      DECIMAL(8,2) DEFAULT 0 COMMENT '考核总分',
    grade            VARCHAR(8)   DEFAULT NULL COMMENT '考核等级（A/B/C/D）',
    reward_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '奖励金额',
    punish_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '扣减金额',
    assess_result    VARCHAR(255) DEFAULT NULL COMMENT '考核结论',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-考核中 1-已确认）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_agrassess_no (assess_no),
    KEY idx_agrassess_medins (medins_code, assess_year)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='协议考核';

CREATE TABLE IF NOT EXISTS mis_agreement_renew (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    renew_no         VARCHAR(32)  NOT NULL COMMENT '续签单号',
    agreement_id     BIGINT       DEFAULT NULL COMMENT '原协议ID',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    old_end_date     DATE         DEFAULT NULL COMMENT '原到期日',
    new_start_date   DATE         DEFAULT NULL COMMENT '新起算日',
    new_end_date     DATE         DEFAULT NULL COMMENT '新到期日',
    renew_status     VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待签 1-已签 2-未续签）',
    sign_time        DATETIME     DEFAULT NULL COMMENT '签订时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_agrrenew_no (renew_no),
    KEY idx_agrrenew_medins (medins_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='协议续签';

-- ==================== 扩展：药品耗材集中采购 ====================

CREATE TABLE IF NOT EXISTS mis_pur_batch (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    batch_no         VARCHAR(32)  NOT NULL COMMENT '集采批次号',
    batch_name       VARCHAR(128) DEFAULT NULL COMMENT '批次名称（国家第七批/省级联盟）',
    pur_level        VARCHAR(8)   DEFAULT NULL COMMENT '采购层级（1-国家 2-省级 3-市级联盟）',
    batch_year       VARCHAR(4)   DEFAULT NULL COMMENT '批次年度',
    start_date       DATE         DEFAULT NULL COMMENT '执行起',
    end_date         DATE         DEFAULT NULL COMMENT '执行止',
    item_count       INT          DEFAULT 0 COMMENT '中选品种数',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待执行 1-执行中 2-已结束）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_purbatch_no (batch_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='集采批次';

CREATE TABLE IF NOT EXISTS mis_pur_item (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    batch_id         BIGINT       DEFAULT NULL COMMENT '集采批次ID',
    item_code        VARCHAR(32)  NOT NULL COMMENT '中选品种编码',
    item_name        VARCHAR(128) DEFAULT NULL COMMENT '品种名称',
    spec             VARCHAR(64)  DEFAULT NULL COMMENT '规格',
    dosage_form      VARCHAR(32)  DEFAULT NULL COMMENT '剂型',
    manufacturer     VARCHAR(128) DEFAULT NULL COMMENT '中选企业',
    select_price     DECIMAL(12,4) DEFAULT 0 COMMENT '中选价格',
    origin_price     DECIMAL(12,4) DEFAULT 0 COMMENT '原挂网价',
    price_drop       DECIMAL(8,4) DEFAULT 0 COMMENT '降幅',
    yb_code          VARCHAR(32)  DEFAULT NULL COMMENT '医保编码',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-有效 0-已退出）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_puritem_code (item_code),
    KEY idx_puritem_batch (batch_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='集采中选品种';

CREATE TABLE IF NOT EXISTS mis_pur_quota (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    batch_id         BIGINT       DEFAULT NULL COMMENT '批次ID',
    item_id          BIGINT       DEFAULT NULL COMMENT '中选品种ID',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    quota_amount     DECIMAL(14,2) DEFAULT 0 COMMENT '约定采购量',
    completed_amount DECIMAL(14,2) DEFAULT 0 COMMENT '已完成量',
    progress_rate    DECIMAL(8,4) DEFAULT 0 COMMENT '完成进度',
    period           VARCHAR(7)   DEFAULT NULL COMMENT '考核周期',
    PRIMARY KEY (id),
    UNIQUE KEY uk_purquota (batch_id, item_id, medins_code, period),
    KEY idx_purquota_medins (medins_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='约定采购量';

CREATE TABLE IF NOT EXISTS mis_pur_supplier (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    supplier_code    VARCHAR(32)  NOT NULL COMMENT '配送企业编码',
    supplier_name    VARCHAR(128) DEFAULT NULL COMMENT '企业名称',
    credit_code      VARCHAR(32)  DEFAULT NULL COMMENT '统一社会信用代码',
    region           VARCHAR(64)  DEFAULT NULL COMMENT '配送区域',
    contact_name     VARCHAR(64)  DEFAULT NULL COMMENT '联系人',
    contact_phone    VARCHAR(32)  DEFAULT NULL COMMENT '联系电话',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-正常 0-停用）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_supplier_code (supplier_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='配送企业';

CREATE TABLE IF NOT EXISTS mis_pur_order (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    order_no         VARCHAR(32)  NOT NULL COMMENT '采购订单号',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '采购机构',
    supplier_code    VARCHAR(32)  DEFAULT NULL COMMENT '配送企业',
    batch_id         BIGINT       DEFAULT NULL COMMENT '集采批次ID',
    order_date       DATE         DEFAULT NULL COMMENT '下单日期',
    total_amount     DECIMAL(14,2) DEFAULT 0 COMMENT '订单金额',
    order_status     VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待确认 1-已确认 2-配送中 3-已收货 4-已取消）',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_purorder_no (order_no),
    KEY idx_purorder_medins (medins_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='采购订单';

CREATE TABLE IF NOT EXISTS mis_pur_order_item (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    order_id         BIGINT       NOT NULL COMMENT '订单ID',
    item_code        VARCHAR(32)  DEFAULT NULL COMMENT '品种编码',
    item_name        VARCHAR(128) DEFAULT NULL COMMENT '品种名称',
    spec             VARCHAR(64)  DEFAULT NULL COMMENT '规格',
    quantity         DECIMAL(14,2) DEFAULT 0 COMMENT '采购数量',
    unit_price       DECIMAL(12,4) DEFAULT 0 COMMENT '单价',
    amount           DECIMAL(14,2) DEFAULT 0 COMMENT '金额',
    PRIMARY KEY (id),
    KEY idx_puritem_order (order_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='采购订单明细';

CREATE TABLE IF NOT EXISTS mis_pur_delivery (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    delivery_no      VARCHAR(32)  NOT NULL COMMENT '到货单号',
    order_id         BIGINT       DEFAULT NULL COMMENT '订单ID',
    supplier_code    VARCHAR(32)  DEFAULT NULL COMMENT '配送企业',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '收货机构',
    arrival_date     DATE         DEFAULT NULL COMMENT '到货日期',
    quantity         DECIMAL(14,2) DEFAULT 0 COMMENT '到货数量',
    amount           DECIMAL(14,2) DEFAULT 0 COMMENT '到货金额',
    check_status     VARCHAR(8)   DEFAULT '0' COMMENT '验收状态（0-待验收 1-已验收 2-不合格）',
    check_time       DATETIME     DEFAULT NULL COMMENT '验收时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_purdeliv_no (delivery_no),
    KEY idx_purdeliv_order (order_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='到货验收';

CREATE TABLE IF NOT EXISTS mis_pur_settle (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    settle_no        VARCHAR(32)  NOT NULL COMMENT '采购结算单号',
    supplier_code    VARCHAR(32)  DEFAULT NULL COMMENT '配送企业',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    period           VARCHAR(7)   DEFAULT NULL COMMENT '结算账期',
    delivery_amount  DECIMAL(14,2) DEFAULT 0 COMMENT '到货金额',
    settle_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '结算金额',
    paid_amount      DECIMAL(14,2) DEFAULT 0 COMMENT '已付金额',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待结算 1-已结算 2-已付款）',
    settle_time      DATETIME     DEFAULT NULL COMMENT '结算时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_pursettle_no (settle_no),
    KEY idx_pursettle_supplier (supplier_code, period)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='采购结算';

CREATE TABLE IF NOT EXISTS mis_pur_price (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    item_code        VARCHAR(32)  NOT NULL COMMENT '品种编码',
    price_type       VARCHAR(8)   DEFAULT NULL COMMENT '价格类型（1-中选价 2-挂网价 3-实际采购价）',
    price            DECIMAL(12,4) DEFAULT 0 COMMENT '价格',
    effective_start  DATE         DEFAULT NULL COMMENT '生效起',
    effective_end    DATE         DEFAULT NULL COMMENT '生效止',
    source           VARCHAR(64)  DEFAULT NULL COMMENT '价格来源',
    PRIMARY KEY (id),
    KEY idx_purprice_item (item_code, price_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='采购价格';

CREATE TABLE IF NOT EXISTS mis_pur_progress (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    batch_id         BIGINT       DEFAULT NULL COMMENT '批次ID',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    medins_name      VARCHAR(128) DEFAULT NULL COMMENT '机构名称',
    period           VARCHAR(7)   DEFAULT NULL COMMENT '统计周期',
    quota_amount     DECIMAL(14,2) DEFAULT 0 COMMENT '约定量',
    completed_amount DECIMAL(14,2) DEFAULT 0 COMMENT '完成量',
    progress_rate    DECIMAL(8,4) DEFAULT 0 COMMENT '进度',
    rank_no          INT          DEFAULT NULL COMMENT '排名',
    PRIMARY KEY (id),
    KEY idx_purprog_batch (batch_id, period)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='采购进度监测';

-- ==================== 扩展：院内药械进销存 ====================

CREATE TABLE IF NOT EXISTS mis_stock_in (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    in_no            VARCHAR(32)  NOT NULL COMMENT '入库单号',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    in_type          VARCHAR(8)   DEFAULT NULL COMMENT '入库类型（1-采购入库 2-退货入库 3-调拨入库 4-盘盈）',
    item_code        VARCHAR(32)  DEFAULT NULL COMMENT '品项编码',
    batch_no         VARCHAR(64)  DEFAULT NULL COMMENT '生产批号',
    quantity         DECIMAL(14,2) DEFAULT 0 COMMENT '数量',
    unit_price       DECIMAL(12,4) DEFAULT 0 COMMENT '单价',
    amount           DECIMAL(14,2) DEFAULT 0 COMMENT '金额',
    supplier_code    VARCHAR(32)  DEFAULT NULL COMMENT '供应商',
    in_date          DATE         DEFAULT NULL COMMENT '入库日期',
    operator         VARCHAR(64)  DEFAULT NULL COMMENT '经办人',
    PRIMARY KEY (id),
    UNIQUE KEY uk_stockin_no (in_no),
    KEY idx_stockin_item (item_code, batch_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='药械入库单';

CREATE TABLE IF NOT EXISTS mis_stock_out (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    out_no           VARCHAR(32)  NOT NULL COMMENT '出库单号',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    out_type         VARCHAR(8)   DEFAULT NULL COMMENT '出库类型（1-领用出库 2-销售出库 3-调拨出库 4-盘亏）',
    item_code        VARCHAR(32)  DEFAULT NULL COMMENT '品项编码',
    batch_no         VARCHAR(64)  DEFAULT NULL COMMENT '生产批号',
    quantity         DECIMAL(14,2) DEFAULT 0 COMMENT '数量',
    amount           DECIMAL(14,2) DEFAULT 0 COMMENT '金额',
    out_date         DATE         DEFAULT NULL COMMENT '出库日期',
    operator         VARCHAR(64)  DEFAULT NULL COMMENT '经办人',
    PRIMARY KEY (id),
    UNIQUE KEY uk_stockout_no (out_no),
    KEY idx_stockout_item (item_code, batch_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='药械出库单';

CREATE TABLE IF NOT EXISTS mis_stock_batch (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    medins_code      VARCHAR(32)  NOT NULL COMMENT '机构编码',
    item_code        VARCHAR(32)  NOT NULL COMMENT '品项编码',
    batch_no         VARCHAR(64)  NOT NULL COMMENT '生产批号',
    produce_date     DATE         DEFAULT NULL COMMENT '生产日期',
    expire_date      DATE         DEFAULT NULL COMMENT '有效期至',
    in_quantity      DECIMAL(14,2) DEFAULT 0 COMMENT '入库数量',
    out_quantity     DECIMAL(14,2) DEFAULT 0 COMMENT '出库数量',
    stock_quantity   DECIMAL(14,2) DEFAULT 0 COMMENT '结存数量',
    unit_price       DECIMAL(12,4) DEFAULT 0 COMMENT '单价',
    trace_code       VARCHAR(64)  DEFAULT NULL COMMENT '追溯码',
    PRIMARY KEY (id),
    UNIQUE KEY uk_stockbatch (medins_code, item_code, batch_no),
    KEY idx_stockbatch_expire (expire_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='药械批次库存';

CREATE TABLE IF NOT EXISTS mis_drug_batch (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    drug_code        VARCHAR(32)  NOT NULL COMMENT '药品编码',
    batch_no         VARCHAR(64)  NOT NULL COMMENT '生产批号',
    produce_date     DATE         DEFAULT NULL COMMENT '生产日期',
    expire_date      DATE         DEFAULT NULL COMMENT '有效期至',
    manufacturer     VARCHAR(128) DEFAULT NULL COMMENT '生产企业',
    approval_no      VARCHAR(64)  DEFAULT NULL COMMENT '批准文号',
    trace_code       VARCHAR(64)  DEFAULT NULL COMMENT '追溯码',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-正常 0-召回）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_drugbatch (drug_code, batch_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='药品生产批号';

-- ==================== 扩展：价格监测 ====================

CREATE TABLE IF NOT EXISTS mis_price_monitor (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    item_code        VARCHAR(32)  NOT NULL COMMENT '项目编码',
    item_name        VARCHAR(128) DEFAULT NULL COMMENT '项目名称',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    monitor_date     DATE         DEFAULT NULL COMMENT '监测日期',
    sale_price       DECIMAL(12,4) DEFAULT 0 COMMENT '实际售价',
    ref_price        DECIMAL(12,4) DEFAULT 0 COMMENT '参考价（挂网/中选）',
    deviation_rate   DECIMAL(8,4) DEFAULT 0 COMMENT '偏离度',
    alert_level      VARCHAR(8)   DEFAULT NULL COMMENT '预警级别（1-提示 2-预警 3-严重）',
    PRIMARY KEY (id),
    KEY idx_pmon_item (item_code, monitor_date),
    KEY idx_pmon_alert (alert_level)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='医药价格监测';

CREATE TABLE IF NOT EXISTS mis_price_adjust (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    adjust_no        VARCHAR(32)  NOT NULL COMMENT '调价单号',
    item_code        VARCHAR(32)  DEFAULT NULL COMMENT '项目编码',
    item_name        VARCHAR(128) DEFAULT NULL COMMENT '项目名称',
    old_price        DECIMAL(12,4) DEFAULT 0 COMMENT '原价',
    new_price        DECIMAL(12,4) DEFAULT 0 COMMENT '新价',
    adjust_reason    VARCHAR(255) DEFAULT NULL COMMENT '调价原因',
    effective_date   DATE         DEFAULT NULL COMMENT '执行日期',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待执行 1-已执行）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_padjust_no (adjust_no),
    KEY idx_padjust_item (item_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='医药价格调整';

-- ==================== 扩展：规则引擎与命中 ====================

CREATE TABLE IF NOT EXISTS mif_rule_group (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    group_code       VARCHAR(32)  NOT NULL COMMENT '规则分组编码',
    group_name       VARCHAR(128) DEFAULT NULL COMMENT '分组名称（超限价/不合理用药/分解住院）',
    rule_type        VARCHAR(8)   DEFAULT NULL COMMENT '规则类型（1-稽核 2-事前事中 3-质控 4-反欺诈）',
    parent_code      VARCHAR(32)  DEFAULT NULL COMMENT '上级分组',
    sort_no          INT          DEFAULT 0 COMMENT '排序',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-启用 0-停用）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_rulegroup_code (group_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='监管规则分组';

CREATE TABLE IF NOT EXISTS mif_rule_expression (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    rule_id          BIGINT       DEFAULT NULL COMMENT '规则ID',
    rule_code        VARCHAR(32)  DEFAULT NULL COMMENT '规则编码',
    expr_no          INT          DEFAULT 1 COMMENT '表达式序号',
    expr_type        VARCHAR(8)   DEFAULT NULL COMMENT '表达式类型（1-条件 2-指标 3-阈值）',
    expr_content     TEXT         DEFAULT NULL COMMENT '表达式内容',
    field_code       VARCHAR(64)  DEFAULT NULL COMMENT '引用字段',
    operate          VARCHAR(16)  DEFAULT NULL COMMENT '运算符',
    threshold        VARCHAR(128) DEFAULT NULL COMMENT '阈值',
    PRIMARY KEY (id),
    KEY idx_rexpr_rule (rule_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='监管规则表达式';

CREATE TABLE IF NOT EXISTS mif_rule_run (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    run_no           VARCHAR(32)  NOT NULL COMMENT '执行批次号',
    rule_scope       VARCHAR(8)   DEFAULT NULL COMMENT '执行范围（1-全量 2-按机构 3-按账期 4-抽样）',
    period           VARCHAR(7)   DEFAULT NULL COMMENT '账期',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    rule_count       INT          DEFAULT 0 COMMENT '规则数',
    data_count       INT          DEFAULT 0 COMMENT '扫描数据量',
    hit_count        INT          DEFAULT 0 COMMENT '命中数',
    start_time       DATETIME     DEFAULT NULL COMMENT '开始时间',
    end_time         DATETIME     DEFAULT NULL COMMENT '结束时间',
    cost_seconds     INT          DEFAULT NULL COMMENT '耗时（秒）',
    run_status       VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-执行中 1-完成 2-失败）',
    trigger_by       VARCHAR(64)  DEFAULT NULL COMMENT '触发人/任务',
    PRIMARY KEY (id),
    UNIQUE KEY uk_rulerun_no (run_no),
    KEY idx_rulerun_period (period)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='监管规则执行批次';

CREATE TABLE IF NOT EXISTS mif_rule_run_detail (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    run_id           BIGINT       NOT NULL COMMENT '执行批次ID',
    rule_id          BIGINT       DEFAULT NULL COMMENT '规则ID',
    rule_code        VARCHAR(32)  DEFAULT NULL COMMENT '规则编码',
    scan_count       INT          DEFAULT 0 COMMENT '扫描条数',
    hit_count        INT          DEFAULT 0 COMMENT '命中条数',
    cost_ms          INT          DEFAULT NULL COMMENT '耗时（毫秒）',
    error_msg        VARCHAR(500) DEFAULT NULL COMMENT '异常信息',
    PRIMARY KEY (id),
    KEY idx_rrundetail_run (run_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='规则执行明细';

CREATE TABLE IF NOT EXISTS mif_rule_hit (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    run_id           BIGINT       DEFAULT NULL COMMENT '执行批次ID',
    rule_id          BIGINT       DEFAULT NULL COMMENT '规则ID',
    rule_code        VARCHAR(32)  DEFAULT NULL COMMENT '规则编码',
    rule_name        VARCHAR(128) DEFAULT NULL COMMENT '规则名称',
    biz_type         VARCHAR(16)  DEFAULT NULL COMMENT '业务类型（SETTLE/LIST/DRUG/DRG）',
    biz_no           VARCHAR(32)  DEFAULT NULL COMMENT '业务单号',
    settle_no        VARCHAR(32)  DEFAULT NULL COMMENT '结算单号',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    hit_field        VARCHAR(64)  DEFAULT NULL COMMENT '命中字段',
    hit_value        VARCHAR(255) DEFAULT NULL COMMENT '命中值',
    hit_amount       DECIMAL(12,2) DEFAULT 0 COMMENT '涉及金额',
    risk_level       VARCHAR(8)   DEFAULT '1' COMMENT '风险级别（1-低 2-中 3-高）',
    converted        VARCHAR(8)   DEFAULT '0' COMMENT '是否转疑点（1-是 0-否）',
    suspicion_id     BIGINT       DEFAULT NULL COMMENT '疑点ID',
    hit_time         DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '命中时间',
    PRIMARY KEY (id),
    KEY idx_rhit_rule (rule_code),
    KEY idx_rhit_settle (settle_no),
    KEY idx_rhit_medins (medins_code),
    KEY idx_rhit_time (hit_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='规则命中明细';

-- ==================== 扩展：稽核案件与证据 ====================

CREATE TABLE IF NOT EXISTS mif_audit_case (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    case_no          VARCHAR(32)  NOT NULL COMMENT '案件编号',
    case_name        VARCHAR(255) DEFAULT NULL COMMENT '案件名称',
    case_type        VARCHAR(8)   DEFAULT NULL COMMENT '案件类型（1-日常稽核 2-专项稽核 3-举报核查 4-飞检移交）',
    source_type      VARCHAR(8)   DEFAULT NULL COMMENT '线索来源（1-规则命中 2-举报 3-飞检 4-上级交办）',
    source_no        VARCHAR(32)  DEFAULT NULL COMMENT '来源单号',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '涉及机构',
    medins_name      VARCHAR(128) DEFAULT NULL COMMENT '机构名称',
    involved_amount  DECIMAL(14,2) DEFAULT 0 COMMENT '涉及金额',
    case_status      VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-立案 1-调查中 2-已结案 3-已移交）',
    file_date        DATE         DEFAULT NULL COMMENT '立案日期',
    close_date       DATE         DEFAULT NULL COMMENT '结案日期',
    principal        VARCHAR(64)  DEFAULT NULL COMMENT '主办人',
    create_by_id  BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_by     VARCHAR(64)  DEFAULT NULL COMMENT '创建人姓名',
    create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    update_by_id  BIGINT       DEFAULT NULL COMMENT '修改人ID',
    update_by     VARCHAR(64)  DEFAULT NULL COMMENT '修改人姓名',
    update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_auditcase_no (case_no),
    KEY idx_auditcase_medins (medins_code),
    KEY idx_auditcase_status (case_status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='稽核案件';

CREATE TABLE IF NOT EXISTS mif_audit_evidence (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    case_id          BIGINT       DEFAULT NULL COMMENT '案件ID',
    evidence_no      VARCHAR(32)  DEFAULT NULL COMMENT '证据编号',
    evidence_type    VARCHAR(8)   DEFAULT NULL COMMENT '证据类型（1-书证 2-电子数据 3-影像 4-笔录 5-鉴定意见）',
    evidence_name    VARCHAR(128) DEFAULT NULL COMMENT '证据名称',
    file_id          BIGINT       DEFAULT NULL COMMENT '附件ID',
    collect_by       VARCHAR(64)  DEFAULT NULL COMMENT '取证人员',
    collect_time     DATETIME     DEFAULT NULL COMMENT '取证时间',
    collect_place    VARCHAR(255) DEFAULT NULL COMMENT '取证地点',
    chain_desc       VARCHAR(500) DEFAULT NULL COMMENT '证据链说明',
    PRIMARY KEY (id),
    KEY idx_aevidence_case (case_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='稽核证据';

CREATE TABLE IF NOT EXISTS mif_audit_record (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    case_id          BIGINT       DEFAULT NULL COMMENT '案件ID',
    record_no        VARCHAR(32)  DEFAULT NULL COMMENT '笔录编号',
    record_type      VARCHAR(8)   DEFAULT NULL COMMENT '笔录类型（1-询问笔录 2-现场检查笔录 3-陈述申辩）',
    interviewee      VARCHAR(64)  DEFAULT NULL COMMENT '被询问人',
    interviewee_role VARCHAR(64)  DEFAULT NULL COMMENT '身份/职务',
    record_content   TEXT         DEFAULT NULL COMMENT '笔录内容',
    record_by        VARCHAR(64)  DEFAULT NULL COMMENT '记录人',
    record_time      DATETIME     DEFAULT NULL COMMENT '笔录时间',
    sign_status      VARCHAR(8)   DEFAULT '0' COMMENT '签字状态（0-未签 1-已签 2-拒签）',
    PRIMARY KEY (id),
    KEY idx_arecord_case (case_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='稽核笔录';

CREATE TABLE IF NOT EXISTS mif_audit_report (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    case_id          BIGINT       DEFAULT NULL COMMENT '案件ID',
    report_no        VARCHAR(32)  DEFAULT NULL COMMENT '报告编号',
    report_type      VARCHAR(8)   DEFAULT NULL COMMENT '报告类型（1-稽核报告 2-核查报告 3-结案报告）',
    conclusion       VARCHAR(500) DEFAULT NULL COMMENT '结论',
    violate_amount   DECIMAL(14,2) DEFAULT 0 COMMENT '违规金额',
    handle_suggest   VARCHAR(500) DEFAULT NULL COMMENT '处理建议',
    report_by        VARCHAR(64)  DEFAULT NULL COMMENT '编制人',
    report_time      DATETIME     DEFAULT NULL COMMENT '编制时间',
    approve_status   VARCHAR(8)   DEFAULT '0' COMMENT '审批状态（0-待审 1-已批）',
    PRIMARY KEY (id),
    KEY idx_areport_case (case_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='稽核报告';

-- ==================== 扩展：飞行检查 ====================

CREATE TABLE IF NOT EXISTS mif_inspection_batch (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    batch_no         VARCHAR(32)  NOT NULL COMMENT '飞检批次号',
    batch_name       VARCHAR(128) DEFAULT NULL COMMENT '批次名称',
    inspect_type     VARCHAR(8)   DEFAULT NULL COMMENT '检查类型（1-国家级 2-省级 3-市级）',
    start_date       DATE         DEFAULT NULL COMMENT '检查起',
    end_date         DATE         DEFAULT NULL COMMENT '检查止',
    medins_count     INT          DEFAULT 0 COMMENT '受检机构数',
    leader           VARCHAR(64)  DEFAULT NULL COMMENT '组长',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-筹备 1-进行中 2-已结束）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_inspbatch_no (batch_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='飞行检查批次';

CREATE TABLE IF NOT EXISTS mif_inspection_sample (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    batch_id         BIGINT       DEFAULT NULL COMMENT '飞检批次ID',
    plan_id          BIGINT       DEFAULT NULL COMMENT '检查计划ID',
    sample_type      VARCHAR(8)   DEFAULT NULL COMMENT '抽样类型（1-病历 2-处方 3-结算单 4-进销存）',
    sample_no        VARCHAR(64)  DEFAULT NULL COMMENT '抽样编号',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    amount           DECIMAL(12,2) DEFAULT 0 COMMENT '涉及金额',
    check_result     VARCHAR(8)   DEFAULT '0' COMMENT '核查结果（0-未查 1-合规 2-违规）',
    PRIMARY KEY (id),
    KEY idx_inssample_batch (batch_id),
    KEY idx_inssample_plan (plan_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='飞检抽样明细';

CREATE TABLE IF NOT EXISTS mif_inspection_expert (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    expert_no        VARCHAR(32)  NOT NULL COMMENT '专家编号',
    expert_name      VARCHAR(64)  DEFAULT NULL COMMENT '姓名',
    id_card          VARCHAR(32)  DEFAULT NULL COMMENT '身份证号',
    expert_type      VARCHAR(8)   DEFAULT NULL COMMENT '专家类型（1-临床 2-药学 3-财务 4-信息 5-法律）',
    title            VARCHAR(32)  DEFAULT NULL COMMENT '职称',
    org_name         VARCHAR(128) DEFAULT NULL COMMENT '工作单位',
    specialty        VARCHAR(128) DEFAULT NULL COMMENT '专业领域',
    phone            VARCHAR(32)  DEFAULT NULL COMMENT '联系电话',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-可用 0-停用）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_insexpert_no (expert_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='飞检专家库';

CREATE TABLE IF NOT EXISTS mif_inspection_evidence (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    plan_id          BIGINT       DEFAULT NULL COMMENT '检查计划ID',
    item_id          BIGINT       DEFAULT NULL COMMENT '检查项ID',
    evidence_type    VARCHAR(8)   DEFAULT NULL COMMENT '取证类型（1-现场照片 2-系统截图 3-文档 4-录音录像）',
    file_id          BIGINT       DEFAULT NULL COMMENT '附件ID',
    description      VARCHAR(500) DEFAULT NULL COMMENT '取证说明',
    collect_by       VARCHAR(64)  DEFAULT NULL COMMENT '取证人员',
    collect_time     DATETIME     DEFAULT NULL COMMENT '取证时间',
    PRIMARY KEY (id),
    KEY idx_insevidence_plan (plan_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='飞检取证';

CREATE TABLE IF NOT EXISTS mif_inspection_draft (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    plan_id          BIGINT       DEFAULT NULL COMMENT '检查计划ID',
    draft_no         VARCHAR(32)  DEFAULT NULL COMMENT '底稿编号',
    item_code        VARCHAR(32)  DEFAULT NULL COMMENT '检查项编码',
    check_content    VARCHAR(500) DEFAULT NULL COMMENT '检查内容',
    finding          TEXT         DEFAULT NULL COMMENT '发现问题',
    violate_amount   DECIMAL(14,2) DEFAULT 0 COMMENT '违规金额',
    check_status     VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待填 1-已填 2-已复核）',
    check_by         VARCHAR(64)  DEFAULT NULL COMMENT '检查人',
    check_time       DATETIME     DEFAULT NULL COMMENT '检查时间',
    PRIMARY KEY (id),
    KEY idx_insdraft_plan (plan_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='飞检检查底稿';

-- ==================== 扩展：处罚与救济 ====================

CREATE TABLE IF NOT EXISTS mif_punish_doc (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    doc_no           VARCHAR(32)  NOT NULL COMMENT '文书编号',
    penalty_id       BIGINT       DEFAULT NULL COMMENT '处罚ID（mif_penalty）',
    case_id          BIGINT       DEFAULT NULL COMMENT '案件ID',
    doc_type         VARCHAR(8)   DEFAULT NULL COMMENT '文书类型（1-处罚告知书 2-处罚决定书 3-责令改正书）',
    content          TEXT         DEFAULT NULL COMMENT '文书内容',
    serve_date       DATE         DEFAULT NULL COMMENT '送达日期',
    serve_way        VARCHAR(8)   DEFAULT NULL COMMENT '送达方式（1-直接 2-邮寄 3-公告 4-电子）',
    doc_status       VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-草稿 1-已送达 2-已生效）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_punishdoc_no (doc_no),
    KEY idx_punishdoc_penalty (penalty_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='处罚文书';

CREATE TABLE IF NOT EXISTS mif_punish_exec (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    penalty_id       BIGINT       DEFAULT NULL COMMENT '处罚ID',
    doc_id           BIGINT       DEFAULT NULL COMMENT '文书ID',
    exec_type        VARCHAR(8)   DEFAULT NULL COMMENT '执行方式（1-罚款 2-追回 3-暂停协议 4-解除协议 5-移送司法）',
    exec_amount      DECIMAL(14,2) DEFAULT 0 COMMENT '执行金额',
    exec_date        DATE         DEFAULT NULL COMMENT '执行日期',
    exec_status      VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待执行 1-执行中 2-已执行 3-未执行）',
    exec_remark      VARCHAR(255) DEFAULT NULL COMMENT '执行备注',
    PRIMARY KEY (id),
    KEY idx_punishexec_penalty (penalty_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='处罚执行';

CREATE TABLE IF NOT EXISTS mif_hearing (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    hearing_no       VARCHAR(32)  NOT NULL COMMENT '听证编号',
    penalty_id       BIGINT       DEFAULT NULL COMMENT '处罚ID',
    apply_party      VARCHAR(128) DEFAULT NULL COMMENT '申请方',
    apply_date       DATE         DEFAULT NULL COMMENT '申请日期',
    hearing_date     DATETIME     DEFAULT NULL COMMENT '听证时间',
    hearing_place    VARCHAR(255) DEFAULT NULL COMMENT '听证地点',
    host             VARCHAR(64)  DEFAULT NULL COMMENT '主持人',
    result           VARCHAR(500) DEFAULT NULL COMMENT '听证结论',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待举行 1-已举行 2-已取消）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_hearing_no (hearing_no),
    KEY idx_hearing_penalty (penalty_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='行政处罚听证';

CREATE TABLE IF NOT EXISTS mif_reconsider (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    reconsider_no    VARCHAR(32)  NOT NULL COMMENT '复议编号',
    penalty_id       BIGINT       DEFAULT NULL COMMENT '处罚ID',
    applicant        VARCHAR(128) DEFAULT NULL COMMENT '申请人',
    apply_date       DATE         DEFAULT NULL COMMENT '申请日期',
    accept_date      DATE         DEFAULT NULL COMMENT '受理日期',
    reply_content    TEXT         DEFAULT NULL COMMENT '答复内容',
    decision         VARCHAR(500) DEFAULT NULL COMMENT '复议决定',
    decision_date    DATE         DEFAULT NULL COMMENT '决定日期',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待受理 1-审理中 2-已决定）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_reconsider_no (reconsider_no),
    KEY idx_reconsider_penalty (penalty_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='行政复议';

CREATE TABLE IF NOT EXISTS mif_litigation (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    case_no          VARCHAR(64)  NOT NULL COMMENT '诉讼案号',
    penalty_id       BIGINT       DEFAULT NULL COMMENT '处罚ID',
    court            VARCHAR(128) DEFAULT NULL COMMENT '受理法院',
    plaintiff        VARCHAR(128) DEFAULT NULL COMMENT '原告',
    defendant        VARCHAR(128) DEFAULT NULL COMMENT '被告',
    filing_date      DATE         DEFAULT NULL COMMENT '立案日期',
    hearing_date     DATE         DEFAULT NULL COMMENT '开庭日期',
    judgment         VARCHAR(500) DEFAULT NULL COMMENT '判决结果',
    judgment_date    DATE         DEFAULT NULL COMMENT '判决日期',
    status           VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-已立案 1-审理中 2-已判决 3-已上诉）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_litigation_no (case_no),
    KEY idx_litigation_penalty (penalty_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='行政诉讼';

-- ==================== 扩展：追回与举报 ====================

CREATE TABLE IF NOT EXISTS mif_recover_detail (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    recover_id       BIGINT       DEFAULT NULL COMMENT '追回单ID（mif_recover）',
    recover_no       VARCHAR(32)  DEFAULT NULL COMMENT '追回单号',
    settle_no        VARCHAR(32)  DEFAULT NULL COMMENT '结算单号',
    rule_code        VARCHAR(32)  DEFAULT NULL COMMENT '违规规则编码',
    violate_amount   DECIMAL(12,2) DEFAULT 0 COMMENT '违规金额',
    recover_amount   DECIMAL(12,2) DEFAULT 0 COMMENT '追回金额',
    recover_status   VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待追回 1-已追回 2-已核销）',
    PRIMARY KEY (id),
    KEY idx_rdetail_recover (recover_id),
    KEY idx_rdetail_settle (settle_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='追回明细';

CREATE TABLE IF NOT EXISTS mif_recover_plan (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    recover_id       BIGINT       DEFAULT NULL COMMENT '追回单ID',
    plan_no          VARCHAR(32)  DEFAULT NULL COMMENT '计划编号',
    period_no        INT          DEFAULT 1 COMMENT '期数',
    plan_amount      DECIMAL(14,2) DEFAULT 0 COMMENT '计划金额',
    plan_date        DATE         DEFAULT NULL COMMENT '计划日期',
    paid_amount      DECIMAL(14,2) DEFAULT 0 COMMENT '实收金额',
    plan_status      VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待收 1-已收 2-逾期）',
    PRIMARY KEY (id),
    KEY idx_rplan_recover (recover_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='追回分期计划';

CREATE TABLE IF NOT EXISTS mif_report_handle (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    report_id        BIGINT       DEFAULT NULL COMMENT '举报ID（mif_report）',
    handle_no        VARCHAR(32)  DEFAULT NULL COMMENT '处理编号',
    handle_node      VARCHAR(64)  DEFAULT NULL COMMENT '处理环节（受理/核查/办结/反馈）',
    handle_opinion   VARCHAR(500) DEFAULT NULL COMMENT '处理意见',
    handle_by        VARCHAR(64)  DEFAULT NULL COMMENT '处理人',
    handle_time      DATETIME     DEFAULT NULL COMMENT '处理时间',
    is_anonymous     VARCHAR(8)   DEFAULT '0' COMMENT '是否匿名（1-是 0-否）',
    PRIMARY KEY (id),
    KEY idx_rhandle_report (report_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='举报处理';

CREATE TABLE IF NOT EXISTS mif_report_reward (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    report_id        BIGINT       DEFAULT NULL COMMENT '举报ID',
    reward_no        VARCHAR(32)  NOT NULL COMMENT '奖励编号',
    reward_amount    DECIMAL(14,2) DEFAULT 0 COMMENT '奖励金额',
    reward_basis     VARCHAR(255) DEFAULT NULL COMMENT '奖励依据（追回金额比例）',
    receiver_name    VARCHAR(64)  DEFAULT NULL COMMENT '领取人',
    receiver_id_card VARCHAR(32)  DEFAULT NULL COMMENT '领取人证件号',
    pay_status       VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待发放 1-已发放）',
    pay_time         DATETIME     DEFAULT NULL COMMENT '发放时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_rreward_no (reward_no),
    KEY idx_rreward_report (report_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='举报奖励';

-- ==================== 扩展：信用评价 ====================

CREATE TABLE IF NOT EXISTS mif_credit_indicator (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    indicator_code   VARCHAR(32)  NOT NULL COMMENT '指标编码',
    indicator_name   VARCHAR(128) DEFAULT NULL COMMENT '指标名称',
    subject_type     VARCHAR(8)   DEFAULT NULL COMMENT '评价对象（1-机构 2-医师 3-参保人）',
    weight           DECIMAL(8,4) DEFAULT 0 COMMENT '权重',
    full_score       DECIMAL(8,2) DEFAULT 100 COMMENT '满分',
    score_rule       VARCHAR(500) DEFAULT NULL COMMENT '评分规则',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-启用 0-停用）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_cindicator_code (indicator_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='信用评价指标';

CREATE TABLE IF NOT EXISTS mif_credit_score (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    score_no         VARCHAR(32)  NOT NULL COMMENT '评分单号',
    subject_type     VARCHAR(8)   DEFAULT NULL COMMENT '评价对象类型',
    subject_code     VARCHAR(32)  DEFAULT NULL COMMENT '对象编码',
    subject_name     VARCHAR(128) DEFAULT NULL COMMENT '对象名称',
    score_year       VARCHAR(4)   DEFAULT NULL COMMENT '评价年度',
    total_score      DECIMAL(8,2) DEFAULT 0 COMMENT '总分',
    credit_level     VARCHAR(8)   DEFAULT NULL COMMENT '信用等级（A/B/C/D）',
    score_detail     TEXT         DEFAULT NULL COMMENT '分项得分',
    calc_time        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '计算时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_cscore_no (score_no),
    KEY idx_cscore_subject (subject_code, score_year)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='信用评分结果';

CREATE TABLE IF NOT EXISTS mif_credit_repair (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    repair_no        VARCHAR(32)  NOT NULL COMMENT '修复单号',
    subject_code     VARCHAR(32)  DEFAULT NULL COMMENT '对象编码',
    subject_name     VARCHAR(128) DEFAULT NULL COMMENT '对象名称',
    repair_type      VARCHAR(8)   DEFAULT NULL COMMENT '修复类型（1-信用修复 2-异议申诉）',
    repair_reason    VARCHAR(500) DEFAULT NULL COMMENT '修复理由',
    before_level     VARCHAR(8)   DEFAULT NULL COMMENT '修复前等级',
    after_level      VARCHAR(8)   DEFAULT NULL COMMENT '修复后等级',
    apply_date       DATE         DEFAULT NULL COMMENT '申请日期',
    approve_status   VARCHAR(8)   DEFAULT '0' COMMENT '审批状态（0-待审 1-通过 2-驳回）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_crepair_no (repair_no),
    KEY idx_crepair_subject (subject_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='信用修复';

CREATE TABLE IF NOT EXISTS mif_blacklist (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    subject_type     VARCHAR(8)   DEFAULT NULL COMMENT '对象类型（1-机构 2-医师 3-参保人）',
    subject_code     VARCHAR(32)  NOT NULL COMMENT '对象编码',
    subject_name     VARCHAR(128) DEFAULT NULL COMMENT '对象名称',
    reason           VARCHAR(500) DEFAULT NULL COMMENT '列入原因',
    list_date        DATE         DEFAULT NULL COMMENT '列入日期',
    expiry_date      DATE         DEFAULT NULL COMMENT '移出日期',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-黑名单中 0-已移出）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_blacklist_subject (subject_type, subject_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='失信黑名单';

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

-- ==================== 扩展：权限与数据范围 ====================

CREATE TABLE IF NOT EXISTS sys_user_role (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    user_id          BIGINT       NOT NULL COMMENT '用户ID',
    role_id          BIGINT       NOT NULL COMMENT '角色ID',
    create_time      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_user_role (user_id, role_id),
    KEY idx_ur_role (role_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户角色关联';

CREATE TABLE IF NOT EXISTS sys_role_data_scope (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    role_id          BIGINT       NOT NULL COMMENT '角色ID',
    scope_type       VARCHAR(8)   NOT NULL COMMENT '范围类型（1-全部 2-本机构 3-本机构及下级 4-指定机构 5-本人）',
    scope_values     TEXT         DEFAULT NULL COMMENT '范围值（机构编码集合）',
    create_by_id     BIGINT       DEFAULT NULL COMMENT '创建人ID',
    create_time      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_role_scope (role_id, scope_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='角色数据权限';

CREATE TABLE IF NOT EXISTS sys_operation_approval (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    apply_no         VARCHAR(32)  NOT NULL COMMENT '授权申请号',
    biz_type         VARCHAR(32)  DEFAULT NULL COMMENT '业务类型（退费/冲正/调整/超额拨付）',
    biz_no           VARCHAR(32)  DEFAULT NULL COMMENT '业务单号',
    apply_user       VARCHAR(64)  DEFAULT NULL COMMENT '申请人',
    apply_reason     VARCHAR(500) DEFAULT NULL COMMENT '申请事由',
    approve_user     VARCHAR(64)  DEFAULT NULL COMMENT '复核人',
    approve_result   VARCHAR(8)   DEFAULT NULL COMMENT '复核结果（1-同意 0-驳回）',
    approve_opinion  VARCHAR(255) DEFAULT NULL COMMENT '复核意见',
    apply_time       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '申请时间',
    approve_time     DATETIME     DEFAULT NULL COMMENT '复核时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_opappr_no (apply_no),
    KEY idx_opappr_biz (biz_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='双人复核授权';

CREATE TABLE IF NOT EXISTS sys_sensitive_field (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    table_name       VARCHAR(64)  NOT NULL COMMENT '表名',
    field_name       VARCHAR(64)  NOT NULL COMMENT '字段名',
    mask_type        VARCHAR(8)   DEFAULT '1' COMMENT '脱敏方式（1-证件号 2-手机号 3-姓名 4-银行卡 5-地址）',
    mask_rule        VARCHAR(128) DEFAULT NULL COMMENT '脱敏规则',
    log_access       VARCHAR(8)   DEFAULT '1' COMMENT '是否记录访问（1-是 0-否）',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-启用 0-停用）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_sens_field (table_name, field_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='敏感字段脱敏规则';

-- ==================== 扩展：字典映射与参数 ====================

CREATE TABLE IF NOT EXISTS sys_dict_mapping (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    dict_type        VARCHAR(64)  NOT NULL COMMENT '字典类型',
    his_code         VARCHAR(32)  DEFAULT NULL COMMENT '院内/HIS 码值',
    yb_code          VARCHAR(32)  DEFAULT NULL COMMENT '医保码值',
    yb_name          VARCHAR(128) DEFAULT NULL COMMENT '医保名称',
    remark           VARCHAR(255) DEFAULT NULL COMMENT '备注',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-启用 0-停用）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_dictmap (dict_type, his_code),
    KEY idx_dictmap_yb (dict_type, yb_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='HIS 与医保码值对照';

CREATE TABLE IF NOT EXISTS sys_param (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    param_key        VARCHAR(64)  NOT NULL COMMENT '参数键',
    param_value      VARCHAR(500) DEFAULT NULL COMMENT '参数值',
    param_name       VARCHAR(128) DEFAULT NULL COMMENT '参数名称',
    scope_type       VARCHAR(8)   DEFAULT '1' COMMENT '作用域（1-全局 2-统筹区 3-机构）',
    scope_code       VARCHAR(32)  DEFAULT NULL COMMENT '作用域编码',
    value_type       VARCHAR(8)   DEFAULT '1' COMMENT '值类型（1-文本 2-数值 3-布尔 4-JSON）',
    update_by        VARCHAR(64)  DEFAULT NULL COMMENT '修改人',
    update_time      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_param (param_key, scope_type, scope_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='业务参数';

CREATE TABLE IF NOT EXISTS sys_holiday (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    cal_date         DATE         NOT NULL COMMENT '日期',
    day_type         VARCHAR(8)   DEFAULT '2' COMMENT '日期类型（1-工作日 2-休息日 3-法定节假日）',
    holiday_name     VARCHAR(64)  DEFAULT NULL COMMENT '节日名称',
    year             VARCHAR(4)   DEFAULT NULL COMMENT '年度',
    PRIMARY KEY (id),
    UNIQUE KEY uk_holiday_date (cal_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='工作日历';

CREATE TABLE IF NOT EXISTS sys_sequence (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    seq_code         VARCHAR(32)  NOT NULL COMMENT '序列编码',
    seq_name         VARCHAR(64)  DEFAULT NULL COMMENT '序列名称',
    prefix           VARCHAR(16)  DEFAULT NULL COMMENT '前缀',
    date_pattern     VARCHAR(16)  DEFAULT NULL COMMENT '日期格式（yyyyMMdd）',
    current_value    BIGINT       DEFAULT 0 COMMENT '当前值',
    step             INT          DEFAULT 1 COMMENT '步长',
    length           INT          DEFAULT 6 COMMENT '补零位数',
    update_time      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_seq_code (seq_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='业务单号序列';

-- ==================== 扩展：流程与消息 ====================

CREATE TABLE IF NOT EXISTS sys_flow_task (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    instance_id      BIGINT       DEFAULT NULL COMMENT '流程实例ID',
    node_id          BIGINT       DEFAULT NULL COMMENT '流程节点ID',
    task_name        VARCHAR(128) DEFAULT NULL COMMENT '任务名称',
    assignee         VARCHAR(64)  DEFAULT NULL COMMENT '处理人',
    assignee_id      BIGINT       DEFAULT NULL COMMENT '处理人ID',
    task_status      VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待办 1-已办 2-已转办 3-已超时）',
    due_time         DATETIME     DEFAULT NULL COMMENT '截止时间',
    claim_time       DATETIME     DEFAULT NULL COMMENT '签收时间',
    finish_time      DATETIME     DEFAULT NULL COMMENT '完成时间',
    PRIMARY KEY (id),
    KEY idx_ftask_instance (instance_id),
    KEY idx_ftask_assignee (assignee_id, task_status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='流程待办任务';

CREATE TABLE IF NOT EXISTS sys_message_push (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    push_no          VARCHAR(32)  DEFAULT NULL COMMENT '推送编号',
    channel          VARCHAR(8)   DEFAULT NULL COMMENT '推送渠道（1-站内 2-短信 3-APP 4-公众号）',
    biz_type         VARCHAR(32)  DEFAULT NULL COMMENT '业务类型',
    biz_no           VARCHAR(32)  DEFAULT NULL COMMENT '业务单号',
    receiver_type    VARCHAR(8)   DEFAULT NULL COMMENT '接收方类型（1-参保人 2-机构 3-经办人）',
    receiver         VARCHAR(64)  DEFAULT NULL COMMENT '接收方标识',
    title            VARCHAR(128) DEFAULT NULL COMMENT '标题',
    content          VARCHAR(1000) DEFAULT NULL COMMENT '内容',
    send_status      VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待发 1-已发 2-失败）',
    send_time        DATETIME     DEFAULT NULL COMMENT '发送时间',
    fail_reason      VARCHAR(255) DEFAULT NULL COMMENT '失败原因',
    read_flag        VARCHAR(8)   DEFAULT '0' COMMENT '是否已读（1-是 0-否）',
    PRIMARY KEY (id),
    KEY idx_push_biz (biz_no),
    KEY idx_push_receiver (receiver)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='消息推送记录';

CREATE TABLE IF NOT EXISTS sys_notice_read (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    notice_id        BIGINT       NOT NULL COMMENT '通知ID',
    user_id          BIGINT       NOT NULL COMMENT '用户ID',
    read_flag        VARCHAR(8)   DEFAULT '1' COMMENT '是否已读（1-是 0-否）',
    read_time        DATETIME     DEFAULT NULL COMMENT '阅读时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_notice_user (notice_id, user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='通知阅读状态';

CREATE TABLE IF NOT EXISTS sys_job_log (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    job_id           BIGINT       DEFAULT NULL COMMENT '任务ID',
    job_name         VARCHAR(128) DEFAULT NULL COMMENT '任务名称',
    run_no           VARCHAR(32)  DEFAULT NULL COMMENT '执行批次',
    start_time       DATETIME     DEFAULT NULL COMMENT '开始时间',
    end_time         DATETIME     DEFAULT NULL COMMENT '结束时间',
    cost_ms          INT          DEFAULT NULL COMMENT '耗时（毫秒）',
    run_status       VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-执行中 1-成功 2-失败）',
    affect_rows      INT          DEFAULT 0 COMMENT '影响行数',
    error_msg        TEXT         DEFAULT NULL COMMENT '异常信息',
    PRIMARY KEY (id),
    KEY idx_joblog_job (job_id, start_time),
    KEY idx_joblog_status (run_status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='定时任务执行日志';

-- ==================== 扩展：CA 与电子档案 ====================

CREATE TABLE IF NOT EXISTS sys_ca_cert (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    cert_no          VARCHAR(64)  NOT NULL COMMENT '证书序列号',
    subject_type     VARCHAR(8)   DEFAULT NULL COMMENT '持有者类型（1-机构 2-医师 3-经办人 4-参保人）',
    subject_code     VARCHAR(64)  DEFAULT NULL COMMENT '持有者标识',
    subject_name     VARCHAR(128) DEFAULT NULL COMMENT '持有者名称',
    cert_type        VARCHAR(8)   DEFAULT NULL COMMENT '证书类型（1-签名证书 2-加密证书）',
    issuer           VARCHAR(128) DEFAULT NULL COMMENT '签发机构',
    not_before       DATETIME     DEFAULT NULL COMMENT '生效时间',
    not_after        DATETIME     DEFAULT NULL COMMENT '失效时间',
    cert_pem         TEXT         DEFAULT NULL COMMENT '证书内容',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-有效 0-已吊销 2-已过期）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_ca_cert_no (cert_no),
    KEY idx_cacert_subject (subject_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='数字证书';

CREATE TABLE IF NOT EXISTS sys_ca_sign_log (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    biz_type         VARCHAR(32)  DEFAULT NULL COMMENT '业务类型',
    biz_no           VARCHAR(32)  DEFAULT NULL COMMENT '业务单号',
    cert_no          VARCHAR(64)  DEFAULT NULL COMMENT '证书序列号',
    sign_type        VARCHAR(8)   DEFAULT NULL COMMENT '操作类型（1-签名 2-验签）',
    sign_result      VARCHAR(8)   DEFAULT NULL COMMENT '结果（1-成功 0-失败）',
    digest           VARCHAR(128) DEFAULT NULL COMMENT '摘要值',
    sign_value       TEXT         DEFAULT NULL COMMENT '签名值',
    sign_time        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '签名时间',
    error_msg        VARCHAR(255) DEFAULT NULL COMMENT '失败原因',
    PRIMARY KEY (id),
    KEY idx_casign_biz (biz_no),
    KEY idx_casign_time (sign_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='签名验签日志';

CREATE TABLE IF NOT EXISTS sys_archive (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    archive_no       VARCHAR(32)  NOT NULL COMMENT '档案号',
    biz_type         VARCHAR(32)  DEFAULT NULL COMMENT '业务类型',
    biz_no           VARCHAR(32)  DEFAULT NULL COMMENT '业务单号',
    person_id        BIGINT       DEFAULT NULL COMMENT '参保人ID',
    archive_year     VARCHAR(4)   DEFAULT NULL COMMENT '归档年度',
    archive_status   VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待归档 1-已归档 2-已借阅 3-已销毁）',
    archive_time     DATETIME     DEFAULT NULL COMMENT '归档时间',
    retention_years  INT          DEFAULT 30 COMMENT '保管年限',
    PRIMARY KEY (id),
    UNIQUE KEY uk_archive_no (archive_no),
    KEY idx_archive_biz (biz_type, biz_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='电子档案';

CREATE TABLE IF NOT EXISTS sys_archive_file (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    archive_id       BIGINT       NOT NULL COMMENT '档案ID',
    file_id          BIGINT       DEFAULT NULL COMMENT '附件ID',
    file_name        VARCHAR(255) DEFAULT NULL COMMENT '文件名',
    file_type        VARCHAR(32)  DEFAULT NULL COMMENT '文件类型',
    file_size        BIGINT       DEFAULT 0 COMMENT '文件大小（字节）',
    version_no       INT          DEFAULT 1 COMMENT '版本号',
    upload_time      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '上传时间',
    PRIMARY KEY (id),
    KEY idx_afile_archive (archive_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='档案文件';

-- ==================== 扩展：网关交易与运行监测 ====================

CREATE TABLE IF NOT EXISTS sys_gw_signin (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    medins_code      VARCHAR(32)  NOT NULL COMMENT '机构编码',
    signin_no        VARCHAR(64)  DEFAULT NULL COMMENT '签到流水号',
    signin_time      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '签到时间',
    token            VARCHAR(128) DEFAULT NULL COMMENT '会话令牌',
    expire_time      DATETIME     DEFAULT NULL COMMENT '失效时间',
    client_ip        VARCHAR(64)  DEFAULT NULL COMMENT '客户端 IP',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-在线 0-已签退 2-已失效）',
    PRIMARY KEY (id),
    KEY idx_signin_medins (medins_code, signin_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='机构签到会话';

CREATE TABLE IF NOT EXISTS sys_gw_txn_log (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    infno            VARCHAR(16)  NOT NULL COMMENT '交易编号（2201/4101）',
    trade_no         VARCHAR(64)  DEFAULT NULL COMMENT '交易流水号',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    req_time         DATETIME     DEFAULT NULL COMMENT '请求时间',
    resp_time        DATETIME     DEFAULT NULL COMMENT '响应时间',
    cost_ms          INT          DEFAULT NULL COMMENT '耗时（毫秒）',
    infcode          VARCHAR(8)   DEFAULT NULL COMMENT '返回码（0/-1/1）',
    err_msg          VARCHAR(500) DEFAULT NULL COMMENT '错误信息',
    req_size         INT          DEFAULT 0 COMMENT '请求字节数',
    resp_size        INT          DEFAULT 0 COMMENT '响应字节数',
    client_ip        VARCHAR(64)  DEFAULT NULL COMMENT '来源 IP',
    PRIMARY KEY (id),
    KEY idx_gwlog_infno (infno, req_time),
    KEY idx_gwlog_trade (trade_no),
    KEY idx_gwlog_code (infcode)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='网关交易日志';

CREATE TABLE IF NOT EXISTS sys_gw_txn_retry (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    trade_no         VARCHAR(64)  DEFAULT NULL COMMENT '原交易流水号',
    infno            VARCHAR(16)  DEFAULT NULL COMMENT '交易编号',
    retry_no         VARCHAR(64)  DEFAULT NULL COMMENT '重发流水号',
    retry_count      INT          DEFAULT 1 COMMENT '重发次数',
    retry_reason     VARCHAR(255) DEFAULT NULL COMMENT '重发原因',
    retry_result     VARCHAR(8)   DEFAULT NULL COMMENT '结果（1-成功 0-失败）',
    retry_time       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '重发时间',
    PRIMARY KEY (id),
    KEY idx_gwretry_trade (trade_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='网关交易重发';

CREATE TABLE IF NOT EXISTS sys_gw_txn_error (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    trade_no         VARCHAR(64)  DEFAULT NULL COMMENT '交易流水号',
    infno            VARCHAR(16)  DEFAULT NULL COMMENT '交易编号',
    error_type       VARCHAR(8)   DEFAULT NULL COMMENT '差错类型（1-验签失败 2-解密失败 3-报文格式 4-业务校验 5-超时）',
    error_code       VARCHAR(32)  DEFAULT NULL COMMENT '错误码',
    error_msg        VARCHAR(500) DEFAULT NULL COMMENT '错误描述',
    raw_payload      LONGTEXT     DEFAULT NULL COMMENT '原始报文',
    handle_status    VARCHAR(8)   DEFAULT '0' COMMENT '处理状态（0-待处理 1-已处理 2-已忽略）',
    error_time       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '发生时间',
    PRIMARY KEY (id),
    KEY idx_gwerr_type (error_type),
    KEY idx_gwerr_time (error_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='网关交易差错';

CREATE TABLE IF NOT EXISTS sys_gw_file (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    file_no          VARCHAR(32)  NOT NULL COMMENT '文件流水号',
    infno            VARCHAR(16)  DEFAULT NULL COMMENT '关联交易编号（9101/9102）',
    file_name        VARCHAR(255) DEFAULT NULL COMMENT '文件名',
    file_type        VARCHAR(32)  DEFAULT NULL COMMENT '文件类型',
    file_size        BIGINT       DEFAULT 0 COMMENT '文件大小',
    direction        VARCHAR(8)   DEFAULT NULL COMMENT '方向（1-上传 2-下载）',
    transfer_status  VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-传输中 1-完成 2-失败）',
    file_path        VARCHAR(500) DEFAULT NULL COMMENT '存储路径',
    create_time      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_gwfile_no (file_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='网关文件传输';

CREATE TABLE IF NOT EXISTS sys_gw_catalog_sync (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    medins_code      VARCHAR(32)  DEFAULT NULL COMMENT '机构编码',
    catalog_type     VARCHAR(8)   DEFAULT NULL COMMENT '目录类型（1-药品 2-诊疗 3-耗材）',
    version_no       VARCHAR(32)  DEFAULT NULL COMMENT '目录版本',
    sync_time        DATETIME     DEFAULT NULL COMMENT '同步时间',
    item_count       INT          DEFAULT 0 COMMENT '同步条数',
    sync_status      VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-成功 0-失败）',
    PRIMARY KEY (id),
    KEY idx_gwcat_medins (medins_code, catalog_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='目录版本同步';

CREATE TABLE IF NOT EXISTS mis_mon_indicator (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    indicator_code   VARCHAR(32)  NOT NULL COMMENT '指标编码',
    indicator_name   VARCHAR(128) DEFAULT NULL COMMENT '指标名称',
    indicator_type   VARCHAR(8)   DEFAULT NULL COMMENT '指标类型（1-基金 2-业务 3-监管 4-服务）',
    unit             VARCHAR(16)  DEFAULT NULL COMMENT '计量单位',
    calc_formula     VARCHAR(500) DEFAULT NULL COMMENT '计算口径',
    stat_cycle       VARCHAR(8)   DEFAULT '2' COMMENT '统计周期（1-日 2-月 3-季 4-年）',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-启用 0-停用）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_mon_ind_code (indicator_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='运行监测指标定义';

CREATE TABLE IF NOT EXISTS mis_mon_indicator_value (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    indicator_code   VARCHAR(32)  NOT NULL COMMENT '指标编码',
    period           VARCHAR(7)   NOT NULL COMMENT '统计周期（yyyy-MM / yyyy-MM-dd）',
    dim_type         VARCHAR(8)   DEFAULT NULL COMMENT '维度类型（1-全域 2-统筹区 3-机构 4-险种）',
    dim_code         VARCHAR(32)  DEFAULT NULL COMMENT '维度编码',
    value            DECIMAL(16,4) DEFAULT 0 COMMENT '指标值',
    calc_time        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '计算时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_mon_value (indicator_code, period, dim_type, dim_code),
    KEY idx_mon_value_period (period)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='运行监测指标快照';

CREATE TABLE IF NOT EXISTS mis_mon_report_def (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    report_code      VARCHAR(32)  NOT NULL COMMENT '报表编码',
    report_name      VARCHAR(128) DEFAULT NULL COMMENT '报表名称',
    report_type      VARCHAR(8)   DEFAULT NULL COMMENT '报表类型（1-固定表 2-自定义 3-下钻表）',
    data_source      VARCHAR(255) DEFAULT NULL COMMENT '数据来源（视图/表）',
    columns_def      TEXT         DEFAULT NULL COMMENT '列定义',
    status           VARCHAR(8)   DEFAULT '1' COMMENT '状态（1-启用 0-停用）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_mon_report_code (report_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='监测报表定义';

CREATE TABLE IF NOT EXISTS mis_mon_report_instance (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    report_code      VARCHAR(32)  DEFAULT NULL COMMENT '报表编码',
    instance_no      VARCHAR(32)  DEFAULT NULL COMMENT '实例编号',
    period           VARCHAR(7)   DEFAULT NULL COMMENT '统计周期',
    params           VARCHAR(500) DEFAULT NULL COMMENT '查询参数',
    row_count        INT          DEFAULT 0 COMMENT '数据行数',
    file_id          BIGINT       DEFAULT NULL COMMENT '导出文件ID',
    gen_status       VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-生成中 1-已完成 2-失败）',
    gen_time         DATETIME     NULL DEFAULT NULL COMMENT '生成时间',
    cost_ms          INT          DEFAULT NULL COMMENT '耗时（毫秒）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_mon_inst_no (instance_no),
    KEY idx_mon_inst_report (report_code, period)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='监测报表实例';

CREATE TABLE IF NOT EXISTS mis_mon_alarm (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    alarm_no         VARCHAR(32)  NOT NULL COMMENT '预警编号',
    alarm_type       VARCHAR(8)   DEFAULT NULL COMMENT '预警类型（1-基金穿底 2-费用异常增长 3-结算异常 4-接口异常）',
    alarm_level      VARCHAR(8)   DEFAULT NULL COMMENT '级别（1-提示 2-预警 3-严重）',
    indicator_code   VARCHAR(32)  DEFAULT NULL COMMENT '关联指标',
    dim_code         VARCHAR(32)  DEFAULT NULL COMMENT '维度编码',
    alarm_value      DECIMAL(16,4) DEFAULT 0 COMMENT '触发值',
    threshold        DECIMAL(16,4) DEFAULT 0 COMMENT '阈值',
    alarm_content    VARCHAR(500) DEFAULT NULL COMMENT '预警内容',
    handle_status    VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待处理 1-已处理 2-已忽略）',
    alarm_time       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '预警时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_mon_alarm_no (alarm_no),
    KEY idx_mon_alarm_level (alarm_level, alarm_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='运行监测预警';

CREATE TABLE IF NOT EXISTS mis_mon_medins_daily (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    stat_date        DATE         NOT NULL COMMENT '统计日期',
    medins_code      VARCHAR(32)  NOT NULL COMMENT '机构编码',
    medins_name      VARCHAR(128) DEFAULT NULL COMMENT '机构名称',
    outpatient_count INT          DEFAULT 0 COMMENT '门诊人次',
    inpatient_count  INT          DEFAULT 0 COMMENT '住院人次',
    total_amount     DECIMAL(16,2) DEFAULT 0 COMMENT '费用合计',
    insurance_pay    DECIMAL(16,2) DEFAULT 0 COMMENT '统筹支付',
    avg_cost         DECIMAL(12,2) DEFAULT 0 COMMENT '次均费用',
    calc_time        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '生成时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_mon_medins_daily (stat_date, medins_code),
    KEY idx_mon_md_date (stat_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='机构运行日报';

CREATE TABLE IF NOT EXISTS mis_mon_region_daily (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    stat_date        DATE         NOT NULL COMMENT '统计日期',
    region           VARCHAR(64)  NOT NULL COMMENT '统筹区',
    insurance_type   VARCHAR(16)  DEFAULT NULL COMMENT '险种',
    person_count     INT          DEFAULT 0 COMMENT '结算人次',
    total_amount     DECIMAL(16,2) DEFAULT 0 COMMENT '费用合计',
    fund_pay         DECIMAL(16,2) DEFAULT 0 COMMENT '基金支付',
    account_pay      DECIMAL(16,2) DEFAULT 0 COMMENT '个账支付',
    calc_time        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '生成时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_mon_region_daily (stat_date, region, insurance_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='区域运行日报';

CREATE TABLE IF NOT EXISTS mis_mon_kpi (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    kpi_code         VARCHAR(32)  NOT NULL COMMENT '考核指标编码',
    kpi_name         VARCHAR(128) DEFAULT NULL COMMENT '考核指标名称',
    target_value     DECIMAL(16,4) DEFAULT 0 COMMENT '目标值',
    actual_value     DECIMAL(16,4) DEFAULT 0 COMMENT '实际值',
    kpi_year         VARCHAR(4)   DEFAULT NULL COMMENT '考核年度',
    kpi_level        VARCHAR(8)   DEFAULT NULL COMMENT '考核层级（1-市级 2-区县 3-机构）',
    dim_code         VARCHAR(32)  DEFAULT NULL COMMENT '对象编码',
    score            DECIMAL(8,2) DEFAULT 0 COMMENT '得分',
    calc_time        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '计算时间',
    PRIMARY KEY (id),
    KEY idx_mon_kpi_year (kpi_year, kpi_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='绩效考核指标';

CREATE TABLE IF NOT EXISTS mis_mon_data_quality (
    id               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
    check_date       DATE         NOT NULL COMMENT '检查日期',
    table_name       VARCHAR(64)  DEFAULT NULL COMMENT '数据表',
    check_item       VARCHAR(64)  DEFAULT NULL COMMENT '检查项（空值率/重复率/码值合规）',
    total_rows       INT          DEFAULT 0 COMMENT '总行数',
    problem_rows     INT          DEFAULT 0 COMMENT '问题行数',
    problem_rate     DECIMAL(8,4) DEFAULT 0 COMMENT '问题占比',
    quality_score    DECIMAL(8,2) DEFAULT 0 COMMENT '质量得分',
    handle_status    VARCHAR(8)   DEFAULT '0' COMMENT '状态（0-待整改 1-已整改）',
    PRIMARY KEY (id),
    KEY idx_mon_dq_date (check_date, table_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='数据质量监测';
