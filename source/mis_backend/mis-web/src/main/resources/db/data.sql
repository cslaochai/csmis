-- 幂等初始化参保人（INSERT IGNORE 依赖身份证唯一键）。
-- 演示用测试人员；HIS 患者若不在此处，2304 上传会按报文中的险种兜底接收并给出告警，参保查询则返回未参保。
INSERT IGNORE INTO mis_insured_person
(id_card, insurance_no, name, gender, insurance_type, person_status, account_balance, region) VALUES
('430102199001011234', '430100001', '张三', '男', '2', 1, 3200.50, '长沙市'),
('430102198505056789', '430100002', '李四', '女', '3', 1, 0.00,    '长沙市'),
('430102197012121234', '430100003', '王五', '男', '2', 1, 1500.00, '长沙市'),
('430121200006069999', '430100004', '赵六', '女', '3', 1, 0.00,    '长沙市'),
('43010219660606001X', '430100005', '孙七', '男', '2', 0, 80.00,  '长沙市'),
-- 异地参保（株洲）：1101 回 out_area_flag=1，2001 靠 mis_filing 的生效备案才给待遇
('430202199203030352', '430200001', '周博文', '男', '3', 1, 0.00,  '株洲市');

-- 异地就医备案铺底（与周博文对应：已备案且在有效期内，1101 判异地、2001 判待遇成立）
INSERT IGNORE INTO mis_filing
(id, name, id_card_mask, certno, insurance_area, hospital, reason, from_area, valid_start, valid_end, status, apply_time) VALUES
(9001, '周博文', '430202********0352', '430202199203030352', '株洲市', '长沙市第一医院', '异地长期居住', '长沙市', '2026-01-01', '2026-12-31', 1, '2025-12-20'),
(9002, '吴静怡', '430302********0683', '430302199501190683', '湘潭市', '长沙市第一医院', '异地转诊', '长沙市', '2026-01-01', '2026-03-31', 2, '2025-12-28');

-- =====================================================================
-- 系统基础铺底（仿 HIS 02-铺底基础数据）：科室 / 角色 / 菜单 / 角色菜单 / 员工 / 岗位 / 字典 / 配置
-- 全部 INSERT IGNORE 幂等；用户表密码为 BCrypt，由 AuthDataInitializer 首次启动时播种。
-- =====================================================================

-- 经办科室
INSERT IGNORE INTO sys_department (id, dept_code, dept_name, dept_type, parent_id, sort_order, status) VALUES
(1, 'ZHK',  '综合管理科', 4, 0, 1, 1),
(2, 'JSJBK', '结算经办科', 1, 0, 2, 1),
(3, 'SHJHK', '审核稽核科', 2, 0, 3, 1),
(4, 'JJCWK', '基金财务科', 3, 0, 4, 1);

-- 经办人员
INSERT IGNORE INTO sys_employee (id, emp_code, emp_name, emp_type, gender, hire_date, phone, dept_id, dept_name, title, position, status) VALUES
(1, 'ADMIN001', '系统管理员', 3, 1, '2026-01-01', '13800000001', 1, '综合管理科', NULL, '平台管理员', 1),
(2, 'YB001',    '结算经办员', 1, 2, '2026-01-01', '13800000002', 2, '结算经办科', '初级', '结算经办', 1),
(3, 'YB002',    '审核稽核员', 2, 1, '2026-01-01', '13800000003', 3, '审核稽核科', '中级', '审核稽核', 1);

-- 角色
INSERT IGNORE INTO sys_role (id, role_code, role_name, role_type, data_scope, sort_order, status) VALUES
(1, 'MSS_ADMIN',    '经办管理员', 1, 1, 1, 1),
(2, 'MSS_OPERATOR', '经办员',     1, 3, 2, 1),
(3, 'MSS_AUDITOR',  '审核员',     1, 3, 3, 1);

-- 菜单（目录=1，菜单=2；component 对应 front_mss/src/views 下路径）

-- 系统管理按钮权限码（menu_type=3，v-perm 显隐用；后端鉴权仍是接口白名单口径）

-- ===========================================================
-- 菜单：三级结构
--   顶级（业务域）：2 医保结算经办 · 13 医保基金监管 · 9 系统管理
--   二级（业务分组）：200-206 / 210-215 / 220-223
--   三级（页面）：menu_type=2；按钮 menu_type=3 挂在所属页面下
-- 说明：顶级/二级的 path 只是分组标识（不参与路由跳转），
--       三级页面的 path 与 front_mis 路由一一对应。
-- ===========================================================

-- 顶级：业务域
INSERT IGNORE INTO sys_menu (id, menu_name, parent_id, sort_order, menu_type, path, component, menu_key, icon, permission) VALUES
(2, '医保结算经办', 0, 10, 1, 'settle', NULL, 'settle', 'Briefcase', NULL),
(13, '医保基金监管', 0, 20, 1, 'supervise', NULL, 'supervise', 'Monitor', NULL),
(9, '系统管理', 0, 30, 1, 'system', NULL, 'system', 'Setting', NULL);

-- 二级：业务分组目录
INSERT IGNORE INTO sys_menu (id, menu_name, parent_id, sort_order, menu_type, path, component, menu_key, icon, permission) VALUES
(200, '结算经办', 2, 0, 1, 'settle.do', NULL, 'group.settle.do', 'CreditCard', 'settle:do:list'),
(201, '结算与清算', 2, 1, 1, 'settle.fin', NULL, 'group.settle.fin', 'Money', 'settle:fin:list'),
(202, '参保与账户', 2, 2, 1, 'settle.insured', NULL, 'group.settle.insured', 'User', 'insured:person:list'),
(203, '费用与目录', 2, 3, 1, 'settle.catalog', NULL, 'group.settle.catalog', 'Notebook', 'catalog:list'),
(204, '待遇与备案', 2, 4, 1, 'settle.filing', NULL, 'group.settle.filing', 'Stamp', 'filing:list'),
(206, '经办看板', 2, 6, 1, 'settle.board', NULL, 'group.settle.board', 'DataBoard', 'settle:board:view'),
(210, '监管总览', 13, 10, 1, 'supervise.overview', NULL, 'group.supervise.overview', 'DataBoard', 'supervise:dashboard:view'),
(211, '规则与知识', 13, 11, 1, 'supervise.rule', NULL, 'group.supervise.rule', 'SetUp', 'supervise:rule:list'),
(212, '稽核核查', 13, 12, 1, 'supervise.audit', NULL, 'group.supervise.audit', 'Search', 'supervise:suspicion:list'),
(213, '智能监管', 13, 13, 1, 'supervise.ai', NULL, 'group.supervise.ai', 'Aim', 'supervise:fraud:list'),
(214, '专项监管', 13, 14, 1, 'supervise.special', NULL, 'group.supervise.special', 'Histogram', 'supervise:quality:list'),
(215, '信用管理', 13, 15, 1, 'supervise.credit', NULL, 'group.supervise.credit', 'Medal', 'supervise:credit:list'),
(220, '用户与权限', 9, 20, 1, 'system.user', NULL, 'group.system.user', 'User', 'system:user:list'),
(221, '组织与岗位', 9, 21, 1, 'system.org', NULL, 'group.system.org', 'OfficeBuilding', 'system:dept:list'),
(222, '基础配置', 9, 22, 1, 'system.dict', NULL, 'group.system.dict', 'Collection', 'system:dict:list'),
(223, '审计与待办', 9, 23, 1, 'system.audit', NULL, 'group.system.audit', 'Document', 'system:operlog:list');

-- 三级：页面菜单
INSERT IGNORE INTO sys_menu (id, menu_name, parent_id, sort_order, menu_type, path, component, menu_key, icon, permission) VALUES
(1, '经办工作台', 206, 1, 2, '/dashboard', 'dashboard/DashboardView', 'portal.dashboard', 'DataBoard', 'portal:dashboard:view'),
(21, '门诊医保结算', 200, 21, 2, '/settlement/outpatient', 'settlement/OutpatientSettleView', 'settle.outpatient', 'Ticket', 'settle:outpatient:list'),
(22, '住院医保结算', 200, 22, 2, '/settlement/inpatient', 'settlement/InpatientSettleView', 'settle.inpatient', 'FirstAidKit', 'settle:inpatient:list'),
(24, '机构报盘接收', 200, 24, 2, '/settlement/gateway', 'settlement/GatewaySettleView', 'settle.gateway', 'Upload', 'settle:gateway:list'),
(23, '结算单管理', 201, 23, 2, '/settlement/bill', 'settlement/SettleBillView', 'settle.bill', 'Document', 'settle:bill:list'),
(150, '结算清单', 201, 50, 2, '/settle/list', 'settlement/SettleListView', 'settle.list', 'Tickets', 'settle:list:list'),
(25, '月度结算管理', 201, 25, 2, '/settlement/monthly', 'settlement/MonthlySettleView', 'settle.monthly', 'Calendar', 'settle:monthly:list'),
(26, '日拨付管理', 201, 26, 2, '/settlement/daily', 'settlement/DailyAllocView', 'settle.daily', 'Wallet', 'settle:daily:list'),
(7, '结算对账', 201, 7, 2, '/reconciliation', 'reconciliation/ReconciliationView', 'recon', 'DataAnalysis', 'recon:list'),
(31, '参保人管理', 202, 31, 2, '/insured/person', 'insured/InsuredPersonView', 'insured.person', 'UserFilled', 'insured:person:list'),
(32, '转移接续/账户/慢特病', 202, 32, 2, '/insured/service', 'insured/InsureServiceView', 'insured.service', 'Switch', 'insured:service:list'),
(4, '费用审核', 203, 4, 2, '/audit/fee', 'audit/FeeAuditView', 'audit.fee', 'Stamp', 'audit:fee:list'),
(5, '三大目录与对照', 203, 5, 2, '/catalog', 'catalog/CatalogView', 'catalog', 'Notebook', 'catalog:list'),
(151, '目录分表管理', 203, 51, 2, '/settle/catalog', 'settlement/CatalogSplitView', 'settle.catalog', 'Collection', 'settle:catalog:list'),
(10, '定点协议管理', 203, 10, 2, '/agreement', 'agreement/AgreementView', 'agreement', 'Postcard', 'agreement:list'),
(11, '手工报销', 204, 11, 2, '/claim', 'claim/ManualClaimView', 'claim', 'Money', 'claim:list'),
(6, '跨省异地就医备案', 204, 6, 2, '/filing/cross-region', 'filing/CrossRegionFilingView', 'filing.crossRegion', 'Tickets', 'filing:list'),
(8, '统计报表', 206, 8, 2, '/stats', 'stats/StatsView', 'stats', 'TrendCharts', 'stats:view'),
(131, '监管工作台', 210, 31, 2, '/supervise/dashboard', 'supervise/SuperviseDashboard', 'supervise.dashboard', 'DataBoard', 'supervise:dashboard:view'),
(140, '举报投诉与奖励', 210, 40, 2, '/supervise/report', 'supervise/ReportView', 'supervise.report', 'ChatDotRound', 'supervise:report:list'),
(132, '规则配置', 211, 32, 2, '/supervise/rule', 'supervise/RuleView', 'supervise.rule', 'SetUp', 'supervise:rule:list'),
(136, '知识库', 211, 36, 2, '/supervise/knowledge', 'supervise/KnowledgeView', 'supervise.knowledge', 'Reading', 'supervise:knowledge:list'),
(133, '疑点稽核', 212, 33, 2, '/supervise/suspicion', 'supervise/SuspicionView', 'supervise.suspicion', 'Search', 'supervise:suspicion:list'),
(134, '飞检任务', 212, 34, 2, '/supervise/inspection', 'supervise/InspectionView', 'supervise.inspection', 'Van', 'supervise:inspection:list'),
(135, '违规追回', 212, 35, 2, '/supervise/recover', 'supervise/RecoverView', 'supervise.recover', 'RefreshLeft', 'supervise:recover:list'),
(139, '事前提醒/事中拦截', 213, 39, 2, '/supervise/precheck', 'supervise/PrecheckView', 'supervise.precheck', 'Bell', 'supervise:precheck:list'),
(138, '大数据反欺诈', 213, 38, 2, '/supervise/fraud', 'supervise/FraudView', 'supervise.fraud', 'Aim', 'supervise:fraud:list'),
(141, 'DRG/DIP支付监管', 213, 41, 2, '/drg', 'drg/DrgView', 'drg.manage', 'Histogram', 'drg:case:list'),
(144, '结算清单质控', 214, 44, 2, '/supervise/quality', 'supervise/QualityView', 'supervise.quality', 'DocumentChecked', 'supervise:quality:list'),
(145, '药品追溯码监管', 214, 45, 2, '/supervise/trace', 'supervise/TraceView', 'supervise.trace', 'Postcard', 'supervise:trace:list'),
(142, '双随机一公开', 214, 42, 2, '/supervise/random', 'supervise/RandomView', 'supervise.random', 'Refresh', 'supervise:random:list'),
(143, '自查自纠', 214, 43, 2, '/supervise/selfcheck', 'supervise/SelfCheckView', 'supervise.selfcheck', 'Finished', 'supervise:selfcheck:list'),
(137, '信用管理', 215, 37, 2, '/supervise/credit', 'supervise/CreditView', 'supervise.credit', 'Medal', 'supervise:credit:list'),
(91, '用户管理', 220, 91, 2, '/system/user', 'system/UserView', 'system.user', 'User', 'system:user:list'),
(92, '角色管理', 220, 92, 2, '/system/role', 'system/RoleView', 'system.role', 'Avatar', 'system:role:list'),
(93, '菜单管理', 220, 93, 2, '/system/menu', 'system/MenuView', 'system.menu', 'Menu', 'system:menu:list'),
(94, '岗位管理', 221, 94, 2, '/system/post', 'system/PostView', 'system.post', 'Postcard', 'system:post:list'),
(96, '科室管理', 221, 96, 2, '/system/dept', 'system/DeptView', 'system.dept', 'OfficeBuilding', 'system:dept:list'),
(97, '员工管理', 221, 97, 2, '/system/employee', 'system/EmployeeView', 'system.employee', 'Avatar', 'org:employee:list'),
(95, '字典管理', 222, 95, 2, '/system/dict', 'system/DictView', 'system.dict', 'Collection', 'system:dict:list'),
(153, '操作日志', 223, 53, 2, '/system/operlog', 'system/OperLogView', 'system.operlog', 'Document', 'system:operlog:list'),
(154, '待办中心', 223, 54, 2, '/system/todo', 'system/TodoView', 'system.todo', 'Bell', 'system:todo:list');

-- 按钮权限：挂在所属页面下（menu_type=3）
INSERT IGNORE INTO sys_menu (id, menu_name, parent_id, sort_order, menu_type, path, component, menu_key, icon, permission) VALUES
(101, '用户新增', 91, 1, 3, NULL, NULL, 'system.user.add', NULL, 'system:user:add'),
(102, '用户编辑', 91, 2, 3, NULL, NULL, 'system.user.edit', NULL, 'system:user:edit'),
(103, '用户删除', 91, 3, 3, NULL, NULL, 'system.user.delete', NULL, 'system:user:delete'),
(104, '角色新增', 92, 4, 3, NULL, NULL, 'system.role.add', NULL, 'system:role:add'),
(105, '角色删除', 92, 5, 3, NULL, NULL, 'system.role.delete', NULL, 'system:role:delete'),
(106, '菜单新增', 93, 6, 3, NULL, NULL, 'system.menu.add', NULL, 'system:menu:add'),
(107, '菜单删除', 93, 7, 3, NULL, NULL, 'system.menu.delete', NULL, 'system:menu:delete'),
(108, '字典新增', 95, 8, 3, NULL, NULL, 'system.dict.add', NULL, 'system:dict:add'),
(109, '字典编辑', 95, 9, 3, NULL, NULL, 'system.dict.edit', NULL, 'system:dict:edit'),
(110, '字典删除', 95, 10, 3, NULL, NULL, 'system.dict.delete', NULL, 'system:dict:delete'),
(111, '员工新增', 97, 11, 3, NULL, NULL, 'org.employee.add', NULL, 'org:employee:add'),
(112, '员工删除', 97, 12, 3, NULL, NULL, 'org.employee.delete', NULL, 'org:employee:delete');

