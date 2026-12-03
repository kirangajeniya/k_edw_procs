-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadEdwLedgerCode


CREATE PROCEDURE [amlg].[spLoadEdwLedgerCode]
	(
		@vchJurisdictionCode VARCHAR(255),
		@intAuditKey INT,
		@dtPeriodStart DATETIME,
		@dtPeriodEnd DATETIME
	)
AS

	/*****************************************************************************
	**		Name:	[amlg].[spLoad*]
	**		Desc:	This proc loads data into
	**          EIOPA.amlg.*
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2019-07-04	Max Hill			Adding to dbo.etl_controller
	**		2021-12-15  Colin Daley			SD-175410 exclude new MINIMUM CEDED NET PREMIUM source
	******************************************************************************/

DECLARE @vs_process_name VARCHAR(100),
		@vn_last_processed_event_id BIGINT,
		@vn_max_event_id BIGINT,
		@vdt_process_start_datetime DATETIME,
		@vdt_process_end_datetime DATETIME,
		@vn_rows_processed BIGINT,
		@vdt_data_datetime DATETIME,
		@vs_user_message VARCHAR(8000),
		@vn_error INT,
		@vn_error_severity INT,
		@vn_error_state INT,
		@vs_object_name VARCHAR(50);
	
SELECT	@vn_error = 0,
		@vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID),
		@vn_rows_processed = 0,
		@vdt_process_start_datetime = CURRENT_TIMESTAMP,
		@vdt_data_datetime = @dtPeriodEnd

