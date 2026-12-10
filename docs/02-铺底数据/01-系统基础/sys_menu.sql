-- =====================================================================
-- 铺底数据 · 01-系统基础
-- 表：sys_menu  菜单
-- 语句：INSERT 8 / UPDATE 85 / DELETE 0；插入约 92 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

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
(205, '进销存', 2, 5, 1, 'settle.stock', NULL, 'group.settle.stock', 'Goods', 'stock:item:list'),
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
(33, '药品耗材进销存', 205, 33, 2, '/stock', 'stock/StockView', 'stock.manage', 'Goods', 'stock:item:list'),
(152, '库存盘点', 205, 52, 2, '/stock/check', 'stock/StockCheckView', 'stock.check', 'Files', 'stock:check:list'),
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

UPDATE sys_menu SET parent_id=313, sort_order=3, menu_name='药品耗材进销存'       WHERE id=33;

UPDATE sys_menu SET parent_id=313, sort_order=4, menu_name='库存盘点'             WHERE id=152;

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
UPDATE sys_menu SET status=0, is_visible=0 WHERE id IN (200,201,202,203,204,205,206);

-- =====================================================================
-- 菜单 v3：清理错位菜单（与 scripts/menu_v3_cleanup.sql 一致，幂等）
-- 判定原则：菜单只对应经办机构对外的一次业务动作；
--           院内作业页（门诊/住院窗口结算、库存盘点）不再挂到局端菜单。
-- =====================================================================

-- 1) 停用院内作业页
UPDATE sys_menu SET status=0, is_visible=0 WHERE id IN (21,22,152);

-- 2) 「机构端演示」分组清空后停用
UPDATE sys_menu SET status=0, is_visible=0 WHERE id=313;

-- 3) 进销存移入专项监管，口径改为「上传数据监测」
UPDATE sys_menu SET parent_id=214, menu_name='药品耗材进销存监测', path='/supervise/stock',
       component='stock/StockView', menu_key='supervise.stock', icon='Box', sort_order=5,
       remark='定点机构进销存上传数据比对（上传完整性、进销存与结算量差异）'
 WHERE id=33 AND menu_key='stock.manage';

-- 4) 术语对齐：局端叫内设机构和人员
UPDATE sys_menu SET menu_name='内设机构' WHERE id=96;

UPDATE sys_menu SET menu_name='人员档案' WHERE id=97;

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

-- =====================================================================
-- 菜单 v5：监管工单统一入口（与 scripts/menu_v5_workorder.sql 一致，幂等）
-- =====================================================================
INSERT IGNORE INTO sys_menu (id, menu_name, parent_id, sort_order, menu_type, path, component, menu_key, icon, permission) VALUES
(146, '监管工单', 212, 1, 2, '/supervise/workorder', 'supervise/WorkorderView', 'supervise.workorder', 'Tickets', 'supervise:workorder:list');

UPDATE sys_menu SET sort_order=2 WHERE id=133;

UPDATE sys_menu SET sort_order=3 WHERE id=134;

UPDATE sys_menu SET sort_order=4 WHERE id=135;

-- =====================================================================
-- 菜单 v6：规则中心（与 scripts/menu_v6_rule_center.sql 一致，幂等）
-- =====================================================================
INSERT IGNORE INTO sys_menu (id, menu_name, parent_id, sort_order, menu_type, path, component, menu_key, icon, permission) VALUES
(147, '规则中心', 211, 1, 2, '/supervise/rule-center', 'supervise/RuleCenterView', 'supervise.rule.center', 'SetUp', 'supervise:rulecenter:list');

UPDATE sys_menu SET sort_order=2 WHERE id=132;

UPDATE sys_menu SET sort_order=3 WHERE id=136;

COMMIT;
