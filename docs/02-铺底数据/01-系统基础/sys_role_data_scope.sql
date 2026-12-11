-- =====================================================================
-- 铺底数据 · 01-系统基础
-- 表：sys_role_data_scope.sql   角色数据权限
-- 说明：与 sys_role.data_scope 同口径落一条明细
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 角色数据权限（与 sys_role.data_scope 同口径；指定机构的角色再填 scope_values）
INSERT IGNORE INTO sys_role_data_scope (id, role_id, scope_type, scope_values) VALUES
(101, 1, '1', NULL),(102, 2, '3', NULL),(103, 3, '3', NULL),(104, 4, '1', NULL),(105, 5, '1', NULL),(106, 6, '3', NULL),(107, 7, '3', NULL),(108, 8, '3', NULL),(109, 9, '3', NULL),(110, 10, '3', NULL),(111, 11, '3', NULL),(112, 12, '3', NULL),(113, 13, '3', NULL),(114, 14, '3', NULL),(115, 15, '3', NULL),(116, 16, '3', NULL),(117, 17, '3', NULL),(118, 18, '3', NULL),(119, 19, '3', NULL),(120, 20, '1', NULL),(121, 21, '3', NULL),(122, 22, '3', NULL),(123, 23, '3', NULL),(124, 24, '3', NULL),(125, 25, '5', NULL),(126, 26, '5', NULL),(127, 27, '5', NULL),(128, 28, '5', NULL);

COMMIT;
