# csmis 全库 E-R 关系（按领域）

库：`mss_insurance`  ·  118 张表  ·  104 条推断关系  ·  依据：列命名、列注释、唯一键与业务语义。

> 数据库未建外键，所有连线为静态推断，不是数据库约束。金额与状态字段的枚举口径以表/列注释为准；多态列（`biz_id`、`owner_id`、`ref_no` 等）不画线，见文末。

## 分域索引

| 域 | 表数 | 本域关系 | 上游参照表 |
| --- | ---: | ---: | ---: |
| 01 系统基础（组织·用户·岗位·权限·菜单·字典） | 11 | 12 | 0 |
| 02 日志·待办·流程·通知·附件 | 13 | 7 | 1 |
| 03 参保与待遇（参保人·缴费·备案·慢特病·转移·生育） | 19 | 20 | 3 |
| 04 结算与清单（结算单·清单·明细·审核·退费） | 12 | 10 | 2 |
| 05 对账·拨付与基金财务 | 11 | 12 | 3 |
| 06 目录·对照·协议与药械 | 13 | 7 | 0 |
| 07 基金监管（规则·稽核·飞检·追回·信用） | 18 | 12 | 1 |
| 08 智能监管（事前事中·反欺诈·DRG·质控·追溯·双随机·自查） | 20 | 22 | 3 |
| 09 网关报文（交易台账） | 1 | 2 | 1 |

## 01 系统基础（组织·用户·岗位·权限·菜单·字典）

本域 11 表，12 条关系，上游参照 0 表。图中额外出现的实体为本域引用的上游表。

```mermaid
erDiagram
  sys_department["经办科室 · sys_department"] {
    BIGINT id "主键ID"
    BIGINT parent_id "父科室ID"
    BIGINT dept_leader_id "科室负责人（sys_employee.id）"
    VARCHAR dept_code "科室编码（唯一）"
    VARCHAR dept_name "科室名称"
    TINYINT dept_type "科室类型（1-前台经办 2-审核稽核 3-基金财务 4-综合管理）"
    INT sort_order "排序号"
    VARCHAR phone "联系电话"
  }
  sys_role["角色 · sys_role"] {
    BIGINT id "主键ID"
    VARCHAR role_code "角色编码（唯一）"
    VARCHAR role_name "角色名称"
    TINYINT role_type "角色类型（1-系统角色 2-自定义角色）"
    TINYINT data_scope "数据权限范围（1-全部数据 2-自定义数据 3-本部门数据 5-仅本人数据）"
    INT sort_order "排序号"
    TINYINT status "状态（0-停用 1-启用）"
  }
  sys_menu["菜单 · sys_menu"] {
    BIGINT id "主键ID"
    BIGINT parent_id "父菜单ID"
    VARCHAR menu_name "菜单名称"
    INT sort_order "排序号"
    TINYINT menu_type "菜单类型（1-目录 2-菜单 3-按钮）"
    VARCHAR path "路由地址"
    VARCHAR component "组件路径"
    VARCHAR menu_key "菜单标识（唯一）"
  }
  sys_role_menu["角色菜单关联 · sys_role_menu"] {
    BIGINT id "主键ID"
    BIGINT role_id "角色ID"
    BIGINT menu_id "菜单ID"
  }
  sys_user["用户 · sys_user"] {
    BIGINT id "主键ID"
    BIGINT emp_id "关联员工ID"
    VARCHAR user_name "用户名（唯一）"
    VARCHAR password "密码（BCrypt）"
    VARCHAR real_name "真实姓名"
    TINYINT user_type "用户类型（1-系统用户 2-外部用户）"
    VARCHAR avatar "头像地址"
    DATETIME last_login_time "最后登录时间"
  }
  sys_employee["经办人员 · sys_employee"] {
    BIGINT id "主键ID"
    BIGINT dept_id "科室ID"
    VARCHAR emp_code "员工编号（唯一）"
    VARCHAR emp_name "员工姓名"
    TINYINT emp_type "员工类型（1-经办员 2-审核员 3-管理员 4-其他）"
    TINYINT gender "性别（1-男 2-女 3-未知）"
    DATE birth_date "出生日期"
    DATE hire_date "入职日期"
  }
  sys_employee_post["员工岗位（角色×科室） · sys_employee_post"] {
    BIGINT id "主键ID"
    BIGINT employee_id "员工ID"
    BIGINT role_id "角色ID"
    BIGINT dept_id "科室ID"
    TINYINT is_primary "是否主岗位（0-否 1-是）"
    DATE effective_date "岗位生效日期"
    DATE expire_date "岗位失效日期"
  }
  sys_employee_qualification["员工资格证书 · sys_employee_qualification"] {
    BIGINT id "主键ID"
    BIGINT employee_id "员工ID"
    VARCHAR cert_type "证书类型（his_emp_cert_type 字典）"
    VARCHAR cert_no "证书编号"
    VARCHAR issue_org "发证机关（his_emp_cert_org 字典）"
    DATE issue_date "发证日期"
    DATE valid_until "有效期至（空=长期有效）"
  }
  sys_config["系统参数 · sys_config"] {
    BIGINT config_id "配置ID"
    VARCHAR config_name "配置名称"
    VARCHAR config_key "配置键"
    VARCHAR config_value "配置值"
    TINYINT config_type "类型（0-系统 1-业务）"
    TINYINT is_system "是否系统内置（0-否 1-是）"
  }
  sys_dict_type["字典类型 · sys_dict_type"] {
    BIGINT id "主键ID"
    VARCHAR dict_type "字典类型（唯一）"
    VARCHAR dict_name "字典名称"
    TINYINT status "状态（0-停用 1-启用）"
    TINYINT dict_source "来源（1-系统级 2-自定义）"
  }
  sys_dict_data["字典数据 · sys_dict_data"] {
    BIGINT id "主键ID"
    VARCHAR dict_type "字典类型"
    VARCHAR dict_label "字典标签"
    VARCHAR dict_value "字典值"
    INT dict_sort "排序号"
    VARCHAR dict_class "样式属性"
    VARCHAR list_class "表格回显样式"
    TINYINT is_default "是否默认（0-否 1-是）"
  }
  sys_department ||--o{ sys_department : "parent_id [科室树；parent_id→本科室表 id，顶级为 0]"
  sys_employee ||--o{ sys_department : "dept_leader_id [列注释明确「科室负责人（sys_employee.id）」]"
  sys_department ||--o{ sys_employee : "dept_id [员工所属科室]"
  sys_employee ||--o{ sys_employee_post : "employee_id [列注释「员工ID」；父表 sys_employee.id]"
  sys_role ||--o{ sys_employee_post : "role_id [列注释「角色ID」；父表 sys_role.id]"
  sys_department ||--o{ sys_employee_post : "dept_id [列注释「科室ID」；父表 sys_department.id]"
  sys_employee ||--o{ sys_employee_qualification : "employee_id [列注释「员工ID」；父表 sys_employee.id]"
  sys_employee ||--o{ sys_user : "emp_id [用户关联员工档案]"
  sys_role ||--o{ sys_role_menu : "role_id [列注释「角色ID」；父表 sys_role.id]"
  sys_menu ||--o{ sys_role_menu : "menu_id [列注释「菜单ID」；父表 sys_menu.id]"
  sys_menu ||--o{ sys_menu : "parent_id [菜单树；parent_id→父菜单 id，顶级为 0]"
  sys_dict_type ||--o{ sys_dict_data : "dict_type [字典数据按 dict_type 归属字典类型]"
```

## 02 日志·待办·流程·通知·附件

本域 13 表，7 条关系，上游参照 1 表。图中额外出现的实体为本域引用的上游表。

