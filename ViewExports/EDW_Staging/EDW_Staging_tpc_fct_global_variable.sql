
CREATE VIEW [tpc].[fct_global_variable]
AS

SELECT [global_variable_key]
	,[etl_log_id]
	,[insert_datetime]
	,[process_period_key]
	
	,Non_ULAE_Provision
	,Non_ULAE_Provision_Premium_Split
	,Non_ULAE_Provision_Claim_Split
	,Reinsurance_Premium_Cession_Percent
	,Reinsurance_Acquisition_Cost_Cession_Percent

FROM [tpc].[global_variable]
WHERE is_current = 1


