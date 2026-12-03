CREATE VIEW dbo.V_ALLOC_ORIG_SEP_BY_TREATY 
AS
SELECT 
	a.FINTREATY AS TREATYLAYER, 
	sum(case when ISNULL(b.commuteflag,'N') = 'Y' and b.commutedate is not null and a.accounting_period > b.commutedate then 0 else a.subjectearnedprem end) as ORIGINALSUBJECTEARNEDPREM
FROM 
	IBNR.dbo.DW_REINS_SUMMARY_TOTALS_ACCTG a,
	IBNR.dbo.DW_TREATY_LAYER_RATIOS b
where 
	CEDEDEARNEDPREM <> 0
	and a.treaty_id = b.treaty_id
	and a.layer_num = b.layer_num
GROUP BY 
	a.FINTREATY
-- END