```mermaid
erDiagram
  sys_oper_log["操作日志（审计留痕） · sys_oper_log"] {
    BIGINT id "主键"
    BIGINT oper_user_id "操作人ID"
    VARCHAR oper_type "操作类型（登录/查询/新增/修改/删除/审核/导出/其他）"
    VARCHAR oper_module "功能模块"
    VARCHAR oper_desc "操作描述"
    VARCHAR oper_user "操作人"
    VARCHAR request_uri "请求地址"
    VARCHAR request_method "请求方式"
  }
  sys_login_log["登录日志 · sys_login_log"] {
    BIGINT id "主键"
    VARCHAR username "登录账号"
    VARCHAR login_type "类型（1-登录 2-登出 3-失败）"
    VARCHAR login_ip "登录IP"
    VARCHAR browser "浏览器"
    VARCHAR os_info "操作系统"
    TINYINT login_result "结果（1-成功 0-失败）"
    VARCHAR error_msg "失败原因"
  }
  sys_attachment["附件（与业务单据关联） · sys_attachment"] {
    BIGINT id "主键"
    VARCHAR biz_type "业务类型（如 mif_report）"
    BIGINT biz_id "业务主键ID"
    VARCHAR biz_no "业务编号"
    VARCHAR file_name "原始文件名"
    VARCHAR file_path "存储路径"
    VARCHAR file_ext "扩展名"
    BIGINT file_size "文件大小（字节）"
  }
  sys_notice["站内通知 · sys_notice"] {
    BIGINT id "主键"
    BIGINT receiver_id "接收人ID"
    VARCHAR notice_title "通知标题"
    VARCHAR notice_type "类型（1-系统 2-业务 3-监管 4-预警）"
    TEXT notice_content "通知内容"
    VARCHAR biz_type "关联业务类型"
    BIGINT biz_id "关联业务ID"
    VARCHAR receiver "接收人"
  }
  sys_todo["待办任务 · sys_todo"] {
    BIGINT id "主键"
    BIGINT assignee_id "处理人ID"
    VARCHAR todo_type "待办类型（如 mis_bill / mif_suspicion）"
    VARCHAR todo_title "待办标题"
    VARCHAR biz_type "业务类型"
    BIGINT biz_id "业务主键ID"
    VARCHAR biz_no "业务编号"
    VARCHAR assignee "处理人"
  }
  sys_flow_def["流程定义 · sys_flow_def"] {
    BIGINT id "主键"
    VARCHAR flow_code "流程编码"
    VARCHAR flow_name "流程名称"
    VARCHAR flow_type "适用业务类型"
    VARCHAR flow_version "版本"
    TEXT def_json "流程定义（JSON：节点与流转规则）"
    TINYINT status "状态（1-启用 0-停用）"
  }
  sys_flow_instance["流程实例 · sys_flow_instance"] {
    BIGINT id "主键"
    VARCHAR flow_code "流程编码"
    VARCHAR flow_instance_no "实例编号"
    VARCHAR biz_type "业务类型"
    BIGINT biz_id "业务主键ID"
    VARCHAR biz_no "业务编号"
    VARCHAR current_node "当前节点编码"
    TINYINT status "状态（0-进行中 1-已完成 2-已终止）"
  }
  sys_flow_node["流程节点记录 · sys_flow_node"] {
    BIGINT id "主键"
    VARCHAR flow_instance_no "实例编号"
    VARCHAR node_code "节点编码"
    VARCHAR node_name "节点名称"
    INT node_order "节点顺序"
    VARCHAR handler "处理人"
    VARCHAR node_result "处理结果"
    VARCHAR node_opinion "处理意见"
  }
  sys_job["定时任务调度 · sys_job"] {
    BIGINT id "主键"
    VARCHAR job_name "任务名称"
    VARCHAR job_group "任务分组"
    VARCHAR invoke_target "调用目标"
    VARCHAR cron_expr "Cron 表达式"
    VARCHAR misfire_strategy "错过策略（1-立即执行 2-执行一次 3-放弃）"
    TINYINT status "状态（0-正常 1-暂停）"
    DATETIME last_run_time "上次执行时间"
  }
  sys_print_template["打印模板 · sys_print_template"] {
    BIGINT id "主键"
    VARCHAR template_code "模板编码"
    VARCHAR template_name "模板名称"
    VARCHAR biz_type "适用业务类型"
    TEXT template_content "模板内容（HTML/占位符）"
    VARCHAR paper_size "纸张规格"
    TINYINT status "状态（1-启用 0-停用）"
  }
  sys_api_template["医保接口报文模板 · sys_api_template"] {
    BIGINT id "主键"
    VARCHAR api_code "接口编码（如 2301/2304/2305）"
    VARCHAR api_name "接口名称"
    TINYINT api_direction "方向（1-请求 2-响应）"
    VARCHAR message_type "报文类型"
    TEXT template_json "报文样例（JSON）"
    TINYINT status "状态（1-启用 0-停用）"
  }
  sys_api_field_mapping["接口字段映射 · sys_api_field_mapping"] {
    BIGINT id "主键"
    VARCHAR api_code "接口编码"
    VARCHAR local_field "本地字段"
    VARCHAR api_field "接口字段"
    VARCHAR field_type "字段类型（string/int/decimal/date/datetime）"
    VARCHAR convert_rule "转换规则"
    TINYINT required_flag "是否必填（0-否 1-是）"
  }
  sys_area["行政区划 · sys_area"] {
    BIGINT id "主键"
    VARCHAR parent_code "上级区划代码"
    VARCHAR area_code "区划代码"
    VARCHAR area_name "区划名称"
    TINYINT area_level "层级（1-省 2-市 3-区县 4-乡镇街道）"
    INT sort_order "排序号"
    TINYINT status "状态（1-启用 0-停用）"
  }
  sys_user["用户 · sys_user"] {
    BIGINT id "主键ID"
    VARCHAR user_name "用户名（唯一）"
    VARCHAR password "密码（BCrypt）"
    VARCHAR real_name "真实姓名"
    BIGINT emp_id "关联员工ID"
    TINYINT user_type "用户类型（1-系统用户 2-外部用户）"
    VARCHAR avatar "头像地址"
    DATETIME last_login_time "最后登录时间"
  }
  sys_area ||--o{ sys_area : "parent_code [行政区划树；parent_code→上级 area_code]"
  sys_user ||--o{ sys_oper_log : "oper_user_id [操作人 ID；未登录/系统任务可空]"
  sys_user ||--o{ sys_notice : "receiver_id [站内通知接收人]"
  sys_user ||--o{ sys_todo : "assignee_id [待办处理人]"
  sys_flow_def ||--o{ sys_flow_instance : "flow_code [流程实例按 flow_code 引用流程定义]"
  sys_flow_instance ||--o{ sys_flow_node : "flow_instance_no [节点记录按实例编号归属流程实例]"
  sys_api_template ||--o{ sys_api_field_mapping : "api_code [字段映射按接口编码归属报文模板]"
```

## 03 参保与待遇（参保人·缴费·备案·慢特病·转移·生育）

本域 19 表，20 条关系，上游参照 3 表。图中额外出现的实体为本域引用的上游表。

