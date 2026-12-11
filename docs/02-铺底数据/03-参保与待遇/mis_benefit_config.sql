-- =====================================================================
-- 铺底数据 · 03-参保与待遇
-- 表：mis_benefit_config  待遇政策配置
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 4 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 结算经办：待遇政策配置
INSERT IGNORE INTO mis_benefit_config (id, config_code, config_name, insurance_type, encounter_type, deductible, cap_amount, pay_ratio, account_ratio, status) VALUES
(1, 'BF001', '职工医保门诊统筹', '职工医保', '门诊', 300.00, 8000.00, 0.8500, 0.4000, 1),
(2, 'BF002', '职工医保住院统筹', '职工医保', '住院', 300.00, 45000.00, 0.8500, 0.4000, 1),
(3, 'BF003', '居民医保门诊统筹', '居民医保', '门诊', 500.00, 4000.00, 0.7000, 0.0000, 1),
(4, 'BF004', '居民医保住院统筹', '居民医保', '住院', 500.00, 25000.00, 0.7000, 0.0000, 1);

COMMIT;
