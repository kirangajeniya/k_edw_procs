
CREATE VIEW [tpc].[fct_aged_debt]
	AS 


SELECT [aged_debt_key]
      ,[etl_log_id]
      ,[insert_datetime]
      ,[is_current]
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
	  ,10 As data_source_key
      ,[Gross Premium Not Yet Due (Gross of Brokerage)]
      ,[Gross Premium Not Yet Due (Net of Brokerage)]
      ,[Gross Premium Not Yet Due (Brokerage)]
      ,[Earned Premium Not Yet Due]
      ,[Earned Brokerage Not Yet Due]
      ,[Unearned Premium Not Yet Due]
      ,[Unearned Brokerage Not Yet Due]
      ,[External RI Premium Not Yet Due (Gross of Brokerage)]
      ,[Internal RI Premium Not Yet Due (Gross of Brokerage)]
  FROM [tpc].[aged_debt]
WHERE is_current = 1

