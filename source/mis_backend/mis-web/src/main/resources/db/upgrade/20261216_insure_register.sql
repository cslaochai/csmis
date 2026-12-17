-- =====================================================================
-- 参保登记闭环：单位参保登记 / 人员增减变更 / 缴费基数申报
-- 1. 从参保库汇总单位，建单位参保登记档案（21 家）
-- 2. 参保起始日期按「出生年+22（职工）/ +3（居民）」推算，避免 1.7 万人全部今天参保
-- 3. 生成参保、停保、恢复、信息变更四类变更台账，停保人员同步落到参保档案
-- 4. 按单位 × 年度生成缴费基数申报（2023-2025 已缴费 / 2026 已审核 & 待审核）
-- 5. 菜单：参保与账户 → 参保登记
-- 幂等：先清掉初始化数据再重建，可重复执行
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. 单位参保登记
-- ---------------------------------------------------------------------
INSERT INTO mis_insure_group
    (id, group_code, group_name, group_type, social_credit_code, contact_name, contact_phone,
     region, insured_count, status, create_by, create_time, update_by, update_time)
SELECT 1950000000000000000 + CONV(SUBSTRING(MD5(u.unit_name), 1, 15), 16, 10),
       CONCAT('G', LPAD(ROW_NUMBER() OVER (ORDER BY u.unit_name), 4, '0')),
       u.unit_name,
       CASE
           WHEN u.unit_name LIKE '%社区%' THEN 4
           WHEN u.unit_name LIKE '%有限公司%' OR u.unit_name LIKE '%集团%' OR u.unit_name LIKE '%银行%' THEN 2
           WHEN u.unit_name LIKE '%大学%' OR u.unit_name LIKE '%中学%' OR u.unit_name LIKE '%医院%'
                OR u.unit_name LIKE '%台%' OR u.unit_name LIKE '%校%' OR u.unit_name LIKE '%幼儿园%' THEN 1
           ELSE 2
       END,
       CONCAT('91', LPAD(MOD(CRC32(u.unit_name), 1000000000000000), 16, '0')),
       ELT(1 + MOD(CRC32(u.unit_name), 8),
           '张建国', '李慧敏', '王志强', '刘晓梅', '陈国庆', '周雅琴', '杨海涛', '黄丽君'),
       CONCAT('1', 3 + MOD(CRC32(u.unit_name), 7), LPAD(MOD(CRC32(u.unit_name) * 7, 100000000), 9, '0')),
       '长沙市',
       u.cnt,
       1,
       '系统初始化', '2025-01-05 09:00:00', '系统初始化', NOW()
FROM (SELECT unit_name, COUNT(*) AS cnt
      FROM mis_insured_person
      WHERE unit_name IS NOT NULL AND unit_name <> '' AND person_status = 1
      GROUP BY unit_name) u
WHERE NOT EXISTS (SELECT 1 FROM mis_insure_group g WHERE g.group_name = u.unit_name);

-- ---------------------------------------------------------------------
-- 2. 参保起始日期推算：职工 22 岁参加工作、学生 6 岁入学、其他居民出生即随户参保
-- ---------------------------------------------------------------------
UPDATE mis_insured_person p
SET p.insured_date = LEAST(
        GREATEST(
            DATE_ADD(STR_TO_DATE(CONCAT(
                    IFNULL(YEAR(STR_TO_DATE(SUBSTRING(p.id_card, 7, 8), '%Y%m%d')), 1985)
                    + CASE WHEN p.insurance_type = '2' THEN 22
                           WHEN p.person_type = '32' THEN 6
                           ELSE 0 END, '-01-01'), '%Y-%m-%d'),
                INTERVAL MOD(CRC32(p.id_card), 240) DAY),
            '2008-01-01'),
        CURRENT_DATE)
WHERE p.id_card IS NOT NULL
  AND CHAR_LENGTH(p.id_card) = 18
  AND STR_TO_DATE(SUBSTRING(p.id_card, 7, 8), '%Y%m%d') IS NOT NULL;

-- 因「22 岁未到」被压到今天的在职人员，回撤到近一年内的某天，避免台账首屏全是同一天
UPDATE mis_insured_person p
SET p.insured_date = GREATEST(DATE_SUB(CURDATE(), INTERVAL MOD(CRC32(p.id_card), 280) DAY), '2025-01-01')
WHERE p.insured_date = CURDATE()
  AND p.create_time < CURDATE();

-- ---------------------------------------------------------------------
-- 3. 参保变更台账（重建初始化数据）
-- ---------------------------------------------------------------------
DELETE FROM mis_insure_change WHERE operator IN ('系统初始化', '张文华', '李静');

-- 3.1 参保登记
INSERT INTO mis_insure_change
    (id, id_card, person_name, change_type, before_value, after_value, change_reason,
     effective_date, operator, oper_time, create_by, create_time, update_by, update_time)
