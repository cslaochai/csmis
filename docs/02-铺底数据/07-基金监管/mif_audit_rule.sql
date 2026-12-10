-- =====================================================================
-- 铺底数据 · 07-基金监管
-- 表：mif_audit_rule  监管规则
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 6 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- =====================================================================
-- 基金监管铺底：内置监管规则 + 菜单 + 角色授权
-- =====================================================================

-- 内置监管规则（规则引擎按 rule_type 分派扫描逻辑）
INSERT IGNORE INTO mif_audit_rule (id, rule_code, rule_name, rule_type, target, severity, params, description, status) VALUES
(1, 'RULE_DUP_CHARGE',     '重复收费',          'duplicate_charge',         1, 2, '{"minAmount":200}',     '同一结算单同项目多次计费且合计达阈值', 1),
(2, 'RULE_OVER_LIMIT',     '超限价收费',        'over_limit_price',         1, 2, '{"overRatio":0.1}',      '项目单价高于医保限价比例阈值',       1),
(3, 'RULE_SPLIT_HOSP',     '分解住院',          'split_hospitalization',    2, 3, '{"windowDays":15,"minCount":2}', '同一参保人短期内多次住院结算', 1),
(4, 'RULE_BED_HANG',       '挂床住院',          'bed_hanging',              1, 2, '{"minDays":10,"maxAmount":500}', '住院天数长而费用极低',       1),
(5, 'RULE_ABNORMAL_COST',  '高额住院费用',      'abnormal_cost',            2, 3, '{"avgTimes":3}',         '住院费用显著高于同险种均值',         1),
(6, 'RULE_PAYCLASS_C',     '丙类项目入统筹',    'payclass_c',               1, 2, '{"minAmount":200}',     '结算单含丙类项目金额并发生统筹支付',   1);

COMMIT;
