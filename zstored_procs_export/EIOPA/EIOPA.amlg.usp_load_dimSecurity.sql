-- Database: EIOPA
-- Schema: amlg
-- Procedure: usp_load_dimSecurity


CREATE PROCEDURE amlg.usp_load_dimSecurity
AS

	INSERT  INTO amlg.dimSecurity (	-- This outer INSERT statement inserts new records for records we expire inside the MERGE
		BKey ,
		Security_ID ,
		Security_ID_Type ,
		Security_Group ,
		Security_Type ,
		Counterparty_ID ,
		Cusip ,
		Position ,
		Geographical ,
		AG_Issue ,
		Price_Source ,
		Maturity ,
		HashValue
	)
	SELECT BKey ,
			Security_ID ,
			Security_ID_Type ,
			Security_Group ,
			Security_Type ,
			Counterparty_ID ,
			Cusip ,
			Position ,
			Geographical ,
			AG_Issue ,
			Price_Source ,
			Maturity ,
			HashValue
	FROM ( 
	MERGE amlg.dimSecurity t
		USING (SELECT BKey ,
					  Security_ID ,
						Security_ID_Type ,
						Security_Group ,
						Security_Type ,
						Counterparty_ID ,
						Cusip ,
						Position ,
						Geographical ,
						AG_Issue ,
						Price_Source ,
						Maturity ,
						HashValue
				FROM stg.vwSecurity) s
			ON ( t.BKey = s.BKey
				AND t.IsCurrent = 1)		-- Match on the business key
		WHEN NOT MATCHED			
			THEN  
				INSERT  (				-- These are brand new records
					BKey ,
					Security_ID ,
					Security_ID_Type ,
					Security_Group ,
					Security_Type ,
					Counterparty_ID ,
					Cusip ,
					Position ,
					Geographical ,
					AG_Issue ,
					Price_Source ,
					Maturity ,
					HashValue
				) VALUES ( 
					s.BKey ,
					s.Security_ID ,
					s.Security_ID_Type ,
					s.Security_Group ,
					s.Security_Type ,
					s.Counterparty_ID ,
					s.Cusip ,
					s.Position ,
					s.Geographical ,
					s.AG_Issue ,
					s.Price_Source ,
					s.Maturity ,
					s.HashValue
				)
		WHEN MATCHED 
			AND ( t.HashValue <> s.HashValue )
			THEN 
			  UPDATE  SET						-- These are records we are expiring because the hash value has changed
						t.ModifyDatetime = GETDATE(),
						t.IsCurrent = 0	

		OUTPUT									-- We push out source fields for new reocrds for those we expired and the UPDATE record (below) get inserted.
			$Action Action_Out ,
			s.BKey ,
			s.Security_ID ,
			s.Security_ID_Type ,
			s.Security_Group ,
			s.Security_Type ,
			s.Counterparty_ID ,
			s.Cusip ,
			s.Position ,
			s.Geographical ,
			s.AG_Issue ,
			s.Price_Source ,
			s.Maturity ,
			s.HashValue

	) AS MERGE_OUT
	WHERE   MERGE_OUT.Action_Out = 'UPDATE'		