SELECT 1960000000000000000 + CONV(SUBSTRING(MD5(p.id_card), 1, 15), 16, 10),
       p.id_card,
       p.name,
       '参保',
       '未参保',
       CONCAT('参保单位=', IFNULL(p.unit_name, '-'), '，人员类别=', IFNULL(p.person_type, '-'),
              '，缴费基数=', FORMAT(IFNULL(p.pay_base, 0), 2)),
       IF(p.insurance_type = '2', '单位新参保登记', '居民参保登记'),
       p.insured_date,
       ELT(1 + MOD(CRC32(p.id_card), 3), '张文华', '李静', '系统初始化'),
       TIMESTAMP(p.insured_date, SEC_TO_TIME(32400 + MOD(CRC32(p.id_card), 28800))),
       '系统初始化', NOW(), '系统初始化', NOW()
FROM mis_insured_person p
WHERE p.id_card IS NOT NULL AND p.insured_date IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM mis_insure_change c
                  WHERE c.id_card = p.id_card AND c.change_type = '参保');

-- 3.2 停保（约 1/9）
INSERT INTO mis_insure_change
    (id, id_card, person_name, change_type, before_value, after_value, change_reason,
     effective_date, operator, oper_time, create_by, create_time, update_by, update_time)
SELECT 1980000000000000000 + CONV(SUBSTRING(MD5(CONCAT(p.id_card, 'STOP')), 1, 15), 16, 10),
       p.id_card, p.name, '停保', '正常参保', '停保，待遇暂停',
       ELT(1 + MOD(CRC32(CONCAT(p.id_card, 'r')), 3), '离职减员', '单位停保同步中止参保', '跨统筹区转出'),
       DATE_ADD(p.insured_date, INTERVAL 500 DAY),
       ELT(1 + MOD(CRC32(CONCAT(p.id_card, 'o')), 3), '张文华', '李静', '系统初始化'),
       TIMESTAMP(DATE_ADD(p.insured_date, INTERVAL 500 DAY),
                 SEC_TO_TIME(32400 + MOD(CRC32(CONCAT(p.id_card, 't')), 28800))),
       '系统初始化', NOW(), '系统初始化', NOW()
FROM mis_insured_person p
WHERE p.id_card IS NOT NULL AND p.insured_date IS NOT NULL
  AND MOD(CRC32(p.id_card), 9) = 0
  AND DATE_ADD(p.insured_date, INTERVAL 500 DAY) <= CURRENT_DATE
  AND NOT EXISTS (SELECT 1 FROM mis_insure_change c
                  WHERE c.id_card = p.id_card AND c.change_type = '停保');

-- 3.3 恢复（停保人员里一半又回来）
INSERT INTO mis_insure_change
    (id, id_card, person_name, change_type, before_value, after_value, change_reason,
     effective_date, operator, oper_time, create_by, create_time, update_by, update_time)
SELECT 1990000000000000000 + CONV(SUBSTRING(MD5(CONCAT(p.id_card, 'BACK')), 1, 15), 16, 10),
       p.id_card, p.name, '恢复', '停保', '正常参保，待遇恢复',
       '重新入职，恢复参保关系',
       DATE_ADD(p.insured_date, INTERVAL 545 DAY),
       ELT(1 + MOD(CRC32(CONCAT(p.id_card, 'o')), 3), '张文华', '李静', '系统初始化'),
       TIMESTAMP(DATE_ADD(p.insured_date, INTERVAL 545 DAY),
                 SEC_TO_TIME(32400 + MOD(CRC32(CONCAT(p.id_card, 't')), 28800))),
       '系统初始化', NOW(), '系统初始化', NOW()
FROM mis_insured_person p
WHERE p.id_card IS NOT NULL AND p.insured_date IS NOT NULL
  AND MOD(CRC32(p.id_card), 9) = 0
  AND MOD(CRC32(CONCAT(p.id_card, 'b')), 2) = 0
  AND DATE_ADD(p.insured_date, INTERVAL 545 DAY) <= CURRENT_DATE
  AND NOT EXISTS (SELECT 1 FROM mis_insure_change c
                  WHERE c.id_card = p.id_card AND c.change_type = '恢复');

-- 3.4 信息变更（约 1/25，联系电话变更）
INSERT INTO mis_insure_change
    (id, id_card, person_name, change_type, before_value, after_value, change_reason,
     effective_date, operator, oper_time, create_by, create_time, update_by, update_time)
SELECT 2000000000000000000 + CONV(SUBSTRING(MD5(CONCAT(p.id_card, 'INFO')), 1, 15), 16, 10),
       p.id_card, p.name, '信息变更',
       CONCAT('联系电话=', CONCAT('13', LPAD(MOD(CRC32(p.id_card), 100000000), 9, '0'))),
       CONCAT('联系电话=', IFNULL(p.phone, '-'), '，联系地址=', IFNULL(p.address, '-')),
       '参保人联系方式更新',
       DATE_ADD(p.insured_date, INTERVAL 300 DAY),
       ELT(1 + MOD(CRC32(CONCAT(p.id_card, 'o')), 3), '张文华', '李静', '系统初始化'),
       TIMESTAMP(DATE_ADD(p.insured_date, INTERVAL 300 DAY),
                 SEC_TO_TIME(32400 + MOD(CRC32(CONCAT(p.id_card, 't')), 28800))),
       '系统初始化', NOW(), '系统初始化', NOW()
