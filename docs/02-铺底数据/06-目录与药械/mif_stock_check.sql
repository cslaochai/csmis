-- =====================================================================
-- 铺底数据 · 06-目录与药械
-- 表：mif_stock_check  库存盘点单
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 2 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 基金监管：盘点单
INSERT IGNORE INTO mif_stock_check (id, check_no, medins_code, medins_name, check_date, item_count, diff_count, diff_amount, status, checker, reviewer, review_time) VALUES
(1, 'PD202611010001', 'H4301000001', '长沙市麓康医院', '2026-11-01', 12, 2, 156.80, 2, '药械管理员', NULL, NULL),
(2, 'PD202610280001', 'H4301000001', '长沙市麓康医院', '2026-10-28', 15, 1, 42.00, 3, '药械管理员', '审核员B', '2026-10-29 10:00:00');

COMMIT;
