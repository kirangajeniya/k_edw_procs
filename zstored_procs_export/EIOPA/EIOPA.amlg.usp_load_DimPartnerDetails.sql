-- Database: EIOPA
-- Schema: amlg
-- Procedure: usp_load_DimPartnerDetails


CREATE PROCEDURE amlg.usp_load_DimPartnerDetails
AS

	INSERT  INTO amlg.DimPartnerDetails (	-- This outer INSERT statement inserts new records for records we expire inside the MERGE
		BKey ,
		PartnerCode ,
		PartnerName ,   
		HashValue
	)
	SELECT BKey 
		, PartnerCode 
		, PartnerName 
		, HashValue
	FROM ( 
	MERGE amlg.DimPartnerDetails t
		USING (SELECT BKey ,
					  PartnerCode ,
					  PartnerName ,
					  HashValue
				FROM stg.vwPartnerDetails) s
			ON ( t.BKey = s.BKey
				AND t.IsCurrent = 1)		-- Match on the business key
		WHEN NOT MATCHED			
			THEN  
				INSERT  (				-- These are brand new records
						  BKey
						, PartnerCode 
						, PartnerName
						, HashValue
				) VALUES ( 
					s.BKey 
					, s.PartnerCode 
					, s.PartnerName
					, s.HashValue
				)
		WHEN MATCHED 
			AND ( t.HashValue <> s.HashValue )
			THEN 
			  UPDATE  SET						-- These are records we are expiring because the hash value has changed
						t.ModifyDatetime = GETDATE(),
						t.IsCurrent = 0	

		OUTPUT									-- We push out source fields for new reocrds for those we expired and the UPDATE record (below) get inserted.
			$Action Action_Out 
			, s.BKey 
			, s.PartnerCode 
			, s.PartnerName
			, s.HashValue

	) AS MERGE_OUT
	WHERE   MERGE_OUT.Action_Out = 'UPDATE'		


