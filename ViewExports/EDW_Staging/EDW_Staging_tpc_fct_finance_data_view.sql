


CREATE VIEW [tpc].[fct_finance_data_view]
AS

SELECT
	fdv.[finance_data_view_key]
	,fdv.[process_period_key]
	,fdv.[branch_key]
	,fdv.[department_year_of_account_key]
	,fdv.[year_of_account_key]
	,fdv.[original_currency_key]
	,fdv.[policy_key]
	,[solvency_class_mapping_key]
	,[assured_key] 
	,[segmental_class_mapping_key]  
	,[solvency_country_key]
	,data_source_key = CONVERT(SMALLINT, 1)
	,[Gross Premiums Written] = [Gross_Written_Premium_USD] 
	,[Reinstatement Premium] = CONVERT(numeric(19,4), 0)
	,[External_RI_Percent]
	,[Premiums Ceded] = CONVERT(numeric(19,4), -[Gross_Written_Premium_USD]*[External_RI_Percent] )
	,[Internal_Cession_Percent] 
	,[Premiums Ceded Group Quota Share] = CONVERT(numeric(19,4), -(([Gross_Written_Premium_USD]*(1-[External_RI_Percent]))*[Internal_Cession_Percent]) )
	,[UEPR (Gross)] = - [Gross_Written_Premium_USD_Unearned] 
	,[UEPR (Ceded)] = CONVERT(numeric(19,4), ([Gross_Written_Premium_USD_Unearned]*[External_RI_Percent]) )
    ,[UEPR (Ceded) Group Quota Share] = CONVERT(numeric(19,4), ((Gross_Written_Premium_USD_Unearned*(1-[External_RI_Percent]))*[Internal_Cession_Percent]) )
	,[Gross Paid Losses] = -[Claims_Paid_USD] 
	,[Paid Losses Ceded] = CONVERT(numeric(19,4), ([Claims_Paid_USD]*[External_RI_Percent]) )
	,[Paid Losses Ceded Group Quota Share] = CONVERT(numeric(19,4), (([Claims_Paid_USD]*(1-[External_RI_Percent]))*[Internal_Cession_Percent]) )
	,[Claims Handling Charge] = CONVERT(numeric(19,4), -([Claims_Outstanding_Historic_USD]*Paid_ULAE_Pcnt) )
	,[Outstanding Losses (Gross)] = CONVERT(numeric(19,4), -[Claims_Outstanding_Historic_USD] )
	,[Outstanding Losses (Ceded)] = CONVERT(numeric(19,4), ([Claims_Outstanding_Historic_USD]*[External_RI_Percent]) )
	,[Outstanding Losses (Ceded) Group Quota Share] = CONVERT(numeric(19,4), (([Claims_Outstanding_Historic_USD]*(1-[External_RI_Percent]))*[Internal_Cession_Percent]) )
	,[Gross_Written_Premium_USD_Earned]
	,[Gross_Ult_Loss_Ratio] 
	,[IBNR (Gross) - Excl Major Loss] =	-CONVERT(numeric(19,4), ((ISNULL(Gross_Written_Premium_USD_Earned,0)*Gross_Ult_Loss_Ratio)-ISNULL([Claims_Outstanding_Historic_USD],0)-ISNULL([Claims_Paid_USD],0)))
	,[IBNR (Gross)] =	-CONVERT(numeric(19,4), ((ISNULL(Gross_Written_Premium_USD_Earned,0)*Gross_Ult_Loss_Ratio)-ISNULL([Claims_Outstanding_Historic_USD],0)-ISNULL([Claims_Paid_USD],0)))
	,[IBNR (Ceded) - Excl Major Loss] = CONVERT(numeric(19,4), ((ISNULL(Gross_Written_Premium_USD_Earned,0)*Gross_Ult_Loss_Ratio)-ISNULL([Claims_Outstanding_Historic_USD],0)-ISNULL([Claims_Paid_USD],0))*[External_RI_Percent] )
	,[IBNR (Ceded)] = CONVERT(numeric(19,4), ((ISNULL(Gross_Written_Premium_USD_Earned,0)*Gross_Ult_Loss_Ratio)-ISNULL([Claims_Outstanding_Historic_USD],0)-ISNULL([Claims_Paid_USD],0))*[External_RI_Percent] )
	,[IBNR (Ceded) Group Quota Share] = CONVERT(numeric(19,4), ((ISNULL(Gross_Written_Premium_USD_Earned,0)*[Gross_Ult_Loss_Ratio])-ISNULL([Claims_Outstanding_Historic_USD],0)-ISNULL([Claims_Paid_USD],0))*[Internal_Cession_Percent]*(1-[External_RI_Percent]))
	,[IBNR (Ceded) Group Quota Share - Excl Major Loss] = CONVERT(numeric(19,4), ((ISNULL(Gross_Written_Premium_USD_Earned,0)*[Gross_Ult_Loss_Ratio])-ISNULL([Claims_Outstanding_Historic_USD],0)-ISNULL([Claims_Paid_USD],0))*[Internal_Cession_Percent]*(1-[External_RI_Percent]))

	,fdv.[ULAE_Pcnt]
	,[ULAE Reserve (Gross)] = CONVERT(numeric(19,4), ((-ISNULL([Gross_Written_Premium_USD_Earned],0)*[Gross_Ult_Loss_Ratio])+ISNULL((fdv.[Claims_Outstanding_Historic_USD]*.5),0)+ISNULL([Claims_Paid_USD],0))*[ULAE_Pcnt] )
	,[ULAE Reserve (Ceded)] = CONVERT(numeric(19,4), ((-ISNULL([Gross_Written_Premium_USD_Earned],0)*[Gross_Ult_Loss_Ratio])+ISNULL(([Claims_Outstanding_Historic_USD]*.5),0)+ISNULL([Claims_Paid_USD],0))*[ULAE_Pcnt]
													  * -CASE WHEN [50pc_ulae_cede] = 1 AND [Internal_Cession_Percent] != 0 THEN .5 ELSE [Internal_Cession_Percent] END)
	,[DAC (Gross)] = -[Total_Deductions_USD_Unearned] 
	,[DAC (Ceded)] =  CONVERT(numeric(19,4), -(((Fac_Commission_Percent * Fac_Percent)+(Brokerage_Percent * (1-Fac_Percent) * Treaty_Percent)) * [Gross_Written_Premium_USD_Unearned]))
	,[DAC (Ceded) Group Quota Share] = CONVERT(numeric(19,4), (-[Gross_Written_Premium_USD_Unearned])*[Internal_Cession_Percent]*Internal_Ceding_Commission_Percent +([Internal_Cession_Percent] *((((Fac_Commission_Percent * Fac_Percent)+(Brokerage_Percent * (1-Fac_Percent) * Treaty_Percent)) * [Gross_Written_Premium_USD_Unearned])))	)
	,[DAC (Ceded) Group Quota Share Bermuda] = CONVERT(numeric(19,4), null)-- CONVERT(numeric(19,4), [Internal_Cession_Percent] *((((Fac_Commission_Percent * Fac_Percent)+(Brokerage_Percent * (1-Fac_Percent) * Treaty_Percent)) * [Gross_Written_Premium_USD_Unearned]) ))
	,[Gross Brokerage] = CONVERT(numeric(19,4), [Brokerage_USD_Reporting]+[Commission_USD_Reporting] )
	,[Brokerage (Reinstatement)] = CONVERT(numeric(19,4), 0)
	,[Brokerage Ceded] = CONVERT(numeric(19,4), (Fac_Commission_Percent * Fac_Percent * Gross_Written_Premium_USD)+(Brokerage_Percent * (1-Fac_Percent) * Treaty_Percent * Gross_Written_Premium_USD)+(Tax_USD_Reporting*Treaty_Percent) )
	,[Brokerage Ceded Group Quota Share] = CONVERT(numeric(19,4), -Internal_Cession_Percent*((Fac_Commission_Percent * Fac_Percent * Gross_Written_Premium_USD)+(Brokerage_Percent * (1-Fac_Percent) * Treaty_Percent * Gross_Written_Premium_USD)) + CONVERT(numeric(19,4), ([Gross_Written_Premium_USD])*[Internal_Cession_Percent]*Internal_Ceding_Commission_Percent ))
	,[Brokerage Ceded Group Quota Share Bermuda] = CONVERT(numeric(19,4), null)-- CONVERT(numeric(19,4), ([Gross_Written_Premium_USD])*[Internal_Cession_Percent]*Internal_Ceding_Commission_Percent )
	,[Gross Taxes Paid] = [Tax_USD_Reporting] 
	,[Gross Taxes Paid (Reinstatement)] = CONVERT(numeric(19,4), 0)
	,[Taxes Paid (Ceded)] = CONVERT(numeric(19,4), -([Tax_USD_Reporting]*[Treaty_Percent]) )
	,[Miscellaneous Underwriting Adjustment] = [Miscellaneous_Expenses_USD_Reporting] 
	,[OSLR Gross (Closing Rate)] = -fdv.Claims_Outstanding_Current_USD
	,[Externally Ceded OSLR (Closing Rate)] = CONVERT(numeric(19,4), fdv.Claims_Outstanding_Current_USD * [External_RI_Percent] )
	,[Internally Ceded OSLR (Closing Rate)] = CONVERT(numeric(19,4), fdv.Claims_Outstanding_Current_USD * (1-[External_RI_Percent]) * [Internal_Cession_Percent] )
	
	--Fields required for TP but not reconciled
	,[Gross Ultimate Claims - Excl Major Loss] = Gross_Written_Premium_USD_Earned * Gross_Ult_Loss_Ratio
	
FROM [tpc].[finance_data_view] fdv
WHERE fdv.is_current = 1


