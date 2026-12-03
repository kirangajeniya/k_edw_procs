
CREATE VIEW [tpc].[fct_event_specific_ibnr_adjustment]
AS

SELECT
	esia.[event_specific_ibnr_adjustment_key]
	,esia.[process_period_key]
	,esia.[original_currency_key]
	,esia.[branch_key]
	,esia.[department_year_of_account_key]
	,esia.[year_of_account_key]
	,esia.[policy_key]
	,esia.[solvency_class_mapping_key]
	,esia.[assured_key] 
	,esia.[segmental_class_mapping_key]  
	,esia.[solvency_country_key]
	,[data_source_key] = CONVERT(SMALLINT, 2)

	,[IBNR (Gross) - Major Loss] =	esia.Gross_Major_Loss_Ult
	,[IBNR (Gross)] =	esia.Gross_Major_Loss_Ult
	,[IBNR (Ceded) - Major Loss] = esia.External_RI_IBNR_Major
	,[IBNR (Ceded)] = esia.External_RI_IBNR_Major
	,[IBNR (Ceded) Group Quota Share] = esia.Internal_RI_IBNR_Major
	,[IBNR (Ceded) Group Quota Share - Major Loss] = esia.Internal_RI_IBNR_Major
		
	,[ULAE Reserve (Gross)] = CONVERT(numeric(19, 4), esia.Gross_Major_Loss_Ult * esia.ULAE_Pcnt)
	,[ULAE Reserve (Ceded)] = CONVERT(numeric(19, 4), CASE WHEN esia.[50pc_ulae_cede] = 1 AND esia.Internal_RI_IBNR_Major !=0 THEN -esia.Gross_Major_Loss_Ult * esia.ULAE_Pcnt * .5 ELSE esia.Internal_RI_IBNR_Major * esia.ULAE_Pcnt END)

FROM [tpc].[event_specific_ibnr_adjustment] esia
WHERE esia.is_current = 1


