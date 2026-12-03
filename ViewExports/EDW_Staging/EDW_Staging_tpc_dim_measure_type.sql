

CREATE VIEW tpc.dim_measure_type
AS
SELECT [measure_type_key]
      ,[measure_type_name]
      ,[etl_log_id]
      ,[insert_datetime]
      ,[is_current]
      ,[modify_datetime]
  FROM [tpc].[measure_type] mt
  WHERE EXISTS (
		SELECT measure_type_key FROM tpc.variance_adjustment sub WHERE sub.measure_type_key = mt.measure_type_key
		UNION
		SELECT measure_type_key FROM tpc.fct_eav_technical_provisions sub WHERE sub.measure_type_key = mt.measure_type_key
		UNION
		SELECT measure_type_key 
		FROM tpc.trial_balance tb 
		JOIN tpc.ledger_account la ON tb.ledger_account_key = la.ledger_account_key 
		WHERE la.measure_type_key = mt.measure_type_key
				)

