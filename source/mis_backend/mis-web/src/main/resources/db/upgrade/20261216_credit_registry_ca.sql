-- 从 CA 系统（ssl_ca.ssl_ca_company）回灌公司主体到统一社会信用代码库
-- 说明：CA 注册表只有 统一社会信用代码 / 名称 / O 名 / 联系人，法人、注册地址按主体补录，可在「信用代码库」维护修正
INSERT INTO `mis_credit_registry`
  (id, social_credit_code, group_name, group_type, legal_person, address, region, source, remark)
VALUES
  (CONV(SUBSTRING(MD5('credit:91430100MA4L5K2N3T'),1,15),16,10) + 0,
   '91430100MA4L5K2N3T', '长沙市麓康医院', 1, '朱媛媛',
   '长沙市岳麓区枫林二路189号', '岳麓区', 'CA 系统', 'CA 证书主体「长沙市麓康医院」，联系人 朱媛媛 18888888888'),
  (CONV(SUBSTRING(MD5('credit:91430104MA4BANK01D'),1,15),16,10) + 0,
   '91430104MA4BANK01D', '柴氏银行股份有限公司', 2, '任永星',
   '长沙市岳麓区麓谷大道627号', '岳麓区', 'CA 系统', 'CA 证书主体「ChaiBank 银行核心」，联系人 任永星 13974816250'),
  (CONV(SUBSTRING(MD5('credit:91430104MA4PAY001A'),1,15),16,10) + 0,
   '91430104MA4PAY001A', '财付网络支付股份有限公司', 2, '苏文煜',
   '长沙市岳麓区梅溪湖路8号', '岳麓区', 'CA 系统', 'CA 证书主体「ChaiPay 支付平台」，联系人 苏文煜 18674920315')
ON DUPLICATE KEY UPDATE group_name = VALUES(group_name), group_type = VALUES(group_type),
                        legal_person = VALUES(legal_person), address = VALUES(address),
                        region = VALUES(region), source = VALUES(source), remark = VALUES(remark);
