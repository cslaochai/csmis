-- =====================================================================
-- 铺底数据 · 01-系统基础
-- 表：sys_department.sql   经办科室
-- 说明：地市医保中心标准 10 个内设科室，INSERT IGNORE 幂等
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 经办科室（区县医保中心标准 10 科）
INSERT IGNORE INTO sys_department (id, dept_code, dept_name, dept_type, parent_id, sort_order, status) VALUES
(1, 'ZHK', '综合管理科', 4, 0, 1, 1),(2, 'JSJBK', '结算经办科', 1, 0, 2, 1),(3, 'SHJHK', '审核稽核科', 2, 0, 3, 1),(4, 'JJCWK', '基金财务科', 3, 0, 4, 1),(5, 'CJDJK', '参保登记科', 1, 0, 5, 1),(6, 'DYSHK', '待遇审核科', 2, 0, 6, 1),(7, 'XXTJK', '信息统计科', 4, 0, 7, 1),(8, 'YYCJK', '医药采购科', 4, 0, 8, 1),(9, 'TBGLK', '特病管理科', 2, 0, 9, 1),(10, 'CQHLK', '长期护理救助科', 1, 0, 10, 1);

-- 科室负责人（建号后回填）
UPDATE sys_department SET dept_leader_id = 101 WHERE id = 1;
UPDATE sys_department SET dept_leader_id = 107 WHERE id = 2;
UPDATE sys_department SET dept_leader_id = 115 WHERE id = 3;
UPDATE sys_department SET dept_leader_id = 110 WHERE id = 4;
UPDATE sys_department SET dept_leader_id = 103 WHERE id = 5;
UPDATE sys_department SET dept_leader_id = 105 WHERE id = 6;
UPDATE sys_department SET dept_leader_id = 116 WHERE id = 7;
UPDATE sys_department SET dept_leader_id = 119 WHERE id = 8;
UPDATE sys_department SET dept_leader_id = 120 WHERE id = 9;
UPDATE sys_department SET dept_leader_id = 121 WHERE id = 10;

COMMIT;
