
CREATE VIEW dbo.V_ALLOC_CEDED_PREMCHG_PRIORQTR as 
SELECT finprodgroup, accidentyear, treaty_id, layer_num, branch, poleffyr, carrier, cedepremchg_thru_prior_qtr from
   (
	SELECT finprodgroup, accidentyear, treaty_id, layer_num, branch, poleffyr, carrier,
	sum(cast(cededpremiumchange as money)) as cedepremchg_thru_prior_qtr
	FROM IBNR.dbo.DW_ALLOC_CEDED_HISTORY
	WHERE asofdate <= (select DATEADD(qq, DATEDIFF(qq,0,max(accounting_period)), 0)-1 from IBNR.dbo.DW_REINS_SUMMARY_TOTALS_ACCTG)
	GROUP BY finprodgroup, accidentyear, treaty_id, layer_num, branch, poleffyr, carrier
	) c
where cedepremchg_thru_prior_qtr <> 0	
  -- END VIEW

