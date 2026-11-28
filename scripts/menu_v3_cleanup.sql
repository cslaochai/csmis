-- ============================================================
-- 菜单 v3：清理错位菜单（幂等，可重复执行）
--
-- 判定原则：一条菜单必须对应经办机构对外的一次业务动作。
-- 处理对象是「医院院内作业」的页面一律下掉；能力本身确有监管价值的，
-- 换口径后并入监管域，而不是一删了之。
--
-- 本次动作：
--   1. 停用 3 个院内作业页：门诊窗口结算(21)、住院窗口结算(22)、库存盘点(152)
--   2. 「机构端演示」分组(313) 清空后停用
--   3. 药品耗材进销存(33) 从「机构端演示」移入「专项监管」(214)，
--      改名「药品耗材进销存监测」，口径从"管库房"换成"管上传数据"
--   4. 术语对齐：科室管理 -> 内设机构；员工管理 -> 人员档案
--   5. 进销存监测向审核员补授权（原来只挂在 admin 名下）
-- ============================================================

-- 1. 停用院内作业页
UPDATE sys_menu SET status = 0, is_visible = 0, update_time = NOW()
 WHERE id IN (21, 22, 152);
DELETE rm FROM sys_role_menu rm WHERE rm.menu_id IN (21, 22, 152);

-- 2. 机构端演示分组停用（下属页面已全部迁出或停用）
UPDATE sys_menu SET status = 0, is_visible = 0, update_time = NOW()
 WHERE id = 313;
DELETE rm FROM sys_role_menu rm WHERE rm.menu_id = 313;

-- 3. 进销存移入专项监管并换口径（menu_key 唯一，改名后不再重复命中）
UPDATE sys_menu
   SET parent_id = 214,
       menu_name = '药品耗材进销存监测',
       path = '/supervise/stock',
       component = 'stock/StockView',
       menu_key = 'supervise.stock',
       icon = 'Box',
       sort_order = 5,
       remark = '定点机构进销存上传数据比对（上传完整性、进销存与结算量差异）',
       update_time = NOW()
 WHERE id = 33 AND menu_key = 'stock.manage';

-- 4. 术语对齐：局端叫内设机构和人员，不叫科室和员工
UPDATE sys_menu SET menu_name = '内设机构', update_time = NOW() WHERE id = 96;
UPDATE sys_menu SET menu_name = '人员档案', update_time = NOW() WHERE id = 97;

-- 5. 进销存监测补授权：审核员补一条（admin 的授权在种子数据里已有）
--    该表 id 无自增，必须显式指定，否则会写入 id=0 的脏行
INSERT IGNORE INTO sys_role_menu (id, role_id, menu_id)
SELECT 1170, r.id, 33 FROM sys_role r
 WHERE r.role_code = 'MSS_AUDITOR' AND r.status = 1;