BEGIN TRY 
	--BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------
		TRUNCATE TABLE [tmpdb].[EdwLedgerCode]

		INSERT INTO [tmpdb].[EdwLedgerCode]	([L01],[L02],[L03],[L04],[L05],[L06],[L07],[L08],[L09],[L10])
		SELECT CONVERT(VARCHAR(255), ISNULL(RTRIM([L01]), '')) COLLATE DATABASE_DEFAULT [L01], CONVERT(VARCHAR(255), ISNULL(RTRIM([L02]), '')) COLLATE DATABASE_DEFAULT [L02], CONVERT(VARCHAR(255), ISNULL(RTRIM([L03]), '')) COLLATE DATABASE_DEFAULT [L03], CONVERT(VARCHAR(255), ISNULL(RTRIM([L04]), '')) COLLATE DATABASE_DEFAULT [L04], CONVERT(VARCHAR(255), ISNULL(RTRIM([L05]), '')) COLLATE DATABASE_DEFAULT [L05], CONVERT(VARCHAR(255), ISNULL(RTRIM([L06]), '')) COLLATE DATABASE_DEFAULT [L06], CONVERT(VARCHAR(255), ISNULL(RTRIM([L07]), '')) COLLATE DATABASE_DEFAULT [L07], CONVERT(VARCHAR(255), ISNULL(RTRIM([L08]), '')) COLLATE DATABASE_DEFAULT [L08], CONVERT(VARCHAR(255), ISNULL(RTRIM([L09]), '')) COLLATE DATABASE_DEFAULT [L09], CONVERT(VARCHAR(255), ISNULL(RTRIM([L10]), '')) COLLATE DATABASE_DEFAULT [L10] 
		FROM	[EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] f 
		JOIN [amlg].[dimLedger] l ON l.[LedgerCode] = f.[L01] COLLATE DATABASE_DEFAULT AND l.[IsCurrent] = 1 JOIN [amlg].[dimJurisdiction] jur ON l.[JurisdictionKey] = jur.[JurisdictionKey] 
		WHERE	jur.[JurisdictionCode] = @vchJurisdictionCode
		AND f.source_key <> 16 -- SD-175410
		EXCEPT SELECT [L01],[L02],[L03],[L04],[L05],[L06],[L07],[L08],[L09],[L10] FROM [tmpdb].[EdwLedgerCode]
		
		INSERT INTO [tmpdb].[EdwLedgerCode]	([L01],[L02],[L03],[L04],[L05],[L06],[L07],[L08],[L09],[L10])
		SELECT CONVERT(VARCHAR(255), ISNULL(RTRIM([L01]), '')) COLLATE DATABASE_DEFAULT [L01], CONVERT(VARCHAR(255), ISNULL(RTRIM([L02]), '')) COLLATE DATABASE_DEFAULT [L02], CONVERT(VARCHAR(255), ISNULL(RTRIM([L03]), '')) COLLATE DATABASE_DEFAULT [L03], CONVERT(VARCHAR(255), ISNULL(RTRIM([L04]), '')) COLLATE DATABASE_DEFAULT [L04], CONVERT(VARCHAR(255), ISNULL(RTRIM([L05]), '')) COLLATE DATABASE_DEFAULT [L05], CONVERT(VARCHAR(255), ISNULL(RTRIM([L06]), '')) COLLATE DATABASE_DEFAULT [L06], CONVERT(VARCHAR(255), ISNULL(RTRIM([L07]), '')) COLLATE DATABASE_DEFAULT [L07], CONVERT(VARCHAR(255), ISNULL(RTRIM([L08]), '')) COLLATE DATABASE_DEFAULT [L08], CONVERT(VARCHAR(255), ISNULL(RTRIM([L09]), '')) COLLATE DATABASE_DEFAULT [L09], CONVERT(VARCHAR(255), ISNULL(RTRIM([L10]), '')) COLLATE DATABASE_DEFAULT [L10] 
		FROM [EDW_PREPROD].[WHSUSR].[RS_DIRECT_CLAIM] f 
		JOIN [amlg].[dimLedger] l ON l.[LedgerCode] = f.[L01] COLLATE DATABASE_DEFAULT AND l.[IsCurrent] = 1 JOIN [amlg].[dimJurisdiction] jur ON l.[JurisdictionKey] = jur.[JurisdictionKey] 
		WHERE jur.[JurisdictionCode] = @vchJurisdictionCode
		EXCEPT SELECT [L01],[L02],[L03],[L04],[L05],[L06],[L07],[L08],[L09],[L10] FROM [tmpdb].[EdwLedgerCode]

		INSERT INTO [tmpdb].[EdwLedgerCode]	([L01],[L02],[L03],[L04],[L05],[L06],[L07],[L08],[L09],[L10])
		SELECT CONVERT(VARCHAR(255), ISNULL(RTRIM([L01]), '')) COLLATE DATABASE_DEFAULT [L01], CONVERT(VARCHAR(255), ISNULL(RTRIM([L02]), '')) COLLATE DATABASE_DEFAULT [L02], CONVERT(VARCHAR(255), ISNULL(RTRIM([L03]), '')) COLLATE DATABASE_DEFAULT [L03], CONVERT(VARCHAR(255), ISNULL(RTRIM([L04]), '')) COLLATE DATABASE_DEFAULT [L04], CONVERT(VARCHAR(255), ISNULL(RTRIM([L05]), '')) COLLATE DATABASE_DEFAULT [L05], CONVERT(VARCHAR(255), ISNULL(RTRIM([L06]), '')) COLLATE DATABASE_DEFAULT [L06], CONVERT(VARCHAR(255), ISNULL(RTRIM([L07]), '')) COLLATE DATABASE_DEFAULT [L07], CONVERT(VARCHAR(255), ISNULL(RTRIM([L08]), '')) COLLATE DATABASE_DEFAULT [L08], CONVERT(VARCHAR(255), ISNULL(RTRIM([L09]), '')) COLLATE DATABASE_DEFAULT [L09], CONVERT(VARCHAR(255), ISNULL(RTRIM([L10]), '')) COLLATE DATABASE_DEFAULT [L10] 
		FROM [EARNINGS].[dbo].[tbl_ep_gp] f 
		JOIN [amlg].[dimLedger] l ON l.[LedgerCode] = f.[L01] COLLATE DATABASE_DEFAULT AND l.[IsCurrent] = 1 JOIN [amlg].[dimJurisdiction] jur ON l.[JurisdictionKey] = jur.[JurisdictionKey]
		WHERE jur.[JurisdictionCode] = @vchJurisdictionCode
		EXCEPT SELECT [L01],[L02],[L03],[L04],[L05],[L06],[L07],[L08],[L09],[L10] FROM [tmpdb].[EdwLedgerCode]

		INSERT INTO [tmpdb].[EdwLedgerCode]	([L01],[L02],[L03],[L04],[L05],[L06],[L07],[L08],[L09],[L10])
		SELECT CONVERT(VARCHAR(255), ISNULL(RTRIM([L01]), '')) COLLATE DATABASE_DEFAULT [L01], CONVERT(VARCHAR(255), ISNULL(RTRIM([L02]), '')) COLLATE DATABASE_DEFAULT [L02], CONVERT(VARCHAR(255), ISNULL(RTRIM([L03]), '')) COLLATE DATABASE_DEFAULT [L03], CONVERT(VARCHAR(255), ISNULL(RTRIM([L04]), '')) COLLATE DATABASE_DEFAULT [L04], CONVERT(VARCHAR(255), ISNULL(RTRIM([L05]), '')) COLLATE DATABASE_DEFAULT [L05], CONVERT(VARCHAR(255), ISNULL(RTRIM([L06]), '')) COLLATE DATABASE_DEFAULT [L06], CONVERT(VARCHAR(255), ISNULL(RTRIM([L07]), '')) COLLATE DATABASE_DEFAULT [L07], CONVERT(VARCHAR(255), ISNULL(RTRIM([L08]), '')) COLLATE DATABASE_DEFAULT [L08], CONVERT(VARCHAR(255), ISNULL(RTRIM([L09]), '')) COLLATE DATABASE_DEFAULT [L09], CONVERT(VARCHAR(255), ISNULL(RTRIM([L10]), '')) COLLATE DATABASE_DEFAULT [L10] 
		FROM [IBNR].[dbo].[IBNR_History_Direct_Detail_Key] f 
		JOIN [amlg].[dimLedger] l ON l.[LedgerCode] = f.[L01] COLLATE DATABASE_DEFAULT AND l.[IsCurrent] = 1 JOIN [amlg].[dimJurisdiction] jur ON l.[JurisdictionKey] = jur.[JurisdictionKey] 
		WHERE jur.[JurisdictionCode] = @vchJurisdictionCode
		EXCEPT SELECT [L01],[L02],[L03],[L04],[L05],[L06],[L07],[L08],[L09],[L10] FROM [tmpdb].[EdwLedgerCode]

		INSERT INTO [tmpdb].[EdwLedgerCode]	([L01],[L02],[L03],[L04],[L05],[L06],[L07],[L08],[L09],[L10])
		SELECT CONVERT(VARCHAR(255), ISNULL(RTRIM([L01]), '')) COLLATE DATABASE_DEFAULT [L01], CONVERT(VARCHAR(255), ISNULL(RTRIM([L02]), '')) COLLATE DATABASE_DEFAULT [L02], CONVERT(VARCHAR(255), ISNULL(RTRIM([L03]), '')) COLLATE DATABASE_DEFAULT [L03], CONVERT(VARCHAR(255), ISNULL(RTRIM([L04]), '')) COLLATE DATABASE_DEFAULT [L04], CONVERT(VARCHAR(255), ISNULL(RTRIM([L05]), '')) COLLATE DATABASE_DEFAULT [L05], CONVERT(VARCHAR(255), ISNULL(RTRIM([L06]), '')) COLLATE DATABASE_DEFAULT [L06], CONVERT(VARCHAR(255), ISNULL(RTRIM([L07]), '')) COLLATE DATABASE_DEFAULT [L07], CONVERT(VARCHAR(255), ISNULL(RTRIM([L08]), '')) COLLATE DATABASE_DEFAULT [L08], CONVERT(VARCHAR(255), ISNULL(RTRIM([L09]), '')) COLLATE DATABASE_DEFAULT [L09], CONVERT(VARCHAR(255), ISNULL(RTRIM([L10]), '')) COLLATE DATABASE_DEFAULT [L10] 
		FROM [EIOPA].[stg].[RS_DIRECT_ACCOUNT] f 
		JOIN [amlg].[dimLedger] l ON l.[LedgerCode] = f.[L01] COLLATE DATABASE_DEFAULT AND l.[IsCurrent] = 1 JOIN [amlg].[dimJurisdiction] jur ON l.[JurisdictionKey] = jur.[JurisdictionKey] 
		WHERE jur.[JurisdictionCode] = @vchJurisdictionCode
		EXCEPT SELECT [L01],[L02],[L03],[L04],[L05],[L06],[L07],[L08],[L09],[L10] FROM [tmpdb].[EdwLedgerCode]

		INSERT INTO [tmpdb].[EdwLedgerCode]	([L01],[L02],[L03],[L04],[L05],[L06],[L07],[L08],[L09],[L10])
		SELECT CONVERT(VARCHAR(255), ISNULL(RTRIM([L01]), '')) COLLATE DATABASE_DEFAULT [L01], CONVERT(VARCHAR(255), ISNULL(RTRIM([L02]), '')) COLLATE DATABASE_DEFAULT [L02], CONVERT(VARCHAR(255), ISNULL(RTRIM([L03]), '')) COLLATE DATABASE_DEFAULT [L03], CONVERT(VARCHAR(255), ISNULL(RTRIM([L04]), '')) COLLATE DATABASE_DEFAULT [L04], CONVERT(VARCHAR(255), ISNULL(RTRIM([L05]), '')) COLLATE DATABASE_DEFAULT [L05], CONVERT(VARCHAR(255), ISNULL(RTRIM([L06]), '')) COLLATE DATABASE_DEFAULT [L06], CONVERT(VARCHAR(255), ISNULL(RTRIM([L07]), '')) COLLATE DATABASE_DEFAULT [L07], CONVERT(VARCHAR(255), ISNULL(RTRIM([L08]), '')) COLLATE DATABASE_DEFAULT [L08], CONVERT(VARCHAR(255), ISNULL(RTRIM([L09]), '')) COLLATE DATABASE_DEFAULT [L09], CONVERT(VARCHAR(255), ISNULL(RTRIM([L10]), '')) COLLATE DATABASE_DEFAULT [L10] 
		FROM [EDW_PREPROD].[dbo].[RS_TIRS_UNDERWRITING] f 
		JOIN [amlg].[dimLedger] l ON l.[LedgerCode] = f.[L01] COLLATE DATABASE_DEFAULT AND l.[IsCurrent] = 1 JOIN [amlg].[dimJurisdiction] jur ON l.[JurisdictionKey] = jur.[JurisdictionKey] 
		WHERE jur.[JurisdictionCode] = @vchJurisdictionCode
		EXCEPT SELECT [L01],[L02],[L03],[L04],[L05],[L06],[L07],[L08],[L09],[L10] FROM [tmpdb].[EdwLedgerCode]

		INSERT INTO [tmpdb].[EdwLedgerCode]	([L01],[L02],[L03],[L04],[L05],[L06],[L07],[L08],[L09],[L10])
		SELECT CONVERT(VARCHAR(255), ISNULL(RTRIM([L01]), '')) COLLATE DATABASE_DEFAULT [L01], CONVERT(VARCHAR(255), ISNULL(RTRIM([L02]), '')) COLLATE DATABASE_DEFAULT [L02], CONVERT(VARCHAR(255), ISNULL(RTRIM([L03]), '')) COLLATE DATABASE_DEFAULT [L03], CONVERT(VARCHAR(255), ISNULL(RTRIM([L04]), '')) COLLATE DATABASE_DEFAULT [L04], CONVERT(VARCHAR(255), ISNULL(RTRIM([L05]), '')) COLLATE DATABASE_DEFAULT [L05], CONVERT(VARCHAR(255), ISNULL(RTRIM([L06]), '')) COLLATE DATABASE_DEFAULT [L06], CONVERT(VARCHAR(255), ISNULL(RTRIM([L07]), '')) COLLATE DATABASE_DEFAULT [L07], CONVERT(VARCHAR(255), ISNULL(RTRIM([L08]), '')) COLLATE DATABASE_DEFAULT [L08], CONVERT(VARCHAR(255), ISNULL(RTRIM([L09]), '')) COLLATE DATABASE_DEFAULT [L09], CONVERT(VARCHAR(255), ISNULL(RTRIM([L10]), '')) COLLATE DATABASE_DEFAULT [L10] 
		FROM [EDW_PREPROD].[dbo].[RS_TIRS_CLAIMS] f 
		JOIN [amlg].[dimLedger] l ON l.[LedgerCode] = f.[L01] COLLATE DATABASE_DEFAULT AND l.[IsCurrent] = 1 JOIN [amlg].[dimJurisdiction] jur ON l.[JurisdictionKey] = jur.[JurisdictionKey] 
		WHERE jur.[JurisdictionCode] = @vchJurisdictionCode
		EXCEPT SELECT [L01],[L02],[L03],[L04],[L05],[L06],[L07],[L08],[L09],[L10] FROM [tmpdb].[EdwLedgerCode]

		INSERT INTO [tmpdb].[EdwLedgerCode]	([L01],[L02],[L03],[L04],[L05],[L06],[L07],[L08],[L09],[L10])
		SELECT CONVERT(VARCHAR(255), ISNULL(RTRIM([L01]), '')) COLLATE DATABASE_DEFAULT [L01], CONVERT(VARCHAR(255), ISNULL(RTRIM([L02]), '')) COLLATE DATABASE_DEFAULT [L02], CONVERT(VARCHAR(255), ISNULL(RTRIM([L03]), '')) COLLATE DATABASE_DEFAULT [L03], CONVERT(VARCHAR(255), ISNULL(RTRIM([L04]), '')) COLLATE DATABASE_DEFAULT [L04], CONVERT(VARCHAR(255), ISNULL(RTRIM([L05]), '')) COLLATE DATABASE_DEFAULT [L05], CONVERT(VARCHAR(255), ISNULL(RTRIM([L06]), '')) COLLATE DATABASE_DEFAULT [L06], CONVERT(VARCHAR(255), ISNULL(RTRIM([L07]), '')) COLLATE DATABASE_DEFAULT [L07], CONVERT(VARCHAR(255), ISNULL(RTRIM([L08]), '')) COLLATE DATABASE_DEFAULT [L08], CONVERT(VARCHAR(255), ISNULL(RTRIM([L09]), '')) COLLATE DATABASE_DEFAULT [L09], CONVERT(VARCHAR(255), ISNULL(RTRIM([L10]), '')) COLLATE DATABASE_DEFAULT [L10] 
		FROM [IBNR].[dbo].[IBNR_History_RI_Detail] f 
		JOIN [amlg].[dimLedger] l ON l.[LedgerCode] = f.[L01] COLLATE DATABASE_DEFAULT AND l.[IsCurrent] = 1 JOIN [amlg].[dimJurisdiction] jur ON l.[JurisdictionKey] = jur.[JurisdictionKey] 
		WHERE jur.[JurisdictionCode] = @vchJurisdictionCode
		EXCEPT SELECT [L01],[L02],[L03],[L04],[L05],[L06],[L07],[L08],[L09],[L10] FROM [tmpdb].[EdwLedgerCode]

		UPDATE STATISTICS [tmpdb].[EdwLedgerCode]

		INSERT INTO [amlg].[dimLedgerCode]
		(
			[InsertAuditKey],
			[L01],
			[L02],
			[L03],
			[L04],
			[L05],
			[L06],
			[L07],
			[L08],
			[L09],
			[L10],
			[L01_Description], 
			[L02_Description], 
			[L03_Description],
			[L04_Description],
			[L05_Description],
			[L06_Description],
			[L07_Description],
			[L08_Description],
			[L09_Description],
			[L10_Description],
			[JurisdictionKey],
			[HashValue]
		)
		SELECT  
			@intAuditKey,
			[L01],
			[L02],
			[L03],
			[L04],
			[L05],
			[L06],
			[L07],
			[L08],
			[L09],
			[L10],
			COALESCE([L01_Description], ''), 
			COALESCE([L02_Description], ''), 
			COALESCE([L03_Description], ''),
			COALESCE([L04_Description], ''),
			COALESCE([L05_Description], ''),
			COALESCE([L06_Description], ''),
			COALESCE([L07_Description], ''),
			COALESCE([L08_Description], ''),
			COALESCE([L09_Description], ''),
			COALESCE([L10_Description], ''),
			[JurisdictionKey],
			[HashValue]
		FROM 
		(
			SELECT  
				stg.[L01],
				stg.[L02],
				stg.[L03],
				stg.[L04],
				stg.[L05],
				stg.[L06],
				stg.[L07],
				stg.[L08],
				stg.[L09],
				stg.[L10],
				ISNULL(l1.[NAME], stg.[L01]) COLLATE DATABASE_DEFAULT [L01_Description], 
				ISNULL(l2.[NAME], stg.[L02]) COLLATE DATABASE_DEFAULT [L02_Description], 
				ISNULL(l3.[NAME], stg.[L03]) COLLATE DATABASE_DEFAULT [L03_Description],
				ISNULL(l4.[NAME], stg.[L04]) COLLATE DATABASE_DEFAULT [L04_Description],
				ISNULL(l5.[NAME], stg.[L05]) COLLATE DATABASE_DEFAULT [L05_Description],
				ISNULL(l6.[NAME], stg.[L06]) COLLATE DATABASE_DEFAULT [L06_Description],
				ISNULL(l7.[NAME], stg.[L07]) COLLATE DATABASE_DEFAULT [L07_Description],
				ISNULL(l8.[NAME], stg.[L08]) COLLATE DATABASE_DEFAULT [L08_Description],
				ISNULL(l9.[NAME], stg.[L09]) COLLATE DATABASE_DEFAULT [L09_Description],
				ISNULL(l0.[NAME], stg.[L10]) COLLATE DATABASE_DEFAULT [L10_Description],
				ISNULL(ldg.JurisdictionKey, -1) JurisdictionKey,
				CONVERT(VARCHAR(36), HASHBYTES('SHA1',
							stg.[L01]+ '|' +
							stg.[L02]+ '|' +
							stg.[L03]+ '|' +
							stg.[L04]+ '|' +
							stg.[L05]+ '|' +
							stg.[L06]+ '|' +
							stg.[L07]+ '|' +
							stg.[L08]+ '|' +
							stg.[L09]+ '|' +
							stg.[L10]+ '|' +
							ISNULL(CONVERT(VARCHAR(255), ldg.JurisdictionKey), '') 
								)) [HashValue] -- if updating this then need to update the hash in spLoadStaging_AutomaticAllocations_EDW_Amounts
			FROM [tmpdb].[EdwLedgerCode] stg
			JOIN [amlg].[dimLedger] ldg ON stg.[L01] = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
			JOIN [amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			LEFT JOIN     [AW_SRC].[sun].[EUC_ANL_CODE] l1 ON l1.[ANL_CODE] = stg.[L01] AND l1.[ANL_CAT_ID] = '01'
			LEFT JOIN     [AW_SRC].[sun].[EUC_ANL_CODE] l2 ON l2.[ANL_CODE] = stg.[L02] AND l2.[ANL_CAT_ID] = '02'
			LEFT JOIN     [AW_SRC].[sun].[EUC_ANL_CODE] l3 ON l3.[ANL_CODE] = stg.[L03] AND l3.[ANL_CAT_ID] = '03'
			LEFT JOIN     [AW_SRC].[sun].[EUC_ANL_CODE] l4 ON l4.[ANL_CODE] = stg.[L04] AND l4.[ANL_CAT_ID] = '04'
			LEFT JOIN     [AW_SRC].[sun].[EUC_ANL_CODE] l5 ON l5.[ANL_CODE] = stg.[L05] AND l5.[ANL_CAT_ID] = '05'
			LEFT JOIN     [AW_SRC].[sun].[EUC_ANL_CODE] l6 ON l6.[ANL_CODE] = stg.[L06] AND l6.[ANL_CAT_ID] = '06'
			LEFT JOIN     [AW_SRC].[sun].[EUC_ANL_CODE] l7 ON l7.[ANL_CODE] = stg.[L07] AND l7.[ANL_CAT_ID] = '07'
			LEFT JOIN     [AW_SRC].[sun].[EUC_ANL_CODE] l8 ON l8.[ANL_CODE] = stg.[L08] AND l8.[ANL_CAT_ID] = '08'
			LEFT JOIN     [AW_SRC].[sun].[EUC_ANL_CODE] l9 ON l9.[ANL_CODE] = stg.[L09] AND l9.[ANL_CAT_ID] = '09'
			LEFT JOIN     [AW_SRC].[sun].[EUC_ANL_CODE] l0 ON l0.[ANL_CODE] = stg.[L10] AND l0.[ANL_CAT_ID] = '10'
		) src
		WHERE NOT EXISTS
		(
			SELECT	1
			FROM	[amlg].[dimLedgerCode] trg
			WHERE	trg.[HashValue] = src.[HashValue]
		)
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		/* Russell's code probably not required
		Automated adjustments needs records at the l01,l03 and l06 level per JurisdictionKey, insert them if they don't exist

		IF OBJECT_ID('tempdb..#automatedAdjustments') IS NOT NULL DROP TABLE #automatedAdjustments

		SELECT * , 		
		CONVERT(VARCHAR(36), HASHBYTES('SHA1',
			stg.[L01]+ '|' +
			stg.[L02]+ '|' +
			stg.[L03]+ '|' +
			stg.[L04]+ '|' +
			stg.[L05]+ '|' +
			stg.[L06]+ '|' +
			stg.[L07]+ '|' +
			stg.[L08]+ '|' +
			stg.[L09]+ '|' +
			stg.[L10]+ '|' +
			ISNULL(CONVERT(VARCHAR(255), JurisdictionKey), '') 
				)) [HashValue]
		INTO #automatedAdjustments
		FROM
		(
		SELECT InsertAuditKey = @intAuditKey,
			   L01,
			   L02 = '',
			   L03,
			   L04 = '',
			   L05 = '',
			   L06,
			   L07 = '',
			   L08 = '',
			   L09 = '',
			   L10 = '',
			   L01_Description = 'Automated Adjustment',
			   L02_Description = 'Automated Adjustment',
			   L03_Description = 'Automated Adjustment',
			   L04_Description  = 'Automated Adjustment',
			   L05_Description  = 'Automated Adjustment',
			   L06_Description = 'Automated Adjustment',
			   L07_Description  = 'Automated Adjustment',
			   L08_Description  = 'Automated Adjustment',
			   L09_Description  = 'Automated Adjustment',
			   L10_Description  = 'Automated Adjustment',
			   JurisdictionKey
			   FROM amlg.dimLedgerCode
		GROUP BY JurisdictionKey,l01,l03,l06
		) stg


		INSERT INTO [amlg].[dimLedgerCode]
		(
			[InsertAuditKey],
			[L01],
			[L02],
			[L03],
			[L04],
			[L05],
			[L06],
			[L07],
			[L08],
			[L09],
			[L10],
			[L01_Description], 
			[L02_Description], 
			[L03_Description],
			[L04_Description],
			[L05_Description],
			[L06_Description],
			[L07_Description],
			[L08_Description],
			[L09_Description],
			[L10_Description],
			[JurisdictionKey],
			[HashValue]
		)
		SELECT a.* FROM #automatedAdjustments a LEFT JOIN amlg.dimLedgerCode b
			ON b.HashValue = a.HashValue
		WHERE b.HashValue IS NULL	
		*/

		--Treat Descriptions as a Type 1 Update
		UPDATE lc
			SET lc.[L01_Description] = COALESCE(l1.[NAME], lc.[L01]) COLLATE DATABASE_DEFAULT,
				lc.[L02_Description] = COALESCE(l2.[NAME], lc.[L02]) COLLATE DATABASE_DEFAULT,
				lc.[L03_Description] = COALESCE(l3.[NAME], lc.[L03]) COLLATE DATABASE_DEFAULT,
				lc.[L04_Description] = COALESCE(l4.[NAME], lc.[L04]) COLLATE DATABASE_DEFAULT,
				lc.[L05_Description] = COALESCE(l5.[NAME], lc.[L05]) COLLATE DATABASE_DEFAULT,
				lc.[L06_Description] = COALESCE(l6.[NAME], lc.[L06]) COLLATE DATABASE_DEFAULT,
				lc.[L07_Description] = COALESCE(l7.[NAME], lc.[L07]) COLLATE DATABASE_DEFAULT,
				lc.[L08_Description] = COALESCE(l8.[NAME], lc.[L08]) COLLATE DATABASE_DEFAULT,
				lc.[L09_Description] = COALESCE(l9.[NAME], lc.[L09]) COLLATE DATABASE_DEFAULT,
				lc.[L10_Description] = COALESCE(l0.[NAME], lc.[L10]) COLLATE DATABASE_DEFAULT
		FROM	[amlg].[dimLedgerCode] lc
		LEFT JOIN	[AW_SRC].[sun].[EUC_ANL_CODE] l1 ON l1.[ANL_CODE] = lc.[L01] AND l1.[ANL_CAT_ID] = '01'
		LEFT JOIN	[AW_SRC].[sun].[EUC_ANL_CODE] l2 ON l2.[ANL_CODE] = lc.[L02] AND l2.[ANL_CAT_ID] = '02'
		LEFT JOIN	[AW_SRC].[sun].[EUC_ANL_CODE] l3 ON l3.[ANL_CODE] = lc.[L03] AND l3.[ANL_CAT_ID] = '03'
		LEFT JOIN	[AW_SRC].[sun].[EUC_ANL_CODE] l4 ON l4.[ANL_CODE] = lc.[L04] AND l4.[ANL_CAT_ID] = '04'
		LEFT JOIN	[AW_SRC].[sun].[EUC_ANL_CODE] l5 ON l5.[ANL_CODE] = lc.[L05] AND l5.[ANL_CAT_ID] = '05'
		LEFT JOIN	[AW_SRC].[sun].[EUC_ANL_CODE] l6 ON l6.[ANL_CODE] = lc.[L06] AND l6.[ANL_CAT_ID] = '06'
		LEFT JOIN	[AW_SRC].[sun].[EUC_ANL_CODE] l7 ON l7.[ANL_CODE] = lc.[L07] AND l7.[ANL_CAT_ID] = '07'
		LEFT JOIN	[AW_SRC].[sun].[EUC_ANL_CODE] l8 ON l8.[ANL_CODE] = lc.[L08] AND l8.[ANL_CAT_ID] = '08'
		LEFT JOIN	[AW_SRC].[sun].[EUC_ANL_CODE] l9 ON l9.[ANL_CODE] = lc.[L09] AND l9.[ANL_CAT_ID] = '09'
		LEFT JOIN	[AW_SRC].[sun].[EUC_ANL_CODE] l0 ON l0.[ANL_CODE] = lc.[L10] AND l0.[ANL_CAT_ID] = '10'
		WHERE NOT (	ISNULL(lc.[L01_Description], '') = COALESCE(l1.[NAME], lc.[L01])
				AND	ISNULL(lc.[L02_Description], '') = COALESCE(l2.[NAME], lc.[L02])
				AND	ISNULL(lc.[L03_Description], '') = COALESCE(l3.[NAME], lc.[L03])
				AND	ISNULL(lc.[L04_Description], '') = COALESCE(l4.[NAME], lc.[L04])
				AND	ISNULL(lc.[L05_Description], '') = COALESCE(l5.[NAME], lc.[L05])
				AND	ISNULL(lc.[L06_Description], '') = COALESCE(l6.[NAME], lc.[L06])
				AND	ISNULL(lc.[L07_Description], '') = COALESCE(l7.[NAME], lc.[L07])
				AND	ISNULL(lc.[L08_Description], '') = COALESCE(l8.[NAME], lc.[L08])
				AND	ISNULL(lc.[L09_Description], '') = COALESCE(l9.[NAME], lc.[L09])
				AND	ISNULL(lc.[L10_Description], '') = COALESCE(l0.[NAME], lc.[L10])
				)
		AND NOT lc.L01_Description = 'Dummy Record for Risk Margin' -- SD-192178

		--Treat COB as type 1 update
		UPDATE lc
			SET lc.[ClassOfBusinessCode] = ISNULL(map.[Class Of Business_Code],''),
			lc.[ClassOfBusinessName] = ISNULL(map.[Class Of Business_Name],'')
		FROM	[amlg].[dimLedgerCode] lc
		LEFT JOIN	[MDS].[mdm].[Class_Of_Business_Mapping] map ON lc.[L03] = map.[Line Of Business] AND LEFT([L10],4) = CONVERT(NVARCHAR(4),map.[Year Of Account])
		
		--------------------------------------------------------------------------------------------
		
		SET @vn_last_processed_event_id = SCOPE_IDENTITY()
		SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
		SELECT  @vn_max_event_id =  ETL.dbo.get_day_key(GETDATE()) --ISNULL(@vn_last_processed_event_id, @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
			@pn_rows_processed = @vn_rows_processed,
			@pdt_data_datetime = @vdt_data_datetime,
			@pdt_process_start_datetime = @vdt_process_start_datetime,
			@pdt_process_end_datetime = @vdt_process_end_datetime,
			@pn_error_number = @vn_error, @ps_comment = NULL,
			@pn_max_processed_event_id = @vn_max_event_id,
			@pn_max_external_event_id  = @vn_max_event_id,
			@ps_parameter = @vchJurisdictionCode			
						
    --COMMIT TRANSACTION 

END TRY

BEGIN CATCH
        
    /*IF @@TRANCOUNT > 0 
        BEGIN
            ROLLBACK TRANSACTION ;
        END*/

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
	SET @vs_user_message = ERROR_MESSAGE() ;
    SET @vn_error_severity = ERROR_SEVERITY() ;
    SET @vn_error_state = ERROR_STATE() ;

	/*Update etl_controller:*/

    EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_data_datetime = @vdt_data_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
        @pn_max_processed_event_id = @vn_max_event_id,
		@ps_parameter = @vchJurisdictionCode
            
	/*Log error in error_log table */

    EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name, @user_message = @vs_user_message,
        @status = 0, @remedy = 'Contact EDW team'

	/*Raise error to SQL Agent*/
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH	

