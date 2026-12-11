-- =====================================================================
-- 01-系统基础 · 铺底导入（12 表）
-- 用法：在 docs/02-铺底数据 目录下执行本文件；前置：已执行 01-初始化DDL。
-- 顺序说明：先组织（科室/角色/菜单/授权），再人员与账号，最后基础配置。
-- =====================================================================
SET NAMES utf8mb4;

SOURCE ./01-系统基础/sys_department.sql;
SOURCE ./01-系统基础/sys_role.sql;
SOURCE ./01-系统基础/sys_menu.sql;
SOURCE ./01-系统基础/sys_role_menu.sql;
SOURCE ./01-系统基础/sys_employee.sql;
SOURCE ./01-系统基础/sys_employee_post.sql;
SOURCE ./01-系统基础/sys_user.sql;
SOURCE ./01-系统基础/sys_user_role.sql;
SOURCE ./01-系统基础/sys_role_data_scope.sql;
SOURCE ./01-系统基础/sys_config.sql;
SOURCE ./01-系统基础/sys_dict_type.sql;
SOURCE ./01-系统基础/sys_dict_data.sql;
