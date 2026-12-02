-- ============================================================
-- 菜单 v6：规则中心（二期）
-- 幂等：INSERT IGNORE / UPDATE 定值；可重复执行
--
-- 背景：稽核规则、事前提醒/事中拦截规则、结算清单质控规则、反欺诈模型
-- 四套配置分散在四个页面，聚合为统一「规则中心」视图（/supervise/rule-center），
-- 挂到 211 规则与知识下排第一；原 132/139/144/138 页面保留，新增与编辑仍走原接口。
-- ============================================================

-- 1) 新增规则中心菜单
INSERT IGNORE INTO sys_menu (id, menu_name, parent_id, sort_order, menu_type, path, component, menu_key, icon, permission) VALUES
(147, '规则中心', 211, 1, 2, '/supervise/rule-center', 'supervise/RuleCenterView', 'supervise.rule.center', 'SetUp', 'supervise:rulecenter:list');

-- 2) 规则与知识分组内原页面排序顺延
UPDATE sys_menu SET sort_order=2 WHERE id=132;
UPDATE sys_menu SET sort_order=3 WHERE id=136;

-- 3) 授权：admin(1)、审核员(3) 可见；经办员(2) 不授监管菜单
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id) VALUES
(1200,1,147),
(1201,3,147);
