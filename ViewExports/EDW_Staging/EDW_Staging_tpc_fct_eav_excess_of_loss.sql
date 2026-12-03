




CREATE VIEW tpc.fct_eav_excess_of_loss
AS

SELECT  
		 [excess_of_loss_key]
		,[process_period_key]
		,[distribution_channel_key]
		,[year_of_account_key]
		,[original_currency_key]
		,[solvency_class_mapping_key]
		,[t2_line_of_business_key]
		,[t9_property_casualty_split_key]
		,[measure_type_key]
		,[measure_value]	
		,[data_source_key]
   
FROM (
		SELECT
			 [excess_of_loss_key]
			,[process_period_key]
			,[distribution_channel_key]
			,[year_of_account_key]
			,[original_currency_key]
			,[solvency_class_mapping_key]
			,[t2_line_of_business_key]
			,[t9_property_casualty_split_key]
			,[data_source_key]

			,[Premiums Ceded]
			,[UEPR (Ceded)]

		FROM [tpc].[fct_excess_of_loss]
     )  AS DataSource
  
  UNPIVOT ( measure_value FOR measure_type IN (
			
			 [Premiums Ceded]
			,[UEPR (Ceded)]

      )) AS unpvt 
JOIN tpc.measure_type mt ON mt.measure_type_name = unpvt.measure_type AND mt.is_current = 1
