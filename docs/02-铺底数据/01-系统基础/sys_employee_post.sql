-- =====================================================================
-- 铺底数据 · 01-系统基础
-- 表：sys_employee_post  员工岗位（角色×科室）
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 3 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 角色菜单授权（历史段落，见上）
-- 经办管理员：全部菜单

-- 经办员：业务菜单（不含费用审核/系统管理）

-- 审核员：工作台 + 结算单 + 月度 + 费用审核 + 统计报表


-- 员工岗位（角色 × 科室，每人恰好一条 is_primary=1）
INSERT IGNORE INTO sys_employee_post (id, employee_id, role_id, dept_id, is_primary, effective_date) VALUES (1, 1, 1, 1, 1, '2026-01-01'), (2, 2, 2, 2, 1, '2026-01-01'), (3, 3, 3, 3, 1, '2026-01-01');

COMMIT;
