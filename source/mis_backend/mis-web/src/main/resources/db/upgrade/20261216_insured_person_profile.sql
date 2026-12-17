-- =====================================================================
-- 增量升级：参保档案字段补全 + 个账期初划入流水
-- 库：mss_insurance    适用：已按旧版 schema.sql 建过库的环境（全新库直接用 schema.sql）
-- 执行：mysql -uroot -p mss_insurance < 20261216_insured_person_profile.sql
-- 特性：只加列/加索引/回填，不删列；重复执行时先执行第 0 步守卫（列已存在会报 1060，可忽略后从第 2 步继续）
-- =====================================================================

-- 1. 参保档案补列（人员编号 / 出生日期 / 人员类别 / 参保日期 / 参保单位 / 缴费基数 / 缴费月数 / 待遇状态 / 联系方式）
ALTER TABLE mis_insured_person
    ADD COLUMN person_no    VARCHAR(32)   DEFAULT NULL COMMENT '人员编号（医保业务编码）' AFTER id,
    ADD COLUMN birth_date   DATE          DEFAULT NULL COMMENT '出生日期' AFTER gender,
    ADD COLUMN person_type  VARCHAR(8)    DEFAULT NULL COMMENT '人员类别（11-在职职工 12-退休人员 13-灵活就业 31-居民成年 32-居民学生 33-居民儿童）' AFTER insurance_type,
    ADD COLUMN insured_date DATE          DEFAULT NULL COMMENT '首次参保日期' AFTER status_remark,
    ADD COLUMN unit_name    VARCHAR(128)  DEFAULT NULL COMMENT '参保单位/学校/社区' AFTER insured_date,
    ADD COLUMN pay_base     DECIMAL(12,2) DEFAULT 0 COMMENT '缴费基数' AFTER unit_name,
    ADD COLUMN pay_months   INT           DEFAULT 0 COMMENT '累计缴费月数' AFTER pay_base,
    ADD COLUMN treat_status INT           DEFAULT 1 COMMENT '待遇享受状态（1-正常享受 0-暂停享受）' AFTER pay_months,
    ADD COLUMN phone        VARCHAR(32)   DEFAULT NULL COMMENT '联系电话' AFTER treat_status,
    ADD COLUMN address      VARCHAR(255)  DEFAULT NULL COMMENT '联系地址' AFTER phone,
    ADD KEY idx_person_no (person_no),
    ADD KEY idx_person_update (update_time);

-- 2. 存量档案回填：人员编号、出生日期（取身份证第 7~14 位，29/30/31 日按当月天数压到月末）
UPDATE mis_insured_person
SET person_no  = CONCAT('P', id),
    birth_date = CASE
        WHEN CHAR_LENGTH(id_card) = 18
             AND CAST(SUBSTRING(id_card, 7, 4) AS UNSIGNED) BETWEEN 1900 AND 2025
             AND CAST(SUBSTRING(id_card, 11, 2) AS UNSIGNED) BETWEEN 1 AND 12
             AND CAST(SUBSTRING(id_card, 13, 2) AS UNSIGNED) BETWEEN 1 AND 31
            THEN STR_TO_DATE(CONCAT(
                    SUBSTRING(id_card, 7, 4), '-', SUBSTRING(id_card, 11, 2), '-',
                    LEAST(CAST(SUBSTRING(id_card, 13, 2) AS UNSIGNED),
                          DAY(LAST_DAY(CONCAT(SUBSTRING(id_card, 7, 4), '-', SUBSTRING(id_card, 11, 2), '-01'))))),
                 '%Y-%m-%d')
        END,
    insured_date = DATE(create_time),
    treat_status = IF(person_status = 1, 1, 0)
WHERE person_no IS NULL;

-- 3. 人员类别：职工按 60 岁分在职/退休，居民按年龄分成年/学生/儿童
UPDATE mis_insured_person
SET person_type = CASE
    WHEN insurance_type = '2' THEN
        IF(birth_date IS NOT NULL AND TIMESTAMPDIFF(YEAR, birth_date, CURDATE()) >= 60, '12', '11')
    WHEN insurance_type = '3' THEN
        CASE WHEN birth_date IS NULL THEN '31'
             WHEN TIMESTAMPDIFF(YEAR, birth_date, CURDATE()) < 7 THEN '33'
             WHEN TIMESTAMPDIFF(YEAR, birth_date, CURDATE()) < 23 THEN '32'
             ELSE '31' END
    ELSE '11' END
WHERE person_type IS NULL;

-- 4. 参保单位：职工落用人单位，居民落学校/幼儿园/社区
UPDATE mis_insured_person
SET unit_name = CASE
    WHEN insurance_type = '2' THEN ELT(1 + (id % 10),
        '长沙麓康医疗科技有限公司', '湖南湘江智能装备有限公司', '长沙城投建设集团有限公司',
        '湖南中联重科股份有限公司', '长沙银行股份有限公司', '湖南广播影视集团有限公司',
        '长沙市轨道交通集团有限公司', '湖南大学', '中南大学湘雅医院', '长沙市第一中学')
    WHEN person_type = '32' THEN ELT(1 + (id % 4),
        '长沙市雅礼中学', '湖南师范大学附属中学', '长沙市明德中学', '长沙市长郡中学')
    WHEN person_type = '33' THEN ELT(1 + (id % 3),
        '岳麓区第一幼儿园', '芙蓉区实验幼儿园', '雨花区机关幼儿园')
    ELSE ELT(1 + (id % 4),
        '岳麓区麓谷社区', '雨花区侯家塘社区', '芙蓉区五里牌社区', '天心区坡子街社区') END
