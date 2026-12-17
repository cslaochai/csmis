-- 定点医药机构编码按医保业务编码标准改 12 位：类别码(1位 H-医疗机构 / P-零售药店) + 行政区划(6位) + 顺序码(5位)
-- 原 11 位 H4301000001 形态不合规，且区划取到市级，规范应落到区县（岳麓区 430104）
UPDATE `mis_agreement` SET medins_code = 'H43010400001' WHERE medins_code = 'H4301000001';
UPDATE `mis_agreement` SET medins_code = 'P43010400001' WHERE medins_code = 'H4301000002';
UPDATE `mis_agreement` SET medins_code = 'H43010400002' WHERE medins_code = 'H4301000003';

UPDATE `mis_settle_list`      SET medins_code = REPLACE(REPLACE(REPLACE(medins_code,'H4301000001','H43010400001'),'H4301000002','P43010400001'),'H4301000003','H43010400002') WHERE medins_code LIKE 'H43010000%';
UPDATE `mis_drg_settle`       SET medins_code = REPLACE(REPLACE(REPLACE(medins_code,'H4301000001','H43010400001'),'H4301000002','P43010400001'),'H4301000003','H43010400002') WHERE medins_code LIKE 'H43010000%';
UPDATE `mis_filing`           SET medins_code = REPLACE(REPLACE(REPLACE(medins_code,'H4301000001','H43010400001'),'H4301000002','P43010400001'),'H4301000003','H43010400002') WHERE medins_code LIKE 'H43010000%';
UPDATE `mis_invoice`          SET medins_code = REPLACE(REPLACE(REPLACE(medins_code,'H4301000001','H43010400001'),'H4301000002','P43010400001'),'H4301000003','H43010400002') WHERE medins_code LIKE 'H43010000%';
UPDATE `mis_deposit`          SET medins_code = REPLACE(REPLACE(REPLACE(medins_code,'H4301000001','H43010400001'),'H4301000002','P43010400001'),'H4301000003','H43010400002') WHERE medins_code LIKE 'H43010000%';
UPDATE `mif_drg_coefficient`  SET medins_code = REPLACE(REPLACE(REPLACE(medins_code,'H4301000001','H43010400001'),'H4301000002','P43010400001'),'H4301000003','H43010400002') WHERE medins_code LIKE 'H43010000%';
UPDATE `mif_fraud_clue`       SET medins_code = REPLACE(REPLACE(REPLACE(medins_code,'H4301000001','H43010400001'),'H4301000002','P43010400001'),'H4301000003','H43010400002') WHERE medins_code LIKE 'H43010000%';
UPDATE `mif_penalty`          SET medins_code = REPLACE(REPLACE(REPLACE(medins_code,'H4301000001','H43010400001'),'H4301000002','P43010400001'),'H4301000003','H43010400002') WHERE medins_code LIKE 'H43010000%';
UPDATE `mif_precheck_result`  SET medins_code = REPLACE(REPLACE(REPLACE(medins_code,'H4301000001','H43010400001'),'H4301000002','P43010400001'),'H4301000003','H43010400002') WHERE medins_code LIKE 'H43010000%';
UPDATE `mif_quality_result`   SET medins_code = REPLACE(REPLACE(REPLACE(medins_code,'H4301000001','H43010400001'),'H4301000002','P43010400001'),'H4301000003','H43010400002') WHERE medins_code LIKE 'H43010000%';
UPDATE `mif_self_check`       SET medins_code = REPLACE(REPLACE(REPLACE(medins_code,'H4301000001','H43010400001'),'H4301000002','P43010400001'),'H4301000003','H43010400002') WHERE medins_code LIKE 'H43010000%';
UPDATE `mif_stock_check`      SET medins_code = REPLACE(REPLACE(REPLACE(medins_code,'H4301000001','H43010400001'),'H4301000002','P43010400001'),'H4301000003','H43010400002') WHERE medins_code LIKE 'H43010000%';
UPDATE `mif_trace_batch`      SET medins_code = REPLACE(REPLACE(REPLACE(medins_code,'H4301000001','H43010400001'),'H4301000002','P43010400001'),'H4301000003','H43010400002') WHERE medins_code LIKE 'H43010000%';

-- 年度考核结论表（分数由系统按机构业务数据计算，不允许手工改分）
CREATE TABLE IF NOT EXISTS `mis_agreement_assess` (
  `id` bigint NOT NULL COMMENT '主键',
  `medins_code` varchar(32) NOT NULL COMMENT '定点机构编码',
  `medins_name` varchar(128) DEFAULT NULL COMMENT '定点机构名称',
  `assess_year` varchar(8) NOT NULL COMMENT '考核年度',
  `base_score` int DEFAULT '100' COMMENT '基础分',
  `deduct_score` int DEFAULT '0' COMMENT '合计扣分',
  `total_score` int DEFAULT '100' COMMENT '考核总分',
  `grade` varchar(4) DEFAULT NULL COMMENT '等级（A-优秀 B-良好 C-合格 D-不合格）',
  `item_detail` text COMMENT '分项明细（JSON）',
  `conclusion` varchar(500) DEFAULT NULL COMMENT '考核结论与处理措施',
  `assess_by` varchar(64) DEFAULT NULL COMMENT '考核人',
  `assess_time` datetime DEFAULT NULL COMMENT '考核时间',
  `create_by_id` bigint DEFAULT NULL COMMENT '创建人ID',
  `create_by` varchar(64) DEFAULT NULL COMMENT '创建人姓名',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_by_id` bigint DEFAULT NULL COMMENT '修改人ID',
  `update_by` varchar(64) DEFAULT NULL COMMENT '修改人姓名',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '修改时间',
  PRIMARY KEY (`id`),
  KEY `idx_assess_medins` (`medins_code`, `assess_year`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='定点机构年度考核结论';

-- 历史手填分数清空，改为由考核结论回写
UPDATE `mis_agreement` SET annual_score = NULL;

-- 年度考核等级落库（否决项判 D 时与分数不一致，不能按分数反推）
SET @c := (SELECT COUNT(*) FROM information_schema.COLUMNS
           WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'mis_agreement' AND COLUMN_NAME = 'annual_grade');
SET @s := IF(@c = 0,
  'ALTER TABLE `mis_agreement` ADD COLUMN `annual_grade` varchar(4) DEFAULT NULL COMMENT ''年度考核等级（A/B/C/D/N）'' AFTER `annual_score`',
  'SELECT 1');
PREPARE st FROM @s;
EXECUTE st;
DEALLOCATE PREPARE st;
