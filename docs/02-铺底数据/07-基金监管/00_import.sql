-- =====================================================================
-- 07-基金监管 · 铺底导入（8 表）
-- 用法：在 docs/02-铺底数据 目录下执行本文件；前置：已执行 01-初始化DDL。
-- =====================================================================
SET NAMES utf8mb4;

SOURCE ./07-基金监管/mif_audit_rule.sql;
SOURCE ./07-基金监管/mif_rule_param.sql;
SOURCE ./07-基金监管/mif_rule_version.sql;
SOURCE ./07-基金监管/mif_penalty.sql;
SOURCE ./07-基金监管/mif_credit.sql;
SOURCE ./07-基金监管/mif_credit_detail.sql;
SOURCE ./07-基金监管/mif_knowledge.sql;
SOURCE ./07-基金监管/mif_report.sql;