```mermaid
erDiagram
  mis_insured_person["参保人（医保侧参保库） · mis_insured_person"] {
    BIGINT id "主键"
    VARCHAR id_card "身份证号"
    VARCHAR insurance_no "医保卡号/医保电子凭证号"
    VARCHAR name "姓名"
    VARCHAR gender "性别"
    VARCHAR insurance_type "险种（2-城镇职工医保 3-城乡居民医保）"
    INT person_status "参保状态（1-正常参保 0-停保）"
    VARCHAR status_remark "停保/恢复原因留痕"
  }
  mis_insure_group["参保单位 · mis_insure_group"] {
    BIGINT id "主键"
    VARCHAR group_code "单位编码"
    VARCHAR group_name "单位名称"
    TINYINT group_type "类型（1-机关事业 2-企业 3-个体户 4-居民）"
    VARCHAR social_credit_code "统一社会信用代码"
    VARCHAR contact_name "联系人"
    VARCHAR contact_phone "联系电话"
    VARCHAR region "所属统筹区"
  }
  mis_insure_pay_record["参保缴费记录 · mis_insure_pay_record"] {
    BIGINT id "主键"
    BIGINT person_id "参保人ID"
    VARCHAR group_code "参保单位编码"
    VARCHAR pay_level_code "缴费档次编码"
    VARCHAR id_card "身份证号"
    VARCHAR person_name "参保人姓名"
    VARCHAR pay_year "缴费年度（yyyy）"
    VARCHAR pay_month "缴费月份（yyyy-MM）"
  }
  mis_insure_change["参保关系变更历史 · mis_insure_change"] {
    BIGINT id "主键"
    VARCHAR id_card "身份证号"
    VARCHAR person_name "参保人姓名"
    VARCHAR change_type "变更类型（参保/停保/恢复/终止/转移/信息变更）"
    VARCHAR before_value "变更前值"
    VARCHAR after_value "变更后值"
    VARCHAR change_reason "变更原因"
    DATE effective_date "生效日期"
  }
  mis_transfer["医保关系转移接续 · mis_transfer"] {
    BIGINT id "主键"
    VARCHAR id_card "身份证号"
    VARCHAR transfer_no "转移单号"
    VARCHAR person_name "参保人姓名"
    VARCHAR insurance_no "医保卡号"
    INT transfer_type "转移类型（1-省内转移 2-跨省转移 3-转出 4-转入）"
    VARCHAR from_region "转出统筹区"
    VARCHAR to_region "转入统筹区"
  }
  mis_account_txn["个人账户流水 · mis_account_txn"] {
    BIGINT id "主键"
    VARCHAR id_card "身份证号"
    VARCHAR txn_no "流水号"
    VARCHAR person_name "参保人姓名"
    INT txn_type "交易类型（1-划入 2-结算划扣 3-一次性支取 4-转移出 5-转移入 6-清退 7-退保冲回）"
    DECIMAL amount "发生金额（支取为负）"
    DECIMAL balance_after "交易后余额"
    DATETIME txn_time "交易时间"
  }
  mis_chronic["门诊慢特病待遇认定 · mis_chronic"] {
    BIGINT id "主键"
    VARCHAR id_card "身份证号"
    VARCHAR disease_code "病种编码"
    VARCHAR record_no "认定单号"
    VARCHAR person_name "参保人姓名"
    VARCHAR insurance_no "医保卡号"
    VARCHAR disease_name "病种名称"
    INT disease_level "待遇类别（1-门诊特殊病种 2-门诊慢特病）"
  }
  mis_filing["异地就医备案 · mis_filing"] {
    BIGINT id "主键"
    VARCHAR certno "证件号码（备案核对主键，同名不同人不串案）"
    VARCHAR insurance_area_code "参保地行政区划代码（sys_area.area_code）"
    VARCHAR to_area_code "就医地行政区划代码（sys_area.area_code）"
    VARCHAR medins_code "异地定点医疗机构编码（mis_agreement.medins_code）"
    VARCHAR name "姓名"
    VARCHAR id_card_mask "脱敏身份证号"
    VARCHAR insurance_area "参保地（中文，展示/HIS 报文用）"
  }
  mis_insure_residence["长期居住备案证明 · mis_insure_residence"] {
    BIGINT id "主键"
    VARCHAR id_card "身份证号"
    VARCHAR person_name "参保人姓名"
    VARCHAR residence_area "居住地"
    VARCHAR residence_type "类型（1-户籍 2-长期居住 3-工作居住）"
    DATE valid_start "有效期起"
    DATE valid_end "有效期止"
    VARCHAR cert_no "证明编号"
  }
  mis_insure_retire["退休人员认定 · mis_insure_retire"] {
    BIGINT id "主键"
    VARCHAR id_card "身份证号"
    VARCHAR person_name "姓名"
    DATE retire_date "退休日期"
    VARCHAR retire_type "类型（1-职工退休 2-居民养老 3-特殊工种）"
    DECIMAL pay_years "累计缴费年限"
    TINYINT status "状态（0-待审核 1-已认定 2-不通过）"
    VARCHAR reviewer "审核人"
  }
  mis_pay_level["缴费档次 · mis_pay_level"] {
    BIGINT id "主键"
    VARCHAR level_code "档次编码"
    VARCHAR level_name "档次名称"
    VARCHAR insurance_type "适用险种"
    DECIMAL pay_base "缴费基数"
    DECIMAL pay_amount "缴费金额"
    DECIMAL account_ratio "个人账户划入比例"
    VARCHAR benefit_level "对应待遇档级"
  }
  mis_pay_base["缴费基数申报 · mis_pay_base"] {
    BIGINT id "主键"
    VARCHAR group_code "单位编码"
    VARCHAR group_name "单位名称"
    VARCHAR pay_year "申报年度"
    DECIMAL declare_base "申报基数合计"
    INT person_count "申报人数"
    DECIMAL declare_amount "应缴金额"
    TINYINT status "状态（0-待申报 1-已申报 2-已审核 3-已缴费）"
  }
  mis_benefit_config["待遇政策配置 · mis_benefit_config"] {
    BIGINT id "主键"
    VARCHAR config_code "配置编码"
    VARCHAR config_name "配置名称"
    VARCHAR insurance_type "适用险种"
    VARCHAR encounter_type "适用就诊类型（门诊/住院）"
    DECIMAL deductible "起付线"
    VARCHAR deductible_level "起付线档级（按年度/住院次数）"
    DECIMAL cap_amount "封顶线"
  }
  mis_disease_catalog["病种目录 · mis_disease_catalog"] {
    BIGINT id "主键"
    VARCHAR disease_code "病种编码"
    VARCHAR disease_name "病种名称"
    VARCHAR icd_code "对应ICD编码"
    TINYINT disease_level "类别（1-门诊特殊病种 2-门诊慢特病 3-住院病组）"
    DECIMAL pay_ratio "支付比例"
    DECIMAL deductible "起付线"
    DECIMAL cap_amount "封顶线"
  }
  mis_special_drug["特殊/双通道药品目录 · mis_special_drug"] {
    BIGINT id "主键"
    VARCHAR drug_code "药品编码"
    VARCHAR drug_name "药品名称"
    VARCHAR spec "规格"
    TINYINT dual_channel "是否双通道（0-否 1-是）"
    VARCHAR pay_source "支付渠道（1-统筹 2-个账 3-民政 4-慈善）"
    DECIMAL max_amount "年度最高支付限额"
    TINYINT status "状态（1-启用 0-停用）"
  }
  mis_aid_person["医疗救助对象 · mis_aid_person"] {
    BIGINT id "主键"
    VARCHAR id_card "身份证号"
    VARCHAR person_name "姓名"
    TINYINT aid_type "救助类型（1-低保 2-特困 3-低保边缘 4-临时救助）"
    VARCHAR aid_level "救助档次"
    DECIMAL deduct_ratio "资助比例"
    DATE start_date "救助起"
    DATE end_date "救助止"
  }
  mis_aid_claim["医疗救助报销 · mis_aid_claim"] {
    BIGINT id "主键"
    VARCHAR id_card "身份证号"
    VARCHAR claim_no "报销单号"
    VARCHAR person_name "姓名"
    TINYINT aid_type "救助类型"
    DECIMAL total_amount "医疗费用总额"
    DECIMAL insurance_pay "医保支付金额"
    DECIMAL aid_amount "救助金额"
  }
  mis_maternity_claim["生育待遇申报 · mis_maternity_claim"] {
    BIGINT id "主键"
    VARCHAR id_card "身份证号"
    VARCHAR claim_no "申报单号"
    VARCHAR person_name "姓名"
    DATE delivery_date "分娩日期"
    TINYINT delivery_type "类型（1-顺产 2-剖宫产 3-难产）"
    INT baby_count "新生儿数量"
    DECIMAL apply_amount "申报金额"
  }
  mis_maternity_settle["生育待遇核准结算 · mis_maternity_settle"] {
    BIGINT id "主键"
    VARCHAR claim_no "申报单号"
    DATE pay_date "支付日期"
    DECIMAL pay_amount "支付金额"
    VARCHAR pay_source "资金来源"
    VARCHAR bank_account "银行账号"
    TINYINT settle_status "结算状态（0-待结算 1-已结算）"
    DATETIME settle_time "结算时间"
  }
  mis_agreement["定点医药机构协议 · mis_agreement"] {
    BIGINT id "主键"
    VARCHAR medins_code "定点机构编码（唯一）"
    VARCHAR medins_name "定点机构名称"
    INT medins_type "机构类型（1-定点医院 2-定点药店）"
    VARCHAR agreement_no "协议编号"
    INT agreement_status "协议状态（0-申请中 1-已签订 2-已解除）"
    DATE sign_date "签订日期"
    DATE expire_date "到期日期"
  }
  mis_drug_catalog["药品目录（独立于诊疗/耗材） · mis_drug_catalog"] {
    BIGINT id "主键"
    VARCHAR drug_code "药品编码"
    VARCHAR drug_name "药品名称"
    VARCHAR generic_name "通用名"
    VARCHAR dosage_form "剂型"
    VARCHAR strength "规格"
    VARCHAR manufacturer_code "生产企业编码"
    VARCHAR yb_code "医保编码"
  }
  sys_area["行政区划 · sys_area"] {
    BIGINT id "主键"
    VARCHAR area_code "区划代码"
    VARCHAR area_name "区划名称"
    VARCHAR parent_code "上级区划代码"
    TINYINT area_level "层级（1-省 2-市 3-区县 4-乡镇街道）"
    INT sort_order "排序号"
    TINYINT status "状态（1-启用 0-停用）"
  }
  mis_insured_person ||--o{ mis_insure_pay_record : "person_id [列注释「参保人ID」；父表 mis_insured_person.id]"
  mis_insure_group ||--o{ mis_insure_pay_record : "group_code [列注释「参保单位编码」；父表 mis_insure_group.group_code]"
  mis_pay_level ||--o{ mis_insure_pay_record : "pay_level_code [缴费记录按档次编码引用缴费档次]"
  mis_insure_group ||--o{ mis_pay_base : "group_code [列注释「单位编码」；父表 mis_insure_group.group_code]"
  mis_insured_person ||--o{ mis_filing : "certno [备案按证件号核对参保人，避免同名串案]"
  sys_area ||--o{ mis_filing : "insurance_area_code [参保地行政区划代码]"
  sys_area ||--o{ mis_filing : "to_area_code [就医地行政区划代码]"
  mis_agreement ||--o{ mis_filing : "medins_code [异地定点医疗机构编码]"
  mis_insured_person ||--o{ mis_insure_residence : "id_card [列注释「身份证号」；父表 mis_insured_person.id_card]"
  mis_insured_person ||--o{ mis_insure_retire : "id_card [列注释「身份证号」；父表 mis_insured_person.id_card]"
  mis_insured_person ||--o{ mis_chronic : "id_card [列注释「身份证号」；父表 mis_insured_person.id_card]"
  mis_disease_catalog ||--o{ mis_chronic : "disease_code [列注释「病种编码」；父表 mis_disease_catalog.disease_code]"
  mis_insured_person ||--o{ mis_aid_person : "id_card [列注释「身份证号」；父表 mis_insured_person.id_card]"
  mis_insured_person ||--o{ mis_aid_claim : "id_card [救助报销按身份证号归属参保人]"
  mis_insured_person ||--o{ mis_maternity_claim : "id_card [列注释「身份证号」；父表 mis_insured_person.id_card]"
  mis_maternity_claim ||--|| mis_maternity_settle : "claim_no [一份生育申报对应一笔核准结算]"
  mis_insured_person ||--o{ mis_account_txn : "id_card [列注释「身份证号」；父表 mis_insured_person.id_card]"
  mis_insured_person ||--o{ mis_transfer : "id_card [列注释「身份证号」；父表 mis_insured_person.id_card]"
  mis_insured_person ||--o{ mis_insure_change : "id_card [列注释「身份证号」；父表 mis_insured_person.id_card]"
  mis_drug_catalog ||--o{ mis_special_drug : "drug_code [双通道药品引用药品目录编码]"
```

## 04 结算与清单（结算单·清单·明细·审核·退费）

本域 12 表，10 条关系，上游参照 2 表。图中额外出现的实体为本域引用的上游表。

