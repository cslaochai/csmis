-- ============================================================
-- 异地就医备案 P0 改造
--   1. 备案原因 / 备案状态 字典化（码值入库，中文只做展示）
--   2. 参保地 / 就医地 落行政区划代码（sys_area）
--   3. 就医医院 落定点机构编码（mis_agreement.medins_code）
-- 幂等，可重复执行。
-- 执行：java -cp <mysql-connector-j.jar> DbTool.java file scripts/filing_p0_upgrade.sql
-- ============================================================

-- ---------- 1. mis_filing 新增码值列（逐列判重） ----------

SET @ddl = IF((SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema=DATABASE() AND table_name='mis_filing' AND column_name='insurance_area_code')=0,
  'ALTER TABLE mis_filing ADD COLUMN insurance_area_code VARCHAR(32) DEFAULT NULL COMMENT ''参保地行政区划代码'' AFTER insurance_area',
  'SELECT 1');
PREPARE st FROM @ddl; EXECUTE st; DEALLOCATE PREPARE st;

SET @ddl = IF((SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema=DATABASE() AND table_name='mis_filing' AND column_name='to_area_code')=0,
  'ALTER TABLE mis_filing ADD COLUMN to_area_code VARCHAR(32) DEFAULT NULL COMMENT ''就医地行政区划代码'' AFTER from_area',
  'SELECT 1');
PREPARE st FROM @ddl; EXECUTE st; DEALLOCATE PREPARE st;

SET @ddl = IF((SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema=DATABASE() AND table_name='mis_filing' AND column_name='medins_code')=0,
  'ALTER TABLE mis_filing ADD COLUMN medins_code VARCHAR(32) DEFAULT NULL COMMENT ''异地定点医疗机构编码'' AFTER hospital',
  'SELECT 1');
PREPARE st FROM @ddl; EXECUTE st; DEALLOCATE PREPARE st;

SET @ddl = IF((SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema=DATABASE() AND table_name='mis_filing' AND column_name='reason_code')=0,
  'ALTER TABLE mis_filing ADD COLUMN reason_code VARCHAR(8) DEFAULT NULL COMMENT ''备案原因码值（字典 mis_filing_reason）'' AFTER reason',
  'SELECT 1');
PREPARE st FROM @ddl; EXECUTE st; DEALLOCATE PREPARE st;

-- ---------- 2. status 由中文字符串改为码值 ----------

SET @ddl = IF((SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema=DATABASE() AND table_name='mis_filing'
        AND column_name='status' AND data_type IN ('varchar','char','text'))=1,
  'UPDATE mis_filing SET status = CASE status WHEN ''审核中'' THEN ''0'' WHEN ''已备案'' THEN ''1'' WHEN ''已失效'' THEN ''2'' WHEN ''已撤销'' THEN ''3'' WHEN ''已驳回'' THEN ''4'' ELSE ''0'' END WHERE status IN (''审核中'',''已备案'',''已失效'',''已撤销'',''已驳回'')',
  'SELECT 1');
PREPARE st FROM @ddl; EXECUTE st; DEALLOCATE PREPARE st;

SET @ddl = IF((SELECT COUNT(*) FROM information_schema.columns
      WHERE table_schema=DATABASE() AND table_name='mis_filing'
        AND column_name='status' AND data_type IN ('varchar','char','text'))=1,
  'ALTER TABLE mis_filing MODIFY COLUMN status TINYINT NOT NULL DEFAULT 0 COMMENT ''状态（0-审核中 1-已备案 2-已失效 3-已撤销 4-已驳回）''',
  'SELECT 1');
PREPARE st FROM @ddl; EXECUTE st; DEALLOCATE PREPARE st;

-- ---------- 3. 存量数据回填 ----------

