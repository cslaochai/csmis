-- =====================================================================
-- 铺底数据 · 07-基金监管
-- 表：mif_credit_detail  信用记分明细
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 3 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 基金监管：信用记分明细
INSERT IGNORE INTO mif_credit_detail (id, subject_type, subject_code, subject_name, event_type, score_change, score_after, source_type, source_no, reason, occur_time, operator) VALUES
(1, 1, 'H4301000001', '长沙市麓康医院', '违规扣分', -6.00, 86.00, 'mif_recover', 'RC20261001001', '超限价收费，经核查属实', '2026-10-20 10:00:00', '稽核员A'),
(2, 1, 'H4301000002', '康民大药房', '违规扣分', -12.00, 76.00, 'mif_suspicion', 'YC20261001002', '串换项目且刷卡时间异常', '2026-10-18 14:30:00', '稽核员A'),
(3, 2, 'YB001', '王建国', '守信加分', 2.00, 90.00, 'mif_audit', 'SH20261001001', '连续12个月费用审核零驳回', '2026-10-25 09:00:00', '系统自动');

COMMIT;