```mermaid
erDiagram
  mis_settlement["平台侧结算单（对方账） · mis_settlement"] {
    BIGINT id "主键"
    VARCHAR bill_no "HIS 账单号"
    VARCHAR orig_trade_no "被撤销流水号（2305）"
    VARCHAR trade_no "HIS 侧流水号"
    VARCHAR settlement_no "医保结算清单号"
    VARCHAR fix_medins_code "定点机构编码"
    VARCHAR encounter_type "就诊类型（门诊/住院）"
    VARCHAR patient_name "患者姓名"
  }
  mis_pending_settle["待结算业务 · mis_pending_settle"] {
    BIGINT id "主键"
    INT biz_type "业务类型（1-门诊 2-住院）"
    VARCHAR biz_no "业务号（门诊就诊号/住院号）"
    VARCHAR patient_name "患者姓名"
    VARCHAR id_card "身份证号"
    VARCHAR id_card_mask "脱敏身份证号"
    VARCHAR insurance_type "参保类型（职工医保/居民医保/异地就医）"
    VARCHAR dept "科室"
  }
  mis_bill["经办结算单 · mis_bill"] {
    BIGINT id "主键"
    BIGINT pending_id "来源待结算业务id"
    VARCHAR bill_no "结算单号"
    VARCHAR biz_no "业务号（就诊号/住院号）"
    INT admit_days "住院天数"
    VARCHAR patient_name "患者姓名"
    VARCHAR id_card "身份证号"
    VARCHAR id_card_mask "脱敏身份证号"
  }
  mis_fee_item["费用明细 · mis_fee_item"] {
    BIGINT id "主键"
    INT owner_type "归属类型（1-待结算 2-结算单）"
    BIGINT owner_id "归属单id"
    VARCHAR name "项目名称"
    VARCHAR category "类别"
    VARCHAR spec "规格"
    VARCHAR unit "单位"
    VARCHAR yb_code "医保编码"
  }
  mis_fee_audit["费用审核任务 · mis_fee_audit"] {
    BIGINT id "主键"
    BIGINT bill_id "结算单id"
    VARCHAR bill_no "结算单号"
    VARCHAR patient_name "患者姓名"
    VARCHAR item_name "费用项目"
    VARCHAR category "类别"
    VARCHAR pay_class "支付类别（甲/乙/丙）"
    DECIMAL amount "金额"
  }
  mis_settle_list["结算清单（医疗机构上传的清单主表） · mis_settle_list"] {
    BIGINT id "主键"
    BIGINT bill_id "关联结算单ID"
    VARCHAR upload_batch_no "上传批次号"
    VARCHAR medins_code "医疗机构编码"
    VARCHAR list_no "清单编号"
    VARCHAR bill_no "结算单号"
    VARCHAR medins_name "医疗机构名称"
    VARCHAR patient_name "患者姓名"
  }
  mis_settle_batch["结算批次 · mis_settle_batch"] {
    BIGINT id "主键"
    VARCHAR batch_no "批次号"
    TINYINT batch_type "类型（1-实时结算 2-日批 3-月度）"
    DATE biz_date "业务日期"
    VARCHAR month "账期（yyyy-MM）"
    INT list_count "清单数"
    DECIMAL total_amount "费用总额"
    DECIMAL insurance_pay "统筹支付"
  }
  mis_settle_rule["结算规则（清算与扣减规则） · mis_settle_rule"] {
    BIGINT id "主键"
    VARCHAR rule_code "规则编码"
    VARCHAR rule_name "规则名称"
    VARCHAR rule_type "类型（1-扣减 2-拒付 3-加成 4-拒付比例）"
    VARCHAR apply_scope "适用范围"
    DECIMAL rule_value "规则值（比例或金额）"
    VARCHAR rule_desc "规则说明"
    DATE effective_start "生效起"
  }
  mis_refund_apply["退费申请 · mis_refund_apply"] {
    BIGINT id "主键"
    BIGINT bill_id "结算单ID"
    VARCHAR apply_no "申请单号"
    VARCHAR bill_no "结算单号"
    VARCHAR patient_name "患者姓名"
    DECIMAL refund_amount "申请退费金额"
    VARCHAR refund_reason "退费原因"
    VARCHAR apply_user "申请人"
  }
  mis_manual_claim["手工（零星）报销 · mis_manual_claim"] {
    BIGINT id "主键"
    VARCHAR id_card "身份证号"
    VARCHAR claim_no "报销单号"
    VARCHAR person_name "姓名"
    VARCHAR insurance_type "险种（2-城镇职工医保 3-城乡居民医保）"
    INT claim_type "报销类型（1-门诊 2-住院 3-药店）"
    DATE visit_date "就诊日期"
    DECIMAL total_amount "费用总额"
  }
  mis_mdtrt_log["就医登记流水（2401/2402/2201） · mis_mdtrt_log"] {
    BIGINT id "主键"
    VARCHAR mdtrt_id "就医登记号（2401 下发，结算/明细关联键）"
    VARCHAR psn_no "人员编号（医保号）"
    VARCHAR certno "证件号码"
    VARCHAR psn_name "人员姓名"
    VARCHAR insutype "险种（2职工/3居民）"
    DATETIME adm_time "入院时间"
    DATETIME dchg_time "出院时间"
  }
  mis_mdtrt_special["就医特殊属性（2406/2407） · mis_mdtrt_special"] {
    BIGINT id "主键"
    VARCHAR mdtrt_id "就医登记号"
    VARCHAR certno "证件号码"
    VARCHAR psn_name "人员姓名"
    VARCHAR attr_type "住院人员就诊属性类型（地方扩展字典）"
    VARCHAR attr_value "属性值"
    DATETIME upload_time "上传时间"
  }
  mis_agreement["定点医药机构协议 · mis_agreement"] {
    BIGINT id "主键"
    VARCHAR medins_code "定点机构编码（唯一）"
    VARCHAR medins_name "定点机构名称"
    INT medins_type "机构类型（1-定点医院 2-定点药店）"
    VARCHAR agreement_no "协议编号"
    INT agreement_status "协议状态（0-申请中 1-已签订 2-已解除）"
    DATE sign_date "签订日期"
    DATE expire_date "到期日期"
  }
  mis_insured_person["参保人（医保侧参保库） · mis_insured_person"] {
    BIGINT id "主键"
    VARCHAR id_card "身份证号"
    VARCHAR insurance_no "医保卡号/医保电子凭证号"
    VARCHAR name "姓名"
    VARCHAR gender "性别"
    VARCHAR insurance_type "险种（2-城镇职工医保 3-城乡居民医保）"
    INT person_status "参保状态（1-正常参保 0-停保）"
    VARCHAR status_remark "停保/恢复原因留痕"
  }
  mis_pending_settle ||--o{ mis_bill : "pending_id [列注释「来源待结算业务id」]"
  mis_bill ||--o{ mis_settlement : "bill_no [平台结算单按 HIS 账单号回挂经办结算单]"
  mis_settlement ||--o{ mis_settlement : "orig_trade_no [2305 撤销冲正指向原 2304 流水]"
  mis_bill ||--o{ mis_fee_audit : "bill_id [列注释「结算单id」；父表 mis_bill.id]"
  mis_bill ||--o{ mis_settle_list : "bill_id [列注释「关联结算单ID」；父表 mis_bill.id]"
  mis_settle_batch ||--o{ mis_settle_list : "upload_batch_no [列注释「上传批次号」；父表 mis_settle_batch.batch_no]"
  mis_agreement ||--o{ mis_settle_list : "medins_code [列注释「医疗机构编码」；父表 mis_agreement.medins_code]"
  mis_bill ||--o{ mis_refund_apply : "bill_id [列注释「结算单ID」；父表 mis_bill.id]"
  mis_insured_person ||--o{ mis_manual_claim : "id_card [列注释「身份证号」；父表 mis_insured_person.id_card]"
  mis_mdtrt_log ||--o{ mis_mdtrt_special : "mdtrt_id [2406/2407 特殊属性按就医登记号归属 2401/2402 登记流水]"
```

## 05 对账·拨付与基金财务

本域 11 表，12 条关系，上游参照 3 表。图中额外出现的实体为本域引用的上游表。