UPDATE mis_filing
   SET reason_code = CASE reason
                       WHEN '异地安置退休' THEN '1'
                       WHEN '异地长期居住' THEN '2'
                       WHEN '常驻异地工作' THEN '3'
                       WHEN '异地转诊就医' THEN '4'
                       WHEN '异地转诊' THEN '4'
                       WHEN '异地急诊抢救' THEN '5'
                       ELSE '6'
                     END
 WHERE reason_code IS NULL AND reason IS NOT NULL AND reason <> '';

UPDATE mis_filing f
   SET f.insurance_area_code = (SELECT a.area_code FROM sys_area a
                                 WHERE a.area_name = f.insurance_area
                                 ORDER BY a.area_level DESC LIMIT 1)
 WHERE f.insurance_area_code IS NULL AND f.insurance_area IS NOT NULL AND f.insurance_area <> '';

UPDATE mis_filing f
   SET f.to_area_code = (SELECT a.area_code FROM sys_area a
                          WHERE a.area_name = f.from_area
                          ORDER BY a.area_level DESC LIMIT 1)
 WHERE f.to_area_code IS NULL AND f.from_area IS NOT NULL AND f.from_area <> '';

UPDATE mis_filing f
   SET f.medins_code = (SELECT g.medins_code FROM mis_agreement g
                         WHERE g.medins_name = f.hospital LIMIT 1)
 WHERE f.medins_code IS NULL AND f.hospital IS NOT NULL AND f.hospital <> '';

-- ---------- 4. 字典类型 / 字典数据 ----------

INSERT INTO sys_dict_type (id, dict_type, dict_name, status, dict_source, remark)
SELECT 16,'mis_filing_reason','异地备案原因',1,1,'按国家医保异地就医备案口径'
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type t WHERE t.dict_type='mis_filing_reason');

INSERT INTO sys_dict_type (id, dict_type, dict_name, status, dict_source, remark)
SELECT 17,'mis_filing_status','异地备案状态',1,1,'0-审核中 1-已备案 2-已失效 3-已撤销 4-已驳回'
 WHERE NOT EXISTS (SELECT 1 FROM sys_dict_type t WHERE t.dict_type='mis_filing_status');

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

-- ---------- 5. 行政区划铺底：全国省级 + 主要地市（P1 再补全地市/区县） ----------

INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 101,'110000','北京市',NULL,1,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='110000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 102,'120000','天津市',NULL,1,2,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='120000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 103,'130000','河北省',NULL,1,3,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='130000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 104,'140000','山西省',NULL,1,4,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='140000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 105,'150000','内蒙古自治区',NULL,1,5,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='150000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 106,'210000','辽宁省',NULL,1,6,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='210000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 107,'220000','吉林省',NULL,1,7,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='220000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 108,'230000','黑龙江省',NULL,1,8,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='230000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 109,'310000','上海市',NULL,1,9,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='310000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 110,'320000','江苏省',NULL,1,10,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='320000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 111,'330000','浙江省',NULL,1,11,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='330000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 112,'340000','安徽省',NULL,1,12,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='340000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 113,'350000','福建省',NULL,1,13,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='350000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 114,'360000','江西省',NULL,1,14,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='360000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 115,'370000','山东省',NULL,1,15,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='370000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 116,'410000','河南省',NULL,1,16,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='410000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 117,'420000','湖北省',NULL,1,17,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='420000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 119,'440000','广东省',NULL,1,19,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='440000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 120,'450000','广西壮族自治区',NULL,1,20,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='450000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 121,'460000','海南省',NULL,1,21,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='460000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 122,'500000','重庆市',NULL,1,22,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='500000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 123,'510000','四川省',NULL,1,23,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='510000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 124,'520000','贵州省',NULL,1,24,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='520000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 125,'530000','云南省',NULL,1,25,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='530000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 126,'540000','西藏自治区',NULL,1,26,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='540000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 127,'610000','陕西省',NULL,1,27,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='610000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 128,'620000','甘肃省',NULL,1,28,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='620000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 129,'630000','青海省',NULL,1,29,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='630000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 130,'640000','宁夏回族自治区',NULL,1,30,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='640000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 131,'650000','新疆维吾尔自治区',NULL,1,31,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='650000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 132,'710000','台湾省',NULL,1,32,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='710000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 133,'810000','香港特别行政区',NULL,1,33,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='810000');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 134,'820000','澳门特别行政区',NULL,1,34,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='820000');

INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 201,'110100','北京市','110000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='110100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 202,'120100','天津市','120000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='120100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 203,'130100','石家庄市','130000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='130100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 204,'140100','太原市','140000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='140100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 205,'150100','呼和浩特市','150000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='150100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 206,'210100','沈阳市','210000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='210100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 207,'210200','大连市','210000',2,2,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='210200');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 208,'220100','长春市','220000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='220100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 209,'230100','哈尔滨市','230000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='230100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 210,'310100','上海市','310000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='310100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 211,'320100','南京市','320000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='320100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 212,'320500','苏州市','320000',2,2,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='320500');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 213,'330100','杭州市','330000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='330100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 214,'330200','宁波市','330000',2,2,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='330200');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 215,'340100','合肥市','340000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='340100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 216,'350100','福州市','350000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='350100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 217,'350200','厦门市','350000',2,2,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='350200');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 218,'360100','南昌市','360000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='360100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 219,'370100','济南市','370000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='370100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 220,'370200','青岛市','370000',2,2,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='370200');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 221,'410100','郑州市','410000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='410100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 222,'420100','武汉市','420000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='420100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 223,'440100','广州市','440000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='440100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 224,'440300','深圳市','440000',2,2,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='440300');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 225,'440400','珠海市','440000',2,3,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='440400');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 226,'450100','南宁市','450000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='450100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 227,'460100','海口市','460000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='460100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 228,'460200','三亚市','460000',2,2,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='460200');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 229,'500100','重庆市','500000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='500100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 230,'510100','成都市','510000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='510100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 231,'520100','贵阳市','520000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='520100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 232,'530100','昆明市','530000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='530100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 233,'540100','拉萨市','540000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='540100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 234,'610100','西安市','610000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='610100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 235,'620100','兰州市','620000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='620100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 236,'630100','西宁市','630000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='630100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 237,'640100','银川市','640000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='640100');
INSERT INTO sys_area (id,area_code,area_name,parent_code,area_level,sort_order,status) SELECT 238,'650100','乌鲁木齐市','650000',2,1,1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_area WHERE area_code='650100');

-- ---------- 6. 索引 ----------

SET @ddl = IF((SELECT COUNT(*) FROM information_schema.statistics
      WHERE table_schema=DATABASE() AND table_name='mis_filing' AND index_name='idx_filing_area')=0,
  'ALTER TABLE mis_filing ADD INDEX idx_filing_area (insurance_area_code)',
  'SELECT 1');
PREPARE st FROM @ddl; EXECUTE st; DEALLOCATE PREPARE st;

-- ---------- 7. 区划铺底之后再回填一次（首轮执行时区划数据尚未写入） ----------

UPDATE mis_filing
   SET reason_code = '4'
 WHERE reason_code = '6' AND reason LIKE '%转诊%';

UPDATE mis_filing f
   SET f.insurance_area_code = (SELECT a.area_code FROM sys_area a
                                 WHERE a.area_name = f.insurance_area
                                 ORDER BY a.area_level DESC LIMIT 1)
 WHERE f.insurance_area_code IS NULL AND f.insurance_area IS NOT NULL AND f.insurance_area <> '';

UPDATE mis_filing f
   SET f.to_area_code = (SELECT a.area_code FROM sys_area a
                          WHERE a.area_name = f.from_area
                          ORDER BY a.area_level DESC LIMIT 1)
 WHERE f.to_area_code IS NULL AND f.from_area IS NOT NULL AND f.from_area <> '';
