-- Database: EIOPA
-- Schema: amlg
-- Procedure: usp_load_dimCounterParty


CREATE PROCEDURE amlg.usp_load_dimCounterParty
AS

	INSERT  INTO amlg.dimCounterParty (	-- This outer INSERT statement inserts new records for records we expire inside the MERGE
		BKey ,
		Counterparty_ID ,
		Counterparty_Group ,
		Counterparty_LEI ,
		Counterparty_Code ,
		HashValue
	)
	SELECT BKey ,
			Counterparty_ID ,
			Counterparty_Group ,
			Counterparty_LEI ,
			Counterparty_Code ,
			HashValue
	FROM ( 
	MERGE amlg.dimCounterParty t
		USING (SELECT BKey ,
						Counterparty_ID ,
						Counterparty_Group ,
						Counterparty_LEI ,
						Counterparty_Code ,
						HashValue
				FROM stg.vwCounterParty) s
			ON ( t.BKey = s.BKey
				AND t.IsCurrent = 1)		-- Match on the business key
		WHEN NOT MATCHED			
			THEN  
				INSERT  (				-- These are brand new records
					BKey ,
					Counterparty_ID ,
					Counterparty_Group ,
					Counterparty_LEI ,
					Counterparty_Code ,
					HashValue
				) VALUES ( 
					s.BKey ,
					s.Counterparty_ID ,
					s.Counterparty_Group ,
					s.Counterparty_LEI ,
					s.Counterparty_Code ,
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
			s.Counterparty_ID ,
			s.Counterparty_Group ,
			s.Counterparty_LEI ,
			s.Counterparty_Code ,
			s.HashValue

	) AS MERGE_OUT
	WHERE   MERGE_OUT.Action_Out = 'UPDATE'		


