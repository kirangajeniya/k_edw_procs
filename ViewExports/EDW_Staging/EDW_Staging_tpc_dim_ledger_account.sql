
CREATE VIEW tpc.dim_ledger_account
AS
SELECT [ledger_account_key]
      ,[ledger_account_code]
      ,[ledger_account_code] + ' - ' + [ledger_account_name] [ledger_account_code_name]
      ,[ledger_account_name]
      ,[measure_type_key]
      ,[etl_log_id]
      ,[insert_datetime]
      ,[is_current]
      ,[modify_datetime]
  FROM [tpc].[ledger_account] mt
  WHERE EXISTS (
	SELECT ledger_account_key FROM tpc.trial_balance sub WHERE sub.ledger_account_key = mt.ledger_account_key
	UNION
	SELECT ledger_account_key FROM tpc.trial_balance_adjustment sub WHERE sub.ledger_account_key = mt.ledger_account_key
			)