```mermaid
erDiagram
  mis_recon["结算对账 · mis_recon"] {
    BIGINT id "主键"
    VARCHAR period "对账账期（yyyy-MM）"
    INT bill_count "平台台账笔数"
    INT list_count "机构清单笔数"
    INT diff_count "对账差异笔数"
    DECIMAL settle_amount "结算总额"
    DECIMAL insurance_pay "机构申报统筹（台账申报汇总）"
    DECIMAL pool_amount "平台核定统筹"
  }
  mis_daily_alloc["日拨付（按笔）批次 · mis_daily_alloc"] {
    BIGINT id "主键"
    VARCHAR biz_date "业务日期（yyyy-MM-dd）"
    VARCHAR batch_no "日拨付批次号（YBD + yyyyMMdd）"
    INT settle_count "当日结算笔数"
    DECIMAL total_fund "当日医保基金支付总额（申报统筹）"
    DECIMAL pay_amount "本次按笔拨付金额（total_fund * 日拨付比例）"
    INT remit_status "回单状态（0-待拨付 1-已回单）"
    VARCHAR receipt_no "银行电子回单编号"
  }
  mis_monthly["月度结算单 · mis_monthly"] {
    BIGINT id "主键"
    VARCHAR fix_medins_code "定点机构编码"
    VARCHAR month "账期（yyyy-MM）"
    INT declare_count "申报结算单笔数"
    DECIMAL declare_amount "申报统筹合计"
    DECIMAL deduct_amount "审核扣款/拒付合计"
    DECIMAL reserve_amount "质量保证金预留"
    DECIMAL payable_amount "本月应拨付"
  }
  mis_monthly_deduct["月度扣款/拒付明细 · mis_monthly_deduct"] {
    BIGINT id "主键"
    VARCHAR trade_no "HIS 侧流水号"
    VARCHAR settlement_no "结算清单号"
    VARCHAR month "账期（yyyy-MM）"
    INT deduct_type "扣款类型（1-拒付 2-审核扣款）"
    DECIMAL deduct_amount "扣款金额"
    VARCHAR reason "扣款原因"
  }
  mis_allocation["医保拨付单 · mis_allocation"] {
    BIGINT id "主键"
    VARCHAR month "账期（yyyy-MM）"
    VARCHAR alloc_no "拨付单号"
    INT alloc_type "拨付类型（1-月度拨付 2-质保金返还/年清算）"
    DECIMAL amount "拨付金额"
  }
  mis_carry_balance["结转余额（跨年度/跨统筹区结转） · mis_carry_balance"] {
    BIGINT id "主键"
    VARCHAR id_card "身份证号"
    VARCHAR person_name "姓名"
    VARCHAR carry_type "类型（1-年度结转 2-跨区转移 3-退休冻结）"
    DECIMAL carry_amount "结转金额"
    VARCHAR from_period "来源期间"
    VARCHAR to_period "去向期间"
    TINYINT status "状态（0-待结转 1-已结转 2-已退回）"
  }
  mis_fund_account["医保基金账户 · mis_fund_account"] {
    BIGINT id "主键"
    VARCHAR account_code "账户编码"
    VARCHAR account_name "账户名称"
    TINYINT account_type "类型（1-统筹基金 2-个人账户 3-风险金 4-保证金）"
    DECIMAL balance "账户余额"
    VARCHAR region "所属统筹区"
    VARCHAR currency "币种"
    TINYINT status "状态（1-正常 2-冻结 3-注销）"
  }
  mis_fund_txn["基金收支流水 · mis_fund_txn"] {
    BIGINT id "主键"
    VARCHAR account_code "账户编码"
    VARCHAR txn_no "流水号"
    TINYINT txn_type "类型（1-收入 2-支出 3-拨入 4-拨出 5-调拨）"
    TINYINT txn_direction "方向（1-收入 2-支出）"
    DECIMAL amount "金额"
    DECIMAL balance_after "交易后余额"
    VARCHAR ref_type "来源单据类型"
  }
  mis_invoice["结算凭证 · mis_invoice"] {
    BIGINT id "主键"
    VARCHAR month "账期（yyyy-MM）"
    VARCHAR medins_code "机构编码"
    VARCHAR invoice_no "凭证号"
    VARCHAR medins_name "机构名称"
    INT bill_count "结算笔数"
    DECIMAL amount "金额"
    TINYINT invoice_type "类型（1-拨付 2-拒付 3-扣款 4-清算）"
  }
  mis_deposit["定点机构保证金 · mis_deposit"] {
    BIGINT id "主键"
    VARCHAR medins_code "机构编码"
    VARCHAR medins_name "机构名称"
    DECIMAL deposit_amount "保证金金额"
    DECIMAL frozen_amount "已冻结金额"
    DECIMAL available_amount "可用余额"
    DECIMAL ratio "预留比例"
    TINYINT status "状态（1-正常 2-冻结 3-退回）"
  }
  mis_accumulate["基金计提 · mis_accumulate"] {
    BIGINT id "主键"
    VARCHAR month "账期"
    VARCHAR accumulate_no "计提单号"
    VARCHAR insure_type "险种"
    DECIMAL base_amount "计提基数（缴费收入）"
    DECIMAL accumulate_amount "计提金额"
    DECIMAL risk_amount "风险金提取"
    DATE accumulate_date "计提日期"
  }
  mis_agreement["定点医药机构协议 · mis_agreement"] {
    BIGINT id "主键"
    VARCHAR medins_code "定点机构编码（唯一）"
    VARCHAR medins_name "定点机构名称"
    INT medins_type "机构类型（1-定点医院 2-定点药店）"
    VARCHAR agreement_no "协议编号"
    INT agreement_status "协议状态（0-申请中 1-已签订 2-已解除）"
    DATE sign_date "签订日期"
    DATE expire_date "到期日期"
  }
  mis_insured_person["参保人（医保侧参保库） · mis_insured_person"] {
    BIGINT id "主键"
    VARCHAR id_card "身份证号"
    VARCHAR insurance_no "医保卡号/医保电子凭证号"
    VARCHAR name "姓名"
    VARCHAR gender "性别"
    VARCHAR insurance_type "险种（2-城镇职工医保 3-城乡居民医保）"
    INT person_status "参保状态（1-正常参保 0-停保）"
    VARCHAR status_remark "停保/恢复原因留痕"
  }
  mis_settlement["平台侧结算单（对方账） · mis_settlement"] {
    BIGINT id "主键"
    VARCHAR trade_no "HIS 侧流水号"
    VARCHAR settlement_no "医保结算清单号"
    VARCHAR orig_trade_no "被撤销流水号（2305）"
    VARCHAR fix_medins_code "定点机构编码"
    VARCHAR bill_no "HIS 账单号"
    VARCHAR encounter_type "就诊类型（门诊/住院）"
    VARCHAR patient_name "患者姓名"
  }
  mis_insured_person ||--o{ mis_carry_balance : "id_card [列注释「身份证号」；父表 mis_insured_person.id_card]"
  mis_agreement ||--o{ mis_monthly : "fix_medins_code [列注释「定点机构编码」；父表 mis_agreement.medins_code]"
  mis_settlement ||--o{ mis_monthly_deduct : "trade_no [列注释「HIS 侧流水号」；父表 mis_settlement.trade_no]"
  mis_settlement ||--o{ mis_monthly_deduct : "settlement_no [列注释「结算清单号」；父表 mis_settlement.settlement_no]"
  mis_monthly ||--o{ mis_monthly_deduct : "month [列注释「账期（yyyy-MM）」；父表 mis_monthly.month]"
  mis_monthly ||--o{ mis_allocation : "month [列注释「账期（yyyy-MM）」；父表 mis_monthly.month]"
  mis_monthly ||--o{ mis_recon : "period [对账账期 yyyy-MM 对应月度结算 month]"
  mis_monthly ||--o{ mis_accumulate : "month [列注释「账期」；父表 mis_monthly.month]"
  mis_monthly ||--o{ mis_invoice : "month [列注释「账期（yyyy-MM）」；父表 mis_monthly.month]"
  mis_fund_account ||--o{ mis_fund_txn : "account_code [列注释「账户编码」；父表 mis_fund_account.account_code]"
  mis_agreement ||--o{ mis_invoice : "medins_code [列注释「机构编码」；父表 mis_agreement.medins_code]"
  mis_agreement ||--o{ mis_deposit : "medins_code [列注释「机构编码」；父表 mis_agreement.medins_code]"
```

## 06 目录·对照·协议与药械

本域 13 表，7 条关系，上游参照 0 表。图中额外出现的实体为本域引用的上游表。

```mermaid
erDiagram
  mis_catalog["医保三大目录 · mis_catalog"] {
    BIGINT id "主键"
    VARCHAR yb_code "医保编码"
    VARCHAR name "目录名称"
    VARCHAR category "类别（西药/中成药/中草药/诊疗项目/医用耗材）"
    VARCHAR spec "规格"
    VARCHAR unit "单位"
    VARCHAR pay_class "支付类别（甲/乙/丙）"
    DECIMAL self_ratio "乙类先行自付比例（0-1）"
  }
  mis_item_mapping["院内项目医保对照 · mis_item_mapping"] {
    BIGINT id "主键"
    VARCHAR yb_code "对照医保编码"
    VARCHAR hosp_item_code "院内项目编码"
    VARCHAR hosp_item_name "院内项目名称"
    VARCHAR category "类别"
    VARCHAR yb_name "对照医保名称"
    VARCHAR pay_class "支付类别（甲/乙/丙）"
    TINYINT mapped "是否已对照（1-是 0-否）"
  }
  mis_drug_catalog["药品目录（独立于诊疗/耗材） · mis_drug_catalog"] {
    BIGINT id "主键"
    VARCHAR manufacturer_code "生产企业编码"
    VARCHAR drug_code "药品编码"
    VARCHAR drug_name "药品名称"
    VARCHAR generic_name "通用名"
    VARCHAR dosage_form "剂型"
    VARCHAR strength "规格"
    VARCHAR yb_code "医保编码"
  }
  mis_material_catalog["医用耗材目录 · mis_material_catalog"] {
    BIGINT id "主键"
    VARCHAR material_code "耗材编码"
    VARCHAR material_name "耗材名称"
    VARCHAR material_type "耗材分类"
    VARCHAR spec "规格"
    VARCHAR unit "单位"
    VARCHAR yb_code "医保编码"
    VARCHAR pay_class "支付类别"
  }
  mis_treat_catalog["诊疗项目目录 · mis_treat_catalog"] {
    BIGINT id "主键"
    VARCHAR treat_code "项目编码"
    VARCHAR treat_name "项目名称"
    VARCHAR treat_level "项目等级"
    VARCHAR unit "单位"
    VARCHAR yb_code "医保编码"
    VARCHAR pay_class "支付类别"
    DECIMAL ins_ratio "报销比例"
  }
  mis_drug_spec["药品规格字典 · mis_drug_spec"] {
    BIGINT id "主键"
    VARCHAR spec_name "规格名称"
    VARCHAR dosage_form "剂型"
    VARCHAR strength "含量"
    VARCHAR unit "单位"
    DECIMAL convert_rate "换算比例"
    TINYINT status "状态（1-启用 0-停用）"
  }
  mis_manufacturer["药品生产企业 · mis_manufacturer"] {
    BIGINT id "主键"
    VARCHAR manufacturer_code "企业编码"
    VARCHAR manufacturer_name "企业名称"
    VARCHAR credit_code "统一社会信用代码"
    VARCHAR license_no "药品生产许可证号"
    VARCHAR contact "联系人"
    VARCHAR phone "联系电话"
    VARCHAR region "所在地"
  }
  mis_limit_price["限价与支付标准 · mis_limit_price"] {
    BIGINT id "主键"
    VARCHAR item_code "项目/药品编码"
    VARCHAR item_name "名称"
    TINYINT price_type "类型（1-限价 2-支付标准 3-谈判价 4-零加成）"
    DECIMAL limit_price "价格"
    VARCHAR region "适用统筹区"
    DATE effective_start "生效起"
    DATE effective_end "生效止"
  }
  mis_agreement["定点医药机构协议 · mis_agreement"] {
    BIGINT id "主键"
    VARCHAR medins_code "定点机构编码（唯一）"
    VARCHAR medins_name "定点机构名称"
    INT medins_type "机构类型（1-定点医院 2-定点药店）"
    VARCHAR agreement_no "协议编号"
    INT agreement_status "协议状态（0-申请中 1-已签订 2-已解除）"
    DATE sign_date "签订日期"
    DATE expire_date "到期日期"
  }
  mis_stock_item["药品耗材库存主档 · mis_stock_item"] {
    BIGINT id "主键"
    VARCHAR yb_code "医保编码"
    VARCHAR item_code "品项编码"
    VARCHAR item_name "品项名称"
    VARCHAR category "类别（西药/中成药/中草药/医用耗材）"
    VARCHAR spec "规格"
    VARCHAR unit "单位"
    VARCHAR manufacturer "生产企业"
  }
  mis_stock_txn["药品耗材进销存流水 · mis_stock_txn"] {
    BIGINT id "主键"
    BIGINT item_id "库存主档ID"
    VARCHAR txn_no "流水号"
    VARCHAR item_code "品项编码"
    VARCHAR item_name "品项名称"
    INT txn_type "交易类型（1-采购入库 2-销售出库 3-退药入库 4-报损出库 5-盘点调整）"
    DECIMAL qty "数量（入库为正，出库为负）"
    DECIMAL price "单价"
  }
  mif_stock_check["库存盘点单 · mif_stock_check"] {
    BIGINT id "主键"
    VARCHAR medins_code "机构编码"
    VARCHAR check_no "盘点单号"
    VARCHAR medins_name "机构名称"
    DATE check_date "盘点日期"
    INT item_count "盘点品项数"
    INT diff_count "差异品项数"
    DECIMAL diff_amount "差异金额"
  }
  mif_stock_check_item["库存盘点明细 · mif_stock_check_item"] {
    BIGINT id "主键"
    VARCHAR check_no "盘点单号"
    VARCHAR item_code "品项编码"
    VARCHAR item_name "品项名称"
    DECIMAL book_qty "账面数量"
    DECIMAL real_qty "实盘数量"
    DECIMAL diff_qty "差异数量"
    DECIMAL diff_amount "差异金额"
  }
  mis_catalog ||--o{ mis_item_mapping : "yb_code [院内项目对照到医保目录编码]"
  mis_manufacturer ||--o{ mis_drug_catalog : "manufacturer_code [列注释「生产企业编码」；父表 mis_manufacturer.manufacturer_code]"
  mis_catalog ||--o{ mis_stock_item : "yb_code [列注释「医保编码」；父表 mis_catalog.yb_code]"
  mis_stock_item ||--o{ mis_stock_txn : "item_id [列注释「库存主档ID」；父表 mis_stock_item.id]"
  mis_agreement ||--o{ mif_stock_check : "medins_code [列注释「机构编码」；父表 mis_agreement.medins_code]"
  mif_stock_check ||--o{ mif_stock_check_item : "check_no [列注释「盘点单号」；父表 mif_stock_check.check_no]"
  mis_stock_item ||--o{ mif_stock_check_item : "item_code [列注释「品项编码」；父表 mis_stock_item.item_code]"
```