-- ===========================================================
-- 角色菜单授权：三级结构下，页面可见需要其所有祖先（顶级域 + 二级分组）都被授权，
-- 否则菜单树挂不上、页面点不到。
-- 注：sys_role_menu.id 无 AUTO_INCREMENT（主键由 entity 生成，此处为纯 SQL 种子），
--     故 id 必须显式指定，取 1000+ 号段避开业务表 id。
-- ===========================================================

-- 角色 1
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(1001, 1, 1), (1002, 1, 2), (1003, 1, 4), (1004, 1, 5), (1005, 1, 6), (1006, 1, 7), (1007, 1, 8), (1008, 1, 9), (1009, 1, 10), (1010, 1, 11), (1011, 1, 13), (1012, 1, 21), (1013, 1, 22), (1014, 1, 23), (1015, 1, 24), (1016, 1, 25), (1017, 1, 26), (1018, 1, 31), (1019, 1, 32), (1020, 1, 33), (1021, 1, 91), (1022, 1, 92), (1023, 1, 93), (1024, 1, 94), (1025, 1, 95), (1026, 1, 96), (1027, 1, 97), (1028, 1, 101), (1029, 1, 102), (1030, 1, 103), (1031, 1, 104), (1032, 1, 105), (1033, 1, 106), (1034, 1, 107), (1035, 1, 108), (1036, 1, 109), (1037, 1, 110), (1038, 1, 111), (1039, 1, 112), (1040, 1, 131), (1041, 1, 132), (1042, 1, 133), (1043, 1, 134), (1044, 1, 135), (1045, 1, 136), (1046, 1, 137), (1047, 1, 138), (1048, 1, 139), (1049, 1, 140), (1050, 1, 141), (1051, 1, 142), (1052, 1, 143), (1053, 1, 144), (1054, 1, 145), (1055, 1, 150), (1056, 1, 151), (1057, 1, 152), (1058, 1, 153), (1059, 1, 154), (1060, 1, 200), (1061, 1, 201), (1062, 1, 202), (1063, 1, 203), (1064, 1, 204), (1065, 1, 205), (1066, 1, 206), (1067, 1, 210), (1068, 1, 211), (1069, 1, 212), (1070, 1, 213), (1071, 1, 214), (1072, 1, 215), (1073, 1, 220), (1074, 1, 221), (1075, 1, 222), (1076, 1, 223);

-- 角色 2
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(1077, 2, 1), (1078, 2, 2), (1079, 2, 5), (1080, 2, 6), (1081, 2, 7), (1082, 2, 8), (1083, 2, 10), (1084, 2, 11), (1085, 2, 21), (1086, 2, 22), (1087, 2, 23), (1088, 2, 24), (1089, 2, 25), (1090, 2, 26), (1091, 2, 31), (1092, 2, 32), (1093, 2, 33), (1094, 2, 150), (1095, 2, 151), (1096, 2, 152), (1097, 2, 200), (1098, 2, 201), (1099, 2, 202), (1100, 2, 203), (1101, 2, 204), (1102, 2, 205), (1103, 2, 206);

-- 角色 3
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(1104, 3, 2), (1105, 3, 4), (1106, 3, 13), (1107, 3, 23), (1108, 3, 131), (1109, 3, 132), (1110, 3, 133), (1111, 3, 134), (1112, 3, 135), (1113, 3, 136), (1114, 3, 137), (1115, 3, 138), (1116, 3, 139), (1117, 3, 140), (1118, 3, 141), (1119, 3, 142), (1120, 3, 143), (1121, 3, 144), (1122, 3, 145), (1123, 3, 150), (1124, 3, 201), (1125, 3, 203), (1126, 3, 210), (1127, 3, 211), (1128, 3, 212), (1129, 3, 213), (1130, 3, 214), (1131, 3, 215);

-- 角色菜单授权（历史段落，见上）
-- 经办管理员：全部菜单

-- 经办员：业务菜单（不含费用审核/系统管理）

-- 审核员：工作台 + 结算单 + 月度 + 费用审核 + 统计报表

-- 员工岗位（角色 × 科室，每人恰好一条 is_primary=1）
INSERT IGNORE INTO sys_employee_post (id, employee_id, role_id, dept_id, is_primary, effective_date) VALUES (1, 1, 1, 1, 1, '2026-01-01'), (2, 2, 2, 2, 1, '2026-01-01'), (3, 3, 3, 3, 1, '2026-01-01');

-- 字典类型
INSERT IGNORE INTO sys_dict_type (id, dict_type, dict_name, status, dict_source) VALUES
(1, 'mss_menu_type',  '菜单类型',   1, 1),
(2, 'mss_user_status','用户状态',   1, 1),
(3, 'mss_user_type',  '用户类型',   1, 1),
(4, 'mss_role_type',  '角色类型',   1, 1),
(5, 'mss_data_scope', '数据权限范围',1, 1),
(6, 'sys_dept_type',  '科室类型',   1, 1),
(7, 'sys_emp_type',   '员工类型',   1, 1),
(8, 'mss_common_status','通用状态', 1, 1),
(9, 'mss_menu_visible','菜单可见',  1, 1),
(10, 'sys_hospital_title', '职称',     1, 1),
(11, 'hospital_position',  '职位',     1, 1),
(12, 'his_education',      '学历',     1, 1),
(13, 'his_emp_cert_type',  '证书类型', 1, 1),
(14, 'his_emp_cert_org',   '发证机关', 1, 1);

-- 字典数据
INSERT IGNORE INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status) VALUES (1, 'mss_menu_type',   '目录', '1', 1, 0, 1), (2, 'mss_menu_type',   '菜单', '2', 2, 1, 1), (3, 'mss_menu_type',   '按钮', '3', 3, 0, 1), (4, 'mss_user_status', '停用', '0', 1, 0, 1), (5, 'mss_user_status', '启用', '1', 2, 1, 1), (6, 'mss_user_status', '锁定', '2', 3, 0, 1), (7, 'mss_user_type',   '系统用户', '1', 1, 1, 1), (8, 'mss_user_type',   '外部用户', '2', 2, 0, 1), (9, 'mss_role_type',   '系统角色', '1', 1, 1, 1), (10, 'mss_role_type',   '自定义角色', '2', 2, 0, 1), (11, 'mss_data_scope',  '全部数据', '1', 1, 1, 1), (12, 'mss_data_scope',  '自定义数据', '2', 2, 0, 1), (13, 'mss_data_scope',  '本部门数据', '3', 3, 0, 1), (14, 'mss_data_scope',  '仅本人数据', '5', 4, 0, 1), (15, 'sys_dept_type',   '前台经办', '1', 1, 1, 1), (16, 'sys_dept_type',   '审核稽核', '2', 2, 0, 1), (17, 'sys_dept_type',   '基金财务', '3', 3, 0, 1), (18, 'sys_dept_type',   '综合管理', '4', 4, 0, 1), (19, 'sys_emp_type',    '经办员', '1', 1, 1, 1), (20, 'sys_emp_type',    '审核员', '2', 2, 0, 1), (21, 'sys_emp_type',    '管理员', '3', 3, 0, 1), (22, 'sys_emp_type',    '其他',   '4', 4, 0, 1), (23, 'mss_common_status','停用', '0', 1, 0, 1), (24, 'mss_common_status','启用', '1', 2, 1, 1), (25, 'mss_menu_visible', '隐藏', '0', 1, 0, 1), (26, 'mss_menu_visible', '显示', '1', 2, 1, 1), (27, 'sys_hospital_title', '主任医师', '1', 1, 0, 1), (28, 'sys_hospital_title', '副主任医师', '2', 2, 0, 1), (29, 'sys_hospital_title', '主治医师', '3', 3, 0, 1), (30, 'sys_hospital_title', '住院医师', '4', 4, 0, 1), (31, 'sys_hospital_title', '主任药师', '5', 5, 0, 1), (32, 'sys_hospital_title', '副主任药师', '6', 6, 0, 1), (33, 'sys_hospital_title', '主管药师', '7', 7, 0, 1), (34, 'sys_hospital_title', '药师', '8', 8, 0, 1), (35, 'sys_hospital_title', '主任护师', '9', 9, 0, 1), (36, 'sys_hospital_title', '副主任护师', '10', 10, 0, 1), (37, 'sys_hospital_title', '主管护师', '11', 11, 0, 1), (38, 'sys_hospital_title', '护师', '12', 12, 0, 1), (39, 'hospital_position', '院长', '1', 1, 0, 1), (40, 'hospital_position', '副院长', '2', 2, 0, 1), (41, 'hospital_position', '科室主任', '3', 3, 0, 1), (42, 'hospital_position', '科室副主任', '4', 4, 0, 1), (43, 'hospital_position', '组长', '5', 5, 0, 1), (44, 'hospital_position', '普通员工', '6', 6, 1, 1), (45, 'his_education', '博士研究生', '1', 1, 0, 1), (46, 'his_education', '硕士研究生', '2', 2, 0, 1), (47, 'his_education', '本科', '3', 3, 1, 1), (48, 'his_education', '大专', '4', 4, 0, 1), (49, 'his_education', '中专', '5', 5, 0, 1), (50, 'his_emp_cert_type', '医师执业证书', '1', 1, 0, 1), (51, 'his_emp_cert_type', '护士执业证书', '2', 2, 0, 1), (52, 'his_emp_cert_type', '药师执业证书', '3', 3, 0, 1), (53, 'his_emp_cert_type', '卫生专业技术资格证书', '4', 4, 0, 1), (54, 'his_emp_cert_type', '其他', '9', 9, 0, 1), (55, 'his_emp_cert_org', '国家卫生健康委员会', '1', 1, 0, 1), (56, 'his_emp_cert_org', '国家药品监督管理局', '2', 2, 0, 1), (57, 'his_emp_cert_org', '省级卫生健康委员会', '3', 3, 0, 1), (58, 'his_emp_cert_org', '市级卫生健康委员会', '4', 4, 0, 1), (59, 'his_emp_cert_org', '其他', '9', 9, 0, 1);

-- 系统参数
INSERT IGNORE INTO sys_config (config_id, config_name, config_key, config_value, config_type, is_system) VALUES (1, '平台名称',   'mss.platform.name', '医保结算经办平台', 0, 1), (2, '定点机构编码', 'mss.medins.code',  'H4301000001',     1, 1), (3, '定点机构名称', 'mss.medins.name',  '长沙市麓康医院',  1, 1);

-- =====================================================================
-- 基金监管铺底：内置监管规则 + 菜单 + 角色授权
-- =====================================================================

-- 内置监管规则（规则引擎按 rule_type 分派扫描逻辑）
INSERT IGNORE INTO mif_audit_rule (id, rule_code, rule_name, rule_type, target, severity, params, description, status) VALUES
(1, 'RULE_DUP_CHARGE',     '重复收费',          'duplicate_charge',         1, 2, '{"minAmount":200}',     '同一结算单同项目多次计费且合计达阈值', 1),
(2, 'RULE_OVER_LIMIT',     '超限价收费',        'over_limit_price',         1, 2, '{"overRatio":0.1}',      '项目单价高于医保限价比例阈值',       1),
(3, 'RULE_SPLIT_HOSP',     '分解住院',          'split_hospitalization',    2, 3, '{"windowDays":15,"minCount":2}', '同一参保人短期内多次住院结算', 1),
(4, 'RULE_BED_HANG',       '挂床住院',          'bed_hanging',              1, 2, '{"minDays":10,"maxAmount":500}', '住院天数长而费用极低',       1),
(5, 'RULE_ABNORMAL_COST',  '高额住院费用',      'abnormal_cost',            2, 3, '{"avgTimes":3}',         '住院费用显著高于同险种均值',         1),
(6, 'RULE_PAYCLASS_C',     '丙类项目入统筹',    'payclass_c',               1, 2, '{"minAmount":200}',     '结算单含丙类项目金额并发生统筹支付',   1);

-- 基金监管菜单（目录=13，子菜单 131-135）

-- 新接入模块菜单（结算清单 / 目录分表 / 库存盘点 / 操作日志 / 待办中心）

-- 基金监管角色授权：经办管理员全量 + 审核员监管全量

-- 新接入模块角色授权：结算清单/目录分表/库存盘点 → 经办管理员 + 经办员；操作日志/待办中心 → 经办管理员 + 审核员
-- 注意：子菜单必须连父目录一起授权，否则菜单树挂不上（父级缺失时子菜单不显示）

-- 知识库铺底（两库之知识库示例条目）
INSERT IGNORE INTO mif_knowledge (id, kb_code, kb_name, kb_type, content, source, status) VALUES
(1, 'KB_DRUG_001', '格列美脲片每日最大剂量', 'drug_knowledge', '2型糖尿病患者格列美脲片每日最大推荐剂量不超过 6mg，超量用药属不合理用药。', '药品说明书', 1),
(2, 'KB_CLINIC_001', '门诊慢特病用药与备案病种一致', 'clinical_guideline', '门诊慢特病患者开具药品及检验检查项目应与备案病种相符，不符项目不予统筹支付。', '临床诊疗规范', 1),
(3, 'KB_POLICY_001', '分解住院判定口径', 'policy', '同一参保人短期内（15天内）多次住院结算且无明显临床指征，判定为分解住院。', '医保基金监管规则', 1);

-- 定点协议铺底
INSERT IGNORE INTO mis_agreement (id, medins_code, medins_name, medins_type, agreement_no, agreement_status, sign_date, expire_date, service_scope, annual_score) VALUES
(1, 'H4301000001', '长沙市麓康医院', 1, 'AG2026-001', 1, '2026-01-01', '2026-12-31', '门诊统筹、住院统筹、慢特病门诊', 92),
(2, 'H4301000002', '康民大药房', 2, 'AG2026-002', 1, '2026-01-01', '2026-12-31', '医保定点零售药店购药', 88),
(3, 'H4301000003', '湘江社区卫生服务中心', 1, 'AG2026-003', 0, NULL, NULL, '门诊统筹、家庭医生签约', NULL);

-- 手工报销铺底
INSERT IGNORE INTO mis_manual_claim (id, claim_no, person_name, id_card, insurance_type, claim_type, visit_date, total_amount, insurance_pay, personal_pay, status, apply_reason) VALUES
(1, 'BX202611010001', '陈女士', '430102198003052241', '3', 1, '2026-10-20', 860.00, 0.00, 860.00, 0, '省外门诊慢特病费用报销'),
(2, 'BX202611010002', '周先生', '430102197511203318', '2', 2, '2026-10-15', 12500.00, 0.00, 12500.00, 1, '异地住院费用报销，已审核待拨付');

