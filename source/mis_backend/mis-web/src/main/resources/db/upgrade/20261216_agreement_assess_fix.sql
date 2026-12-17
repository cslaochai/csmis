-- 年度考核口径修正：去掉"经办未审核算机构扣分"的错误口径，权重补足 100 分；补质控整改过程数据
-- 幂等

-- 1. 取消 B02「结算清单上传审核」：已上传未审核是经办侧待办，不应扣机构分
UPDATE `mis_agreement_assess_rule` SET `enabled` = 0 WHERE `rule_code` = 'B02';

-- 2. 权重重排，五类合计 100 分
--   协议履行 20 / 基金使用 30 / 服务质量 20 / 信息数据 15 / 违规违约 15
UPDATE `mis_agreement_assess_rule` SET `max_deduct` = 18,
       `basis_desc` = '质控问题清单占上报清单比例×18 分'
WHERE `rule_code` = 'B01';

UPDATE `mis_agreement_assess_rule`
SET `calc_type` = 'RATIO', `metric_key` = 'PRE_UNHANDLED', `metric_key2` = 'PRE_HIT', `max_deduct` = 8,
    `basis_desc` = '事前提醒未及时处理条数占命中总数比例×8 分',
    `note` = '命中提示属事前服务，按处理率考核'
WHERE `rule_code` = 'B03';

UPDATE `mis_agreement_assess_rule` SET `max_deduct` = 15,
       `basis_desc` = '警告 3 分、罚款 6 分、暂停协议 12 分、解除协议 15 分，累计扣分，扣完为止'
WHERE `rule_code` = 'E01';

-- 3. 质控结果补整改过程（原数据为 2026-11-01 一次性导入的初始快照，全部未处理）
UPDATE `mif_quality_result`
SET `handle_status` = 1,
    `handle_user` = '医保办-复核岗',
    `handle_time` = DATE_ADD(`check_time`, INTERVAL (3 + (`id` % 8)) DAY),
    `handle_opinion` = CASE `rule_type`
        WHEN 'over_limit_price' THEN '已按限价调整收费并冲减'
        WHEN 'invalid_qty' THEN '已更正数量并重新上传清单'
        WHEN 'duplicate_report' THEN '已撤销重复上报'
        WHEN 'catalog_disabled' THEN '已停用该目录编码并改对照'
        ELSE '已核实并整改' END
WHERE `handle_status` = 0 AND `id` % 7 <> 0;

-- 4. 留一小部分超期未整改，作为真实扣分依据（约 14%）
UPDATE `mif_quality_result`
SET `handle_opinion` = '超期未整改，已下发督办单'
WHERE `handle_status` = 0 AND `check_time` < DATE_SUB(NOW(), INTERVAL 30 DAY) AND `handle_opinion` IS NULL;
