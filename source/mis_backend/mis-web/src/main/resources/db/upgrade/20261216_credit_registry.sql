-- 统一社会信用代码库（参保单位登记的数据来源，可维护）
CREATE TABLE IF NOT EXISTS `mis_credit_registry` (
  `id` bigint NOT NULL COMMENT '主键',
  `social_credit_code` varchar(64) NOT NULL COMMENT '统一社会信用代码',
  `group_name` varchar(128) NOT NULL COMMENT '单位名称（信用代码库核定名称）',
  `group_type` tinyint DEFAULT '2' COMMENT '类型（1-机关事业 2-企业 3-个体户 4-居民）',
  `legal_person` varchar(64) DEFAULT NULL COMMENT '法定代表人',
  `address` varchar(255) DEFAULT NULL COMMENT '注册地址',
  `region` varchar(64) DEFAULT NULL COMMENT '所属统筹区',
  `source` varchar(32) DEFAULT '省信用代码库' COMMENT '数据来源',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `create_by_id` bigint DEFAULT NULL COMMENT '创建人ID',
  `create_by` varchar(64) DEFAULT NULL COMMENT '创建人姓名',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_by_id` bigint DEFAULT NULL COMMENT '修改人ID',
  `update_by` varchar(64) DEFAULT NULL COMMENT '修改人姓名',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_credit_code` (`social_credit_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='统一社会信用代码库';

-- 已登记单位回灌进代码库（保证存量单位在库里查得到）
INSERT INTO `mis_credit_registry` (id, social_credit_code, group_name, group_type, legal_person, address, region, source, remark)
SELECT CONV(SUBSTRING(MD5(CONCAT('credit:', g.social_credit_code)), 1, 15), 16, 10) + 0,
       g.social_credit_code, g.group_name, g.group_type, g.legal_person, g.address, g.region,
       '医保登记回灌', CONCAT('已登记单位 ', g.group_code)
FROM `mis_insure_group` g
WHERE g.social_credit_code IS NOT NULL AND g.social_credit_code <> ''
ON DUPLICATE KEY UPDATE group_name = VALUES(group_name), legal_person = VALUES(legal_person),
                        address = VALUES(address), region = VALUES(region);

-- 省信用代码库镜像条目（新增企业，尚未在医保登记）
INSERT INTO `mis_credit_registry` (id, social_credit_code, group_name, group_type, legal_person, address, region, source, remark) VALUES
 (1951000000000000001,'91430100MA4L123401','湖南湘雅博爱康复医院有限公司',2,'李建军','长沙市开福区湘雅路87号','开福区','省信用代码库','省市场监管共享'),
 (1951000000000000002,'91430100MA4L123402','三一重工股份有限公司长沙分公司',2,'向文波','长沙市长沙县三一工业城','长沙县','省信用代码库','省市场监管共享'),
 (1951000000000000003,'91430100MA4L123403','中电软件园（长沙）有限公司',2,'周伟','长沙市岳麓区麓谷大道658号','岳麓区','省信用代码库','省市场监管共享'),
 (1951000000000000004,'91430100MA4L123404','湖南中医药大学第一附属医院',1,'陈新宇','长沙市雨花区韶山中路95号','雨花区','省信用代码库','省市场监管共享'),
 (1951000000000000005,'91430100MA4L123405','长沙农村商业银行股份有限公司',2,'胡善良','长沙市芙蓉区五一大道318号','芙蓉区','省信用代码库','省市场监管共享'),
 (1951000000000000006,'91430100MA4L123406','湖南出版投资控股集团有限公司',2,'龚曙光','长沙市开福区湘江中路一段2号','开福区','省信用代码库','省市场监管共享'),
 (1951000000000000007,'91430100MA4L123407','长沙市雨花区砂子塘小学',1,'王芳','长沙市雨花区砂子塘路12号','雨花区','省信用代码库','省市场监管共享'),
 (1951000000000000008,'91430100MA4L123408','国网湖南省电力有限公司长沙供电分公司',2,'何健','长沙市天心区韶山北路388号','天心区','省信用代码库','省市场监管共享'),
 (1951000000000000009,'91430100MA4L123409','长沙高新区麓谷第二小学',1,'刘敏','长沙市岳麓区麓景路66号','岳麓区','省信用代码库','省市场监管共享'),
 (1951000000000000010,'91430100MA4L123410','湖南省人民医院马王堆院区',1,'谭元生','长沙市芙蓉区解放西路61号','芙蓉区','省信用代码库','省市场监管共享'),
 (1951000000000000011,'91430100MA4L123411','长沙玮希国际学校',1,'张红','长沙市望城区普瑞大道二段56号','望城区','省信用代码库','省市场监管共享'),
 (1951000000000000012,'91430100MA4L123412','湖南湘投控股集团有限公司',2,'邓军民','长沙市岳麓区枫林三路197号','岳麓区','省信用代码库','省市场监管共享')
ON DUPLICATE KEY UPDATE group_name = VALUES(group_name), legal_person = VALUES(legal_person),
                        address = VALUES(address), region = VALUES(region), group_type = VALUES(group_type);
