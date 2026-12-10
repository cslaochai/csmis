-- =====================================================================
-- 铺底数据 · 07-基金监管
-- 表：mif_rule_version  监管规则版本
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 2 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 基金监管：规则版本
INSERT IGNORE INTO mif_rule_version (id, rule_id, rule_code, version, rule_snapshot, change_reason, effective_time, operator, status) VALUES
(1, 1, 'duplicate_charge', '1.0', '{"minAmount":100}', '初始版本上线', '2026-01-01 00:00:00', '系统管理员', 0),
(2, 1, 'duplicate_charge', '1.1', '{"minAmount":100,"severity":2}', '提高严重程度至警示级', '2026-06-01 00:00:00', '系统管理员', 1);

COMMIT;
