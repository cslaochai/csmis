-- =====================================================================
-- csmis 初始化 DDL · 目录与药械
-- 范围：目录 · 对照 · 协议 · 药品 · 耗材 · 库存
-- 库：mss_insurance    表数：13
-- 说明：三大目录、院内对照、药品/耗材/诊疗目录、生产企业、限价、定点协议、进销存与盘点。
-- 口径：MySQL 8.0 / InnoDB / utf8mb4；CREATE TABLE IF NOT EXISTS，无 DROP、无数据、无外键。
-- 来源：source/mis_backend/mis-web/src/main/resources/db/schema.sql
-- =====================================================================

-- ---------------------------------------------------------------------
-- mis_catalog  医保三大目录
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mis_item_mapping  院内项目医保对照
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mis_drug_catalog  药品目录（独立于诊疗/耗材）
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mis_material_catalog  医用耗材目录
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mis_treat_catalog  诊疗项目目录
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mis_drug_spec  药品规格字典
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mis_manufacturer  药品生产企业
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mis_limit_price  限价与支付标准
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mis_agreement  定点医药机构协议
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mis_stock_item  药品耗材库存主档
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mis_stock_txn  药品耗材进销存流水
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mif_stock_check  库存盘点单
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mif_stock_check_item  库存盘点明细
-- ---------------------------------------------------------------------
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
