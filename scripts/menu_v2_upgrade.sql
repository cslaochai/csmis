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
UPDATE sys_menu SET parent_id=311, sort_order=1, menu_name='清算对账'             WHERE id=7;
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
DELETE FROM sys_role_menu WHERE role_id=2 AND menu_id IN (21,22,33,152);

--    审核员：结算审核 + 监管全域（210-215 授权原本就在，仅补 310）
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(1169,3,310);

-- 6) 清理早期试验写入的空授权（指向不存在的 340-353）
DELETE FROM sys_role_menu WHERE menu_id BETWEEN 340 AND 353;
