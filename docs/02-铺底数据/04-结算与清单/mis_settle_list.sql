-- =====================================================================
-- 铺底数据 · 04-结算与清单
-- 表：mis_settle_list  结算清单（医疗机构上传的清单主表）
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 2 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 结算经办：结算清单（由经办结算单派生的清单主表）
INSERT IGNORE INTO mis_settle_list (id, list_no, bill_id, bill_no, medins_code, medins_name, patient_name, id_card_mask, insurance_type, encounter_type, item_count, total_amount, insurance_pay, list_version, upload_batch_no, check_status, upload_time) VALUES
(1, 'QL20261101000001', 1, 'YL20261101000001', 'H4301000001', '长沙市麓康医院', '李建国', '430102********3456', '职工医保', '门诊', 5, 268.00, 181.20, '1.0', 'PC20261101001', 0, '2026-11-01 08:20:00'),
(2, 'QL20261101000002', 2, 'YL20261101000002', 'H4301000001', '长沙市麓康医院', '王秀英', '430103********4321', '居民医保', '门诊', 4, 152.50, 0.00, '1.0', 'PC20261101001', 0, '2026-11-01 08:22:00');

COMMIT;
