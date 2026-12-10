-- =====================================================================
-- csmis 初始化 DDL · 系统基础
-- 范围：组织 · 用户 · 岗位 · 权限 · 菜单 · 字典
-- 库：mss_insurance    表数：11
-- 说明：经办机构组织、角色权限、菜单、用户与字典，是全部业务表的公共底座。
-- 口径：MySQL 8.0 / InnoDB / utf8mb4；CREATE TABLE IF NOT EXISTS，无 DROP、无数据、无外键。
-- 来源：source/mis_backend/mis-web/src/main/resources/db/schema.sql
-- =====================================================================

-- ---------------------------------------------------------------------
-- sys_department  经办科室
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_role  角色
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_menu  菜单
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_role_menu  角色菜单关联
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_user  用户
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_employee  经办人员
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_employee_post  员工岗位（角色×科室）
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_employee_qualification  员工资格证书
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_config  系统参数
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_dict_type  字典类型
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- sys_dict_data  字典数据
-- ---------------------------------------------------------------------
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
