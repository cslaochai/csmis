-- =====================================================================
-- 铺底数据 · 07-基金监管
-- 表：mif_credit  医保信用管理
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 3 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 信用管理铺底
INSERT IGNORE INTO mif_credit (id, subject_type, subject_code, subject_name, credit_level, score, violation_count, punish_type) VALUES
(1, 1, 'H4301000001', '长沙市麓康医院', 'A', 95, 0, 1),
(2, 1, 'H4301000002', '康民大药房', 'B', 82, 1, 0),
(3, 2, 'YB001', '结算经办员', 'B', 88, 0, 0);

COMMIT;
