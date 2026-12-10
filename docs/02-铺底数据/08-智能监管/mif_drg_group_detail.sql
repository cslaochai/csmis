-- =====================================================================
-- 铺底数据 · 08-智能监管
-- 表：mif_drg_group_detail  病组明细（组内病种与入组条件）
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 4 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 基金监管：病组明细（DRG 入组条件）
INSERT IGNORE INTO mif_drg_group_detail (id, group_code, detail_seq, icd_code, icd_name, weight, age_limit, gender_limit, cost_low, cost_high) VALUES
(1, 'DRG-101', 1, 'J18.9', '肺炎,未特指', 1.20, '不限', '不限', 2000.00, 8000.00),
(2, 'DRG-102', 1, 'I21.0', '急性心肌梗死', 2.50, '不限', '不限', 6000.00, 20000.00),
(3, 'DRG-103', 1, 'K35.9', '急性阑尾炎,未特指', 0.85, '不限', '不限', 1500.00, 5000.00),
(4, 'DRG-104', 1, 'I63.9', '脑梗死,未特指', 1.90, '不限', '不限', 4000.00, 14000.00);

COMMIT;