-- 信用管理铺底
INSERT IGNORE INTO mif_credit (id, subject_type, subject_code, subject_name, credit_level, score, violation_count, punish_type) VALUES
(1, 1, 'H4301000001', '长沙市麓康医院', 'A', 95, 0, 1),
(2, 1, 'H4301000002', '康民大药房', 'B', 82, 1, 0),
(3, 2, 'YB001', '结算经办员', 'B', 88, 0, 0);

-- 结算清单质控规则铺底
INSERT IGNORE INTO mif_quality_rule (id, rule_code, rule_name, rule_type, severity, deduct_ratio, deduct_type, deduct_amount, params, status, description) VALUES
(1, 'QC-001', '清单必填项完整性',   'required_field',     2, 0.0000, 1, 0.00, NULL, 1, '项目名称/医保编码/数量/单价任一为空即质控不通过'),
(2, 'QC-002', '医保目录对照核查',   'not_mapped',         2, 0.1000, 1, 0.00, NULL, 1, '医保编码未在目录中完成对照的，费用不予结算'),
(3, 'QC-003', '超限价费用核查',     'over_limit_price',   2, 0.2000, 1, 0.00, '{"overRatio":0}', 1, '结算单价高于医保限价的部分按规定扣减'),
(4, 'QC-004', '数量合理性核查',     'invalid_qty',        2, 0.3000, 1, 0.00, '{"maxQty":50}', 1, '数量非正或超过阈值的，疑分解收费'),
(5, 'QC-005', '支付类别填报核查',   'pay_class_missing',  1, 0.0000, 1, 0.00, NULL, 1, '支付类别须正确填报甲/乙/丙'),
(6, 'QC-006', '清单重复上报核查',   'duplicate_report',   3, 0.5000, 1, 0.00, '{"minAmount":0}', 1, '同一结算单内同项目同金额多次出现的，按重复收费扣减'),
(7, 'QC-007', '金额勾稽一致性核查', 'amount_mismatch',    2, 0.0000, 1, 0.00, '{"tolerance":0.01}', 1, '明细金额与单价×数量不一致的'),
(8, 'QC-008', '目录有效性核查',     'catalog_disabled',   3, 1.0000, 1, 0.00, NULL, 1, '目录条目已停用仍结算的，全额扣减'),
(9, 'QC-009', '乙类自付比例核查',   'self_ratio_missing', 1, 0.0000, 1, 0.00, NULL, 1, '乙类项目未维护先行自付比例的'),
(10, 'QC-010', '性别限制项目核查',  'gender_limit',       3, 0.0000, 1, 0.00, NULL, 0, '限定性别项目与参保人性别不符的（按需启用）');

-- 药品追溯码台账铺底
INSERT IGNORE INTO mif_trace_code (id, code, drug_name, spec, manufacturer, batch_no, expire_date, status, verify_count) VALUES
(1, '81AA00010001', '阿莫西林胶囊', '0.25g*24粒', '华北制药股份有限公司', 'B20260801', '2027-08-01', 1, 0),
(2, '81AA00010002', '阿莫西林胶囊', '0.25g*24粒', '华北制药股份有限公司', 'B20260802', '2027-08-02', 1, 0),
(3, '81AA00010003', '阿莫西林胶囊', '0.25g*24粒', '石药集团中诺药业',    'B20260715', '2027-07-15', 1, 0),
(4, '81BB00020001', '头孢克肟分散片', '0.1g*6片', '广州白云山制药股份有限公司', 'B20260910', '2027-09-10', 1, 0),
(5, '81CC00030001', '连花清瘟胶囊', '0.35g*24粒', '石家庄以岭药业股份有限公司', 'B20260320', '2027-03-20', 1, 0),
(6, '81DD00040001', '布洛芬缓释胶囊', '0.3g*20粒', '中美天津史克制药有限公司', 'B20260505', '2027-05-05', 1, 0),
(7, '81EE00050001', '氯化钠注射液', '250ml', '石药集团第一制药有限公司', 'B20250101', '2026-12-31', 1, 0),
(8, '81FF00060001', '奥美拉唑肠溶胶囊', '20mg*14粒', '山东罗欣药业集团股份有限公司', 'B20250801', '2027-08-01', 1, 0);

-- 追溯码核验日志铺底
INSERT IGNORE INTO mif_trace_verify_log (id, code, bill_no, item_name, drug_name, verify_result, problem_desc, verifier, verify_time) VALUES
(1, '81EE00050001', 'YL20261012345', '氯化钠注射液', '氯化钠注射液', 5, '追溯码 81EE00050001 有效期至 2026-12-31，已过期仍结算', '审核员B', '2026-11-01 09:12:00'),
(2, '', 'YL20261023456', '阿莫西林胶囊', NULL, 2, '项目「阿莫西林胶囊」未采集到追溯码，金额 36.00 元', '审核员B', '2026-11-01 09:15:00'),
(3, '81AA00010001', 'YL20261034567', '阿莫西林胶囊', '阿莫西林胶囊', 1, '追溯码 81AA00010001 核验通过，药品「阿莫西林胶囊」信息一致', '审核员B', '2026-11-01 09:18:00');

-- 医保关系转移接续铺底
INSERT IGNORE INTO mis_transfer (id, transfer_no, person_name, id_card, insurance_no, transfer_type, from_region, to_region, apply_date, status, pay_years, fund_balance, handler, handle_opinion) VALUES
(1, 'ZY202611010001', '王秀英', '430103198203154321', 'YB43010300123', 2, '长沙市', '株洲市', '2026-10-20', 4, 12.5, 2350.60, '经办员A', '已受理并完成转出，等待转入地确认'),
(2, 'ZY202611010002', '陈静',   '430104196812056789', 'YB43010400567', 1, '长沙市', '湘潭市', '2026-10-28', 1, 0.00, 0.00, NULL, NULL);

-- 个人账户流水铺底
INSERT IGNORE INTO mis_account_txn (id, txn_no, id_card, person_name, txn_type, amount, balance_after, txn_time, reason, status) VALUES
(1, 'ZH2026100100001', '430103198203154321', '王秀英', 1, 1200.00, 1200.00, '2026-10-01 09:00:00', '职工医保个人账户划入', 1),
(2, 'ZH2026100100002', '430103198203154321', '王秀英', 2, -350.40,  849.60, '2026-10-12 15:20:00', '门诊结算个人账户划扣', 1),
(3, 'ZH2026100100003', '430104196812056789', '陈静',   1, 800.00,  800.00,  '2026-10-01 09:05:00', '职工医保个人账户划入', 1);

-- 门诊慢特病认定铺底
INSERT IGNORE INTO mis_chronic (id, record_no, person_name, id_card, insurance_no, disease_code, disease_name, disease_level, apply_date, doctor, hospital, status, valid_from, valid_to, reviewer, review_opinion) VALUES
(1, 'MB202610010001', '王秀英', '430103198203154321', 'YB43010300123', 'MB-T2DM', '2型糖尿病', 2, '2026-10-15', '张建国', '长沙市麓康医院', 2, '2026-11-01', '2027-10-31', '审核员B', '符合门诊慢特病病种目录及认定标准，同意享受门诊慢特病待遇'),
(2, 'MB202610010002', '李明',   '430105199205183322', 'YB43010500987', 'MB-CKD',  '慢性肾脏病', 2, '2026-10-26', '李秀英', '湘江社区卫生服务中心', 1, NULL, NULL, NULL, NULL),
(3, 'MB202610010003', '周强',   '430106197703224411', 'YB43010600321', 'MB-SP',   '精神分裂症', 1, '2026-10-08', '王伟',   '康民大药房', 3, NULL, NULL, '审核员B', '所提供病历资料不完整，暂不符合门诊特殊病种认定条件，予以退回'),
-- 参保库铺底人员张三的门诊慢特病认定：2001（med_type=14）据此判「享受慢特病待遇」
(4, 'MB202610010004', '张三',   '430102199001011234', '430100001', 'MB-T2DM', '2型糖尿病', 2, '2026-10-20', '张建国', '长沙市第一医院', 2, '2026-11-01', '2027-10-31', '审核员B', '符合门诊慢特病病种目录及认定标准，同意享受门诊慢特病待遇');

-- 双随机抽查任务铺底
INSERT IGNORE INTO mif_random_task (id, task_no, task_name, check_type, plan_count, plan_checker_count, status, dept_name, remark) VALUES
(1, 'SR20261001001', '2026年第三季度定点医疗机构日常检查', 1, 3, 2, 1, '基金监管科', '按双随机原则随机抽取检查对象与检查人员，结果对外公开'),
(2, 'SR20261001002', '零售药店专项检查（串换项目专项）',   2, 2, 2, 1, '基金监管科', '聚焦定点零售药店串换项目、串换药品行为');

-- 机构自查自纠铺底
INSERT IGNORE INTO mif_self_check (id, task_no, medins_code, medins_name, task_name, check_scope, start_date, deadline, status, submit_content, reviewer, review_opinion) VALUES
(1, 'ZC20261001001', 'H4301000001', '长沙市麓康医院', '2026年10月医保基金使用自查', '医保物价执行、串换项目、慢特病用药合规、基金结算单据自查', '2026-10-25', '2026-11-05', 3, '自查发现3个丙类项目未标注自费提示，已对相关科室通报并完成整改；涉及金额0元。', '医保稽核员', '自查情况属实，整改措施到位，予以办结。'),
(2, 'ZC20261001002', 'H4301000002', '康民大药房',     '零售药店不规范使用医保卡自查', '医保卡使用登记、处方真实性、串换项目自查', '2026-10-25', '2026-11-05', 1, NULL, NULL, NULL);

-- DRG/DIP 病组与病种分值池铺底
INSERT IGNORE INTO mif_drg_group (id, group_code, group_name, pay_type, weight, rate, point_value, point_cost, avg_cost, case_count, status, description) VALUES
(1, 'DRG-101', '肺炎-轻度伴并发症',     1, 1.20, 3200.00, 0,    0,    4200.00, 0, 1, '权重 1.20，费率 3200 元/权重'),
(2, 'DRG-102', '急性心肌梗死',          1, 2.50, 3600.00, 0,    0,    9800.00, 0, 1, '权重 2.50，费率 3600 元/权重'),
(3, 'DRG-103', '阑尾切除术',            1, 0.85, 2800.00, 0,    0,    2600.00, 0, 1, '权重 0.85，费率 2800 元/权重'),
(4, 'DRG-104', '脑梗死（急性期）',      1, 1.90, 3400.00, 0,    0,    7600.00, 0, 1, '权重 1.90，费率 3400 元/权重'),
(5, 'DIP-201', '肺炎-普通型',           2, 0,    0,       1200, 45,   4200.00, 0, 1, '分值 1200，每分值成本 45 元'),
(6, 'DIP-202', '高血压（伴并发症）',    2, 0,    0,       900,  48,   5600.00, 0, 1, '分值 900，每分值成本 48 元'),
(7, 'DIP-203', '糖尿病（普通型）',      2, 0,    0,       800,  46,   4900.00, 0, 1, '分值 800，每分值成本 46 元');

-- 举报投诉铺底
INSERT IGNORE INTO mif_report (id, report_no, reporter_name, reporter_contact, reported_medins_code, reported_medins_name, reported_subject, problem_type, content, status, handle_user, handle_opinion, reward_amount, create_time) VALUES
(1, 'JB202611010001', '张先生', '138****1234', 'H4301000001', '长沙市麓康医院', '门诊内科王某', '违规收费', '2026-10-28 在该院门诊就诊，检验项目收费高于医保限价且未告知患者。', 2, '医保稽核员', '已受理，核查该院检验科收费标准与限价执行情况', 0, '2026-10-29 09:20:00'),
(2, 'JB202611010002', '匿名', NULL, 'H4301000002', '康民大药房', NULL, '欺诈骗保', '该药店为多个参保人代刷医保卡，刷卡时间集中在夜间。', 3, '医保稽核员', '已联合药监部门核查，暂停该药店医保服务协议', 0, '2026-10-25 15:40:00'),
(3, 'JB202611010003', '李女士', '139****5678', 'H4301000003', '湘江社区卫生服务中心', '服务台人员', '服务态度', '办理慢特病备案时告知需等待两个月，实际系统显示已办结。', 4, '医保稽核员', '已办结，责令机构书面致歉并公示', 500, '2026-10-18 11:05:00');

-- 大数据反欺诈模型库铺底（示例模型，params 为模型阈值参数）
INSERT IGNORE INTO mif_fraud_model (id, model_code, model_name, category, risk_level, algorithm, params, status, description) VALUES
(1, 'FRAUD-001', '分解住院识别',   '01', 3, '同一参保人短期内多次入院且单次费用偏低，疑似分解住院', '{"windowDays":30,"maxAdm":3,"minAmount":800}', 1, '识别将一次住院拆分成多次的违规行为'),
(2, 'FRAUD-002', '冒名就医识别',   '02', 3, '就诊频次/时段与历史画像显著偏离，疑似冒名', '{"windowDays":7,"threshold":5}', 1, '基于行为画像识别冒名就医（含同日跨机构结算）'),
(3, 'FRAUD-003', '串换药品识别',   '03', 2, '院内项目与医保目录映射异常，疑似串换高价药', '{"matchRate":0.85}', 1, '识别串换药品/项目行为'),
(4, 'FRAUD-004', '过度医疗识别',   '04', 2, '次均费用/药占比超同组机构均值倍数，疑似过度医疗', '{"multiple":1.8,"cRatio":0.5}', 1, '识别过度检查、过度用药'),
(5, 'FRAUD-005', '空刷医保卡识别', '05', 3, '无对应诊疗记录却发生结算，疑似空刷', '{"minAmount":1}', 1, '识别虚构交易空刷医保卡'),
(6, 'FRAUD-006', '结算数据一致性核查','06', 2, '结算单状态与费用明细冲正状态不一致，存在资金回退风险', NULL, 1, '识别退费未冲正等账务不一致情形');