## 07 基金监管（规则·稽核·飞检·追回·信用）

本域 18 表，12 条关系，上游参照 1 表。图中额外出现的实体为本域引用的上游表。

```mermaid
erDiagram
  mif_audit_rule["监管规则 · mif_audit_rule"] {
    BIGINT id "主键"
    VARCHAR rule_code "规则编码（唯一）"
    VARCHAR rule_name "规则名称"
    VARCHAR rule_type "规则类型（duplicate_charge-重复收费 over_limit_price-超限价收费 split_hospitalization-分解住院 bed_hanging-挂床住院 abnormal_cost-高额住院 payclass_c-丙类项目入统筹）"
    INT target "稽核对象（1-经办结算单 2-机构报盘）"
    INT severity "违规级别（1-一般 2-较重 3-严重）"
    VARCHAR params "规则参数（JSON）"
    VARCHAR description "规则说明"
  }
  mif_rule_param["监管规则参数 · mif_rule_param"] {
    BIGINT id "主键"
    BIGINT rule_id "规则ID"
    VARCHAR rule_code "规则编码"
    VARCHAR param_key "参数键"
    VARCHAR param_value "参数值"
    VARCHAR param_name "参数名称"
    VARCHAR value_type "值类型（string/int/decimal/date）"
  }
  mif_rule_version["监管规则版本 · mif_rule_version"] {
    BIGINT id "主键"
    BIGINT rule_id "规则ID"
    VARCHAR rule_code "规则编码"
    TEXT rule_snapshot "规则快照（JSON）"
    VARCHAR change_reason "变更原因"
    DATETIME effective_time "生效时间"
    VARCHAR operator "变更人"
    TINYINT status "状态（1-生效 0-历史）"
  }
  mif_suspicion["疑点记录 · mif_suspicion"] {
    BIGINT id "主键"
    BIGINT rule_id "命中规则id"
    VARCHAR suspicion_no "疑点单号（唯一）"
    VARCHAR rule_name "命中规则名称"
    VARCHAR rule_type "规则类型"
    INT biz_source "疑点来源（1-经办结算单 2-机构报盘）"
    BIGINT biz_id "来源单据id"
    VARCHAR biz_no "来源单据号"
  }
  mif_suspicion_handle["疑点处理记录 · mif_suspicion_handle"] {
    BIGINT id "主键"
    BIGINT suspicion_id "疑点ID"
    VARCHAR suspicion_no "疑点编号"
    VARCHAR handle_action "处理动作（确认/排除/移送/转办）"
    VARCHAR handle_opinion "处理意见"
    VARCHAR handle_user "处理人"
    VARCHAR handle_dept "处理部门"
    DATETIME handle_time "处理时间"
  }
  mif_inspection["飞检任务 · mif_inspection"] {
    BIGINT id "主键"
    VARCHAR inspection_no "任务单号（唯一）"
    VARCHAR title "任务名称"
    VARCHAR inspect_type "检查类型（专项检查/日常巡查/举报核查）"
    VARCHAR target_org "被查机构"
    DATE plan_start "计划开始日"
    DATE plan_end "计划结束日"
    VARCHAR leader "带队人"
  }
  mif_inspection_item["飞检发现问题明细 · mif_inspection_item"] {
    BIGINT id "主键"
    BIGINT inspection_id "任务id"
    VARCHAR problem_type "问题类型"
    VARCHAR problem_desc "问题描述"
    VARCHAR evidence "证据说明"
    DECIMAL involved_amount "涉及金额"
    VARCHAR dispose "处置方式（整改/追回/移交稽核）"
  }
  mif_inspection_plan["飞检计划 · mif_inspection_plan"] {
    BIGINT id "主键"
    VARCHAR plan_no "计划编号"
    VARCHAR plan_name "计划名称"
    TINYINT check_type "检查类型（1-日常 2-专项 3-监督抽查）"
    VARCHAR plan_period "计划周期"
    INT target_count "计划检查机构数"
    DATE start_date "开始日期"
    DATE end_date "结束日期"
  }
  mif_inspection_member["飞检组成员 · mif_inspection_member"] {
    BIGINT id "主键"
    BIGINT task_id "飞检任务ID"
    VARCHAR member_name "成员姓名"
    VARCHAR member_code "成员账号"
    VARCHAR member_role "角色（组长/成员/专家）"
    VARCHAR dept_name "所属部门"
    TINYINT split_mediation "是否回避"
  }
  mif_recover["违规追回单 · mif_recover"] {
    BIGINT id "主键"
    VARCHAR target_org_code "定点机构编码"
    VARCHAR recover_no "追回单号（唯一）"
    INT source_type "来源类型（1-疑点稽核 2-飞检）"
    VARCHAR source_no "来源单号"
    VARCHAR target_org_name "定点机构名称"
    VARCHAR month "所属账期（yyyy-MM）"
    DECIMAL recover_amount "追回金额"
  }
  mif_penalty["行政处罚 · mif_penalty"] {
    BIGINT id "主键"
    VARCHAR medins_code "被处罚机构编码"
    VARCHAR penalty_no "处罚决定书号"
    VARCHAR medins_name "被处罚机构名称"
    VARCHAR penalty_type "处罚种类（1-警告 2-罚款 3-暂停 4-解除）"
    VARCHAR penalty_reason "违法事实与理由"
    DECIMAL penalty_amount "罚款金额"
    DATE penalty_date "决定日期"
  }
  mif_credit["医保信用管理 · mif_credit"] {
    BIGINT id "主键"
    VARCHAR subject_code "主体编码（机构编码 / 人员工号）"
    INT subject_type "主体类型（1-定点机构 2-医药从业人员）"
    VARCHAR subject_name "主体名称"
    VARCHAR credit_level "信用等级（A-优秀 B-良好 C-一般 D-差）"
    INT score "信用评分"
    INT violation_count "违规记分次数"
    INT punish_type "奖惩类型（0-无 1-守信激励 2-失信惩戒）"
  }
  mif_credit_detail["信用记分明细 · mif_credit_detail"] {
    BIGINT id "主键"
    VARCHAR subject_code "主体编码"
    TINYINT subject_type "主体类型（1-机构 2-医师 3-参保人）"
    VARCHAR subject_name "主体名称"
    VARCHAR event_type "事件类型（违规扣分/守信加分/整改恢复）"
    DECIMAL score_change "分值变动（扣分为负）"
    DECIMAL score_after "变动后总分"
    VARCHAR source_type "来源类型"
  }
  mif_credit_reward["守信激励记录 · mif_credit_reward"] {
    BIGINT id "主键"
    VARCHAR subject_code "主体编码"
    TINYINT subject_type "主体类型"
    VARCHAR subject_name "主体名称"
    VARCHAR reward_type "激励类型（1-绿色通道 2-减免 3-授牌 4-优先拨付）"
    VARCHAR reward_desc "激励内容"
    DECIMAL reward_amount "减免金额"
    DATE effective_start "生效起"
  }
  mif_credit_punish["失信惩戒记录 · mif_credit_punish"] {
    BIGINT id "主键"
    VARCHAR subject_code "主体编码"
    TINYINT subject_type "主体类型"
    VARCHAR subject_name "主体名称"
    VARCHAR punish_type "惩戒类型（1-约谈 2-暂停 3-解除协议 4-限制结算）"
    VARCHAR punish_desc "惩戒内容"
    DECIMAL punish_amount "涉及金额"
    DATE effective_start "生效起"
  }
  mif_knowledge["基金监管知识库（两库之知识库） · mif_knowledge"] {
    BIGINT id "主键"
    VARCHAR kb_code "知识编码（唯一）"
    VARCHAR kb_name "知识标题"
    VARCHAR kb_type "知识类型（clinical_guideline-临床指南 medical_knowledge-医学知识 drug_knowledge-药品知识 policy-政策依据）"
    TEXT content "知识内容 / 规则要点"
    VARCHAR source "来源（临床诊疗规范 / 药品说明书 / 医保政策文件）"
    INT status "状态（1-启用 0-停用）"
  }
  mif_report["举报投诉与奖励 · mif_report"] {
    BIGINT id "主键"
    VARCHAR reported_medins_code "被举报机构编码"
    VARCHAR report_no "举报编号"
    VARCHAR reporter_name "举报人"
    VARCHAR reporter_contact "举报人联系方式"
    VARCHAR reported_medins_name "被举报机构名称"
    VARCHAR reported_subject "被举报对象（人员）"
    VARCHAR problem_type "问题类型（违规收费/欺诈骗保/服务态度/其他）"
  }
  mif_supervise_report["监管报表 · mif_supervise_report"] {
    BIGINT id "主键"
    VARCHAR report_no "报表编号"
    VARCHAR report_name "报表名称"
    VARCHAR report_type "报表类型（1-基金运行 2-违规统计 3-机构评价 4-风险画像）"
    VARCHAR period "统计期间"
    TEXT report_data "报表数据（JSON）"
    VARCHAR summary "摘要结论"
    TINYINT status "状态（1-草稿 2-已发布）"
  }
  mis_agreement["定点医药机构协议 · mis_agreement"] {
    BIGINT id "主键"
    VARCHAR medins_code "定点机构编码（唯一）"
    VARCHAR medins_name "定点机构名称"
    INT medins_type "机构类型（1-定点医院 2-定点药店）"
    VARCHAR agreement_no "协议编号"
    INT agreement_status "协议状态（0-申请中 1-已签订 2-已解除）"
    DATE sign_date "签订日期"
    DATE expire_date "到期日期"
  }
  mif_audit_rule ||--o{ mif_rule_param : "rule_id [列注释「规则ID」；父表 mif_audit_rule.id]"
  mif_audit_rule ||--o{ mif_rule_version : "rule_id [列注释「规则ID」；父表 mif_audit_rule.id]"
  mif_audit_rule ||--o{ mif_suspicion : "rule_id [列注释「命中规则id」；父表 mif_audit_rule.id]"
  mif_suspicion ||--o{ mif_suspicion_handle : "suspicion_id [列注释「疑点ID」；父表 mif_suspicion.id]"
  mif_inspection ||--o{ mif_inspection_item : "inspection_id [列注释「任务id」；父表 mif_inspection.id]"
  mif_inspection ||--o{ mif_inspection_member : "task_id [列注释「飞检任务ID」；父表 mif_inspection.id]"
  mif_credit ||--o{ mif_credit_detail : "subject_code [按主体类型+主体编码归集信用记分]"
  mif_credit ||--o{ mif_credit_reward : "subject_code [列注释「主体编码」；父表 mif_credit.subject_code]"
  mif_credit ||--o{ mif_credit_punish : "subject_code [列注释「主体编码」；父表 mif_credit.subject_code]"
  mis_agreement ||--o{ mif_penalty : "medins_code [列注释「被处罚机构编码」；父表 mis_agreement.medins_code]"
  mis_agreement ||--o{ mif_report : "reported_medins_code [列注释「被举报机构编码」；父表 mis_agreement.medins_code]"
  mis_agreement ||--o{ mif_recover : "target_org_code [列注释「定点机构编码」；父表 mis_agreement.medins_code]"
```

