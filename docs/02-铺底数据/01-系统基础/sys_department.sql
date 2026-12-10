-- =====================================================================
-- 铺底数据 · 01-系统基础
-- 表：sys_department  经办科室
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 4 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- =====================================================================
-- 系统基础铺底（仿 HIS 02-铺底基础数据）：科室 / 角色 / 菜单 / 角色菜单 / 员工 / 岗位 / 字典 / 配置
-- 全部 INSERT IGNORE 幂等；用户表密码为 BCrypt，由 AuthDataInitializer 首次启动时播种。
-- =====================================================================

-- 经办科室
INSERT IGNORE INTO sys_department (id, dept_code, dept_name, dept_type, parent_id, sort_order, status) VALUES
(1, 'ZHK',  '综合管理科', 4, 0, 1, 1),
(2, 'JSJBK', '结算经办科', 1, 0, 2, 1),
(3, 'SHJHK', '审核稽核科', 2, 0, 3, 1),
(4, 'JJCWK', '基金财务科', 3, 0, 4, 1);

COMMIT;
