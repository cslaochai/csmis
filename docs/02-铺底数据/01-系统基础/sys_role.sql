-- =====================================================================
-- 铺底数据 · 01-系统基础
-- 表：sys_role  角色
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 3 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 角色
INSERT IGNORE INTO sys_role (id, role_code, role_name, role_type, data_scope, sort_order, status) VALUES
(1, 'MSS_ADMIN',    '经办管理员', 1, 1, 1, 1),
(2, 'MSS_OPERATOR', '经办员',     1, 3, 2, 1),
(3, 'MSS_AUDITOR',  '审核员',     1, 3, 3, 1);

COMMIT;
