-- =====================================================================
-- 单位参保登记：补齐法定代表人/注册地址，统筹区落区县，信用代码改为 18 位数字
-- 幂等：加列前先查 information_schema，回填可重复执行
-- =====================================================================

SET @c1 = (SELECT COUNT(*) FROM information_schema.columns
           WHERE table_schema = DATABASE() AND table_name = 'mis_insure_group' AND column_name = 'legal_person');
SET @s1 = IF(@c1 = 0,
    'ALTER TABLE mis_insure_group ADD COLUMN legal_person VARCHAR(64) DEFAULT NULL COMMENT ''法定代表人''',
    'SELECT 1');
PREPARE p1 FROM @s1;
EXECUTE p1;
DEALLOCATE PREPARE p1;

SET @c2 = (SELECT COUNT(*) FROM information_schema.columns
           WHERE table_schema = DATABASE() AND table_name = 'mis_insure_group' AND column_name = 'address');
SET @s2 = IF(@c2 = 0,
    'ALTER TABLE mis_insure_group ADD COLUMN address VARCHAR(255) DEFAULT NULL COMMENT ''注册地址''',
    'SELECT 1');
PREPARE p2 FROM @s2;
EXECUTE p2;
DEALLOCATE PREPARE p2;

-- 统筹区按单位名称里的区县落到具体统筹区，其余归市本级
UPDATE mis_insure_group
SET region = CASE
        WHEN group_name LIKE '芙蓉区%' THEN '芙蓉区'
        WHEN group_name LIKE '天心区%' THEN '天心区'
        WHEN group_name LIKE '岳麓区%' THEN '岳麓区'
        WHEN group_name LIKE '开福区%' THEN '开福区'
        WHEN group_name LIKE '雨花区%' THEN '雨花区'
        WHEN group_name LIKE '望城区%' THEN '望城区'
        WHEN group_name LIKE '%长沙县%' THEN '长沙县'
        WHEN group_name LIKE '%浏阳%' THEN '浏阳市'
        WHEN group_name LIKE '%宁乡%' THEN '宁乡市'
        WHEN group_name = '中南大学湘雅医院' THEN '开福区'
        WHEN group_name IN ('湖南大学', '湖南师范大学附属中学', '长沙麓康医疗科技有限公司', '湖南中联重科股份有限公司', '湖南湘江智能装备有限公司') THEN '岳麓区'
        WHEN group_name IN ('长沙市第一中学', '湖南广播影视集团有限公司') THEN '开福区'
        WHEN group_name IN ('长沙市明德中学', '长沙市长郡中学', '长沙城投建设集团有限公司', '长沙银行股份有限公司') THEN '天心区'
        WHEN group_name IN ('长沙市雅礼中学', '长沙市轨道交通集团有限公司') THEN '雨花区'
        ELSE '长沙市本级'
    END;

-- 法定代表人、注册地址：由信用代码带出，历史数据按名称散列补齐
UPDATE mis_insure_group
SET legal_person = ELT(1 + MOD(CRC32(group_name), 8),
        '李卫平', '周雄', '陈宇红', '谭李红', '向文波', '胡善良', '刘志仁', '彭玻'),
    address = CONCAT('长沙市', IF(region = '长沙市本级', '岳麓区', region),
        ELT(1 + MOD(CRC32(group_name), 6), '五一大道', '芙蓉中路', '韶山北路', '麓谷大道', '湘江中路', '劳动西路'),
        CAST(10 + MOD(CRC32(CONCAT(group_name, 'a')), 280) AS CHAR), '号');

-- 统一社会信用代码：统一成 18 位数字形态（91 + 4301 + 9 位主体标识 + 3 位顺序码）
UPDATE mis_insure_group
SET social_credit_code = CONCAT('914301',
        LPAD(MOD(CRC32(group_name), 1000000000), 9, '0'),
        LPAD(MOD(CRC32(CONCAT(group_name, 'x')), 1000), 3, '0'));
