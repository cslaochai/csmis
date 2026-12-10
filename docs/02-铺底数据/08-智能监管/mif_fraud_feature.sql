-- =====================================================================
-- 铺底数据 · 08-智能监管
-- 表：mif_fraud_feature  反欺诈风险特征库
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 5 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 基金监管：反欺诈风险特征库
INSERT IGNORE INTO mif_fraud_feature (id, feature_code, feature_name, feature_type, data_source, calc_expr, default_value, weight, description, status) VALUES
(1, 'F001', '近30天跨机构就医次数', '频次', 'mis_settlement', 'count(distinct fix_medins_code) where id_card=? and bill_date>=now()-30d', '0', 0.3000, '同一身份证短期在多家机构结算', 1),
(2, 'F002', '次均费用偏离倍数', '金额', 'mis_bill', 'avg(total_amount) / avg_total_amount_by_insurance_type', '1.0', 0.2500, '费用显著偏离同险种均值', 1),
(3, 'F003', '同一结算单重复项目数', '频次', 'mis_fee_item', 'count(*) group by item_name having count(*)>1', '0', 0.2000, '清单内同项目重复出现', 1),
(4, 'F004', '夜间结算占比', '时序', 'mis_settlement', 'night_settle_count / total_settle_count', '0', 0.1000, '深夜结算比例异常偏高', 1),
(5, 'F005', '参保人与结算人姓名一致性', '关联', 'mis_insured_person', 'name_match(id_card, patient_name)', '1', 0.1500, '结算姓名与参保库登记不一致', 1);

COMMIT;
