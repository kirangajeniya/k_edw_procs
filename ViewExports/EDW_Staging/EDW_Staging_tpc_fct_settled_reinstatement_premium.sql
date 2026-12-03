
CREATE VIEW [tpc].[fct_settled_reinstatement_premium]
AS

SELECT [settled_reinstatement_premium_key]
      ,[etl_log_id]
      ,[insert_datetime]
      ,[process_period_key]
      ,[original_currency_key]
      ,[solvency_class_mapping_key]
      ,[branch_key]
      ,[department_year_of_account_key]
      ,[policy_key]
      ,[year_of_account_key]
	  ,[assured_key] 
	  ,[segmental_class_mapping_key]  
	  ,[solvency_country_key]
      ,data_source_key = CONVERT(SMALLINT, 5)

      ,[Gross Premiums Written] = -[Settled_Reinstatement_Premium]
      ,[Reinstatement Premium] = CONVERT(numeric(19,4), 0)--We want all reinstatement premium in ledger to be allocated as unsettled, not just the difference [Settled_Reinstatement_Premium]
      ,[IBNR (Gross) - Excl Major Loss] =	CONVERT(numeric(19,4), [Settled_Reinstatement_Premium]*Gross_Ult_Loss_Ratio)
	  ,[IBNR (Gross)] = CONVERT(numeric(19,4), [Settled_Reinstatement_Premium]*Gross_Ult_Loss_Ratio)
      ,[IBNR (Ceded) - Excl Major Loss] = -CONVERT(numeric(19,4), [Settled_Reinstatement_Premium]*Gross_Ult_Loss_Ratio * [Internal_Cession_Percent])
	  ,[IBNR (Ceded)] = CONVERT(numeric(19,4), NULL)-- -CONVERT(numeric(19,4), [Settled_Reinstatement_Premium]*Gross_Ult_Loss_Ratio * [Internal_Cession_Percent])
	  ,[IBNR (Ceded) Group Quota Share] = -CONVERT(numeric(19,4), [Settled_Reinstatement_Premium]*Gross_Ult_Loss_Ratio * [Internal_Cession_Percent]) 

	  ,[ULAE Reserve (Gross)] = CONVERT(numeric(19,4), -[Settled_Reinstatement_Premium]*Gross_Ult_Loss_Ratio*[ULAE_Pcnt] )
	  ,[ULAE Reserve (Ceded)] = CONVERT(numeric(19,4), -[Settled_Reinstatement_Premium]*Gross_Ult_Loss_Ratio*[ULAE_Pcnt]*-[Internal_Cession_Percent] )


  FROM [tpc].[settled_reinstatement_premium] srp
WHERE is_current = 1


