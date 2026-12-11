-- =====================================================================
-- 铺底数据 · 07-基金监管
-- 表：mif_penalty  行政处罚
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 1 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 基金监管：行政处罚
INSERT IGNORE INTO mif_penalty (id, penalty_no, medins_code, medins_name, penalty_type, penalty_reason, penalty_amount, penalty_date, decision_doc, status) VALUES
(1, 'CF20261001001', 'H4301000002', '康民大药房', '暂停', '经查实串换项目、虚构门诊费用，情节严重', 20000.00, '2026-10-22', '湘医保罚〔2026〕1号', 2);

COMMIT;
