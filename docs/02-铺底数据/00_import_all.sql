-- =====================================================================
-- csmis 铺底数据全量导入（按领域顺序执行）
-- 用法：cd 到 docs/02-铺底数据 后执行
--   mysql --default-character-set=utf8mb4 -u.. -p.. mss_insurance < 00_import_all.sql
-- 前置：先执行 ../01-初始化DDL/*.sql 建表
-- =====================================================================
SET NAMES utf8mb4;

SOURCE ./01-系统基础/00_import.sql;
SOURCE ./02-日志与流程/00_import.sql;
SOURCE ./03-参保与待遇/00_import.sql;
SOURCE ./04-结算与清单/00_import.sql;
SOURCE ./06-目录与药械/00_import.sql;
SOURCE ./07-基金监管/00_import.sql;
SOURCE ./08-智能监管/00_import.sql;