-- 事前提醒 / 事中拦截规则铺底（category 决定引擎判定逻辑，params 为阈值参数）
INSERT IGNORE INTO mif_precheck_rule (id, rule_code, rule_name, trigger_stage, risk_level, prompt_text, block_flag, category, params, status, description) VALUES
(1, 'PRE-001', '冒名就医预警',     'in_settle', 3, '结算登记身份与参保库登记信息不一致，疑似冒名就医', 1, '冒名', NULL, 1, '结算关口实时比对持卡人身份信息，命中即阻断'),
(2, 'PRE-002', '超量开药提醒',     'before_settle', 2, '同一项目开量超过阈值，请确认用药合理性', 0, '超量开药', '{"maxQty":10}', 1, '开方前实时比对说明书限量'),
(3, 'PRE-003', '重复收费预警',     'in_settle', 2, '同一结算单同项目重复计费，疑似重复收费', 1, '重复收费', '{"minAmount":100}', 1, '结算时比对同一结算单内项目明细'),
(4, 'PRE-004', '超限价提醒',       'in_settle', 1, '项目价格超过医保限价，按限价结算', 0, '超限价', '{"overRatio":0}', 1, '结算时实时比对医保限价'),
(5, 'PRE-005', '参保状态异常提醒', 'before_settle', 3, '参保人未登记或处于停保状态，不应发生医保结算', 1, '参保异常', NULL, 1, '结算前核验参保状态，命中即阻断'),
(6, 'PRE-006', '目录未对照提醒',   'before_settle', 1, '存在未完成医保目录对照的项目', 0, '目录未对照', NULL, 1, '结算前核验院内项目与医保目录对照关系'),
(7, 'PRE-007', '自付占比过高提醒', 'before_settle', 1, '个人自付占比超过阈值，请核对待遇政策', 0, '自付占比过高', '{"selfPayRatio":0.5}', 1, '结算前测算个人自付占比'),
(8, 'PRE-008', '重复结算拦截',     'in_settle', 3, '同一业务单号已存在有效结算单，疑似重复结算', 1, '重复结算', NULL, 1, '结算关口核验业务单号唯一性'),
(9, 'PRE-009', '高频就医拦截',     'in_settle', 2, '参保人窗口期内结算次数超阈值，涉嫌高频就医', 1, '高频就医', '{"windowDays":7,"threshold":5}', 1, '结算关口比对近期结算频次'),
(10, 'PRE-010', '分解住院预警',    'in_settle', 3, '参保人窗口期内多次住院结算，疑似分解住院', 1, '分解住院', '{"windowDays":30,"minCount":2}', 1, '结算关口比对窗口期内住院次数'),
(11, 'PRE-011', '同日住院门诊提醒','in_settle', 2, '参保人同日既有住院又有门诊结算，涉嫌重复就医', 1, '同日住院门诊', NULL, 1, '结算关口比对同日就诊轨迹'),
(12, 'PRE-012', '空刷医保卡提醒',  'in_settle', 3, '存在费用明细但结算金额几乎为零，疑似空刷医保卡', 1, '空刷医保卡', '{"minAmount":1}', 1, '结算关口校验费用与金额匹配性'),
(13, 'PRE-013', '丙类入统筹提醒',  'in_settle', 2, '含丙类（自费）项目且仍发生统筹支付，涉嫌串换项目', 1, '丙类入统筹', '{"minAmount":200}', 1, '结算关口比对自费项目与统筹支付');

-- ==================== 补齐表结构铺底 ====================

-- 平台公共：行政区划
INSERT IGNORE INTO sys_area (id, area_code, area_name, parent_code, area_level, sort_order, status) VALUES
(1, '430000', '湖南省', NULL, 1, 1, 1),
(2, '430100', '长沙市', '430000', 2, 1, 1),
(3, '430200', '株洲市', '430000', 2, 2, 1),
(4, '430300', '湘潭市', '430000', 2, 3, 1),
(5, '430102', '芙蓉区', '430100', 3, 1, 1),
(6, '430103', '天心区', '430100', 3, 2, 1),
(7, '430104', '岳麓区', '430100', 3, 3, 1),
(8, '430111', '雨花区', '430100', 3, 4, 1);

-- 平台公共：接口报文模板（医保接口清单）
INSERT IGNORE INTO sys_api_template (id, api_code, api_name, api_direction, message_type, version, status) VALUES
(1, '2301', '实时结算请求', 1, 'JSON', '1.0', 1),
(2, '2304', '机构结算结果报盘', 2, 'JSON', '1.0', 1),
(3, '2305', '结算回执', 2, 'JSON', '1.0', 1),
(4, '2201', '参保信息查询', 1, 'JSON', '1.0', 1),
(5, '2401', '目录下载', 1, 'JSON', '1.0', 1);

-- 平台公共：待办任务
INSERT IGNORE INTO sys_todo (id, todo_type, todo_title, biz_type, biz_id, biz_no, assignee, assignee_id, assign_dept, priority, status) VALUES
(1, 'mif_suspicion', '疑点稽核待处理：同一参保人短期内多次住院', 'mif_suspicion', 1, 'YC202611010001', '审核员B', 3, '基金监管科', 1, 0),
(2, 'mif_fraud_clue', '反欺诈线索待核查：冒名就医', 'mif_fraud_clue', 1, 'CL20261101000001', '审核员B', 3, '基金监管科', 1, 0),
(3, 'mis_fee_audit', '费用审核待办：丙类项目需确认', 'mis_fee_audit', 1, 'YL20261101000001', '审核员B', 3, '费用审核科', 2, 0);

-- 平台公共：站内通知
INSERT IGNORE INTO sys_notice (id, notice_title, notice_type, notice_content, receiver, receiver_id, read_flag, send_time) VALUES
(1, '事前提醒规则已更新', 1, '规则 PRE-004 超限价提醒参数已调整，请关注。', 'admin', 1, 0, '2026-11-01 08:30:00'),
(2, '结算单待审核', 2, '结算单 YL20261101000001 存在丙类项目，需人工复核。', '审核员B', 3, 0, '2026-11-01 09:10:00'),
(3, '库存低于预警下限', 4, '阿莫西林胶囊当前库存 42，低于预警下限 60，请及时采购入库。', '采购管理员', 2, 0, '2026-11-01 09:40:00');

-- 结算经办：待遇政策配置
INSERT IGNORE INTO mis_benefit_config (id, config_code, config_name, insurance_type, encounter_type, deductible, cap_amount, pay_ratio, account_ratio, status) VALUES
(1, 'BF001', '职工医保门诊统筹', '职工医保', '门诊', 300.00, 8000.00, 0.8500, 0.4000, 1),
(2, 'BF002', '职工医保住院统筹', '职工医保', '住院', 300.00, 45000.00, 0.8500, 0.4000, 1),
(3, 'BF003', '居民医保门诊统筹', '居民医保', '门诊', 500.00, 4000.00, 0.7000, 0.0000, 1),
(4, 'BF004', '居民医保住院统筹', '居民医保', '住院', 500.00, 25000.00, 0.7000, 0.0000, 1);

-- 结算经办：缴费档次
INSERT IGNORE INTO mis_pay_level (id, level_code, level_name, insurance_type, pay_base, pay_amount, account_ratio, benefit_level, effective_start, effective_end, status) VALUES
(1, 'ZG-60',  '职工医保 60% 档次', '职工医保', 6000.00, 660.00, 0.0800, '一档', '2026-01-01', '2026-12-31', 1),
(2, 'ZG-80',  '职工医保 80% 档次', '职工医保', 8000.00, 880.00, 0.0800, '二档', '2026-01-01', '2026-12-31', 1),
(3, 'ZG-100', '职工医保 100% 档次', '职工医保', 10000.00, 1100.00, 0.0800, '三档', '2026-01-01', '2026-12-31', 1),
(4, 'JM-300', '居民医保 300 元档', '居民医保', 0.00, 300.00, 0.0000, '居民档', '2026-01-01', '2026-12-31', 1),
(5, 'JM-400', '居民医保 400 元档', '居民医保', 0.00, 400.00, 0.0000, '居民档', '2026-01-01', '2026-12-31', 1);

-- 结算经办：病种目录
INSERT IGNORE INTO mis_disease_catalog (id, disease_code, disease_name, icd_code, disease_level, pay_ratio, deductible, cap_amount, limit_days, status) VALUES
(1, 'MB-T2DM',  '2型糖尿病',          'E11', 2, 0.8000, 200.00, 3000.00, 365, 1),
(2, 'MB-CKD',   '慢性肾脏病',        'N18', 2, 0.8000, 200.00, 3000.00, 365, 1),
(3, 'MB-CVD',   '冠心病',            'I25', 2, 0.8000, 300.00, 5000.00, 365, 1),
(4, 'MB-STROKE','脑卒中后遗症',      'I69', 2, 0.8000, 300.00, 5000.00, 365, 1),
(5, 'MB-SP',    '精神分裂症',        'F20', 1, 0.8500, 0.00, 0.00, 0, 1),
(6, 'MB-TB',    '肺结核',            'A16', 1, 0.8500, 0.00, 0.00, 0, 1),
(7, 'MB-HD',    '慢性心力衰竭',      'I50', 2, 0.8000, 300.00, 5000.00, 365, 1);

-- 结算经办：参保缴费记录
INSERT IGNORE INTO mis_insure_pay_record (id, person_id, id_card, person_name, group_code, pay_year, pay_month, pay_level_code, pay_base, pay_amount, account_amount, pay_type, pay_status, pay_time) VALUES
(1, 1, '430102199001011234', '张三', 'DW001', '2026', '2026-10', 'ZG-100', 10000.00, 1100.00, 88.00, 1, 1, '2026-10-05 10:00:00'),
(2, 1, '430102199001011234', '张三', 'DW001', '2026', '2026-11', 'ZG-100', 10000.00, 1100.00, 88.00, 1, 1, '2026-11-05 10:00:00'),
(3, 2, '430102198505056789', '李四', 'DW002', '2026', '2026-10', 'JM-400', 0.00, 400.00, 0.00, 1, 1, '2026-10-05 10:05:00'),
(4, 3, '430102197012121234', '王五', 'DW001', '2026', '2026-10', 'ZG-80',  8000.00, 880.00, 70.40, 1, 1, '2026-10-05 10:10:00');

-- 结算经办：药品生产企业
INSERT IGNORE INTO mis_manufacturer (id, manufacturer_code, manufacturer_name, credit_code, license_no, contact, phone, region, status) VALUES
(1, 'QY001', '华北制药股份有限公司', '91130100100000001A', '冀食药监械生产许20160001号', '张经理', '0311-8888888', '石家庄市', 1),
(2, 'QY002', '石药集团中诺药业有限公司', '91130100100000002B', '冀食药监械生产许20160002号', '李经理', '0311-8777777', '石家庄市', 1),
(3, 'QY003', '广州白云山制药股份有限公司', '91440100100000003C', '粤食药监械生产许20160003号', '王经理', '020-8666666', '广州市', 1),
(4, 'QY004', '山东罗欣药业集团股份有限公司', '91371300100000004D', '鲁食药监械生产许20160004号', '刘经理', '0539-8555555', '临沂市', 1);

-- 结算经办：药品目录
INSERT IGNORE INTO mis_drug_catalog (id, drug_code, drug_name, generic_name, dosage_form, strength, manufacturer_code, yb_code, pay_class, self_ratio, ins_ratio, limit_price, unit, status) VALUES
(1, 'YP0001', '阿莫西林胶囊', '阿莫西林', '胶囊', '0.25g*24粒', 'QY001', 'X000000001', '甲', 0.0000, 0.8500, 12.50, '盒', 1),
(2, 'YP0002', '头孢克肟分散片', '头孢克肟', '分散片', '0.1g*6片', 'QY001', 'X000000002', '甲', 0.0000, 0.8500, 18.60, '盒', 1),
(3, 'YP0003', '氯化钠注射液', '氯化钠', '注射液', '250ml', 'QY002', 'X000000003', '甲', 0.0000, 0.8500, 3.20, '瓶', 1),
(4, 'YP0004', '奥美拉唑肠溶胶囊', '奥美拉唑', '肠溶胶囊', '20mg*14粒', 'QY002', 'X000000004', '乙', 0.1000, 0.8000, 26.80, '盒', 1),
(5, 'YP0005', '布洛芬缓释胶囊', '布洛芬', '缓释胶囊', '0.3g*20粒', 'QY004', 'X000000005', '甲', 0.0000, 0.8500, 21.40, '盒', 1),
(6, 'YP0006', '连花清瘟胶囊', '连花清瘟', '胶囊', '0.35g*24粒', 'QY003', 'Z000000001', '乙', 0.1000, 0.8000, 29.90, '盒', 1);

-- 结算经办：平台台账（2304 报盘接收后落库）。与下面两张清单同账单号，供对账演示：
-- 9001/9002 台账与清单申报金额一致；9003 台账有、清单缺（演示「缺清单 → 催报 → 差异确认」）
INSERT IGNORE INTO mis_settlement (id, trade_no, settlement_no, fix_medins_code, bill_no, encounter_type, patient_name, id_card, insurance_no, insurance_type, total_amount, insurance_pay, personal_pay, self_pay, pool_confirm, account_deduct, status, bill_date, receipt_no) VALUES
(9001, '23042026110100000001', 'JS20261101000001', 'H4301000001', 'YL20261101000001', '门诊', '李建国', '430102********3456', '430102199001011234', '职工医保', 268.00, 181.20, 0.00, 86.80, 181.20, 0.00, 1, '2026-11-01', 'HZ20261101000001'),
(9002, '23042026110100000002', 'JS20261101000002', 'H4301000001', 'YL20261101000002', '门诊', '王秀英', '430103********4321', '430103198505056789', '居民医保', 152.50, 0.00, 0.00, 152.50, 0.00, 0.00, 1, '2026-11-01', 'HZ20261101000002'),
(9003, '23042026112000000001', 'JS20261120000001', 'H4301000001', 'YL20261120000001', '住院', '张伟', '430104********7890', '430104197012121234', '职工医保', 6800.00, 3200.00, 0.00, 3600.00, 2720.00, 0.00, 1, '2026-11-20', 'HZ20261120000001');

-- 结算经办：结算清单（由经办结算单派生的清单主表）
INSERT IGNORE INTO mis_settle_list (id, list_no, bill_id, bill_no, medins_code, medins_name, patient_name, id_card_mask, insurance_type, encounter_type, item_count, total_amount, insurance_pay, list_version, upload_batch_no, check_status, upload_time) VALUES
(1, 'QL20261101000001', 1, 'YL20261101000001', 'H4301000001', '长沙市麓康医院', '李建国', '430102********3456', '职工医保', '门诊', 5, 268.00, 181.20, '1.0', 'PC20261101001', 0, '2026-11-01 08:20:00'),
(2, 'QL20261101000002', 2, 'YL20261101000002', 'H4301000001', '长沙市麓康医院', '王秀英', '430103********4321', '居民医保', '门诊', 4, 152.50, 0.00, '1.0', 'PC20261101001', 0, '2026-11-01 08:22:00');

-- 基金监管：规则参数
INSERT IGNORE INTO mif_rule_param (id, rule_id, rule_code, param_key, param_value, param_name, value_type, remark) VALUES
(1, 3, 'duplicate_charge', 'minAmount', '100', '重复收费金额阈值（元）', 'decimal', '同项目重复计费金额达到该值即命中'),
(2, 4, 'over_limit_price', 'overRatio', '0.1', '超限价容忍比例', 'decimal', '超出限价 10% 以内不命中'),
(3, 1, 'split_hospitalization', 'windowDays', '15', '分解住院观察窗口（天）', 'int', '15 天内多次住院即命中'),
(4, 2, 'bed_hanging', 'minDays', '10', '挂床住院最小住院天数', 'int', '住院满 10 天且费用极低即命中');

-- 基金监管：规则版本
INSERT IGNORE INTO mif_rule_version (id, rule_id, rule_code, version, rule_snapshot, change_reason, effective_time, operator, status) VALUES
(1, 1, 'duplicate_charge', '1.0', '{"minAmount":100}', '初始版本上线', '2026-01-01 00:00:00', '系统管理员', 0),
(2, 1, 'duplicate_charge', '1.1', '{"minAmount":100,"severity":2}', '提高严重程度至警示级', '2026-06-01 00:00:00', '系统管理员', 1);

