-- =====================================================================
-- 铺底数据 · 01-系统基础
-- 表：sys_employee  经办人员
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 3 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 经办人员
INSERT IGNORE INTO sys_employee (id, emp_code, emp_name, emp_type, gender, hire_date, phone, dept_id, dept_name, title, position, status) VALUES
(1, 'ADMIN001', '系统管理员', 3, 1, '2026-01-01', '13800000001', 1, '综合管理科', NULL, '平台管理员', 1),
(2, 'YB001',    '结算经办员', 1, 2, '2026-01-01', '13800000002', 2, '结算经办科', '初级', '结算经办', 1),
(3, 'YB002',    '审核稽核员', 2, 1, '2026-01-01', '13800000003', 3, '审核稽核科', '中级', '审核稽核', 1);

COMMIT;
