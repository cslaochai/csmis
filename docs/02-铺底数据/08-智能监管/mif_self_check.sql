-- =====================================================================
-- 铺底数据 · 08-智能监管
-- 表：mif_self_check  机构自查自纠任务
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 2 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 机构自查自纠铺底
INSERT IGNORE INTO mif_self_check (id, task_no, medins_code, medins_name, task_name, check_scope, start_date, deadline, status, submit_content, reviewer, review_opinion) VALUES
(1, 'ZC20261001001', 'H4301000001', '长沙市麓康医院', '2026年10月医保基金使用自查', '医保物价执行、串换项目、慢特病用药合规、基金结算单据自查', '2026-10-25', '2026-11-05', 3, '自查发现3个丙类项目未标注自费提示，已对相关科室通报并完成整改；涉及金额0元。', '医保稽核员', '自查情况属实，整改措施到位，予以办结。'),
(2, 'ZC20261001002', 'H4301000002', '康民大药房',     '零售药店不规范使用医保卡自查', '医保卡使用登记、处方真实性、串换项目自查', '2026-10-25', '2026-11-05', 1, NULL, NULL, NULL);

COMMIT;
