-- =====================================================================
-- 铺底数据 · 02-日志与流程
-- 表：sys_api_template  医保接口报文模板
-- 语句：INSERT 1 / UPDATE 0 / DELETE 0；插入约 5 行
-- 说明：语句取自 data.sql，保持原始顺序；INSERT 均为幂等写法（IGNORE / NOT EXISTS）。
-- =====================================================================
SET NAMES utf8mb4;
START TRANSACTION;

-- 平台公共：接口报文模板（医保接口清单）
INSERT IGNORE INTO sys_api_template (id, api_code, api_name, api_direction, message_type, version, status) VALUES
(1, '2301', '实时结算请求', 1, 'JSON', '1.0', 1),
(2, '2304', '机构结算结果报盘', 2, 'JSON', '1.0', 1),
(3, '2305', '结算回执', 2, 'JSON', '1.0', 1),
(4, '2201', '参保信息查询', 1, 'JSON', '1.0', 1),
(5, '2401', '目录下载', 1, 'JSON', '1.0', 1);

COMMIT;
