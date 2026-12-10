-- =====================================================================
-- 铺底数据 · 06-目录与药械
-- 表：mif_stock_check_item  库存盘点明细
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 3 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 基金监管：盘点明细
INSERT IGNORE INTO mif_stock_check_item (id, check_no, item_code, item_name, book_qty, real_qty, diff_qty, diff_amount, diff_reason) VALUES
(1, 'PD202611010001', 'YP0001', '阿莫西林胶囊', 58.00, 60.00, 2.00, 25.00, '出库未登记'),
(2, 'PD202611010001', 'YP0004', '奥美拉唑肠溶胶囊', 30.00, 25.00, -5.00, 134.00, '近效期报损未过账'),
(3, 'PD202610280001', 'YP0002', '头孢克肟分散片', 120.00, 118.00, -2.00, 37.20, '盘点差异待核');

COMMIT;