## 08 智能监管（事前事中·反欺诈·DRG·质控·追溯·双随机·自查）

本域 20 表，22 条关系，上游参照 3 表。图中额外出现的实体为本域引用的上游表。

```mermaid
erDiagram
  mif_precheck_rule["事前提醒/事中拦截规则 · mif_precheck_rule"] {
    BIGINT id "主键"
    VARCHAR rule_code "规则编码"
    VARCHAR rule_name "规则名称"
    VARCHAR trigger_stage "触发阶段（before_settle-事前提醒 in_settle-事中拦截）"
    INT risk_level "风险等级（1-低 2-中 3-高）"
    VARCHAR prompt_text "提醒/拦截提示语"
    INT block_flag "是否阻断（1-阻断结算 0-仅提醒）"
    VARCHAR category "类别（冒名/超量开药/超限价/重复收费等）"
  }
  mif_precheck_result["事前/事中命中结果 · mif_precheck_result"] {
    BIGINT id "主键"
    BIGINT rule_id "规则ID"
    VARCHAR medins_code "机构编码"
    VARCHAR rule_code "规则编码"
    VARCHAR rule_name "规则名称"
    VARCHAR trigger_stage "触发阶段"
    VARCHAR biz_no "业务单号"
    VARCHAR medins_name "机构名称"
  }
  mif_fraud_model["大数据反欺诈模型 · mif_fraud_model"] {
    BIGINT id "主键"
    VARCHAR model_code "模型编码"
    VARCHAR model_name "模型名称"
    VARCHAR category "欺诈类别（01-分解住院 02-虚假就医/冒名 03-串换药品 04-过度医疗 05-空刷医保卡 06-其他）"
    INT risk_level "风险等级（1-低 2-中 3-高）"
    VARCHAR algorithm "算法/规则描述"
    TEXT params "模型参数（JSON）"
    INT status "状态（1-启用 0-停用）"
  }
  mif_fraud_clue["反欺诈线索 · mif_fraud_clue"] {
    BIGINT id "主键"
    BIGINT model_id "来源模型ID"
    VARCHAR medins_code "涉及机构编码"
    VARCHAR clue_no "线索编号"
    VARCHAR model_code "来源模型编码"
    VARCHAR model_name "来源模型名称"
    VARCHAR medins_name "涉及机构名称"
    VARCHAR insured_id_card "涉及参保人身份证"
  }
  mif_clue_evidence["反欺诈线索证据 · mif_clue_evidence"] {
    BIGINT id "主键"
    BIGINT clue_id "线索ID"
    VARCHAR clue_no "线索编号"
    VARCHAR evidence_type "证据类型（明细/日志/单据/说明）"
    VARCHAR evidence_desc "证据描述"
    VARCHAR evidence_url "附件地址"
    DATETIME collect_time "采集时间"
    VARCHAR collector "采集人"
  }
  mif_clue_handle["反欺诈线索处理记录 · mif_clue_handle"] {
    BIGINT id "主键"
    BIGINT clue_id "线索ID"
    VARCHAR clue_no "线索编号"
    VARCHAR handle_action "处理动作（确认/排除/移送）"
    VARCHAR handle_opinion "处理意见"
    VARCHAR handler "处理人"
    VARCHAR handle_dept "处理部门"
    VARCHAR transfer_to "移送对象"
  }
  mif_fraud_model_run["反欺诈模型运行记录 · mif_fraud_model_run"] {
    BIGINT id "主键"
    BIGINT model_id "模型ID"
    VARCHAR model_code "模型编码"
    VARCHAR run_no "运行批次号"
    TINYINT run_type "类型（1-定时 2-手动）"
    DATETIME start_time "开始时间"
    DATETIME end_time "结束时间"
    BIGINT cost_ms "耗时（毫秒）"
  }
  mif_fraud_feature["反欺诈风险特征库 · mif_fraud_feature"] {
    BIGINT id "主键"
    VARCHAR feature_code "特征编码"
    VARCHAR feature_name "特征名称"
    VARCHAR feature_type "类型（1-频次 2-金额 3-关联 4-时序 5-空间）"
    VARCHAR data_source "数据来源表"
    VARCHAR calc_expr "计算表达式"
    VARCHAR default_value "默认值"
    DECIMAL weight "风险权重"
  }
  mif_drg_group["DRG病组/DIP病种分值池 · mif_drg_group"] {
    BIGINT id "主键"
    VARCHAR group_code "病组/病种编码"
    VARCHAR group_name "病组/病种名称"
    INT pay_type "支付方式（1-DRG按病组付费 2-DIP按病种分值付费）"
    DECIMAL weight "DRG权重"
    DECIMAL rate "DRG费率（元/权重）"
    DECIMAL point_value "DIP分值"
    DECIMAL point_cost "DIP每分值成本（元/分）"
  }
  mif_drg_case["DRG/DIP病例入组与支付监管 · mif_drg_case"] {
    BIGINT id "主键"
    BIGINT bill_id "关联结算单ID"
    VARCHAR group_code "病组/病种编码"
    VARCHAR case_no "病例号（结算单号）"
    VARCHAR bill_no "结算单号"
    VARCHAR patient_name "患者姓名"
    VARCHAR id_card_mask "身份证掩码"
    VARCHAR insurance_type "险种"
  }
  mif_drg_special["特例单议记录 · mif_drg_special"] {
    BIGINT id "主键"
    BIGINT case_id "病例ID"
    VARCHAR case_no "病例号"
    VARCHAR apply_reason "申请理由"
    DECIMAL apply_amount "申请金额"
    DECIMAL approve_amount "核准金额"
    TINYINT status "状态（0-待审 1-已核准 2-已驳回）"
    VARCHAR reviewer "评审人"
  }
  mif_drg_group_detail["病组明细（组内病种与入组条件） · mif_drg_group_detail"] {
    BIGINT id "主键"
    VARCHAR group_code "病组编码"
    INT detail_seq "序号"
    VARCHAR icd_code "ICD编码"
    VARCHAR icd_name "ICD名称"
    DECIMAL weight "权重"
    VARCHAR age_limit "年龄限制"
    VARCHAR gender_limit "性别限制"
  }
  mif_quality_rule["结算清单质控规则 · mif_quality_rule"] {
    BIGINT id "主键"
    VARCHAR rule_code "规则编码"
    VARCHAR rule_name "规则名称"
    VARCHAR rule_type "校验类型（required_field/not_mapped/over_limit_price/invalid_qty/pay_class_missing/duplicate_report/amount_mismatch/catalog_disabled/self_ratio_missing/gender_limit）"
    INT severity "严重程度（1-提示 2-警示 3-严重）"
    DECIMAL deduct_ratio "扣款比例（0-1）"
    INT deduct_type "扣款方式（1-按比例 2-固定金额）"
    DECIMAL deduct_amount "固定扣款金额"
  }
  mif_quality_result["结算清单质控结果 · mif_quality_result"] {
    BIGINT id "主键"
    BIGINT bill_id "结算单ID"
    BIGINT item_id "费用明细ID"
    BIGINT rule_id "规则ID"
    VARCHAR medins_code "定点机构编码"
    VARCHAR bill_no "结算单号"
    VARCHAR item_name "项目名称"
    VARCHAR yb_code "医保编码"
  }
  mif_trace_code["药品追溯码台账 · mif_trace_code"] {
    BIGINT id "主键"
    BIGINT bill_id "关联结算单ID"
    BIGINT item_id "关联费用明细ID"
    VARCHAR code "追溯码（唯一）"
    VARCHAR drug_name "药品名称"
    VARCHAR spec "规格"
    VARCHAR manufacturer "生产企业"
    VARCHAR batch_no "批次号"
  }
  mif_trace_verify_log["追溯码核验日志 · mif_trace_verify_log"] {
    BIGINT id "主键"
    VARCHAR code "追溯码"
    BIGINT bill_id "关联结算单ID"
    VARCHAR bill_no "关联结算单号"
    VARCHAR item_name "关联项目名称"
    VARCHAR drug_name "台账药品名称"
    INT verify_result "核验结果（1-通过 2-不存在 3-重复使用 4-与项目不符 5-已过期 6-已作废）"
    VARCHAR problem_desc "问题描述"
  }
  mif_trace_batch["追溯码采集批次 · mif_trace_batch"] {
    BIGINT id "主键"
    VARCHAR medins_code "机构编码"
    VARCHAR batch_no "批次号"
    VARCHAR medins_name "机构名称"
    INT code_count "码数量"
    VARCHAR upload_user "上传人"
    DATETIME upload_time "上传时间"
    TINYINT status "状态（1-已上传 2-已核验 3-部分异常）"
  }
  mif_random_task["双随机抽查任务 · mif_random_task"] {
    BIGINT id "主键"
    VARCHAR task_no "任务编号"
    VARCHAR task_name "任务名称"
    INT check_type "检查类型（1-日常检查 2-专项检查 3-监督抽查）"
    INT plan_count "计划抽取机构数"
    INT plan_checker_count "计划抽取检查人员数"
    DATETIME draw_time "抽取时间"
    INT status "状态（1-已发布 2-执行中 3-已完成）"
  }
  mif_random_result["双随机抽取结果与公开 · mif_random_result"] {
    BIGINT id "主键"
    BIGINT task_id "任务ID"
    INT target_type "抽取对象类型（1-被检查机构 2-检查人员）"
    VARCHAR target_code "对象编码"
    VARCHAR target_name "对象名称"
    VARCHAR org_name "所属机构/部门"
    DATETIME draw_time "抽取时间"
    INT result "检查结果（1-待检查 2-正常 3-存在问题 4-已整改）"
  }
  mif_self_check["机构自查自纠任务 · mif_self_check"] {
    BIGINT id "主键"
    VARCHAR medins_code "定点机构编码"
    VARCHAR task_no "任务编号"
    VARCHAR medins_name "定点机构名称"
    VARCHAR task_name "任务名称"
    VARCHAR check_scope "自查范围"
    DATE start_date "下发日期"
    DATE deadline "整改截止日期"
  }
  mis_agreement["定点医药机构协议 · mis_agreement"] {
    BIGINT id "主键"
    VARCHAR medins_code "定点机构编码（唯一）"
    VARCHAR medins_name "定点机构名称"
    INT medins_type "机构类型（1-定点医院 2-定点药店）"
    VARCHAR agreement_no "协议编号"
    INT agreement_status "协议状态（0-申请中 1-已签订 2-已解除）"
    DATE sign_date "签订日期"
    DATE expire_date "到期日期"
  }
  mis_bill["经办结算单 · mis_bill"] {
    BIGINT id "主键"
    VARCHAR bill_no "结算单号"
    BIGINT pending_id "来源待结算业务id"
    VARCHAR biz_no "业务号（就诊号/住院号）"
    INT admit_days "住院天数"
    VARCHAR patient_name "患者姓名"
    VARCHAR id_card "身份证号"
    VARCHAR id_card_mask "脱敏身份证号"
  }
  mis_fee_item["费用明细 · mis_fee_item"] {
    BIGINT id "主键"
    INT owner_type "归属类型（1-待结算 2-结算单）"
    BIGINT owner_id "归属单id"
    VARCHAR name "项目名称"
    VARCHAR category "类别"
    VARCHAR spec "规格"
    VARCHAR unit "单位"
    VARCHAR yb_code "医保编码"
  }
  mif_precheck_rule ||--o{ mif_precheck_result : "rule_id [列注释「规则ID」；父表 mif_precheck_rule.id]"
  mis_agreement ||--o{ mif_precheck_result : "medins_code [列注释「机构编码」；父表 mis_agreement.medins_code]"
  mif_fraud_model ||--o{ mif_fraud_clue : "model_id [列注释「来源模型ID」；父表 mif_fraud_model.id]"
  mis_agreement ||--o{ mif_fraud_clue : "medins_code [列注释「涉及机构编码」；父表 mis_agreement.medins_code]"
  mif_fraud_clue ||--o{ mif_clue_evidence : "clue_id [列注释「线索ID」；父表 mif_fraud_clue.id]"
  mif_fraud_clue ||--o{ mif_clue_handle : "clue_id [列注释「线索ID」；父表 mif_fraud_clue.id]"
  mif_fraud_model ||--o{ mif_fraud_model_run : "model_id [列注释「模型ID」；父表 mif_fraud_model.id]"
  mis_bill ||--o{ mif_drg_case : "bill_id [列注释「关联结算单ID」；父表 mis_bill.id]"
  mif_drg_group ||--o{ mif_drg_case : "group_code [列注释「病组/病种编码」；父表 mif_drg_group.group_code]"
  mif_drg_case ||--o{ mif_drg_special : "case_id [列注释「病例ID」；父表 mif_drg_case.id]"
  mif_drg_group ||--o{ mif_drg_group_detail : "group_code [列注释「病组编码」；父表 mif_drg_group.group_code]"
  mis_bill ||--o{ mif_quality_result : "bill_id [列注释「结算单ID」；父表 mis_bill.id]"
  mis_fee_item ||--o{ mif_quality_result : "item_id [列注释「费用明细ID」；父表 mis_fee_item.id]"
  mif_quality_rule ||--o{ mif_quality_result : "rule_id [列注释「规则ID」；父表 mif_quality_rule.id]"
  mis_agreement ||--o{ mif_quality_result : "medins_code [列注释「定点机构编码」；父表 mis_agreement.medins_code]"
  mis_bill ||--o{ mif_trace_code : "bill_id [列注释「关联结算单ID」；父表 mis_bill.id]"
  mis_fee_item ||--o{ mif_trace_code : "item_id [列注释「关联费用明细ID」；父表 mis_fee_item.id]"
  mif_trace_code ||--o{ mif_trace_verify_log : "code [列注释「追溯码」；父表 mif_trace_code.code]"
  mis_bill ||--o{ mif_trace_verify_log : "bill_id [列注释「关联结算单ID」；父表 mis_bill.id]"
  mis_agreement ||--o{ mif_trace_batch : "medins_code [列注释「机构编码」；父表 mis_agreement.medins_code]"
  mif_random_task ||--o{ mif_random_result : "task_id [列注释「任务ID」；父表 mif_random_task.id]"
  mis_agreement ||--o{ mif_self_check : "medins_code [列注释「定点机构编码」；父表 mis_agreement.medins_code]"
```

