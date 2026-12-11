-- =====================================================================
-- 铺底数据 · 06-目录与药械
-- 表：mis_agreement  定点医药机构协议
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 3 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 定点协议铺底
INSERT IGNORE INTO mis_agreement (id, medins_code, medins_name, medins_type, agreement_no, agreement_status, sign_date, expire_date, service_scope, annual_score) VALUES
(1, 'H4301000001', '长沙市麓康医院', 1, 'AG2026-001', 1, '2026-01-01', '2026-12-31', '门诊统筹、住院统筹、慢特病门诊', 92),
(2, 'H4301000002', '康民大药房', 2, 'AG2026-002', 1, '2026-01-01', '2026-12-31', '医保定点零售药店购药', 88),
(3, 'H4301000003', '湘江社区卫生服务中心', 1, 'AG2026-003', 0, NULL, NULL, '门诊统筹、家庭医生签约', NULL);

COMMIT;
