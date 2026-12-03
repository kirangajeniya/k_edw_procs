-- Database: EIOPA
-- Schema: amlg
-- Procedure: usp_load_dimBlackrockSourceFile


CREATE PROCEDURE amlg.usp_load_dimBlackrockSourceFile
AS

	INSERT  INTO amlg.dimBlackrockSourceFile (	-- This outer INSERT statement inserts new records for records we expire inside the MERGE
		BKey
		, Filename
		, InstrumentsId
		, AsofDate
		, CreateDate
		, RecordCount
	)
	SELECT BKey
		, Filename
		, InstrumentsId
		, AsofDate
		, CreateDate
		, RecordCount
	FROM ( 
	MERGE amlg.dimBlackrockSourceFile t
		USING (SELECT Filename AS BKey
					, Filename
					, INSTRUMENTS_Id AS InstrumentsId
					, ASOF_DATE AS AsofDate
					, CREATE_DATE AS CreateDate
					, RECORDS AS RecordCount
				FROM AW_SRC.blackrock.awflat_solv2_qrt_summary) s
			ON ( t.BKey = s.BKey
				AND t.IsCurrent = 1)		-- Match on the business key
		WHEN NOT MATCHED			
			THEN  
				INSERT  (				-- These are brand new records
						  BKey
						, Filename
						, InstrumentsId
						, AsofDate
						, CreateDate
						, RecordCount
				) VALUES ( 
					s.BKey
					, s.Filename
					, s.InstrumentsId
					, s.AsofDate
					, s.CreateDate
					, s.RecordCount
				)
		WHEN MATCHED 
			THEN 
			  UPDATE  SET						-- These are records we are expiring because the hash value has changed
						t.ModifyDatetime = GETDATE(),
						t.IsCurrent = 0	

		OUTPUT									-- We push out source fields for new reocrds for those we expired and the UPDATE record (below) get inserted.
			$Action Action_Out 
			, s.BKey
			, s.Filename
			, s.InstrumentsId
			, s.AsofDate
			, s.CreateDate
			, s.RecordCount

	) AS MERGE_OUT
	WHERE   MERGE_OUT.Action_Out = 'UPDATE'		


