-- =====================================================================
-- csmis 初始化 DDL · 日志与流程
-- 范围：日志 · 待办 · 流程 · 通知 · 附件
-- 库：mss_insurance    表数：13
-- 说明：审计日志、登录日志、待办、流程引擎、通知、附件、打印模板、接口模板与行政区划。
-- 口径：MySQL 8.0 / InnoDB / utf8mb4；CREATE TABLE IF NOT EXISTS，无 DROP、无数据、无外键。
-- 来源：source/mis_backend/mis-web/src/main/resources/db/schema.sql
-- =====================================================================

-- ---------------------------------------------------------------------
-- sys_oper_log  操作日志（审计留痕）
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_login_log  登录日志
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_attachment  附件（与业务单据关联）
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_notice  站内通知
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_todo  待办任务
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_flow_def  流程定义
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_flow_instance  流程实例
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_flow_node  流程节点记录
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_job  定时任务调度
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_print_template  打印模板
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_api_template  医保接口报文模板
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_api_field_mapping  接口字段映射
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_area  行政区划
-- ---------------------------------------------------------------------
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