-- 基金监管：反欺诈风险特征库
INSERT IGNORE INTO mif_fraud_feature (id, feature_code, feature_name, feature_type, data_source, calc_expr, default_value, weight, description, status) VALUES
(1, 'F001', '近30天跨机构就医次数', '频次', 'mis_settlement', 'count(distinct fix_medins_code) where id_card=? and bill_date>=now()-30d', '0', 0.3000, '同一身份证短期在多家机构结算', 1),
(2, 'F002', '次均费用偏离倍数', '金额', 'mis_bill', 'avg(total_amount) / avg_total_amount_by_insurance_type', '1.0', 0.2500, '费用显著偏离同险种均值', 1),
(3, 'F003', '同一结算单重复项目数', '频次', 'mis_fee_item', 'count(*) group by item_name having count(*)>1', '0', 0.2000, '清单内同项目重复出现', 1),
(4, 'F004', '夜间结算占比', '时序', 'mis_settlement', 'night_settle_count / total_settle_count', '0', 0.1000, '深夜结算比例异常偏高', 1),
(5, 'F005', '参保人与结算人姓名一致性', '关联', 'mis_insured_person', 'name_match(id_card, patient_name)', '1', 0.1500, '结算姓名与参保库登记不一致', 1);

-- 基金监管：病组明细（DRG 入组条件）
INSERT IGNORE INTO mif_drg_group_detail (id, group_code, detail_seq, icd_code, icd_name, weight, age_limit, gender_limit, cost_low, cost_high) VALUES
(1, 'DRG-101', 1, 'J18.9', '肺炎,未特指', 1.20, '不限', '不限', 2000.00, 8000.00),
(2, 'DRG-102', 1, 'I21.0', '急性心肌梗死', 2.50, '不限', '不限', 6000.00, 20000.00),
(3, 'DRG-103', 1, 'K35.9', '急性阑尾炎,未特指', 0.85, '不限', '不限', 1500.00, 5000.00),
(4, 'DRG-104', 1, 'I63.9', '脑梗死,未特指', 1.90, '不限', '不限', 4000.00, 14000.00);

-- 基金监管：信用记分明细
INSERT IGNORE INTO mif_credit_detail (id, subject_type, subject_code, subject_name, event_type, score_change, score_after, source_type, source_no, reason, occur_time, operator) VALUES
(1, 1, 'H4301000001', '长沙市麓康医院', '违规扣分', -6.00, 86.00, 'mif_recover', 'RC20261001001', '超限价收费，经核查属实', '2026-10-20 10:00:00', '稽核员A'),
(2, 1, 'H4301000002', '康民大药房', '违规扣分', -12.00, 76.00, 'mif_suspicion', 'YC20261001002', '串换项目且刷卡时间异常', '2026-10-18 14:30:00', '稽核员A'),
(3, 2, 'YB001', '王建国', '守信加分', 2.00, 90.00, 'mif_audit', 'SH20261001001', '连续12个月费用审核零驳回', '2026-10-25 09:00:00', '系统自动');

-- 基金监管：行政处罚
INSERT IGNORE INTO mif_penalty (id, penalty_no, medins_code, medins_name, penalty_type, penalty_reason, penalty_amount, penalty_date, decision_doc, status) VALUES
(1, 'CF20261001001', 'H4301000002', '康民大药房', '暂停', '经查实串换项目、虚构门诊费用，情节严重', 20000.00, '2026-10-22', '湘医保罚〔2026〕1号', 2);
-- 菜单 v2 迁移（与 scripts/menu_v2_upgrade.sql 同源，幂等，可重复执行）
-- 前置：上面已插入旧菜单与授权；本段把结构收敛为 7 域 / 20 分组 / 44 页面
-- ===========================================================
-- ===========================================================
-- 菜单 v2：按国家平台「医保业务基础 + 医疗待遇 + 基金监管」的真实域划分重组
-- 幂等：UPDATE 定值 / INSERT IGNORE；可重复执行
--
-- 域：综合看板 / 参保服务 / 结算清算 / 定点与目录 / 基金财务 / 医保基金监管 / 系统管理
--
-- 说明：监管 6 组（210-215）、系统 4 组（220-223）沿用原 id（menu_key 有唯一索引，
--       新建同键分组会被 IGNORE，且原授权正好继续有效）；只停用经办侧 7 个旧组。
-- ===========================================================

-- 1) 顶级域：新增 4 个，复用 2/13/9
INSERT IGNORE INTO sys_menu (id, menu_name, parent_id, sort_order, menu_type, path, component, menu_key, icon, permission) VALUES
(1004, '综合看板',   0,  5, 1, 'board',   NULL, 'board',   'DataBoard',     NULL),
(1000, '参保服务',   0, 10, 1, 'insured', NULL, 'insured', 'User',          NULL),
(1001, '定点与目录', 0, 30, 1, 'org',     NULL, 'org',     'OfficeBuilding',NULL),
(1002, '基金财务',   0, 40, 1, 'finance', NULL, 'finance', 'Wallet',        NULL);

UPDATE sys_menu SET menu_name='结算清算', path='settle', menu_key='settle', icon='Money', sort_order=20, menu_type=1, permission=NULL WHERE id=2;
UPDATE sys_menu SET menu_name='医保基金监管', sort_order=50 WHERE id=13;
UPDATE sys_menu SET sort_order=90 WHERE id=9;

-- 2) 新增经办侧二级分组（3xx/4xx 段）
INSERT IGNORE INTO sys_menu (id, menu_name, parent_id, sort_order, menu_type, path, component, menu_key, icon, permission) VALUES
(400, '看板与报表',  1004, 1, 1, 'board.report',   NULL, 'group.board.report',   'TrendCharts',     NULL),
(300, '参保与账户',  1000, 1, 1, 'insured.account',NULL, 'group.insured.account','UserFilled',      NULL),
(301, '待遇与备案',  1000, 2, 1, 'insured.filing', NULL, 'group.insured.filing', 'Stamp',           NULL),
(310, '审核与结算',  2,    1, 1, 'settle.audit',   NULL, 'group.settle.audit',   'DocumentChecked', NULL),
(311, '清算与对账',  2,    2, 1, 'settle.recon',   NULL, 'group.settle.recon',   'DataAnalysis',    NULL),
(312, '个人报销',    2,    3, 1, 'settle.claim',   NULL, 'group.settle.claim',   'Money',           NULL),
(313, '机构端演示',  2,    4, 1, 'settle.demo',    NULL, 'group.settle.demo',    'Monitor',         NULL),
(320, '定点管理',    1001, 1, 1, 'org.agreement',  NULL, 'group.org.agreement',  'Postcard',        NULL),
(321, '目录管理',    1001, 2, 1, 'org.catalog',    NULL, 'group.org.catalog',    'Notebook',        NULL),
(330, '结算与拨付',  1002, 1, 1, 'finance.settle', NULL, 'group.finance.settle', 'Money',           NULL);

--    沿用原 id 的监管/系统分组：恢复启用并调整排序（若曾被停用）
UPDATE sys_menu SET status=1, is_visible=1, sort_order=1 WHERE id=210;
UPDATE sys_menu SET status=1, is_visible=1, sort_order=2 WHERE id=211;
UPDATE sys_menu SET status=1, is_visible=1, sort_order=3 WHERE id=212;
UPDATE sys_menu SET status=1, is_visible=1, sort_order=4 WHERE id=213;
UPDATE sys_menu SET status=1, is_visible=1, sort_order=5 WHERE id=214;
UPDATE sys_menu SET status=1, is_visible=1, sort_order=6 WHERE id=215;
UPDATE sys_menu SET status=1, is_visible=1, sort_order=1 WHERE id=220;
UPDATE sys_menu SET status=1, is_visible=1, sort_order=2 WHERE id=221;
UPDATE sys_menu SET status=1, is_visible=1, sort_order=3 WHERE id=222;
UPDATE sys_menu SET status=1, is_visible=1, sort_order=4 WHERE id=223;

-- 3) 三级页面：归位到新分组，同时按真实口径改名
-- 综合看板
UPDATE sys_menu SET parent_id=400, sort_order=1, menu_name='经办工作台' WHERE id=1;
UPDATE sys_menu SET parent_id=400, sort_order=2, menu_name='统计报表'   WHERE id=8;
-- 参保服务
UPDATE sys_menu SET parent_id=300, sort_order=1, menu_name='参保人管理'          WHERE id=31;
UPDATE sys_menu SET parent_id=300, sort_order=2, menu_name='转移接续/账户/慢特病' WHERE id=32;
UPDATE sys_menu SET parent_id=301, sort_order=1, menu_name='跨省异地就医备案'     WHERE id=6;
-- 结算清算
UPDATE sys_menu SET parent_id=310, sort_order=1, menu_name='医保结算清单'         WHERE id=150;
UPDATE sys_menu SET parent_id=310, sort_order=2, menu_name='结算单据'             WHERE id=23;
UPDATE sys_menu SET parent_id=310, sort_order=3, menu_name='费用审核'             WHERE id=4;
UPDATE sys_menu SET parent_id=310, sort_order=4, menu_name='报盘与接口台账'       WHERE id=24;
UPDATE sys_menu SET parent_id=311, sort_order=1, menu_name='结算对账'             WHERE id=7;
UPDATE sys_menu SET parent_id=312, sort_order=1, menu_name='零星报销（手工报销）' WHERE id=11;
UPDATE sys_menu SET parent_id=313, sort_order=1, menu_name='门诊窗口结算'         WHERE id=21;
UPDATE sys_menu SET parent_id=313, sort_order=2, menu_name='住院窗口结算'         WHERE id=22;
-- 定点与目录
UPDATE sys_menu SET parent_id=320, sort_order=1, menu_name='定点协议管理'         WHERE id=10;
UPDATE sys_menu SET parent_id=321, sort_order=1, menu_name='医保目录与对照'       WHERE id=5;
UPDATE sys_menu SET parent_id=321, sort_order=2, menu_name='目录分表'             WHERE id=151;
-- 基金财务
UPDATE sys_menu SET parent_id=330, sort_order=1, menu_name='月度结算管理'         WHERE id=25;
UPDATE sys_menu SET parent_id=330, sort_order=2, menu_name='日拨付管理'           WHERE id=26;
-- 基金监管（沿用 210-215）
UPDATE sys_menu SET parent_id=210, sort_order=1, menu_name='监管工作台'           WHERE id=131;
UPDATE sys_menu SET parent_id=210, sort_order=2, menu_name='举报投诉与奖励'       WHERE id=140;
UPDATE sys_menu SET parent_id=211, sort_order=1, menu_name='规则配置'             WHERE id=132;
UPDATE sys_menu SET parent_id=211, sort_order=2, menu_name='知识库'               WHERE id=136;
UPDATE sys_menu SET parent_id=212, sort_order=1, menu_name='疑点稽核'             WHERE id=133;
UPDATE sys_menu SET parent_id=212, sort_order=2, menu_name='飞检任务'             WHERE id=134;
UPDATE sys_menu SET parent_id=212, sort_order=3, menu_name='违规追回'             WHERE id=135;
UPDATE sys_menu SET parent_id=213, sort_order=1, menu_name='事前提醒与事中审核'   WHERE id=139;
UPDATE sys_menu SET parent_id=213, sort_order=2, menu_name='反欺诈模型'           WHERE id=138;
UPDATE sys_menu SET parent_id=213, sort_order=3, menu_name='DRG/DIP支付监管'      WHERE id=141;
UPDATE sys_menu SET parent_id=214, sort_order=1, menu_name='结算清单质控'         WHERE id=144;
UPDATE sys_menu SET parent_id=214, sort_order=2, menu_name='药品追溯码监管'       WHERE id=145;
UPDATE sys_menu SET parent_id=214, sort_order=3, menu_name='双随机检查'           WHERE id=142;
UPDATE sys_menu SET parent_id=214, sort_order=4, menu_name='自查自纠'             WHERE id=143;
UPDATE sys_menu SET parent_id=215, sort_order=1, menu_name='信用管理'             WHERE id=137;
-- 系统管理（沿用 220-223）
UPDATE sys_menu SET parent_id=220, sort_order=1, menu_name='用户管理'             WHERE id=91;
UPDATE sys_menu SET parent_id=220, sort_order=2, menu_name='角色管理'             WHERE id=92;
UPDATE sys_menu SET parent_id=220, sort_order=3, menu_name='菜单管理'             WHERE id=93;
UPDATE sys_menu SET parent_id=221, sort_order=1, menu_name='岗位管理'             WHERE id=94;
UPDATE sys_menu SET parent_id=221, sort_order=2, menu_name='科室管理'             WHERE id=96;
UPDATE sys_menu SET parent_id=221, sort_order=3, menu_name='员工管理'             WHERE id=97;
UPDATE sys_menu SET parent_id=222, sort_order=1, menu_name='字典管理'             WHERE id=95;
UPDATE sys_menu SET parent_id=223, sort_order=1, menu_name='操作日志'             WHERE id=153;
UPDATE sys_menu SET parent_id=223, sort_order=2, menu_name='待办中心'             WHERE id=154;

-- 4) 仅停用经办侧旧二级分组（200-206 的子页面已全部迁走）
UPDATE sys_menu SET status=0, is_visible=0 WHERE id IN (200,201,202,203,204,206);

-- 5) 角色授权：只补新加的顶级/分组（原页面授权保留）
--    admin：全部新节点
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(1132,1,1004),(1133,1,1000),(1134,1,1001),(1135,1,1002),
(1136,1,400),(1137,1,300),(1138,1,301),(1139,1,310),(1140,1,311),(1141,1,312),(1142,1,313),
(1143,1,320),(1144,1,321),(1145,1,330);

--    经办员：业务域，不含费用审核、监管、系统管理、机构端演示
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(1156,2,1004),(1157,2,1000),(1158,2,1001),(1159,2,1002),
(1160,2,400),(1161,2,300),(1162,2,301),(1163,2,310),(1164,2,311),(1165,2,312),
(1166,2,320),(1167,2,321),(1168,2,330);

--    经办员不再持有 4 个机构端演示页
DELETE FROM sys_role_menu WHERE role_id=2 AND menu_id IN (21,22);

--    审核员：结算审核 + 监管全域（210-215 授权原本就在，仅补 310）
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(1169,3,310);

-- 6) 清理早期试验写入的空授权（指向不存在的 340-353）
DELETE FROM sys_role_menu WHERE menu_id BETWEEN 340 AND 353;

-- =====================================================================
-- 菜单 v3：清理错位菜单（与 scripts/menu_v3_cleanup.sql 一致，幂等）
-- 判定原则：菜单只对应经办机构对外的一次业务动作；
--           院内作业页（门诊/住院窗口结算、库存盘点）不再挂到局端菜单。
-- =====================================================================

-- 1) 停用院内作业页
UPDATE sys_menu SET status=0, is_visible=0 WHERE id IN (21,22);
DELETE rm FROM sys_role_menu rm WHERE rm.menu_id IN (21,22);

-- 2) 「机构端演示」分组清空后停用
UPDATE sys_menu SET status=0, is_visible=0 WHERE id=313;
DELETE rm FROM sys_role_menu rm WHERE rm.menu_id=313;

-- 4) 术语对齐：局端叫内设机构和人员
UPDATE sys_menu SET menu_name='内设机构' WHERE id=96;
UPDATE sys_menu SET menu_name='人员档案' WHERE id=97;

-- 5) 进销存监测补审核员授权（id 无自增，显式指定）
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id)
SELECT 1170, r.id, 33 FROM sys_role r WHERE r.role_code='MSS_AUDITOR' AND r.status=1;

