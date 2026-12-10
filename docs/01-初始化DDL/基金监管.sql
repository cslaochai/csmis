-- =====================================================================
-- csmis 初始化 DDL · 基金监管
-- 范围：规则 · 稽核 · 飞检 · 追回 · 信用
-- 库：mss_insurance    表数：18
-- 说明：监管规则与版本、疑点稽核、飞检、追回、处罚、信用、知识库、举报与报表。
-- 口径：MySQL 8.0 / InnoDB / utf8mb4；CREATE TABLE IF NOT EXISTS，无 DROP、无数据、无外键。
-- 来源：source/mis_backend/mis-web/src/main/resources/db/schema.sql
-- =====================================================================

-- ---------------------------------------------------------------------
-- mif_audit_rule  监管规则
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mif_rule_param  监管规则参数
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mif_rule_version  监管规则版本
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mif_suspicion  疑点记录
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mif_suspicion_handle  疑点处理记录
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mif_inspection  飞检任务
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mif_inspection_item  飞检发现问题明细
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mif_inspection_plan  飞检计划
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mif_inspection_member  飞检组成员
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mif_recover  违规追回单
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mif_penalty  行政处罚
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mif_credit  医保信用管理
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mif_credit_detail  信用记分明细
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mif_credit_reward  守信激励记录
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mif_credit_punish  失信惩戒记录
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mif_knowledge  基金监管知识库（两库之知识库）
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mif_report  举报投诉与奖励
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- mif_supervise_report  监管报表
-- ---------------------------------------------------------------------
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
