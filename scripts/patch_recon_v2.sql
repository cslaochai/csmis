-- ============================================================
-- 清算对账 → 结算对账 改造：存量库补列（新库直接跑 schema.sql 即可）
-- 执行库：mss_insurance；本脚本只跑一次，重复执行会报 Duplicate column
-- ============================================================
ALTER TABLE mis_recon
    ADD COLUMN list_count   INT           DEFAULT 0  COMMENT '机构清单笔数' AFTER bill_count,
    ADD COLUMN diff_count   INT           DEFAULT 0  COMMENT '对账差异笔数' AFTER bill_count,
    ADD COLUMN pool_amount  DECIMAL(14,2) DEFAULT 0  COMMENT '平台核定统筹' AFTER insurance_pay,
    ADD COLUMN remark       VARCHAR(500)  DEFAULT NULL COMMENT '差异核实结论' AFTER status,
    ADD COLUMN confirm_by   VARCHAR(64)   DEFAULT NULL COMMENT '差异确认人' AFTER remark,
    ADD COLUMN confirm_time DATETIME      DEFAULT NULL COMMENT '差异确认时间' AFTER confirm_by;

ALTER TABLE mis_recon
    MODIFY COLUMN bill_count INT DEFAULT 0 COMMENT '平台台账笔数',
    MODIFY COLUMN insurance_pay DECIMAL(14,2) DEFAULT 0 COMMENT '机构申报统筹（台账申报汇总）',
    MODIFY COLUMN diff DECIMAL(14,2) DEFAULT 0 COMMENT '核定-申报差额（正常业务差异）',
    MODIFY COLUMN status VARCHAR(16) DEFAULT '待对账' COMMENT '状态（待对账/存在差异/已对账）';
