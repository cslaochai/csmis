-- =====================================================================
-- 08-智能监管 · 铺底导入（10 表）
-- 用法：在 docs/02-铺底数据 目录下执行本文件；前置：已执行 01-初始化DDL。
-- =====================================================================
SET NAMES utf8mb4;

SOURCE ./08-智能监管/mif_precheck_rule.sql;
SOURCE ./08-智能监管/mif_fraud_model.sql;
SOURCE ./08-智能监管/mif_fraud_feature.sql;
SOURCE ./08-智能监管/mif_drg_group.sql;
SOURCE ./08-智能监管/mif_drg_group_detail.sql;
SOURCE ./08-智能监管/mif_quality_rule.sql;
SOURCE ./08-智能监管/mif_trace_code.sql;
SOURCE ./08-智能监管/mif_trace_verify_log.sql;
SOURCE ./08-智能监管/mif_random_task.sql;
SOURCE ./08-智能监管/mif_self_check.sql;
