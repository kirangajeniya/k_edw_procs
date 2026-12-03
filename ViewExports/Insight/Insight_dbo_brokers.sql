CREATE VIEW dbo.brokers
	WITH SCHEMABINDING
AS


	SELECT mdm.broker_key
		, mdm.broker_reference
		, mdm.to_be_known_as
		, CASE WHEN mdm.broker_key < 1 THEN map.broker_code ELSE mdm.broker_code END broker_code
		, CASE WHEN mdm.broker_key < 1 THEN map.broker_name ELSE mdm.broker_name END broker_name
		, mdm.DnB_number
		, mdm.address_key
		, mdm.AM_best_rating
		, mdm.CIF_number
		, mdm.NIF_number
		, mdm.NAIC_code
		, mdm.capital
		, mdm.annual_revenue
		, mdm.insert_datetime
		, mdm.modify_datetime
		, mdm.inserted_by
		, map.broker_mapping_key
		, map.broker_code source_broker_code
		, map.broker_name source_broker_name
	  FROM mdm.brokers mdm
	  INNER JOIN mapping.brokers map
			ON mdm.broker_key = map.broker_key