FROM mis_insured_person p
WHERE p.id_card IS NOT NULL AND p.insured_date IS NOT NULL
  AND MOD(CRC32(p.id_card), 25) = 1
  AND DATE_ADD(p.insured_date, INTERVAL 300 DAY) <= CURRENT_DATE
  AND NOT EXISTS (SELECT 1 FROM mis_insure_change c
                  WHERE c.id_card = p.id_card AND c.change_type = '信息变更');

-- 3.5 台账与参保档案对齐：只有停保、没有恢复记录的人置为停保
UPDATE mis_insured_person p
SET p.person_status = 0,
    p.treat_status = 0,
    p.status_remark = '离职减员（变更台账：停保未恢复）'
WHERE p.person_status = 1
  AND EXISTS (SELECT 1 FROM mis_insure_change c
              WHERE c.id_card = p.id_card AND c.change_type = '停保')
  AND NOT EXISTS (SELECT 1 FROM mis_insure_change c2
                  WHERE c2.id_card = p.id_card AND c2.change_type = '恢复');

-- 单位参保人数按最新的在保人数回填
UPDATE mis_insure_group g
SET g.insured_count = (SELECT COUNT(*) FROM mis_insured_person p
                       WHERE p.unit_name = g.group_name AND p.person_status = 1),
    g.update_time = NOW();

-- ---------------------------------------------------------------------
-- 4. 缴费基数申报（2023-2025 已缴费 / 2026 部分已审核、部分待审核）
-- ---------------------------------------------------------------------
INSERT INTO mis_pay_base
    (id, group_code, group_name, pay_year, declare_base, person_count, declare_amount,
     status, declare_time, reviewer, create_by, create_time, update_by, update_time)
SELECT 1970000000000000000 + CONV(SUBSTRING(MD5(CONCAT(g.group_code, '-', y.yr)), 1, 15), 16, 10),
       g.group_code, g.group_name, y.yr,
       s.base_sum, s.person_cnt, ROUND(s.base_sum * 0.10, 2),
       CASE WHEN y.yr <> '2026' THEN 3
            WHEN g.group_code IN ('G0005', 'G0012', 'G0015') THEN 1
            ELSE 2 END,
       DATE_ADD(STR_TO_DATE(CONCAT(y.yr, '-01-05'), '%Y-%m-%d'), INTERVAL MOD(CRC32(g.group_code), 18) DAY)
           + INTERVAL MOD(CRC32(CONCAT(g.group_code, 'h')), 28800) SECOND,
       CASE WHEN y.yr <> '2026' OR g.group_code IN ('G0005', 'G0012', 'G0015') THEN NULL
            ELSE 'admin001' END,
       '系统初始化', NOW(), '系统初始化', NOW()
FROM mis_insure_group g
JOIN (SELECT '2026' AS yr UNION ALL SELECT '2025' UNION ALL SELECT '2024' UNION ALL SELECT '2023') y
JOIN (SELECT unit_name,
             SUM(IFNULL(pay_base, 0)) AS base_sum,
             COUNT(*) AS person_cnt
      FROM mis_insured_person
      WHERE person_status = 1 AND insurance_type = '2'
      GROUP BY unit_name) s ON s.unit_name = g.group_name
WHERE s.person_cnt > 0
  -- 2026 年度留 G0009 未申报，供页面「申报基数」演示
  AND NOT (y.yr = '2026' AND g.group_code IN ('G0009'))
  AND NOT EXISTS (SELECT 1 FROM mis_pay_base b
                  WHERE b.group_code = g.group_code AND b.pay_year = y.yr);

-- 2026 年度保留 3 家「已申报待审核」，供审核流演示
UPDATE mis_pay_base SET status = 1, reviewer = NULL
WHERE pay_year = '2026' AND group_code IN ('G0005', 'G0012', 'G0015') AND status = 2;

-- ---------------------------------------------------------------------
-- 5. 菜单：参保与账户 → 参保登记（排在参保人管理之后）
-- ---------------------------------------------------------------------
INSERT INTO sys_menu (id, parent_id, menu_name, sort_order, menu_type, path, component,
                      menu_key, icon, permission, is_visible, status, del_flag, create_time, update_time)
SELECT 1033, 300, '参保登记', 2, 1, '/insured/register', 'insured/InsureRegisterView',
       'insured:register', 'OfficeBuilding', 'insure:register:list', 1, 1, 0, NOW(), NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_menu WHERE id = 1033);

UPDATE sys_menu SET sort_order = 3 WHERE id = 32;
UPDATE sys_menu SET sort_order = 4 WHERE id = 1031;
UPDATE sys_menu SET sort_order = 5 WHERE id = 1032;

INSERT INTO sys_role_menu (id, role_id, menu_id, create_time, update_time)
SELECT 1305, 1, 1033, NOW(), NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id = 1 AND menu_id = 1033);

INSERT INTO sys_role_menu (id, role_id, menu_id, create_time, update_time)
SELECT 1306, 2, 1033, NOW(), NOW()
WHERE NOT EXISTS (SELECT 1 FROM sys_role_menu WHERE role_id = 2 AND menu_id = 1033);