-- 6) 性别字典：与 HIS 主系统同一口径（1-男 2-女 9-未知）
INSERT INTO sys_dict_type (id,dict_type,dict_name,status,dict_source,remark)
SELECT 15,'sys_gender','性别',1,1,'与 HIS 统一：1-男 2-女 9-未知' FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type t WHERE t.dict_type='sys_gender');
INSERT INTO sys_dict_data (id,dict_type,dict_label,dict_value,dict_sort,is_default,status,dict_source)
SELECT 5336,'sys_gender','男','1',1,1,1,1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='sys_gender' AND d.dict_value='1');
INSERT INTO sys_dict_data (id,dict_type,dict_label,dict_value,dict_sort,is_default,status,dict_source)
SELECT 5337,'sys_gender','女','2',2,0,1,1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='sys_gender' AND d.dict_value='2');
INSERT INTO sys_dict_data (id,dict_type,dict_label,dict_value,dict_sort,is_default,status,dict_source)
SELECT 5338,'sys_gender','未知','9',3,0,1,1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='sys_gender' AND d.dict_value='9');

-- =====================================================================
-- 菜单 v4：三大业务域收敛（与 scripts/menu_v4_domain_merge.sql 一致，幂等）
-- 门户 / 医保结算经办 / 医保基金监管 + 系统管理独立；参保、定点目录、财务并入经办
-- =====================================================================

-- 1) 顶级域：定名、排序、启用
UPDATE sys_menu SET menu_name='门户',         sort_order=5,  status=1, is_visible=1 WHERE id=1004;
UPDATE sys_menu SET menu_name='医保结算经办', sort_order=10, status=1, is_visible=1, menu_type=1, permission=NULL WHERE id=2;
UPDATE sys_menu SET menu_name='医保基金监管', sort_order=20, status=1, is_visible=1 WHERE id=13;
UPDATE sys_menu SET menu_name='系统管理',     sort_order=90, status=1, is_visible=1 WHERE id=9;

-- 2) 门户直属页面：去掉 400 中间分组，工作台 / 统计报表直接挂门户
UPDATE sys_menu SET parent_id=1004, sort_order=1, menu_name='工作台'   WHERE id=1;
UPDATE sys_menu SET parent_id=1004, sort_order=2, menu_name='统计报表' WHERE id=8;

-- 3) 经办(2) 二级分组：改挂经办顶级，按业务流排序
UPDATE sys_menu SET parent_id=2, sort_order=1, menu_name='参保与账户' WHERE id=300;
UPDATE sys_menu SET parent_id=2, sort_order=2, menu_name='待遇与备案' WHERE id=301;
UPDATE sys_menu SET parent_id=2, sort_order=3, menu_name='审核与结算' WHERE id=310;
UPDATE sys_menu SET parent_id=2, sort_order=4, menu_name='清算与对账' WHERE id=311;
UPDATE sys_menu SET parent_id=2, sort_order=5, menu_name='个人报销'   WHERE id=312;
UPDATE sys_menu SET parent_id=2, sort_order=6, menu_name='定点与目录' WHERE id=320;
UPDATE sys_menu SET parent_id=2, sort_order=7, menu_name='结算与拨付' WHERE id=330;

-- 4) 页面归位：目录两条从 321 并入 320
UPDATE sys_menu SET parent_id=320, sort_order=1, menu_name='定点协议管理'   WHERE id=10;
UPDATE sys_menu SET parent_id=320, sort_order=2, menu_name='医保目录与对照' WHERE id=5;
UPDATE sys_menu SET parent_id=320, sort_order=3, menu_name='目录分表'       WHERE id=151;

-- 5) 停用撤销的旧顶级、被合并分组与门户中间分组
UPDATE sys_menu SET status=0, is_visible=0 WHERE id IN (1000,1001,1002,321,400);

-- 6) 授权清理：撤销旧顶级、被合并分组与门户中间分组的角色授权
DELETE FROM sys_role_menu WHERE menu_id IN (1000,1001,1002,321,400);

-- 7) 授权兜底：经办顶级与分组按角色补齐
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(1180,1,2),(1181,1,300),(1182,1,301),(1183,1,310),(1184,1,311),(1185,1,312),(1186,1,320),(1187,1,330);
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(1188,2,2),(1189,2,300),(1190,2,301),(1191,2,310),(1192,2,311),(1193,2,312),(1194,2,320),(1195,2,330);
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(1196,3,2),(1197,3,310);

-- =====================================================================
-- 菜单 v5：监管工单统一入口（与 scripts/menu_v5_workorder.sql 一致，幂等）
-- =====================================================================
INSERT IGNORE INTO sys_menu (id, menu_name, parent_id, sort_order, menu_type, path, component, menu_key, icon, permission) VALUES
(146, '监管工单', 212, 1, 2, '/supervise/workorder', 'supervise/WorkorderView', 'supervise.workorder', 'Tickets', 'supervise:workorder:list');
UPDATE sys_menu SET sort_order=2 WHERE id=133;
UPDATE sys_menu SET sort_order=3 WHERE id=134;
UPDATE sys_menu SET sort_order=4 WHERE id=135;
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(1198,1,146),
(1199,3,146);

-- =====================================================================
-- 菜单 v6：规则中心（与 scripts/menu_v6_rule_center.sql 一致，幂等）
-- =====================================================================
INSERT IGNORE INTO sys_menu (id, menu_name, parent_id, sort_order, menu_type, path, component, menu_key, icon, permission) VALUES
(147, '规则中心', 211, 1, 2, '/supervise/rule-center', 'supervise/RuleCenterView', 'supervise.rule.center', 'SetUp', 'supervise:rulecenter:list');
UPDATE sys_menu SET sort_order=2 WHERE id=132;
UPDATE sys_menu SET sort_order=3 WHERE id=136;
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(1200,1,147),
(1201,3,147);

-- =====================================================================
-- 异地就医备案 P0：备案原因/状态字典 + 全国行政区划铺底
-- 与 scripts/filing_p0_upgrade.sql 一致，幂等
-- =====================================================================
INSERT INTO sys_dict_type (id, dict_type, dict_name, status, dict_source, remark)
SELECT 16,'mis_filing_reason','异地备案原因',1,1,'按国家医保异地就医备案口径' FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type t WHERE t.dict_type='mis_filing_reason');
INSERT INTO sys_dict_type (id, dict_type, dict_name, status, dict_source, remark)
SELECT 17,'mis_filing_status','异地备案状态',1,1,'0-审核中 1-已备案 2-已失效 3-已撤销 4-已驳回' FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type t WHERE t.dict_type='mis_filing_status');

INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, dict_source)
SELECT 5341,'mis_filing_reason','异地安置退休人员','1',1,0,1,1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_reason' AND d.dict_value='1');
INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, dict_source)
SELECT 5342,'mis_filing_reason','异地长期居住人员','2',2,0,1,1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_reason' AND d.dict_value='2');
INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, dict_source)
SELECT 5343,'mis_filing_reason','常驻异地工作人员','3',3,0,1,1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_reason' AND d.dict_value='3');
INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, dict_source)
SELECT 5344,'mis_filing_reason','异地转诊人员','4',4,1,1,1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_reason' AND d.dict_value='4');
INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, dict_source)
SELECT 5345,'mis_filing_reason','异地急诊抢救人员','5',5,0,1,1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_reason' AND d.dict_value='5');
INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, dict_source)
SELECT 5346,'mis_filing_reason','其他跨省临时外出就医人员','6',6,0,1,1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_reason' AND d.dict_value='6');

INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, list_class, dict_source)
SELECT 5351,'mis_filing_status','审核中','0',1,1,1,'warning',1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_status' AND d.dict_value='0');
INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, list_class, dict_source)
SELECT 5352,'mis_filing_status','已备案','1',2,0,1,'success',1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_status' AND d.dict_value='1');
INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, list_class, dict_source)
SELECT 5353,'mis_filing_status','已失效','2',3,0,1,'info',1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_status' AND d.dict_value='2');
INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, list_class, dict_source)
SELECT 5354,'mis_filing_status','已撤销','3',4,0,1,'info',1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_status' AND d.dict_value='3');
INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, list_class, dict_source)
SELECT 5355,'mis_filing_status','已驳回','4',5,0,1,'danger',1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_status' AND d.dict_value='4');

INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 101,'110000','北京市',NULL,1,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='110000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 102,'120000','天津市',NULL,1,2,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='120000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 103,'130000','河北省',NULL,1,3,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='130000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 104,'140000','山西省',NULL,1,4,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='140000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 105,'150000','内蒙古自治区',NULL,1,5,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='150000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 106,'210000','辽宁省',NULL,1,6,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='210000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 107,'220000','吉林省',NULL,1,7,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='220000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 108,'230000','黑龙江省',NULL,1,8,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='230000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 109,'310000','上海市',NULL,1,9,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='310000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 110,'320000','江苏省',NULL,1,10,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='320000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 111,'330000','浙江省',NULL,1,11,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='330000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 112,'340000','安徽省',NULL,1,12,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='340000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 113,'350000','福建省',NULL,1,13,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='350000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 114,'360000','江西省',NULL,1,14,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='360000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 115,'370000','山东省',NULL,1,15,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='370000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 116,'410000','河南省',NULL,1,16,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='410000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 117,'420000','湖北省',NULL,1,17,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='420000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 119,'440000','广东省',NULL,1,19,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='440000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 120,'450000','广西壮族自治区',NULL,1,20,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='450000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 121,'460000','海南省',NULL,1,21,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='460000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 122,'500000','重庆市',NULL,1,22,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='500000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 123,'510000','四川省',NULL,1,23,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='510000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 124,'520000','贵州省',NULL,1,24,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='520000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 125,'530000','云南省',NULL,1,25,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='530000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 126,'540000','西藏自治区',NULL,1,26,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='540000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 127,'610000','陕西省',NULL,1,27,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='610000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 128,'620000','甘肃省',NULL,1,28,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='620000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 129,'630000','青海省',NULL,1,29,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='630000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 130,'640000','宁夏回族自治区',NULL,1,30,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='640000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 131,'650000','新疆维吾尔自治区',NULL,1,31,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='650000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 132,'710000','台湾省',NULL,1,32,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='710000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 133,'810000','香港特别行政区',NULL,1,33,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='810000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 134,'820000','澳门特别行政区',NULL,1,34,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='820000');

INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 201,'110100','北京市','110000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='110100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 202,'120100','天津市','120000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='120100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 203,'130100','石家庄市','130000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='130100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 204,'140100','太原市','140000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='140100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 205,'150100','呼和浩特市','150000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='150100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 206,'210100','沈阳市','210000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='210100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 207,'210200','大连市','210000',2,2,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='210200');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 208,'220100','长春市','220000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='220100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 209,'230100','哈尔滨市','230000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='230100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 210,'310100','上海市','310000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='310100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 211,'320100','南京市','320000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='320100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 212,'320500','苏州市','320000',2,2,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='320500');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 213,'330100','杭州市','330000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='330100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 214,'330200','宁波市','330000',2,2,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='330200');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 215,'340100','合肥市','340000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='340100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 216,'350100','福州市','350000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='350100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 217,'350200','厦门市','350000',2,2,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='350200');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 218,'360100','南昌市','360000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='360100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 219,'370100','济南市','370000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='370100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 220,'370200','青岛市','370000',2,2,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='370200');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 221,'410100','郑州市','410000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='410100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 222,'420100','武汉市','420000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='420100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 223,'440100','广州市','440000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='440100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 224,'440300','深圳市','440000',2,2,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='440300');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 225,'440400','珠海市','440000',2,3,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='440400');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 226,'450100','南宁市','450000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='450100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 227,'460100','海口市','460000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='460100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 228,'460200','三亚市','460000',2,2,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='460200');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 229,'500100','重庆市','500000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='500100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 230,'510100','成都市','510000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='510100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 231,'520100','贵阳市','520000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='520100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 232,'530100','昆明市','530000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='530100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 233,'540100','拉萨市','540000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='540100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 234,'610100','西安市','610000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='610100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 235,'620100','兰州市','620000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='620100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 236,'630100','西宁市','630000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='630100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 237,'640100','银川市','640000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='640100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 238,'650100','乌鲁木齐市','650000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='650100');

-- =====================================================================
-- 组织体系补齐 v7：10 科室 / 28 角色 / 24 人员 / 28 账号 / 角色菜单与数据权限
-- 幂等：INSERT IGNORE + 定值 UPDATE；可在既有库上重复执行
-- 初始口令统一 123456（BCrypt）
-- =====================================================================

-- 1) 科室
-- 经办科室（区县医保中心标准 10 科）
INSERT IGNORE INTO sys_department (id, dept_code, dept_name, dept_type, parent_id, sort_order, status) VALUES
(1, 'ZHK', '综合管理科', 4, 0, 1, 1),(2, 'JSJBK', '结算经办科', 1, 0, 2, 1),(3, 'SHJHK', '审核稽核科', 2, 0, 3, 1),(4, 'JJCWK', '基金财务科', 3, 0, 4, 1),(5, 'CJDJK', '参保登记科', 1, 0, 5, 1),(6, 'DYSHK', '待遇审核科', 2, 0, 6, 1),(7, 'XXTJK', '信息统计科', 4, 0, 7, 1),(8, 'YYCJK', '医药采购科', 4, 0, 8, 1),(9, 'TBGLK', '特病管理科', 2, 0, 9, 1),(10, 'CQHLK', '长期护理救助科', 1, 0, 10, 1);

-- 科室负责人（建号后回填）
UPDATE sys_department SET dept_leader_id = 101 WHERE id = 1;
UPDATE sys_department SET dept_leader_id = 107 WHERE id = 2;
UPDATE sys_department SET dept_leader_id = 115 WHERE id = 3;
UPDATE sys_department SET dept_leader_id = 110 WHERE id = 4;
UPDATE sys_department SET dept_leader_id = 103 WHERE id = 5;
UPDATE sys_department SET dept_leader_id = 105 WHERE id = 6;
UPDATE sys_department SET dept_leader_id = 116 WHERE id = 7;
UPDATE sys_department SET dept_leader_id = 119 WHERE id = 8;
UPDATE sys_department SET dept_leader_id = 120 WHERE id = 9;
UPDATE sys_department SET dept_leader_id = 121 WHERE id = 10;

-- 2) 角色
-- 角色：28 个（经办 24 + 外部 4），覆盖受理、复核、财务、监督、支撑、外部六类
-- 原 3 个角色沿用 id，仅更名与调整数据范围，避免影响已授权数据
UPDATE sys_role SET role_name = '系统管理员', data_scope = 1, sort_order = 1 WHERE role_code = 'MSS_ADMIN';
UPDATE sys_role SET role_name = '综合受理员', data_scope = 3, sort_order = 2 WHERE role_code = 'MSS_OPERATOR';
UPDATE sys_role SET role_name = '稽核员', data_scope = 3, sort_order = 3 WHERE role_code = 'MSS_AUDITOR';

