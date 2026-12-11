-- =====================================================================
-- 铺底数据 · 04-结算与清单
-- 表：mis_manual_claim  手工（零星）报销
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 2 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 手工报销铺底
INSERT IGNORE INTO mis_manual_claim (id, claim_no, person_name, id_card, insurance_type, claim_type, visit_date, total_amount, insurance_pay, personal_pay, status, apply_reason) VALUES
(1, 'BX202611010001', '陈女士', '430102198003052241', '3', 1, '2026-10-20', 860.00, 0.00, 860.00, 0, '省外门诊慢特病费用报销'),
(2, 'BX202611010002', '周先生', '430102197511203318', '2', 2, '2026-10-15', 12500.00, 0.00, 12500.00, 1, '异地住院费用报销，已审核待拨付');

COMMIT;
