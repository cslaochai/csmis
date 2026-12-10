-- =====================================================================
-- 铺底数据 · 01-系统基础
-- 表：sys_config  系统参数
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 3 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 系统参数
INSERT IGNORE INTO sys_config (config_id, config_name, config_key, config_value, config_type, is_system) VALUES (1, '平台名称',   'mss.platform.name', '医保结算经办平台', 0, 1), (2, '定点机构编码', 'mss.medins.code',  'H4301000001',     1, 1), (3, '定点机构名称', 'mss.medins.name',  '长沙市麓康医院',  1, 1);

COMMIT;
