

CREATE VIEW tpc.fct_technical_provisions
AS

SELECT
		[etl_log_id]
		,[insert_datetime]

		,[technical_provisions_key]
		,[data_source_key]
		,[source_identity_key]
		,[process_period_key]
		,[branch_key]
		,[department_year_of_account_key]
		,[year_of_account_key]
		,[original_currency_key]
		,[policy_key]
		,[solvency_class_mapping_key]
		,[assured_key] 
		,[segmental_class_mapping_key]  
		,[solvency_country_key]
		
		,[Gross Premiums Written]
		,[Gross Premiums Written incl Reinstatement Premium] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([Gross Premiums Written], 0) + ISNULL([Reinstatement Premium - Unsettled], 0), 0))
		,[Reinstatement Premium] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([Reinstatement Premium - Settled], 0) + ISNULL([Reinstatement Premium - Unsettled], 0), 0))
		,[Reinstatement Premium - Unsettled]
		,[Premiums Ceded]
		,[Premiums Ceded Group Quota Share]
		,[UEPR (Gross)]
		,[UEPR (Ceded)]
		,[UEPR (Ceded) Group Quota Share]
		,[Gross Paid Losses]
		,[Paid Losses Ceded]
		,[Paid Losses Ceded Group Quota Share]
		,[Claims Handling Charge]
		,[Outstanding Losses (Gross)]
		,[Outstanding Losses (Ceded)]
		,[Outstanding Losses (Ceded) Group Quota Share]
		,[IBNR (Gross) - Major Loss]
		,[IBNR (Gross) - Excl Major Loss]
		,[IBNR (Gross)]
		,[IBNR (Ceded) - Major Loss]
		,[IBNR (Ceded) - Excl Major Loss]
		,[IBNR (Ceded)]
		,[IBNR (Ceded) Group Quota Share - Major Loss]
		,[IBNR (Ceded) Group Quota Share - Excl Major Loss]
		,[IBNR (Ceded) Group Quota Share]
		,[ULAE Reserve (Gross)]
		,[ULAE Reserve (Ceded)]
		,[DAC (Gross)]
		,[DAC (Ceded)]
		,[DAC (Ceded) Group Quota Share]
		,[DAC (Ceded) Group Quota Share Bermuda]
		,[Gross Brokerage]
		,[Gross Brokerage incl Reinstatement] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([Gross Brokerage], 0) + ISNULL([Brokerage (Reinstatement)], 0), 0))
		,[Brokerage (Reinstatement)]
		,[Brokerage Ceded]
		,[Brokerage Ceded Group Quota Share]
		,[Brokerage Ceded Group Quota Share Bermuda]
		,[Gross Taxes Paid]
		,[Gross Taxes Paid incl Reinstatement] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([Gross Taxes Paid], 0) + ISNULL([Gross Taxes Paid (Reinstatement)], 0), 0))
		,[Gross Taxes Paid (Reinstatement)]
		,[Taxes Paid (Ceded)]
		,[Miscellaneous Underwriting Adjustment]
		
		,[Gross Ultimate Claims - Excl Major Loss] 
		,[Gross Earned Premium] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([Gross Premiums Written], 0) + ISNULL([Reinstatement Premium - Unsettled], 0) + ISNULL([UEPR (Gross)], 0), 0))
		,[Gross Premium Not Yet Due (Gross of Brokerage)]
		,[Gross Premium Not Yet Due (Net of Brokerage)]
		,[Gross Premium Not Yet Due (Brokerage)]
		
		,[Earned Premium Not Yet Due] /*= CASE 
										WHEN ISNULL([Gross Premium Not Yet Due (Gross of Brokerage)],0) > ISNULL(-[UEPR (Gross)],0) 
										THEN CONVERT(NUMERIC(19,4), NULLIF(ISNULL([Gross Premium Not Yet Due (Gross of Brokerage)],0) + ISNULL([UEPR (Gross)],0),0))
										--ELSE 0
										END*/
		,[Earned Brokerage Not Yet Due] /*= CASE 
										WHEN ISNULL(-[Gross Premium Not Yet Due (Brokerage)],0) > ISNULL([DAC (Gross)],0)
										THEN CONVERT(NUMERIC(19,4), NULLIF(ISNULL([Gross Premium Not Yet Due (Brokerage)],0) + ISNULL([DAC (Gross)],0),0))
										--ELSE 0
										END*/
		,[Unearned Premium Not Yet Due] /*= CASE 
										WHEN ISNULL([Gross Premium Not Yet Due (Gross of Brokerage)],0) > ISNULL(-[UEPR (Gross)],0)
										THEN -[UEPR (Gross)]
										ELSE [Gross Premium Not Yet Due (Gross of Brokerage)]
										END*/
		,[Unearned Brokerage Not Yet Due] /*= CASE 
										WHEN ISNULL(-[Gross Premium Not Yet Due (Brokerage)],0) > ISNULL([DAC (Gross)],0)
										THEN -[DAC (Gross)]
										ELSE [Gross Premium Not Yet Due (Brokerage)]
										END*/
							
		,[External RI Premium Not Yet Due (Gross of Brokerage)]
		,[Internal RI Premium Not Yet Due (Gross of Brokerage)]
		,[Total RI Premium Not Yet Due (Gross of Brokerage)] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([External RI Premium Not Yet Due (Gross of Brokerage)],0) + ISNULL([Internal RI Premium Not Yet Due (Gross of Brokerage)],0),0))
		
		,[Committed Gross Written Premium]
		,[Committed RI Written Premium] 
		,[Committed Brokerage and Commission Written] 
		,[Committed RI Brokerage Written] 
		
		,[OSLR Gross (Closing Rate)]
		,[Externally Ceded OSLR (Closing Rate)]
		,[Internally Ceded OSLR (Closing Rate)]
		
		,[Gross Ult As % of GEP] =	CONVERT(NUMERIC(19,4), NULLIF((ISNULL([Gross Premiums Written], 0) + ISNULL([Reinstatement Premium - Unsettled], 0) + ISNULL([UEPR (Gross)], 0)) * -[gross_ult_loss_ratio], 0))

		,[1132 Reserved Claims on EP excl. Major] =	CONVERT(NUMERIC(19,4), NULLIF(ISNULL([IBNR (Gross) - Excl Major Loss],0) + ISNULL([OSLR Gross (Closing Rate)],0),0))
		,[1135 Reserved Claims on EP excl. Major] =	CONVERT(NUMERIC(19,4), NULLIF(ISNULL([IBNR (Gross) - Excl Major Loss],0) + ISNULL([OSLR Gross (Closing Rate)],0),0))
		,[1136 Reserved Claims on EP] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([IBNR (Gross)],0) + ISNULL([OSLR Gross (Closing Rate)],0),0))
		
		,[1161 Paid Losses Ceded]  = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([Paid Losses Ceded],0) + ISNULL([Paid Losses Ceded Group Quota Share],0),0))
		,[1162 Ceded OSLR (Closing Rate)] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([Externally Ceded OSLR (Closing Rate)],0) + ISNULL([Internally Ceded OSLR (Closing Rate)],0),0))
		,[1163 Ceded IBNR - excl. Major Loss]  = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([IBNR (Ceded) - Excl Major Loss],0) + ISNULL([IBNR (Ceded) Group Quota Share - Excl Major Loss],0),0))
		,[1164 Ceded Claims on EP]  = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([Paid Losses Ceded],0) + ISNULL([Paid Losses Ceded Group Quota Share],0)
									+ ISNULL([Externally Ceded OSLR (Closing Rate)],0) + ISNULL([Internally Ceded OSLR (Closing Rate)],0) 
									+ ISNULL([IBNR (Ceded) - Excl Major Loss],0) + ISNULL([IBNR (Ceded) Group Quota Share - Excl Major Loss],0),0))
		,[1166 Reserves on Ceded Claims on EP - Non major] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([Externally Ceded OSLR (Closing Rate)],0) + ISNULL([Internally Ceded OSLR (Closing Rate)],0)+ISNULL([IBNR (Ceded) - Excl Major Loss],0) + ISNULL([IBNR (Ceded) Group Quota Share - Excl Major Loss],0),0))
		,[1168 Ceded IBNR - Major Loss] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([IBNR (Ceded) - Major Loss],0) + ISNULL([IBNR (Ceded) Group Quota Share - Major Loss],0),0))
		,[1170 Reserves on Ceded Claims on EP] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([Externally Ceded OSLR (Closing Rate)],0)
														+ISNULL([Internally Ceded OSLR (Closing Rate)],0)
														+ISNULL([IBNR (Ceded) - Excl Major Loss],0)
														+ISNULL([IBNR (Ceded) Group Quota Share - Excl Major Loss],0)
														+ISNULL([IBNR (Ceded) - Major Loss],0)
														+ISNULL([IBNR (Ceded) Group Quota Share - Major Loss],0),0))				
		,[1174 Ceded Written Premium] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([Premiums Ceded],0) + ISNULL([Premiums Ceded Group Quota Share],0),0))
		,[1175 Chge in Ceded UEPR] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([UEPR (Ceded)],0) + ISNULL([UEPR (Ceded) Group Quota Share],0),0))
		,[1176 Ceded EP] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([Premiums Ceded],0) + ISNULL([Premiums Ceded Group Quota Share],0) + ISNULL([UEPR (Ceded)],0) + ISNULL([UEPR (Ceded) Group Quota Share],0),0))
		--1178 - 1179 carried forward for end user sanity checking only - not used in TP calcs
		,[1178 Ceded Commission and Brokerage] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([Brokerage Ceded],0) + ISNULL([Brokerage Ceded Group Quota Share],0) + ISNULL([Brokerage Ceded Group Quota Share Bermuda],0),0))
		,[1179 Ceded DAC] = CONVERT(NUMERIC(19,4), NULLIF(ISNULL([DAC (Ceded)],0) + ISNULL([DAC (Ceded) Group Quota Share],0),0))
		--1178 - 1179 carried forward for end user sanity checking only - not used in TP calcs

		,[1221 Received Portion of Unearned Premium] = CONVERT(NUMERIC(19,4), NULLIF( -ISNULL([UEPR (Gross)],0) - ISNULL([Unearned Premium Not Yet Due],0),0))
		,[1224 Reserve on Received Portion of Unearned Premium] = CONVERT(NUMERIC(19,4), NULLIF((-ISNULL([UEPR (Gross)],0) - ISNULL([Unearned Premium Not Yet Due],0)) * -[gross_ult_loss_ratio],0))
		,[1224 ULAE on Reserve on Received Portion of Unearned Premium] = CONVERT(NUMERIC(19,4), NULLIF((-ISNULL([UEPR (Gross)],0) - ISNULL([Unearned Premium Not Yet Due],0)) * -[gross_ult_loss_ratio] * [ulae_percent],0))
		
		,[1234 Reserve on Non-overdue premium receivable] =	CONVERT(NUMERIC(19,4), ([Unearned Premium Not Yet Due]*-[gross_ult_loss_ratio]))
		,[1234 ULAE on Reserve on Non-overdue premium receivable] =	CONVERT(NUMERIC(19,4), ([Unearned Premium Not Yet Due]*-[gross_ult_loss_ratio]*[ulae_percent]))
		,[1238 Reserve - Premiums that relate to unincepted exposures] = CONVERT(NUMERIC(19,4), [Committed Gross Written Premium] * -[gross_ult_loss_ratio])
		,[1238 Reserve - ULAE on Premiums that relate to unincepted exposures] = CONVERT(NUMERIC(19,4), [Committed Gross Written Premium] * -[gross_ult_loss_ratio] * ulae_percent)
		,[1278 RI Reserve on Ceded Received Portion of Unearned Premium] = CONVERT(NUMERIC(19,4), ((ISNULL([UEPR (Ceded)],0)+ISNULL([UEPR (Ceded) Group Quota Share],0)+ISNULL([External RI Premium Not Yet Due (Gross of Brokerage)],0)+ISNULL([Internal RI Premium Not Yet Due (Gross of Brokerage)],0))*[gross_ult_loss_ratio]))
		,[1282 RI Reserve - Ceded portion of Non-overdue premium receivable] = CONVERT(NUMERIC(19,4), (ISNULL([External RI Premium Not Yet Due (Gross of Brokerage)],0)+ISNULL([Internal RI Premium Not Yet Due (Gross of Brokerage)],0))*-[gross_ult_loss_ratio])
		,[1287 RI reserve on premium written] =	CONVERT(NUMERIC(19,4), ([Committed RI Written Premium]*-[gross_ult_loss_ratio]))

		,[1311 ULAE Incepted - original currency] = CONVERT(NUMERIC(19,4), (-[UEPR (Gross)] /*- [Overdue premium receivable]*/) * ulae_percent)
		,[1312 ULAE Unincepted - original currency] = CONVERT(NUMERIC(19,4), [Committed Gross Written Premium] * ulae_percent)

FROM [tpc].[technical_provisions]
WHERE is_current = 1

