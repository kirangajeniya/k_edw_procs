
CREATE VIEW [tpc].[fct_bulk_ibnr_adjustment]
AS

SELECT bia.[bulk_ibnr_adjustment_key]
	,bia.[etl_log_id]
	,bia.[insert_datetime]
	,bia.[process_period_key]
	,bia.[distribution_channel_key]
    ,bia.[year_of_account_key]
	,bia.[original_currency_key]
	,bia.[class_of_business_key]
	,bia.[t2_line_of_business_key]
	,data_source_key = CONVERT(SMALLINT, 3)
	
	,[IBNR (Gross) - Major Loss] =	bia.Gross_Major_Loss_Ult
	,[IBNR (Gross)] =	bia.Gross_Major_Loss_Ult
	,[IBNR (Ceded) - Major Loss] = bia.External_RI_IBNR_Major
	,[IBNR (Ceded)] = bia.External_RI_IBNR_Major
	,[IBNR (Ceded) Group Quota Share] = bia.Internal_RI_IBNR_Major
	,[IBNR (Ceded) Group Quota Share - Major Loss] = bia.Internal_RI_IBNR_Major
		
	,[ULAE Reserve (Gross)] = CONVERT(numeric(19, 4), bia.Gross_Major_Loss_Ult * bia.ULAE_Pcnt)
	,[ULAE Reserve (Ceded)] = CONVERT(numeric(19, 4), CASE bia.[50pc_ulae_cede] WHEN 1 THEN -bia.Gross_Major_Loss_Ult * bia.ULAE_Pcnt * .5 ELSE bia.Internal_RI_IBNR_Major * bia.ULAE_Pcnt END)

FROM [tpc].[bulk_ibnr_adjustment] bia
WHERE bia.is_current = 1


