-- ============================================================
-- 菜单 v5：监管工单统一入口（一期）
-- 幂等：INSERT IGNORE / UPDATE 定值；可重复执行
--
-- 背景：疑点稽核、欺诈线索、事前事中命中、清单质控结果四类待办，
-- 聚合为统一「监管工单」视图（/supervise/workorder），挂到 212 稽核核查下排第一；
-- 原专页菜单保留，处置仍走各原接口。
-- ============================================================

-- 1) 新增监管工单菜单
INSERT IGNORE INTO sys_menu (id, menu_name, parent_id, sort_order, menu_type, path, component, menu_key, icon, permission) VALUES
(146, '监管工单', 212, 1, 2, '/supervise/workorder', 'supervise/WorkorderView', 'supervise.workorder', 'Tickets', 'supervise:workorder:list');

-- 2) 稽核核查分组内原页面排序顺延
UPDATE sys_menu SET sort_order=2 WHERE id=133;
UPDATE sys_menu SET sort_order=3 WHERE id=134;
UPDATE sys_menu SET sort_order=4 WHERE id=135;

-- 3) 授权：admin(1)、审核员(3) 可见；经办员(2) 不授监管菜单
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(1198,1,146),
(1199,3,146);
