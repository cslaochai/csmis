-- 参保与账户 下新增两个菜单：个人账户流水、参保缴费（2026-12-16）
-- 幂等：已存在同 menu_key 不重复插入
INSERT INTO sys_menu (id, menu_name, parent_id, sort_order, menu_type, path, component, menu_key, icon, permission, is_visible, status, del_flag)
SELECT 1031, '个人账户流水', 300, 3, 2, '/insured/account', 'insured/AccountTxnView', 'insured.account', 'Wallet', 'insured:account:list', 1, 1, 0
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_key = 'insured.account');

INSERT INTO sys_menu (id, menu_name, parent_id, sort_order, menu_type, path, component, menu_key, icon, permission, is_visible, status, del_flag)
SELECT 1032, '参保缴费', 300, 4, 2, '/insured/pay', 'insured/PayView', 'insured.pay', 'Tickets', 'insured:pay:list', 1, 1, 0
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE menu_key = 'insured.pay');

-- 授权：经办管理员、经办员
INSERT INTO sys_role_menu (id, role_id, menu_id)
SELECT 1301, 1, 1031 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id = 1 AND menu_id = 1031);
INSERT INTO sys_role_menu (id, role_id, menu_id)
SELECT 1302, 1, 1032 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id = 1 AND menu_id = 1032);
INSERT INTO sys_role_menu (id, role_id, menu_id)
SELECT 1303, 2, 1031 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id = 2 AND menu_id = 1031);
INSERT INTO sys_role_menu (id, role_id, menu_id)
SELECT 1304, 2, 1032 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id = 2 AND menu_id = 1032);
