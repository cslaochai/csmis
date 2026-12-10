-- =====================================================================
-- 铺底数据 · 02-日志与流程
-- 表：sys_todo  待办任务
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 4 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 平台公共：待办任务
INSERT IGNORE INTO sys_todo (id, todo_type, todo_title, biz_type, biz_id, biz_no, assignee, assignee_id, assign_dept, priority, status) VALUES
(1, 'mif_suspicion', '疑点稽核待处理：同一参保人短期内多次住院', 'mif_suspicion', 1, 'YC202611010001', '审核员B', 3, '基金监管科', 1, 0),
(2, 'mif_fraud_clue', '反欺诈线索待核查：冒名就医', 'mif_fraud_clue', 1, 'CL20261101000001', '审核员B', 3, '基金监管科', 1, 0),
(3, 'mis_fee_audit', '费用审核待办：丙类项目需确认', 'mis_fee_audit', 1, 'YL20261101000001', '审核员B', 3, '费用审核科', 2, 0),
(4, 'mif_stock_check', '库存盘点待复核', 'mif_stock_check', 1, 'PD202611010001', '审核员B', 3, '药械科', 2, 0);

COMMIT;
