-- =====================================================================
-- 铺底数据 · 01-系统基础
-- 表：sys_dict_type  字典类型
-- 语句：INSERT 4 / UPDATE 0 / DELETE 0；插入约 17 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 字典类型
INSERT IGNORE INTO sys_dict_type (id, dict_type, dict_name, status, dict_source) VALUES
(1, 'mss_menu_type',  '菜单类型',   1, 1),
(2, 'mss_user_status','用户状态',   1, 1),
(3, 'mss_user_type',  '用户类型',   1, 1),
(4, 'mss_role_type',  '角色类型',   1, 1),
(5, 'mss_data_scope', '数据权限范围',1, 1),
(6, 'sys_dept_type',  '科室类型',   1, 1),
(7, 'sys_emp_type',   '员工类型',   1, 1),
(8, 'mss_common_status','通用状态', 1, 1),
(9, 'mss_menu_visible','菜单可见',  1, 1),
(10, 'sys_hospital_title', '职称',     1, 1),
(11, 'hospital_position',  '职位',     1, 1),
(12, 'his_education',      '学历',     1, 1),
(13, 'his_emp_cert_type',  '证书类型', 1, 1),
(14, 'his_emp_cert_org',   '发证机关', 1, 1);

-- 6) 性别字典：与 HIS 主系统同一口径（1-男 2-女 9-未知）
INSERT INTO sys_dict_type (id,dict_type,dict_name,status,dict_source,remark)
SELECT 15,'sys_gender','性别',1,1,'与 HIS 统一：1-男 2-女 9-未知' FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type t WHERE t.dict_type='sys_gender');

-- =====================================================================
-- 异地就医备案 P0：备案原因/状态字典 + 全国行政区划铺底
-- 与 scripts/filing_p0_upgrade.sql 一致，幂等
-- =====================================================================
INSERT INTO sys_dict_type (id, dict_type, dict_name, status, dict_source, remark)
SELECT 16,'mis_filing_reason','异地备案原因',1,1,'按国家医保异地就医备案口径' FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type t WHERE t.dict_type='mis_filing_reason');

INSERT INTO sys_dict_type (id, dict_type, dict_name, status, dict_source, remark)
SELECT 17,'mis_filing_status','异地备案状态',1,1,'0-审核中 1-已备案 2-已失效 3-已撤销 4-已驳回' FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type t WHERE t.dict_type='mis_filing_status');

COMMIT;
