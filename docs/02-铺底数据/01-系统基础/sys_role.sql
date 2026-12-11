-- =====================================================================
-- 铺底数据 · 01-系统基础
-- 表：sys_role.sql   角色
-- 说明：28 个角色：领导 2 / 受理 4 / 复核 4 / 财务 3 / 监督 3 / 支撑 4 / 专项 4 / 外部 4
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 角色：28 个（经办 24 + 外部 4），覆盖受理、复核、财务、监督、支撑、外部六类
-- 原 3 个角色沿用 id，仅更名与调整数据范围，避免影响已授权数据
UPDATE sys_role SET role_name = '系统管理员', data_scope = 1, sort_order = 1 WHERE role_code = 'MSS_ADMIN';
UPDATE sys_role SET role_name = '综合受理员', data_scope = 3, sort_order = 2 WHERE role_code = 'MSS_OPERATOR';
UPDATE sys_role SET role_name = '稽核员', data_scope = 3, sort_order = 3 WHERE role_code = 'MSS_AUDITOR';

INSERT IGNORE INTO sys_role (id, role_code, role_name, role_type, data_scope, sort_order, status, remark) VALUES
(1, 'MSS_ADMIN', '系统管理员', 1, 1, 1, 1, '平台账号、权限与参数维护'),(2, 'MSS_OPERATOR', '综合受理员', 1, 3, 2, 1, '前台综合柜员，受理参保、待遇、结算、报销业务'),(3, 'MSS_AUDITOR', '稽核员', 1, 3, 3, 1, '疑点核查、飞检与违规追回'),(4, 'MSS_DIRECTOR', '中心主任', 1, 1, 4, 1, '全局查看与审批'),(5, 'MSS_DEPUTY', '分管副主任', 1, 1, 5, 1, '分管业务域查看与审批'),(6, 'MSS_INSURED_CLERK', '参保登记员', 1, 3, 6, 1, '单位与个人参保登记、信息变更'),(7, 'MSS_INSURED_REVIEW', '参保复核员', 1, 3, 7, 1, '参保登记复核、账户划拨复核'),(8, 'MSS_BENEFIT_CLERK', '待遇受理员', 1, 3, 8, 1, '慢特病、异地备案、待遇资格受理'),(9, 'MSS_BENEFIT_REVIEW', '待遇复核员', 1, 3, 9, 1, '待遇核定复核、费用审核'),(10, 'MSS_SETTLE_CLERK', '结算经办员', 1, 3, 10, 1, '月度结算、清单接收与拨付发起'),(11, 'MSS_SETTLE_REVIEW', '结算复核员', 1, 3, 11, 1, '结算单复核、费用审核'),(12, 'MSS_CLAIM_CLERK', '报销受理员', 1, 3, 12, 1, '零星报销受理与录入'),(13, 'MSS_ACCOUNTANT', '基金会计', 1, 3, 13, 1, '基金账务处理与月结'),(14, 'MSS_CASHIER', '出纳', 1, 3, 14, 1, '拨付执行与银行对账'),(15, 'MSS_FUND_CHECK', '基金核算员', 1, 3, 15, 1, '基金预算、决算与运行分析'),(16, 'MSS_ENFORCER', '执法人员', 1, 3, 16, 1, '现场检查、双随机、行政处罚'),(17, 'MSS_CREDIT', '信用管理员', 1, 3, 17, 1, '定点机构信用评价与惩戒'),(18, 'MSS_DEPT_HEAD', '科室负责人', 1, 3, 18, 1, '本科室业务审批与人员管理'),(19, 'MSS_STAT', '统计员', 1, 3, 19, 1, '报表编制与运行监测'),(20, 'MSS_SECURITY', '安全管理员', 1, 1, 20, 1, '账号权限、日志审计与安全策略'),(21, 'MSS_ARCHIVIST', '档案管理员', 1, 3, 21, 1, '业务档案归集与调阅'),(22, 'MSS_PRICE_CLERK', '集采经办员', 1, 3, 22, 1, '药品耗材集采、目录与价格管理'),(23, 'MSS_SPECIAL_CLERK', '特病经办员', 1, 3, 23, 1, '门诊慢特病认定与待遇管理'),(24, 'MSS_CARE_CLERK', '长护经办员', 1, 3, 24, 1, '长期护理保险与医疗救助经办'),(25, 'MSS_HOSPITAL', '定点医院', 1, 5, 25, 1, '外部用户：定点医疗机构'),(26, 'MSS_PHARMACY', '定点药店', 1, 5, 26, 1, '外部用户：定点零售药店'),(27, 'MSS_EMPLOYER', '参保单位', 1, 5, 27, 1, '外部用户：参保单位经办人'),(28, 'MSS_PERSON', '参保人', 1, 5, 28, 1, '外部用户：参保个人');

COMMIT;
