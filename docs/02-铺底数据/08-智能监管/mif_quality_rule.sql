-- =====================================================================
-- 铺底数据 · 08-智能监管
-- 表：mif_quality_rule  结算清单质控规则
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 10 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 结算清单质控规则铺底
INSERT IGNORE INTO mif_quality_rule (id, rule_code, rule_name, rule_type, severity, deduct_ratio, deduct_type, deduct_amount, params, status, description) VALUES
(1, 'QC-001', '清单必填项完整性',   'required_field',     2, 0.0000, 1, 0.00, NULL, 1, '项目名称/医保编码/数量/单价任一为空即质控不通过'),
(2, 'QC-002', '医保目录对照核查',   'not_mapped',         2, 0.1000, 1, 0.00, NULL, 1, '医保编码未在目录中完成对照的，费用不予结算'),
(3, 'QC-003', '超限价费用核查',     'over_limit_price',   2, 0.2000, 1, 0.00, '{"overRatio":0}', 1, '结算单价高于医保限价的部分按规定扣减'),
(4, 'QC-004', '数量合理性核查',     'invalid_qty',        2, 0.3000, 1, 0.00, '{"maxQty":50}', 1, '数量非正或超过阈值的，疑分解收费'),
(5, 'QC-005', '支付类别填报核查',   'pay_class_missing',  1, 0.0000, 1, 0.00, NULL, 1, '支付类别须正确填报甲/乙/丙'),
(6, 'QC-006', '清单重复上报核查',   'duplicate_report',   3, 0.5000, 1, 0.00, '{"minAmount":0}', 1, '同一结算单内同项目同金额多次出现的，按重复收费扣减'),
(7, 'QC-007', '金额勾稽一致性核查', 'amount_mismatch',    2, 0.0000, 1, 0.00, '{"tolerance":0.01}', 1, '明细金额与单价×数量不一致的'),
(8, 'QC-008', '目录有效性核查',     'catalog_disabled',   3, 1.0000, 1, 0.00, NULL, 1, '目录条目已停用仍结算的，全额扣减'),
(9, 'QC-009', '乙类自付比例核查',   'self_ratio_missing', 1, 0.0000, 1, 0.00, NULL, 1, '乙类项目未维护先行自付比例的'),
(10, 'QC-010', '性别限制项目核查',  'gender_limit',       3, 0.0000, 1, 0.00, NULL, 0, '限定性别项目与参保人性别不符的（按需启用）');

COMMIT;
