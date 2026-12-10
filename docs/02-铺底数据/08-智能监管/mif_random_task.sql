-- =====================================================================
-- 铺底数据 · 08-智能监管
-- 表：mif_random_task  双随机抽查任务
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 2 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 双随机抽查任务铺底
INSERT IGNORE INTO mif_random_task (id, task_no, task_name, check_type, plan_count, plan_checker_count, status, dept_name, remark) VALUES
(1, 'SR20261001001', '2026年第三季度定点医疗机构日常检查', 1, 3, 2, 1, '基金监管科', '按双随机原则随机抽取检查对象与检查人员，结果对外公开'),
(2, 'SR20261001002', '零售药店专项检查（串换项目专项）',   2, 2, 2, 1, '基金监管科', '聚焦定点零售药店串换项目、串换药品行为');

COMMIT;
