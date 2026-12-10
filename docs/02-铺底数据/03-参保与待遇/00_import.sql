-- =====================================================================
-- 03-参保与待遇 · 铺底导入（9 表）
-- 用法：在 docs/02-铺底数据 目录下执行本文件；前置：已执行 01-初始化DDL。
-- =====================================================================
SET NAMES utf8mb4;

SOURCE ./03-参保与待遇/mis_insured_person.sql;
SOURCE ./03-参保与待遇/mis_insure_pay_record.sql;
SOURCE ./03-参保与待遇/mis_transfer.sql;
SOURCE ./03-参保与待遇/mis_account_txn.sql;
SOURCE ./03-参保与待遇/mis_chronic.sql;
SOURCE ./03-参保与待遇/mis_filing.sql;
SOURCE ./03-参保与待遇/mis_pay_level.sql;
SOURCE ./03-参保与待遇/mis_benefit_config.sql;
SOURCE ./03-参保与待遇/mis_disease_catalog.sql;
