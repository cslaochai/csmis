-- =====================================================================
-- 铺底数据 · 01-系统基础
-- 表：sys_dict_data  字典数据
-- 语句：INSERT 15 / UPDATE 0 / DELETE 0；插入约 73 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 字典数据
INSERT IGNORE INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status) VALUES (1, 'mss_menu_type',   '目录', '1', 1, 0, 1), (2, 'mss_menu_type',   '菜单', '2', 2, 1, 1), (3, 'mss_menu_type',   '按钮', '3', 3, 0, 1), (4, 'mss_user_status', '停用', '0', 1, 0, 1), (5, 'mss_user_status', '启用', '1', 2, 1, 1), (6, 'mss_user_status', '锁定', '2', 3, 0, 1), (7, 'mss_user_type',   '系统用户', '1', 1, 1, 1), (8, 'mss_user_type',   '外部用户', '2', 2, 0, 1), (9, 'mss_role_type',   '系统角色', '1', 1, 1, 1), (10, 'mss_role_type',   '自定义角色', '2', 2, 0, 1), (11, 'mss_data_scope',  '全部数据', '1', 1, 1, 1), (12, 'mss_data_scope',  '自定义数据', '2', 2, 0, 1), (13, 'mss_data_scope',  '本部门数据', '3', 3, 0, 1), (14, 'mss_data_scope',  '仅本人数据', '5', 4, 0, 1), (15, 'sys_dept_type',   '前台经办', '1', 1, 1, 1), (16, 'sys_dept_type',   '审核稽核', '2', 2, 0, 1), (17, 'sys_dept_type',   '基金财务', '3', 3, 0, 1), (18, 'sys_dept_type',   '综合管理', '4', 4, 0, 1), (19, 'sys_emp_type',    '经办员', '1', 1, 1, 1), (20, 'sys_emp_type',    '审核员', '2', 2, 0, 1), (21, 'sys_emp_type',    '管理员', '3', 3, 0, 1), (22, 'sys_emp_type',    '其他',   '4', 4, 0, 1), (23, 'mss_common_status','停用', '0', 1, 0, 1), (24, 'mss_common_status','启用', '1', 2, 1, 1), (25, 'mss_menu_visible', '隐藏', '0', 1, 0, 1), (26, 'mss_menu_visible', '显示', '1', 2, 1, 1), (27, 'sys_hospital_title', '主任医师', '1', 1, 0, 1), (28, 'sys_hospital_title', '副主任医师', '2', 2, 0, 1), (29, 'sys_hospital_title', '主治医师', '3', 3, 0, 1), (30, 'sys_hospital_title', '住院医师', '4', 4, 0, 1), (31, 'sys_hospital_title', '主任药师', '5', 5, 0, 1), (32, 'sys_hospital_title', '副主任药师', '6', 6, 0, 1), (33, 'sys_hospital_title', '主管药师', '7', 7, 0, 1), (34, 'sys_hospital_title', '药师', '8', 8, 0, 1), (35, 'sys_hospital_title', '主任护师', '9', 9, 0, 1), (36, 'sys_hospital_title', '副主任护师', '10', 10, 0, 1), (37, 'sys_hospital_title', '主管护师', '11', 11, 0, 1), (38, 'sys_hospital_title', '护师', '12', 12, 0, 1), (39, 'hospital_position', '院长', '1', 1, 0, 1), (40, 'hospital_position', '副院长', '2', 2, 0, 1), (41, 'hospital_position', '科室主任', '3', 3, 0, 1), (42, 'hospital_position', '科室副主任', '4', 4, 0, 1), (43, 'hospital_position', '组长', '5', 5, 0, 1), (44, 'hospital_position', '普通员工', '6', 6, 1, 1), (45, 'his_education', '博士研究生', '1', 1, 0, 1), (46, 'his_education', '硕士研究生', '2', 2, 0, 1), (47, 'his_education', '本科', '3', 3, 1, 1), (48, 'his_education', '大专', '4', 4, 0, 1), (49, 'his_education', '中专', '5', 5, 0, 1), (50, 'his_emp_cert_type', '医师执业证书', '1', 1, 0, 1), (51, 'his_emp_cert_type', '护士执业证书', '2', 2, 0, 1), (52, 'his_emp_cert_type', '药师执业证书', '3', 3, 0, 1), (53, 'his_emp_cert_type', '卫生专业技术资格证书', '4', 4, 0, 1), (54, 'his_emp_cert_type', '其他', '9', 9, 0, 1), (55, 'his_emp_cert_org', '国家卫生健康委员会', '1', 1, 0, 1), (56, 'his_emp_cert_org', '国家药品监督管理局', '2', 2, 0, 1), (57, 'his_emp_cert_org', '省级卫生健康委员会', '3', 3, 0, 1), (58, 'his_emp_cert_org', '市级卫生健康委员会', '4', 4, 0, 1), (59, 'his_emp_cert_org', '其他', '9', 9, 0, 1);

INSERT INTO sys_dict_data (id,dict_type,dict_label,dict_value,dict_sort,is_default,status,dict_source)
SELECT 5336,'sys_gender','男','1',1,1,1,1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='sys_gender' AND d.dict_value='1');

INSERT INTO sys_dict_data (id,dict_type,dict_label,dict_value,dict_sort,is_default,status,dict_source)
SELECT 5337,'sys_gender','女','2',2,0,1,1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='sys_gender' AND d.dict_value='2');

INSERT INTO sys_dict_data (id,dict_type,dict_label,dict_value,dict_sort,is_default,status,dict_source)
SELECT 5338,'sys_gender','未知','9',3,0,1,1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='sys_gender' AND d.dict_value='9');

INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, dict_source)
SELECT 5341,'mis_filing_reason','异地安置退休人员','1',1,0,1,1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_reason' AND d.dict_value='1');

INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, dict_source)
SELECT 5342,'mis_filing_reason','异地长期居住人员','2',2,0,1,1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_reason' AND d.dict_value='2');

INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, dict_source)
SELECT 5343,'mis_filing_reason','常驻异地工作人员','3',3,0,1,1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_reason' AND d.dict_value='3');

INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, dict_source)
SELECT 5344,'mis_filing_reason','异地转诊人员','4',4,1,1,1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_reason' AND d.dict_value='4');

INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, dict_source)
SELECT 5345,'mis_filing_reason','异地急诊抢救人员','5',5,0,1,1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_reason' AND d.dict_value='5');

INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, dict_source)
SELECT 5346,'mis_filing_reason','其他跨省临时外出就医人员','6',6,0,1,1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_reason' AND d.dict_value='6');

INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, list_class, dict_source)
SELECT 5351,'mis_filing_status','审核中','0',1,1,1,'warning',1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_status' AND d.dict_value='0');

INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, list_class, dict_source)
SELECT 5352,'mis_filing_status','已备案','1',2,0,1,'success',1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_status' AND d.dict_value='1');

INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, list_class, dict_source)
SELECT 5353,'mis_filing_status','已失效','2',3,0,1,'info',1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_status' AND d.dict_value='2');

INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, list_class, dict_source)
SELECT 5354,'mis_filing_status','已撤销','3',4,0,1,'info',1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_status' AND d.dict_value='3');

INSERT INTO sys_dict_data (id, dict_type, dict_label, dict_value, dict_sort, is_default, status, list_class, dict_source)
SELECT 5355,'mis_filing_status','已驳回','4',5,0,1,'danger',1 FROM DUAL
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_data d WHERE d.dict_type='mis_filing_status' AND d.dict_value='4');

COMMIT;
