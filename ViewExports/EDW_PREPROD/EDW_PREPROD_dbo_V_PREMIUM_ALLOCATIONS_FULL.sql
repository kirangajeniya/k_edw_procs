
CREATE VIEW dbo.V_PREMIUM_ALLOCATIONS_FULL
AS
    /**********************************************************************************
	**		Name:	dbo.V_PREMIUM_ALLOCATIONS_FULL
	**		Desc:	A view for allocated premium from EDW to be sent to Procede
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/19/2013		Tom Pickrell	initial view
	**		11/13/2013		Tom Pickrell	update view for original currency adjusted amounts
	**		05/12/2016		Tom Pickrell	add fields to veiw to be used in the allocation earnings routine
	**		04/01/2021		Tom Pickrell	add code to use child effective dates prior to 4/1/2021 and master effective dates after 4/1/2021 for binder corrections
	**		09/30/2024		Tom Pickrell	Update to use .MAP_TRANSACTION_INSURER_EDW table
	**
	**		
	**********************************************************************************/

		select alloctrx.AUDIT_NBR, alloctrx.STATSHEADERSEQ, alloctrx.StatsSecSeq, alloctrx.StatsAmtSeq, alloctrx.StatsPostingSeq, alloctrx.ALLOCATED_PREM_ID, 
			   alloctrx.layer_premium_usd, alloctrx.layer_premium_orig, alloctrx.OriginalCurrencyCode, alloctrx.AccountingPeriod, alloctrx.creation_date,
			   alloctrx.treaty_id, TREATY.TREATY_NAME, alloctrx.layer_number, DRI.TREATYLAYERDESC, ATT_PLCY.POLICY_SOURCE, TRX_INSURER.TRANSACTION_INSURER_CODE,
			   BrchGrp.BranchGroup COLLATE database_default AS TransactionBranchGroup, MAP_TRX_BRCH.TXN_BRCH_CD, TDS.TXN_PROD_DEPT_CD, MAP_TRANS_LOB.TRANSACTION_LINE_OF_BUSIN,
			   TRANSACTION_ASSURED_CODE, TDS.solvency_II_regulatory_key, MAP_POLICY.PLCY_NBR, MAP_POLICY.MSTR_PLCY_CD_2 AS PolicySectionDetailCode,	
			   case when isnull(MAP_POLICY_BINDER.PLCY_NBR,'*') in ('P09720L16B','P09720L17B','P09720L18B') and alloctrx.creation_date >= '4/1/2021' then 
			       MAP_POLICY_BINDER.INCEPT__1 else MAP_POLICY.INCEPT__1 end as policyeffdate, 
			   case when isnull(MAP_POLICY_BINDER.PLCY_NBR,'*') in ('P09720L16B','P09720L17B','P09720L18B') and alloctrx.creation_date >= '4/1/2021' then 
			       MAP_POLICY_BINDER.EXP__1 else MAP_POLICY.EXP__1 end as policyexpdate, 
			   tds.DARWIN_TRX_ID, tds.COVERAGE, MAP_POLICY.PLCY_STAT_CD, ATT_PLCY.EARN_FULLY_AT_INCEPTION, ATT_PLCY.EXP_DATE_GEN_WARRANTIES, 
			   TDS.EARNINGS_START_DATE, TDS.EARNINGS_END_DATE, TDS.FINPRODGROUP
		from       
			(SELECT treaty_id, 1 as layer_number, ALLOCATED_PREM_ID, AUDIT_NBR, STATSHEADERSEQ, StatsSecSeq, StatsAmtSeq, StatsPostingSeq,
					layer1_prm_usd as layer_premium_usd, layer1_prm_orig as layer_premium_orig, OriginalCurrencyCode, AccountingPeriod, insert_datetime as creation_date
			   FROM EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
			   where (layer1_prm_usd <> 0 or layer1_prm_orig <> 0) and (layer1_adj_ratio is null and layer2_adj_ratio is null and layer3_adj_ratio is null and layer4_adj_ratio is null)
			 union all
			 SELECT treaty_id, 2 as layer_number, ALLOCATED_PREM_ID, AUDIT_NBR, STATSHEADERSEQ, StatsSecSeq, StatsAmtSeq, StatsPostingSeq,
					layer2_prm_usd as layer_premium_usd, layer2_prm_orig as layer_premium_orig, OriginalCurrencyCode, AccountingPeriod, insert_datetime as creation_date
			   FROM EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
			   where (layer2_prm_usd <> 0 or layer2_prm_orig <> 0) and (layer1_adj_ratio is null and layer2_adj_ratio is null and layer3_adj_ratio is null and layer4_adj_ratio is null)
			 union all
			 SELECT treaty_id, 3 as layer_number, ALLOCATED_PREM_ID, AUDIT_NBR, STATSHEADERSEQ, StatsSecSeq, StatsAmtSeq, StatsPostingSeq,
					layer3_prm_usd as layer_premium_usd, layer3_prm_orig as layer_premium_orig, OriginalCurrencyCode, AccountingPeriod, insert_datetime as creation_date
			   FROM EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
			   where (layer3_prm_usd <> 0 or layer3_prm_orig <> 0) and (layer1_adj_ratio is null and layer2_adj_ratio is null and layer3_adj_ratio is null and layer4_adj_ratio is null)
			 union all
			 SELECT treaty_id, 4 as layer_number, ALLOCATED_PREM_ID, AUDIT_NBR, STATSHEADERSEQ, StatsSecSeq, StatsAmtSeq, StatsPostingSeq,
					layer4_prm_usd as layer_premium_usd, layer4_prm_orig as layer_premium_orig, OriginalCurrencyCode, AccountingPeriod, insert_datetime as creation_date
			   FROM EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
			   where (layer4_prm_usd <> 0 or layer4_prm_orig <> 0) and (layer1_adj_ratio is null and layer2_adj_ratio is null and layer3_adj_ratio is null and layer4_adj_ratio is null)
			 union all
			 SELECT treaty_id, 1 as layer_number, ALLOCATED_PREM_ID, AUDIT_NBR, STATSHEADERSEQ, StatsSecSeq, StatsAmtSeq, StatsPostingSeq,
					layer1_adj_prem_usd as layer_premium_usd, cast(round(layer1_prm_orig*layer1_adj_ratio,2) as money) as layer_premium_orig, OriginalCurrencyCode, AccountingPeriod, insert_datetime as creation_date
			   FROM EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
			   where layer1_adj_prem_usd <> 0 and layer1_adj_ratio is not null
			 union all
			 SELECT treaty_id, 2 as layer_number, ALLOCATED_PREM_ID, AUDIT_NBR, STATSHEADERSEQ, StatsSecSeq, StatsAmtSeq, StatsPostingSeq,
					layer2_adj_prem_usd as layer_premium_usd, cast(round(layer2_prm_orig*layer2_adj_ratio,2) as money) as layer_premium_orig, OriginalCurrencyCode, AccountingPeriod, insert_datetime as creation_date
			   FROM EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
			   where layer2_adj_prem_usd <> 0 and layer2_adj_ratio is not null
			 union all
			 SELECT treaty_id, 3 as layer_number, ALLOCATED_PREM_ID, AUDIT_NBR, STATSHEADERSEQ, StatsSecSeq, StatsAmtSeq, StatsPostingSeq,
					layer3_adj_prem_usd as layer_premium_usd, cast(round(layer3_prm_orig*layer3_adj_ratio,2) as money) as layer_premium_orig, OriginalCurrencyCode, AccountingPeriod, insert_datetime as creation_date
			   FROM EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
			   where layer3_adj_prem_usd <> 0 and layer3_adj_ratio is not null
			 union all
			 SELECT treaty_id, 4 as layer_number, ALLOCATED_PREM_ID, AUDIT_NBR, STATSHEADERSEQ, StatsSecSeq, StatsAmtSeq, StatsPostingSeq,
					layer4_adj_prem_usd as layer_premium_usd, cast(round(layer4_prm_orig*layer4_adj_ratio,2) as money) as layer_premium_orig, OriginalCurrencyCode, AccountingPeriod, insert_datetime as creation_date
			   FROM EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
			   where layer4_adj_prem_usd <> 0 and layer4_adj_ratio is not null) alloctrx INNER JOIN
		EDW_PREPROD.dbo.LOOKUP_TREATY_TO_ALLOCATE TREATY on alloctrx.TREATY_ID = TREATY.TREATY_ID INNER JOIN
		EDW_PREPROD.dbo.LOOKUP_DRAGON_RI_TREATY DRI on alloctrx.TREATY_ID = DRI.TREATY_ID and alloctrx.layer_number = DRI.LAYER_NUM INNER JOIN
		EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING TDS 
		  ON alloctrx.AUDIT_NBR = TDS.AUDIT_NBR and
			 alloctrx.STATSHEADERSEQ = TDS.STATSHEADERSEQ and
			 alloctrx.StatsSecSeq = TDS.StatsSecSeq and
			 alloctrx.StatsAmtSeq = TDS.StatsAmtSeq and
			 alloctrx.StatsPostingSeq = TDS.StatsPostingSeq INNER JOIN
		EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY ON TDS.DIRECT_MSTR_PLCY_OID=MAP_POLICY.BE_ID INNER JOIN
		EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON MAP_POLICY.MSTR_PLCY_CD=ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE='12/31/9999' INNER JOIN
		EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW SECT_DET ON MAP_POLICY.PLCY_SECT_DET = SECT_DET.BE_ID AND SECT_DET.END_DATE = '12/31/9999' INNER JOIN
		EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY MAP_ORIG_CURRENCY ON TDS.ORIG_ORIG_CURR_OID=MAP_ORIG_CURRENCY.BE_ID AND MAP_ORIG_CURRENCY.END_DATE ='12/31/9999' INNER JOIN
		EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TRX_INSURER ON TDS.TRANSACTION_INSURER_OID=TRX_INSURER.BE_ID AND TRX_INSURER.END_DATE ='12/31/9999' INNER JOIN
		EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED_EDW TRX_ASSURED ON TDS.TRANSACTION_ASSURED_OID=TRX_ASSURED.BE_ID AND TRX_ASSURED.END_DATE ='12/31/9999' INNER JOIN
		EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW MAP_TRANS_LOB ON TDS.TRANSACTION_LOB_OID=MAP_TRANS_LOB.BE_ID AND MAP_TRANS_LOB.END_DATE ='12/31/9999' INNER JOIN
		EDW_PREPROD.dbo.MAP_TRX_BRCH MAP_TRX_BRCH ON TDS.TXN_BRCH_OID = MAP_TRX_BRCH.BE_ID AND MAP_TRX_BRCH.END_DATE ='12/31/9999' LEFT OUTER JOIN
		EDW_STAGING.dbo.tmp_Branches BrchGrp ON MAP_TRX_BRCH.TXN_BRCH_CD COLLATE DATABASE_DEFAULT = BrchGrp.SUNBranch LEFT OUTER JOIN
		EDW_PREPROD.dbo.VW_D_BINDER BINDER ON MAP_POLICY.PLCY_NBR = BINDER.policynumber LEFT OUTER JOIN
		EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY_BINDER ON BINDER.DIRECT_MSTR_PLCY_OID=MAP_POLICY_BINDER.BE_ID



