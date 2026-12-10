-- =====================================================================
-- 铺底数据 · 02-日志与流程
-- 表：sys_area  行政区划
-- 语句：INSERT 72 / UPDATE 0 / DELETE 0；插入约 79 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- ==================== 补齐表结构铺底 ====================

-- 平台公共：行政区划
INSERT IGNORE INTO sys_area (id, area_code, area_name, parent_code, area_level, sort_order, status) VALUES
(1, '430000', '湖南省', NULL, 1, 1, 1),
(2, '430100', '长沙市', '430000', 2, 1, 1),
(3, '430200', '株洲市', '430000', 2, 2, 1),
(4, '430300', '湘潭市', '430000', 2, 3, 1),
(5, '430102', '芙蓉区', '430100', 3, 1, 1),
(6, '430103', '天心区', '430100', 3, 2, 1),
(7, '430104', '岳麓区', '430100', 3, 3, 1),
(8, '430111', '雨花区', '430100', 3, 4, 1);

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

COMMIT;