## 09 网关报文（交易台账）

本域 1 表，2 条关系，上游参照 1 表。图中额外出现的实体为本域引用的上游表。

```mermaid
erDiagram
  mis_message["报文收发台账 · mis_message"] {
    BIGINT id "主键"
    VARCHAR trade_no "HIS 侧流水号"
    VARCHAR orig_trade_no "被撤销流水号"
    VARCHAR msg_type "报文类型（2304/2305）"
    INT success "是否成功（1-是 0-否）"
    VARCHAR receipt_no "回执编号"
    VARCHAR err_msg "错误信息"
    TEXT payload "原始报文"
  }
  mis_settlement["平台侧结算单（对方账） · mis_settlement"] {
    BIGINT id "主键"
    VARCHAR trade_no "HIS 侧流水号"
    VARCHAR settlement_no "医保结算清单号"
    VARCHAR orig_trade_no "被撤销流水号（2305）"
    VARCHAR fix_medins_code "定点机构编码"
    VARCHAR bill_no "HIS 账单号"
    VARCHAR encounter_type "就诊类型（门诊/住院）"
    VARCHAR patient_name "患者姓名"
  }
  mis_settlement ||--o{ mis_message : "trade_no [网关报文按 HIS 流水号回挂平台结算单]"
  mis_settlement ||--o{ mis_message : "orig_trade_no [2305 报文按被撤销流水号回挂原结算单]"
```

## 多态列（不画线）

| 表 | 列 | 指向 |
| --- | --- | --- |
| `mis_fee_item` | `owner_id` | owner_type=1→mis_pending_settle，2→mis_bill |
| `sys_attachment` | `biz_id` | biz_type 指定业务表 |
| `sys_notice` | `biz_id` | biz_type 指定业务表 |
| `sys_todo` | `biz_id` | biz_type 指定业务表 |
| `sys_flow_instance` | `biz_id` | biz_type 指定业务表 |
| `sys_oper_log` | `target_id` | target_type 指定业务表 |
| `mif_suspicion` | `biz_id` | biz_source=1→mis_bill，2→机构报盘 |
| `mif_recover` | `source_no` | source_type=1→疑点，2→飞检 |
| `mif_random_result` | `target_code` | target_type=1→机构，2→检查人员 |
| `mis_limit_price` | `item_code` | 可指向药品/耗材/诊疗目录，未限定目录类型 |
| `mis_account_txn` | `ref_no` | 关联单号类型不固定（结算/转移/退保等） |
| `mis_fund_txn` | `ref_no` | 来源单据类型由 ref_type 指定 |
| `mis_stock_txn` | `ref_no` | 结算单号/入库单号等，类型不固定 |
| `mif_credit` | `subject_code` | subject_type=1→机构编码，2→人员工号 |
| `mif_credit_detail` | `subject_code` | subject_type=1→机构，2→医师，3→参保人 |
