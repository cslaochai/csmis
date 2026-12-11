-- =====================================================================
-- 铺底数据 · 03-参保与待遇
-- 表：mis_disease_catalog  病种目录
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 7 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 结算经办：病种目录
INSERT IGNORE INTO mis_disease_catalog (id, disease_code, disease_name, icd_code, disease_level, pay_ratio, deductible, cap_amount, limit_days, status) VALUES
(1, 'MB-T2DM',  '2型糖尿病',          'E11', 2, 0.8000, 200.00, 3000.00, 365, 1),
(2, 'MB-CKD',   '慢性肾脏病',        'N18', 2, 0.8000, 200.00, 3000.00, 365, 1),
(3, 'MB-CVD',   '冠心病',            'I25', 2, 0.8000, 300.00, 5000.00, 365, 1),
(4, 'MB-STROKE','脑卒中后遗症',      'I69', 2, 0.8000, 300.00, 5000.00, 365, 1),
(5, 'MB-SP',    '精神分裂症',        'F20', 1, 0.8500, 0.00, 0.00, 0, 1),
(6, 'MB-TB',    '肺结核',            'A16', 1, 0.8500, 0.00, 0.00, 0, 1),
(7, 'MB-HD',    '慢性心力衰竭',      'I50', 2, 0.8000, 300.00, 5000.00, 365, 1);

COMMIT;
