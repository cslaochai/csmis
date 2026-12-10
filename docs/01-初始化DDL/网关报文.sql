-- =====================================================================
-- csmis 初始化 DDL · 网关报文
-- 范围：2304 / 2305 报文收发台账
-- 库：mss_insurance    表数：1
-- 说明：医保网关 2304/2305 报文收发台账，与结算单通过 `trade_no` 关联。
-- 口径：MySQL 8.0 / InnoDB / utf8mb4；CREATE TABLE IF NOT EXISTS，无 DROP、无数据、无外键。
-- 来源：source/mis_backend/mis-web/src/main/resources/db/schema.sql
-- =====================================================================

-- ---------------------------------------------------------------------
-- mis_message  报文收发台账
-- ---------------------------------------------------------------------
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
