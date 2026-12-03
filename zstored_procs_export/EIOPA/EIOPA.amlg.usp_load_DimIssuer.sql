-- Database: EIOPA
-- Schema: amlg
-- Procedure: usp_load_DimIssuer


CREATE PROCEDURE amlg.usp_load_DimIssuer
AS

	INSERT  INTO amlg.DimIssuer (	-- This outer INSERT statement inserts new records for records we expire inside the MERGE
		BKey ,
		IssuerLei ,
		IssuerName ,
		IssuerSector ,
		IssuerCountry ,
		ParentIssuerName ,
		UltimateIssuerLei ,
		IssuerCodeType ,
		UltimateIssuerCodeType ,    
		HashValue
	)
	SELECT BKey 
		, IssuerLei
		, IssuerName
		, IssuerSector
		, IssuerCountry
		, ParentIssuerName	
		, UltimateIssuerLei
		, IssuerCodeType
		, UltimateIssuerCodeType
		, HashValue
	FROM ( 
	MERGE amlg.DimIssuer t
		USING (SELECT BKey ,
					  IssuerLei ,
					  IssuerName ,
					  IssuerSector ,
					  IssuerCountry ,
					  ParentIssuerName ,
					  UltimateIssuerLei ,
					  IssuerCodeType ,
					  UltimateIssuerCodeType ,
					  HashValue
				FROM stg.vwIssuer) s
			ON ( t.BKey = s.BKey
				AND t.IsCurrent = 1)		-- Match on the business key
		WHEN NOT MATCHED			
			THEN  
				INSERT  (				-- These are brand new records
						  BKey
						, IssuerLei
						, IssuerName
						, IssuerSector
						, IssuerCountry
						, ParentIssuerName
						, UltimateIssuerLei
						, IssuerCodeType
						, UltimateIssuerCodeType
						, HashValue
				) VALUES ( 
					s.BKey 
					, s.IssuerLei
					, s.IssuerName
					, s.IssuerSector
					, s.IssuerCountry
					, s.ParentIssuerName	
					, s.UltimateIssuerLei
					, s.IssuerCodeType
					, s.UltimateIssuerCodeType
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
			, s.IssuerLei
			, s.IssuerName
			, s.IssuerSector
			, s.IssuerCountry
			, s.ParentIssuerName	
			, s.UltimateIssuerLei
			, s.IssuerCodeType
			, s.UltimateIssuerCodeType
			, s.HashValue

	) AS MERGE_OUT
	WHERE   MERGE_OUT.Action_Out = 'UPDATE'		