INSERT IGNORE INTO sys_role (id, role_code, role_name, role_type, data_scope, sort_order, status, remark) VALUES
(1, 'MSS_ADMIN', '系统管理员', 1, 1, 1, 1, '平台账号、权限与参数维护'),(2, 'MSS_OPERATOR', '综合受理员', 1, 3, 2, 1, '前台综合柜员，受理参保、待遇、结算、报销业务'),(3, 'MSS_AUDITOR', '稽核员', 1, 3, 3, 1, '疑点核查、飞检与违规追回'),(4, 'MSS_DIRECTOR', '中心主任', 1, 1, 4, 1, '全局查看与审批'),(5, 'MSS_DEPUTY', '分管副主任', 1, 1, 5, 1, '分管业务域查看与审批'),(6, 'MSS_INSURED_CLERK', '参保登记员', 1, 3, 6, 1, '单位与个人参保登记、信息变更'),(7, 'MSS_INSURED_REVIEW', '参保复核员', 1, 3, 7, 1, '参保登记复核、账户划拨复核'),(8, 'MSS_BENEFIT_CLERK', '待遇受理员', 1, 3, 8, 1, '慢特病、异地备案、待遇资格受理'),(9, 'MSS_BENEFIT_REVIEW', '待遇复核员', 1, 3, 9, 1, '待遇核定复核、费用审核'),(10, 'MSS_SETTLE_CLERK', '结算经办员', 1, 3, 10, 1, '月度结算、清单接收与拨付发起'),(11, 'MSS_SETTLE_REVIEW', '结算复核员', 1, 3, 11, 1, '结算单复核、费用审核'),(12, 'MSS_CLAIM_CLERK', '报销受理员', 1, 3, 12, 1, '零星报销受理与录入'),(13, 'MSS_ACCOUNTANT', '基金会计', 1, 3, 13, 1, '基金账务处理与月结'),(14, 'MSS_CASHIER', '出纳', 1, 3, 14, 1, '拨付执行与银行对账'),(15, 'MSS_FUND_CHECK', '基金核算员', 1, 3, 15, 1, '基金预算、决算与运行分析'),(16, 'MSS_ENFORCER', '执法人员', 1, 3, 16, 1, '现场检查、双随机、行政处罚'),(17, 'MSS_CREDIT', '信用管理员', 1, 3, 17, 1, '定点机构信用评价与惩戒'),(18, 'MSS_DEPT_HEAD', '科室负责人', 1, 3, 18, 1, '本科室业务审批与人员管理'),(19, 'MSS_STAT', '统计员', 1, 3, 19, 1, '报表编制与运行监测'),(20, 'MSS_SECURITY', '安全管理员', 1, 1, 20, 1, '账号权限、日志审计与安全策略'),(21, 'MSS_ARCHIVIST', '档案管理员', 1, 3, 21, 1, '业务档案归集与调阅'),(22, 'MSS_PRICE_CLERK', '集采经办员', 1, 3, 22, 1, '药品耗材集采、目录与价格管理'),(23, 'MSS_SPECIAL_CLERK', '特病经办员', 1, 3, 23, 1, '门诊慢特病认定与待遇管理'),(24, 'MSS_CARE_CLERK', '长护经办员', 1, 3, 24, 1, '长期护理保险与医疗救助经办'),(25, 'MSS_HOSPITAL', '定点医院', 1, 5, 25, 1, '外部用户：定点医疗机构'),(26, 'MSS_PHARMACY', '定点药店', 1, 5, 26, 1, '外部用户：定点零售药店'),(27, 'MSS_EMPLOYER', '参保单位', 1, 5, 27, 1, '外部用户：参保单位经办人'),(28, 'MSS_PERSON', '参保人', 1, 5, 28, 1, '外部用户：参保个人');

-- 3) 人员
-- 经办人员（24 人；1-3 为原有账号，101 起按科室补齐）
INSERT IGNORE INTO sys_employee (id, emp_code, emp_name, emp_type, gender, hire_date, phone, dept_id, dept_name, title, position, status) VALUES
(1, 'ADMIN001', '系统管理员', 3, 1, '2026-01-01', '13800000001', 1, '综合管理科', NULL, '平台管理员', 1),(2, 'YB001', '结算经办员', 1, 2, '2026-01-01', '13800000002', 2, '结算经办科', '初级', '结算经办', 1),(3, 'YB002', '审核稽核员', 2, 1, '2026-01-01', '13800000003', 3, '审核稽核科', '中级', '审核稽核', 1),(101, 'ZR001', '王建国', 3, 1, '2022-03-01', '13973000101', 1, '综合管理科', '正高级', '中心主任', 1),(102, 'ZR002', '李慧敏', 3, 2, '2022-03-01', '13973000102', 1, '综合管理科', '副高级', '分管副主任', 1),(103, 'CJ001', '张晨曦', 1, 2, '2022-03-01', '13973000103', 5, '参保登记科', '中级', '参保登记', 1),(104, 'CJ002', '陈立群', 2, 1, '2022-03-01', '13973000104', 5, '参保登记科', '中级', '参保复核', 1),(105, 'DY001', '刘雅婷', 1, 2, '2022-03-01', '13973000105', 6, '待遇审核科', '中级', '待遇受理', 1),(106, 'DY002', '赵国强', 2, 1, '2022-03-01', '13973000106', 6, '待遇审核科', '副高级', '待遇复核', 1),(107, 'JS001', '周文博', 1, 1, '2022-03-01', '13973000107', 2, '结算经办科', '中级', '结算经办', 1),(108, 'JS002', '孙丽娟', 2, 2, '2022-03-01', '13973000108', 2, '结算经办科', '副高级', '结算复核', 1),(109, 'BX001', '吴海涛', 1, 1, '2022-03-01', '13973000109', 2, '结算经办科', '中级', '报销受理', 1),(110, 'CW001', '郑美玲', 1, 2, '2022-03-01', '13973000110', 4, '基金财务科', '中级', '基金会计', 1),(111, 'CW002', '冯志远', 1, 1, '2022-03-01', '13973000111', 4, '基金财务科', '初级', '出纳', 1),(112, 'CW003', '蒋秋兰', 2, 2, '2022-03-01', '13973000112', 4, '基金财务科', '中级', '基金核算', 1),(113, 'JH001', '韩雪松', 2, 1, '2022-03-01', '13973000113', 3, '审核稽核科', '副高级', '执法检查', 1),(114, 'JH002', '曹静怡', 2, 2, '2022-03-01', '13973000114', 3, '审核稽核科', '中级', '信用管理', 1),(115, 'KZ001', '沈国华', 2, 1, '2022-03-01', '13973000115', 3, '审核稽核科', '正高级', '科长', 1),(116, 'TJ001', '谢婉如', 1, 2, '2022-03-01', '13973000116', 7, '信息统计科', '中级', '统计分析', 1),(117, 'TJ002', '罗建军', 3, 1, '2022-03-01', '13973000117', 7, '信息统计科', '中级', '安全管理员', 1),(118, 'TJ003', '唐雨薇', 4, 2, '2022-03-01', '13973000118', 7, '信息统计科', '初级', '档案管理', 1),(119, 'CG001', '邓伟民', 1, 1, '2022-03-01', '13973000119', 8, '医药采购科', '中级', '集采经办', 1),(120, 'TB001', '许芳菲', 1, 2, '2022-03-01', '13973000120', 9, '特病管理科', '中级', '特病经办', 1),(121, 'HL001', '何俊杰', 1, 1, '2022-03-01', '13973000121', 10, '长期护理救助科', '中级', '长护经办', 1),(201, 'HOSP001', '长沙市第一医院', 4, 3, '2022-03-01', '13973000201', 1, '综合管理科', '', '定点医院经办', 1),(202, 'PHAR001', '益丰大药房连锁', 4, 3, '2022-03-01', '13973000202', 1, '综合管理科', '', '定点药店经办', 1),(203, 'UNIT001', '长沙中联重科股份公司', 4, 3, '2022-03-01', '13973000203', 1, '综合管理科', '', '参保单位经办', 1),(204, 'PERS001', '张伟', 4, 1, '2022-03-01', '13973000204', 1, '综合管理科', '', '参保个人', 1);

-- 4) 账号
-- 登录账号（28 个）：内部 24 + 外部 4；初始口令统一 123456（BCrypt）
-- 内部账号用户名取工号小写，与人员档案一一对应
INSERT IGNORE INTO sys_user (id, user_name, password, real_name, emp_id, user_type, status, remark) VALUES
(101, 'zr001', '$2a$10$Kx5r41o//dFDUPonD2/sWOMEDaK80sQxhcOAYyGHL614I2Il24lq.', '王建国', 101, 1, 1, '综合管理科·中心主任'),(102, 'zr002', '$2a$10$Tu5wJRaHxDlNml5S1Ba6M.dChVZose283C2Hz9zchfUMB9Oajhpum', '李慧敏', 102, 1, 1, '综合管理科·分管副主任'),(103, 'cj001', '$2a$10$m3IA0s0yuXqUVxBGvGu8X.HbzZyqAusZrzjKFZNWWICDUkiO6u67O', '张晨曦', 103, 1, 1, '参保登记科·参保登记'),(104, 'cj002', '$2a$10$3D9gUqR7aw2fJqb0gD7X7ewCNAkh.lOP3Ezt42KRy.l.DFAS46FTS', '陈立群', 104, 1, 1, '参保登记科·参保复核'),(105, 'dy001', '$2a$10$Ag2ZpJluPm.yLJ3DNMX3F.fMPMIGdCYAYdTz7xnt9zKW3ZuuCwm5q', '刘雅婷', 105, 1, 1, '待遇审核科·待遇受理'),(106, 'dy002', '$2a$10$2F9S7YdnxMyKwXl7NRiTNeF0vjNsDEktFIaFW6boZRNTWBDyjjz4.', '赵国强', 106, 1, 1, '待遇审核科·待遇复核'),(107, 'js001', '$2a$10$Kx5r41o//dFDUPonD2/sWOMEDaK80sQxhcOAYyGHL614I2Il24lq.', '周文博', 107, 1, 1, '结算经办科·结算经办'),(108, 'js002', '$2a$10$Tu5wJRaHxDlNml5S1Ba6M.dChVZose283C2Hz9zchfUMB9Oajhpum', '孙丽娟', 108, 1, 1, '结算经办科·结算复核'),(109, 'bx001', '$2a$10$m3IA0s0yuXqUVxBGvGu8X.HbzZyqAusZrzjKFZNWWICDUkiO6u67O', '吴海涛', 109, 1, 1, '结算经办科·报销受理'),(110, 'cw001', '$2a$10$3D9gUqR7aw2fJqb0gD7X7ewCNAkh.lOP3Ezt42KRy.l.DFAS46FTS', '郑美玲', 110, 1, 1, '基金财务科·基金会计'),(111, 'cw002', '$2a$10$Ag2ZpJluPm.yLJ3DNMX3F.fMPMIGdCYAYdTz7xnt9zKW3ZuuCwm5q', '冯志远', 111, 1, 1, '基金财务科·出纳'),(112, 'cw003', '$2a$10$2F9S7YdnxMyKwXl7NRiTNeF0vjNsDEktFIaFW6boZRNTWBDyjjz4.', '蒋秋兰', 112, 1, 1, '基金财务科·基金核算'),(113, 'jh001', '$2a$10$Kx5r41o//dFDUPonD2/sWOMEDaK80sQxhcOAYyGHL614I2Il24lq.', '韩雪松', 113, 1, 1, '审核稽核科·执法检查'),(114, 'jh002', '$2a$10$Tu5wJRaHxDlNml5S1Ba6M.dChVZose283C2Hz9zchfUMB9Oajhpum', '曹静怡', 114, 1, 1, '审核稽核科·信用管理'),(115, 'kz001', '$2a$10$m3IA0s0yuXqUVxBGvGu8X.HbzZyqAusZrzjKFZNWWICDUkiO6u67O', '沈国华', 115, 1, 1, '审核稽核科·科长'),(116, 'tj001', '$2a$10$3D9gUqR7aw2fJqb0gD7X7ewCNAkh.lOP3Ezt42KRy.l.DFAS46FTS', '谢婉如', 116, 1, 1, '信息统计科·统计分析'),(117, 'tj002', '$2a$10$Ag2ZpJluPm.yLJ3DNMX3F.fMPMIGdCYAYdTz7xnt9zKW3ZuuCwm5q', '罗建军', 117, 1, 1, '信息统计科·安全管理员'),(118, 'tj003', '$2a$10$2F9S7YdnxMyKwXl7NRiTNeF0vjNsDEktFIaFW6boZRNTWBDyjjz4.', '唐雨薇', 118, 1, 1, '信息统计科·档案管理'),(119, 'cg001', '$2a$10$Kx5r41o//dFDUPonD2/sWOMEDaK80sQxhcOAYyGHL614I2Il24lq.', '邓伟民', 119, 1, 1, '医药采购科·集采经办'),(120, 'tb001', '$2a$10$Tu5wJRaHxDlNml5S1Ba6M.dChVZose283C2Hz9zchfUMB9Oajhpum', '许芳菲', 120, 1, 1, '特病管理科·特病经办'),(121, 'hl001', '$2a$10$m3IA0s0yuXqUVxBGvGu8X.HbzZyqAusZrzjKFZNWWICDUkiO6u67O', '何俊杰', 121, 1, 1, '长期护理救助科·长护经办'),(201, 'hosp001', '$2a$10$3D9gUqR7aw2fJqb0gD7X7ewCNAkh.lOP3Ezt42KRy.l.DFAS46FTS', '长沙市第一医院', 201, 2, 1, '外部用户·定点医院经办'),(202, 'phar001', '$2a$10$Ag2ZpJluPm.yLJ3DNMX3F.fMPMIGdCYAYdTz7xnt9zKW3ZuuCwm5q', '益丰大药房连锁', 202, 2, 1, '外部用户·定点药店经办'),(203, 'unit001', '$2a$10$2F9S7YdnxMyKwXl7NRiTNeF0vjNsDEktFIaFW6boZRNTWBDyjjz4.', '长沙中联重科股份公司', 203, 2, 1, '外部用户·参保单位经办'),(204, 'pers001', '$2a$10$Kx5r41o//dFDUPonD2/sWOMEDaK80sQxhcOAYyGHL614I2Il24lq.', '张伟', 204, 2, 1, '外部用户·参保个人'),(122, 'admin001', '$2a$10$Tu5wJRaHxDlNml5S1Ba6M.dChVZose283C2Hz9zchfUMB9Oajhpum', '系统管理员', 1, 1, 1, '综合管理科·平台管理员'),(123, 'yb001', '$2a$10$m3IA0s0yuXqUVxBGvGu8X.HbzZyqAusZrzjKFZNWWICDUkiO6u67O', '结算经办员', 2, 1, 1, '结算经办科·结算经办'),(124, 'yb002', '$2a$10$3D9gUqR7aw2fJqb0gD7X7ewCNAkh.lOP3Ezt42KRy.l.DFAS46FTS', '审核稽核员', 3, 1, 1, '审核稽核科·审核稽核');

-- 5) 用户角色
-- 用户角色（内部一人一岗，外部一人一角色）
INSERT IGNORE INTO sys_user_role (id, user_id, role_id) VALUES
(101, 101, 4),(102, 102, 5),(103, 103, 6),(104, 104, 7),(105, 105, 8),(106, 106, 9),(107, 107, 10),(108, 108, 11),(109, 109, 12),(110, 110, 13),(111, 111, 14),(112, 112, 15),(113, 113, 16),(114, 114, 17),(115, 115, 18),(116, 116, 19),(117, 117, 20),(118, 118, 21),(119, 119, 22),(120, 120, 23),(121, 121, 24),(201, 201, 25),(202, 202, 26),(203, 203, 27),(204, 204, 28),(122, 122, 1),(123, 123, 2),(124, 124, 3);