WHERE unit_name IS NULL;

-- 5. 缴费基数 / 累计缴费月数 / 联系方式 / 地址（仿真分布，职工有基数、居民为 0）
UPDATE mis_insured_person
SET pay_base   = IF(insurance_type = '2', 5800 + (id % 13) * 400, 0),
    pay_months = IF(insurance_type = '2', 12 + (id % 180), (id % 36)),
    phone      = CONCAT('1', ELT(1 + (id % 5), '38', '39', '35', '37', '36'),
                        LPAD(id % 100000000, 8, '0')),
    address    = CONCAT('湖南省长沙市', ELT(1 + (id % 4), '岳麓区', '雨花区', '芙蓉区', '天心区'),
                        ELT(1 + (id % 5), '麓谷街道', '观沙岭街道', '侯家塘街道', '东塘街道', '望城坡街道'),
                        (id % 199 + 1), '号')
WHERE phone IS NULL;

-- 6. 个账期初划入：把存量余额补成可追溯的划入流水（一人一条，已有流水的跳过）
INSERT IGNORE INTO mis_account_txn
    (id, txn_no, id_card, person_name, txn_type, amount, balance_after, txn_time,
     reason, ref_no, status, create_time)
SELECT p.id,
       CONCAT('QC', p.id),
       p.id_card,
       p.name,
       1,
       p.account_balance,
       p.account_balance,
       p.create_time,
       '期初个人账户划入',
       CONCAT('OPEN-', p.id),
       1,
       p.create_time
FROM mis_insured_person p
WHERE p.account_balance > 0
  AND NOT EXISTS (SELECT 1 FROM mis_account_txn t WHERE t.id_card = p.id_card);

-- 7. 出生日期兜底：身份证第 7~14 位能拼出合法日期就照抄（不校验校验位，仿真底数的身份证校验位
--    本来就是错的），拼不出合法日期（早期底数是纯随机数字）才按位取模造一个，保证年龄一栏不留空。
UPDATE mis_insured_person
SET birth_date = CASE
        WHEN CHAR_LENGTH(id_card) = 18
             AND CAST(SUBSTRING(id_card, 7, 4) AS UNSIGNED) BETWEEN 1900 AND 2025
             AND CAST(SUBSTRING(id_card, 11, 2) AS UNSIGNED) BETWEEN 1 AND 12
             AND CAST(SUBSTRING(id_card, 13, 2) AS UNSIGNED) BETWEEN 1 AND 31
            THEN STR_TO_DATE(CONCAT(
                    SUBSTRING(id_card, 7, 4), '-', SUBSTRING(id_card, 11, 2), '-',
                    LEAST(CAST(SUBSTRING(id_card, 13, 2) AS UNSIGNED),
                          DAY(LAST_DAY(CONCAT(SUBSTRING(id_card, 7, 4), '-', SUBSTRING(id_card, 11, 2), '-01'))))),
                 '%Y-%m-%d')
        ELSE DATE(CONCAT(
            1935 + (CAST(SUBSTRING(id_card, 7, 4) AS UNSIGNED) % 90), '-',
            1 + (CAST(SUBSTRING(id_card, 11, 2) AS UNSIGNED) % 12), '-',
            1 + (CAST(SUBSTRING(id_card, 13, 2) AS UNSIGNED) % 28)))
    END
WHERE birth_date IS NULL
  AND CHAR_LENGTH(id_card) >= 14;

-- 8. 人员类别 / 参保单位 兜底（第 7 步补出出生日期后，此前落空的类别与单位重新算一遍）
UPDATE mis_insured_person
SET person_type = CASE
    WHEN insurance_type = '2' THEN
        IF(birth_date IS NOT NULL AND TIMESTAMPDIFF(YEAR, birth_date, CURDATE()) >= 60, '12', '11')
    WHEN insurance_type = '3' THEN
        CASE WHEN birth_date IS NULL THEN '31'
             WHEN TIMESTAMPDIFF(YEAR, birth_date, CURDATE()) < 7 THEN '33'
             WHEN TIMESTAMPDIFF(YEAR, birth_date, CURDATE()) < 23 THEN '32'
             ELSE '31' END
    ELSE '11' END
WHERE person_type IS NULL OR (person_type = '11' AND birth_date IS NOT NULL
      AND TIMESTAMPDIFF(YEAR, birth_date, CURDATE()) >= 60);

UPDATE mis_insured_person
SET unit_name = CASE
    WHEN insurance_type = '2' THEN ELT(1 + (id % 10),
        '长沙麓康医疗科技有限公司', '湖南湘江智能装备有限公司', '长沙城投建设集团有限公司',
        '湖南中联重科股份有限公司', '长沙银行股份有限公司', '湖南广播影视集团有限公司',
        '长沙市轨道交通集团有限公司', '湖南大学', '中南大学湘雅医院', '长沙市第一中学')
    WHEN person_type = '32' THEN ELT(1 + (id % 4),
        '长沙市雅礼中学', '湖南师范大学附属中学', '长沙市明德中学', '长沙市长郡中学')
    WHEN person_type = '33' THEN ELT(1 + (id % 3),
        '岳麓区第一幼儿园', '芙蓉区实验幼儿园', '雨花区机关幼儿园')
    ELSE ELT(1 + (id % 4),
        '岳麓区麓谷社区', '雨花区侯家塘社区', '芙蓉区五里牌社区', '天心区坡子街社区') END
WHERE unit_name IS NULL OR unit_name = '';
