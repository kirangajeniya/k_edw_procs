CREATE VIEW dbo.V_ALLOC_CEDED_PREM_CURRQTR AS
SELECT mappingkey, reservegroup, carrier, treatyname, treatylayer, finprodgroup, accidentyear, poleffyr,
       treaty_id, branch, layer_num, cededearnedprem, subjectearnprem 
   from
   (
	SELECT b.mappingkey, b.reservegroup, a.carrier_abbrev as carrier, a.treatyname, a.fintreaty as treatylayer,
	a.finprodgroup, year(ACCOUNTING_PERIOD) as accidentyear, a.poleffyr,
	a.treaty_id, a.branch, a.layer_num, sum(CAST(a.cededearnedprem as money)) as cededearnedprem,
	sum(case when ISNULL(c.commuteflag,'N') = 'Y' and c.commutedate is not null and a.accounting_period > c.commutedate then 0 else a.subjectearnedprem end) as subjectearnprem
	--sum(CAST(a.subjectearnedprem as MONEY)) as subjectearnprem
	FROM IBNR.dbo.DW_REINS_SUMMARY_TOTALS_ACCTG a, IBNR.dbo.DW_ALLOC_MAPPING_TABLE b, IBNR.dbo.DW_TREATY_LAYER_RATIOS c
	WHERE a.finprodgroup = b.financial_product_grp
		and a.treaty_id = c.treaty_id
		and a.layer_num = c.layer_num
	GROUP BY b.mappingkey, b.reservegroup, a.carrier_abbrev, a.treatyname, a.fintreaty, a.finprodgroup,
	year(ACCOUNTING_PERIOD), a.poleffyr, a.treaty_id, a.branch, a.layer_num
	) c
where cededearnedprem <> 0	