-- 6) 员工岗位
-- 员工岗位（角色 × 科室，每人一条主岗位）
INSERT IGNORE INTO sys_employee_post (id, employee_id, role_id, dept_id, is_primary, effective_date) VALUES
(1, 1, 1, 1, 1, '2026-01-01'),(2, 2, 2, 2, 1, '2026-01-01'),(3, 3, 3, 3, 1, '2026-01-01'),(101, 101, 4, 1, 1, '2022-03-01'),(102, 102, 5, 1, 1, '2022-03-01'),(103, 103, 6, 5, 1, '2022-03-01'),(104, 104, 7, 5, 1, '2022-03-01'),(105, 105, 8, 6, 1, '2022-03-01'),(106, 106, 9, 6, 1, '2022-03-01'),(107, 107, 10, 2, 1, '2022-03-01'),(108, 108, 11, 2, 1, '2022-03-01'),(109, 109, 12, 2, 1, '2022-03-01'),(110, 110, 13, 4, 1, '2022-03-01'),(111, 111, 14, 4, 1, '2022-03-01'),(112, 112, 15, 4, 1, '2022-03-01'),(113, 113, 16, 3, 1, '2022-03-01'),(114, 114, 17, 3, 1, '2022-03-01'),(115, 115, 18, 3, 1, '2022-03-01'),(116, 116, 19, 7, 1, '2022-03-01'),(117, 117, 20, 7, 1, '2022-03-01'),(118, 118, 21, 7, 1, '2022-03-01'),(119, 119, 22, 8, 1, '2022-03-01'),(120, 120, 23, 9, 1, '2022-03-01'),(121, 121, 24, 10, 1, '2022-03-01'),(201, 201, 25, 1, 1, '2022-03-01'),(202, 202, 26, 1, 1, '2022-03-01'),(203, 203, 27, 1, 1, '2022-03-01'),(204, 204, 28, 1, 1, '2022-03-01');

-- 7) 数据权限
-- 角色数据权限（与 sys_role.data_scope 同口径；指定机构的角色再填 scope_values）
INSERT IGNORE INTO sys_role_data_scope (id, role_id, scope_type, scope_values) VALUES
(101, 1, '1', NULL),(102, 2, '3', NULL),(103, 3, '3', NULL),(104, 4, '1', NULL),(105, 5, '1', NULL),(106, 6, '3', NULL),(107, 7, '3', NULL),(108, 8, '3', NULL),(109, 9, '3', NULL),(110, 10, '3', NULL),(111, 11, '3', NULL),(112, 12, '3', NULL),(113, 13, '3', NULL),(114, 14, '3', NULL),(115, 15, '3', NULL),(116, 16, '3', NULL),(117, 17, '3', NULL),(118, 18, '3', NULL),(119, 19, '3', NULL),(120, 20, '1', NULL),(121, 21, '3', NULL),(122, 22, '3', NULL),(123, 23, '3', NULL),(124, 24, '3', NULL),(125, 25, '5', NULL),(126, 26, '5', NULL),(127, 27, '5', NULL),(128, 28, '5', NULL);

-- 8) 角色菜单授权
-- 角色 1 系统管理员
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2001, 1, 1),(2002, 1, 2),(2003, 1, 4),(2004, 1, 5),(2005, 1, 6),(2006, 1, 7),(2007, 1, 8),(2008, 1, 9),(2009, 1, 10),(2010, 1, 11),(2011, 1, 13),(2012, 1, 23),(2013, 1, 24),(2014, 1, 25),(2015, 1, 26),(2016, 1, 31),(2017, 1, 32),(2018, 1, 91),(2019, 1, 92),(2020, 1, 93),(2021, 1, 94),(2022, 1, 95),(2023, 1, 96),(2024, 1, 97),(2025, 1, 101),(2026, 1, 102),(2027, 1, 103),(2028, 1, 104),(2029, 1, 105),(2030, 1, 106),(2031, 1, 107),(2032, 1, 108),(2033, 1, 109),(2034, 1, 110),(2035, 1, 111),(2036, 1, 112),(2037, 1, 131),(2038, 1, 132),(2039, 1, 133),(2040, 1, 134),(2041, 1, 135),(2042, 1, 136),(2043, 1, 137),(2044, 1, 138),(2045, 1, 139),(2046, 1, 140),(2047, 1, 141),(2048, 1, 142),(2049, 1, 143),(2050, 1, 144),(2051, 1, 145),(2052, 1, 146),(2053, 1, 147),(2054, 1, 150),(2055, 1, 151),(2056, 1, 153),(2057, 1, 154),(2058, 1, 210),(2059, 1, 211),(2060, 1, 212),(2061, 1, 213),(2062, 1, 214),(2063, 1, 215),(2064, 1, 220),(2065, 1, 221),(2066, 1, 222),(2067, 1, 223),(2068, 1, 300),(2069, 1, 301),(2070, 1, 310),(2071, 1, 311),(2072, 1, 312),(2073, 1, 320),(2074, 1, 330),(2075, 1, 1004);

-- 角色 2 综合受理员
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2076, 2, 1),(2077, 2, 2),(2078, 2, 6),(2079, 2, 7),(2080, 2, 8),(2081, 2, 11),(2082, 2, 23),(2083, 2, 24),(2084, 2, 31),(2085, 2, 32),(2086, 2, 150),(2087, 2, 300),(2088, 2, 301),(2089, 2, 310),(2090, 2, 311),(2091, 2, 312),(2092, 2, 1004);

-- 角色 3 稽核员
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2093, 3, 1),(2094, 3, 2),(2095, 3, 7),(2096, 3, 8),(2097, 3, 13),(2098, 3, 23),(2099, 3, 131),(2100, 3, 132),(2101, 3, 133),(2102, 3, 134),(2103, 3, 135),(2104, 3, 136),(2105, 3, 137),(2106, 3, 138),(2107, 3, 139),(2108, 3, 140),(2109, 3, 141),(2110, 3, 142),(2111, 3, 143),(2112, 3, 144),(2113, 3, 145),(2114, 3, 146),(2115, 3, 147),(2116, 3, 150),(2117, 3, 210),(2118, 3, 211),(2119, 3, 212),(2120, 3, 213),(2121, 3, 214),(2122, 3, 215),(2123, 3, 310),(2124, 3, 311),(2125, 3, 1004);

-- 角色 4 中心主任
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2126, 4, 1),(2127, 4, 2),(2128, 4, 4),(2129, 4, 5),(2130, 4, 6),(2131, 4, 7),(2132, 4, 8),(2133, 4, 10),(2134, 4, 11),(2135, 4, 13),(2136, 4, 23),(2137, 4, 24),(2138, 4, 25),(2139, 4, 26),(2140, 4, 31),(2141, 4, 32),(2142, 4, 131),(2143, 4, 132),(2144, 4, 133),(2145, 4, 134),(2146, 4, 135),(2147, 4, 136),(2148, 4, 137),(2149, 4, 138),(2150, 4, 139),(2151, 4, 140),(2152, 4, 141),(2153, 4, 142),(2154, 4, 143),(2155, 4, 144),(2156, 4, 145),(2157, 4, 146),(2158, 4, 147),(2159, 4, 150),(2160, 4, 151),(2161, 4, 210),(2162, 4, 211),(2163, 4, 212),(2164, 4, 213),(2165, 4, 214),(2166, 4, 215),(2167, 4, 300),(2168, 4, 301),(2169, 4, 310),(2170, 4, 311),(2171, 4, 312),(2172, 4, 320),(2173, 4, 330),(2174, 4, 1004);

-- 角色 5 分管副主任
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2175, 5, 1),(2176, 5, 2),(2177, 5, 4),(2178, 5, 5),(2179, 5, 6),(2180, 5, 7),(2181, 5, 8),(2182, 5, 10),(2183, 5, 11),(2184, 5, 13),(2185, 5, 23),(2186, 5, 24),(2187, 5, 25),(2188, 5, 26),(2189, 5, 31),(2190, 5, 32),(2191, 5, 131),(2192, 5, 132),(2193, 5, 133),(2194, 5, 134),(2195, 5, 135),(2196, 5, 136),(2197, 5, 137),(2198, 5, 138),(2199, 5, 139),(2200, 5, 140),(2201, 5, 141),(2202, 5, 142),(2203, 5, 143),(2204, 5, 144),(2205, 5, 145),(2206, 5, 146),(2207, 5, 147),(2208, 5, 150),(2209, 5, 151),(2210, 5, 210),(2211, 5, 211),(2212, 5, 212),(2213, 5, 213),(2214, 5, 214),(2215, 5, 215),(2216, 5, 300),(2217, 5, 301),(2218, 5, 310),(2219, 5, 311),(2220, 5, 312),(2221, 5, 320),(2222, 5, 330),(2223, 5, 1004);

-- 角色 6 参保登记员
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2224, 6, 1),(2225, 6, 2),(2226, 6, 31),(2227, 6, 32),(2228, 6, 300),(2229, 6, 1004);

-- 角色 7 参保复核员
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2230, 7, 1),(2231, 7, 2),(2232, 7, 31),(2233, 7, 32),(2234, 7, 300),(2235, 7, 1004);

-- 角色 8 待遇受理员
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2236, 8, 1),(2237, 8, 2),(2238, 8, 4),(2239, 8, 6),(2240, 8, 32),(2241, 8, 300),(2242, 8, 301),(2243, 8, 310),(2244, 8, 1004);

-- 角色 9 待遇复核员
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2245, 9, 1),(2246, 9, 2),(2247, 9, 4),(2248, 9, 6),(2249, 9, 150),(2250, 9, 301),(2251, 9, 310),(2252, 9, 1004);

-- 角色 10 结算经办员
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2253, 10, 1),(2254, 10, 2),(2255, 10, 7),(2256, 10, 23),(2257, 10, 24),(2258, 10, 25),(2259, 10, 26),(2260, 10, 150),(2261, 10, 310),(2262, 10, 311),(2263, 10, 330),(2264, 10, 1004);

-- 角色 11 结算复核员
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2265, 11, 1),(2266, 11, 2),(2267, 11, 4),(2268, 11, 7),(2269, 11, 23),(2270, 11, 24),(2271, 11, 150),(2272, 11, 310),(2273, 11, 311),(2274, 11, 1004);

-- 角色 12 报销受理员
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2275, 12, 1),(2276, 12, 2),(2277, 12, 11),(2278, 12, 150),(2279, 12, 310),(2280, 12, 312),(2281, 12, 1004);

-- 角色 13 基金会计
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2282, 13, 1),(2283, 13, 2),(2284, 13, 7),(2285, 13, 8),(2286, 13, 25),(2287, 13, 26),(2288, 13, 311),(2289, 13, 330),(2290, 13, 1004);

-- 角色 14 出纳
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2291, 14, 1),(2292, 14, 2),(2293, 14, 7),(2294, 14, 25),(2295, 14, 26),(2296, 14, 311),(2297, 14, 330),(2298, 14, 1004);

-- 角色 15 基金核算员
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2299, 15, 1),(2300, 15, 2),(2301, 15, 7),(2302, 15, 8),(2303, 15, 23),(2304, 15, 25),(2305, 15, 26),(2306, 15, 310),(2307, 15, 311),(2308, 15, 330),(2309, 15, 1004);

-- 角色 16 执法人员
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2310, 16, 1),(2311, 16, 13),(2312, 16, 131),(2313, 16, 133),(2314, 16, 134),(2315, 16, 135),(2316, 16, 142),(2317, 16, 143),(2318, 16, 144),(2319, 16, 146),(2320, 16, 210),(2321, 16, 212),(2322, 16, 214),(2323, 16, 1004);

-- 角色 17 信用管理员
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2324, 17, 1),(2325, 17, 13),(2326, 17, 131),(2327, 17, 137),(2328, 17, 140),(2329, 17, 210),(2330, 17, 215),(2331, 17, 1004);

-- 角色 18 科室负责人
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2332, 18, 1),(2333, 18, 2),(2334, 18, 4),(2335, 18, 5),(2336, 18, 6),(2337, 18, 7),(2338, 18, 8),(2339, 18, 10),(2340, 18, 11),(2341, 18, 23),(2342, 18, 24),(2343, 18, 25),(2344, 18, 26),(2345, 18, 31),(2346, 18, 32),(2347, 18, 150),(2348, 18, 151),(2349, 18, 300),(2350, 18, 301),(2351, 18, 310),(2352, 18, 311),(2353, 18, 312),(2354, 18, 320),(2355, 18, 330),(2356, 18, 1004);

-- 角色 19 统计员
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2357, 19, 1),(2358, 19, 8),(2359, 19, 13),(2360, 19, 131),(2361, 19, 210),(2362, 19, 1004);

-- 角色 20 安全管理员
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2363, 20, 1),(2364, 20, 2),(2365, 20, 4),(2366, 20, 5),(2367, 20, 6),(2368, 20, 7),(2369, 20, 8),(2370, 20, 9),(2371, 20, 10),(2372, 20, 11),(2373, 20, 13),(2374, 20, 23),(2375, 20, 24),(2376, 20, 25),(2377, 20, 26),(2378, 20, 31),(2379, 20, 32),(2380, 20, 91),(2381, 20, 92),(2382, 20, 93),(2383, 20, 94),(2384, 20, 95),(2385, 20, 96),(2386, 20, 97),(2387, 20, 101),(2388, 20, 102),(2389, 20, 103),(2390, 20, 104),(2391, 20, 105),(2392, 20, 106),(2393, 20, 107),(2394, 20, 108),(2395, 20, 109),(2396, 20, 110),(2397, 20, 111),(2398, 20, 112),(2399, 20, 131),(2400, 20, 132),(2401, 20, 133),(2402, 20, 134),(2403, 20, 135),(2404, 20, 136),(2405, 20, 137),(2406, 20, 138),(2407, 20, 139),(2408, 20, 140),(2409, 20, 141),(2410, 20, 142),(2411, 20, 143),(2412, 20, 144),(2413, 20, 145),(2414, 20, 146),(2415, 20, 147),(2416, 20, 150),(2417, 20, 151),(2418, 20, 153),(2419, 20, 154),(2420, 20, 210),(2421, 20, 211),(2422, 20, 212),(2423, 20, 213),(2424, 20, 214),(2425, 20, 215),(2426, 20, 220),(2427, 20, 221),(2428, 20, 222),(2429, 20, 223),(2430, 20, 300),(2431, 20, 301),(2432, 20, 310),(2433, 20, 311),(2434, 20, 312),(2435, 20, 320),(2436, 20, 330),(2437, 20, 1004);

-- 角色 21 档案管理员
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2438, 21, 1),(2439, 21, 2),(2440, 21, 9),(2441, 21, 150),(2442, 21, 153),(2443, 21, 223),(2444, 21, 310),(2445, 21, 1004);

-- 角色 22 集采经办员
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2446, 22, 1),(2447, 22, 2),(2448, 22, 5),(2449, 22, 10),(2450, 22, 151),(2451, 22, 320),(2452, 22, 1004);

-- 角色 23 特病经办员
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2453, 23, 1),(2454, 23, 2),(2455, 23, 4),(2456, 23, 6),(2457, 23, 32),(2458, 23, 300),(2459, 23, 301),(2460, 23, 310),(2461, 23, 1004);

-- 角色 24 长护经办员
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2462, 24, 1),(2463, 24, 2),(2464, 24, 11),(2465, 24, 32),(2466, 24, 150),(2467, 24, 300),(2468, 24, 310),(2469, 24, 312),(2470, 24, 1004);

-- 角色 25 定点医院
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2471, 25, 1),(2472, 25, 1004);

-- 角色 26 定点药店
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2473, 26, 1),(2474, 26, 1004);

-- 角色 27 参保单位
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2475, 27, 1),(2476, 27, 1004);

-- 角色 28 参保人
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(2477, 28, 1),(2478, 28, 1004);
