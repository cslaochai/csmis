-- ============================================================
-- 菜单 v4：三大业务域收敛（门户 / 医保结算经办 / 医保基金监管）+ 系统管理独立
-- 幂等：UPDATE 定值 / INSERT IGNORE / 定向 DELETE；可重复执行
--
-- 业务口径：
--   · 参保登记、个人账户、转移接续、异地备案属于前台经办动作，是结算的前置环节，
--     归「医保结算经办」，不进基金监管（监管只做稽核反欺诈，不做日常参保登记）。
--   · 基金监管(13)、系统管理(9) 结构与授权保持不变。
--
-- 变更要点：
--   1. 顶级收敛为 4 个：门户(1004)、医保结算经办(2)、医保基金监管(13)、系统管理(9)
--   2. 门户下去掉「看板与报表」中间分组(400)，工作台(1)、统计报表(8) 直属门户
--   3. 撤销原「参保服务(1000)」「定点与目录(1001)」「基金财务(1002)」三个顶级，
--      其下分组全部并入「医保结算经办(2)」
--   4. 「定点管理(320)」与「目录管理(321)」合并为「定点与目录(320)」，321 停用
-- ============================================================

-- 1) 顶级域：定名、排序、启用
UPDATE sys_menu SET menu_name='门户',         sort_order=5,  status=1, is_visible=1 WHERE id=1004;
UPDATE sys_menu SET menu_name='医保结算经办', sort_order=10, status=1, is_visible=1, menu_type=1, permission=NULL WHERE id=2;
UPDATE sys_menu SET menu_name='医保基金监管', sort_order=20, status=1, is_visible=1 WHERE id=13;
UPDATE sys_menu SET menu_name='系统管理',     sort_order=90, status=1, is_visible=1 WHERE id=9;

-- 2) 门户直属页面：去掉 400 中间分组，工作台 / 统计报表直接挂门户
UPDATE sys_menu SET parent_id=1004, sort_order=1, menu_name='工作台'   WHERE id=1;
UPDATE sys_menu SET parent_id=1004, sort_order=2, menu_name='统计报表' WHERE id=8;

-- 3) 经办(2) 二级分组：改挂经办顶级，按「参保 → 待遇 → 结算 → 对账 → 报销 → 定点目录 → 拨付」排序
UPDATE sys_menu SET parent_id=2, sort_order=1, menu_name='参保与账户' WHERE id=300;
UPDATE sys_menu SET parent_id=2, sort_order=2, menu_name='待遇与备案' WHERE id=301;
UPDATE sys_menu SET parent_id=2, sort_order=3, menu_name='审核与结算' WHERE id=310;
UPDATE sys_menu SET parent_id=2, sort_order=4, menu_name='清算与对账' WHERE id=311;
UPDATE sys_menu SET parent_id=2, sort_order=5, menu_name='个人报销'   WHERE id=312;
UPDATE sys_menu SET parent_id=2, sort_order=6, menu_name='定点与目录' WHERE id=320;
UPDATE sys_menu SET parent_id=2, sort_order=7, menu_name='结算与拨付' WHERE id=330;

-- 4) 页面归位：目录两条从 321 并入 320（其余页面归属 v2 已定，此处定值兜底）
UPDATE sys_menu SET parent_id=320, sort_order=1, menu_name='定点协议管理'   WHERE id=10;
UPDATE sys_menu SET parent_id=320, sort_order=2, menu_name='医保目录与对照' WHERE id=5;
UPDATE sys_menu SET parent_id=320, sort_order=3, menu_name='目录分表'       WHERE id=151;

-- 5) 停用撤销的旧顶级、被合并分组与门户中间分组（子页面已全部迁走）
UPDATE sys_menu SET status=0, is_visible=0 WHERE id IN (1000,1001,1002,321,400);

-- 6) 授权清理：撤销旧顶级、被合并分组与门户中间分组的角色授权
DELETE FROM sys_role_menu WHERE menu_id IN (1000,1001,1002,321,400);

-- 7) 授权兜底：经办顶级与分组按角色补齐（INSERT IGNORE，已有授权不重复）
--    admin(1)：经办全域
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(1180,1,2),(1181,1,300),(1182,1,301),(1183,1,310),(1184,1,311),(1185,1,312),(1186,1,320),(1187,1,330);

--    经办员(2)：经办业务分组（费用审核页面 4、监管、系统管理本就未授，不在此补）
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(1188,2,2),(1189,2,300),(1190,2,301),(1191,2,310),(1192,2,311),(1193,2,312),(1194,2,320),(1195,2,330);

--    审核员(3)：经办顶级 + 审核与结算分组（监管全域授权原本就在）
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(1196,3,2),(1197,3,310);
