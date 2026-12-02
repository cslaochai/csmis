-- 清理改造前版本留下的"假对账"记录。
-- 2026-01 ~ 2026-07 这 7 个账期在 mis_settlement / mis_bill / mis_settle_list 里
-- 没有任何底层数据，当时的 doReconcile 只写了 status 和 diff=0，
-- 属于没有数据支撑的对账结论，留着会让月度申报门禁误判。
DELETE FROM mis_recon WHERE period BETWEEN '2026-01' AND '2026-07';
