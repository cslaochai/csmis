-- =====================================================================
-- 铺底数据 · 03-参保与待遇
-- 表：mis_transfer  医保关系转移接续
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 2 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 医保关系转移接续铺底
INSERT IGNORE INTO mis_transfer (id, transfer_no, person_name, id_card, insurance_no, transfer_type, from_region, to_region, apply_date, status, pay_years, fund_balance, handler, handle_opinion) VALUES
(1, 'ZY202611010001', '王秀英', '430103198203154321', 'YB43010300123', 2, '长沙市', '株洲市', '2026-10-20', 4, 12.5, 2350.60, '经办员A', '已受理并完成转出，等待转入地确认'),
(2, 'ZY202611010002', '陈静',   '430104196812056789', 'YB43010400567', 1, '长沙市', '湘潭市', '2026-10-28', 1, 0.00, 0.00, NULL, NULL);

COMMIT;
