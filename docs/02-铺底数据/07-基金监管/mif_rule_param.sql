-- =====================================================================
-- 铺底数据 · 07-基金监管
-- 表：mif_rule_param  监管规则参数
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 4 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 基金监管：规则参数
INSERT IGNORE INTO mif_rule_param (id, rule_id, rule_code, param_key, param_value, param_name, value_type, remark) VALUES
(1, 3, 'duplicate_charge', 'minAmount', '100', '重复收费金额阈值（元）', 'decimal', '同项目重复计费金额达到该值即命中'),
(2, 4, 'over_limit_price', 'overRatio', '0.1', '超限价容忍比例', 'decimal', '超出限价 10% 以内不命中'),
(3, 1, 'split_hospitalization', 'windowDays', '15', '分解住院观察窗口（天）', 'int', '15 天内多次住院即命中'),
(4, 2, 'bed_hanging', 'minDays', '10', '挂床住院最小住院天数', 'int', '住院满 10 天且费用极低即命中');

COMMIT;
