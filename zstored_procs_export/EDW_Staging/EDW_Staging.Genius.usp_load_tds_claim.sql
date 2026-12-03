-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_tds_claim


CREATE PROCEDURE [Genius].[usp_load_tds_claim]
AS

--	2019-10-12	Gray Eastaugh	Ported code for EDW2, self contained load to stage Genius claim transactions independent of SSIS
--  2019-11-09	Gray Eastaugh	Changes to improves perf, only load claim transactions for the month of partition
--  2020-02-19	Colin Daley		EDW-4245: Add logic to not load un-authorized payments / reserve movements
--  2022-06-15  Masha Shtaveman Added Payment Type columns




SET NOCOUNT ON;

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

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY

    BEGIN TRANSACTION;

        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'Genius';

		Declare @NumberOfdays int
		Set @NumberOfDays=(SELECT	control_value_int 
							FROM	EDW_PREPROD.EDW2.BUILD_CONTROL
							WHERE	control_name='edw2_genius_days_to_stage');

    SET ANSI_WARNINGS OFF;

    DECLARE @vn_rows_processed_temp BIGINT;
    SET @vn_rows_processed_temp = 0;

	                                

-- Section below was previously run as part of proc EDW_STAGING.[dbo].[usp_MAP_CLM_TRX_ASLOB]
-- BEGIN -- 
	
	--DECLARE @PartitionDate SMALLDATETIME
	--SELECT @PartitionDate=current_partition_date from EDW_PREPROD.dbo.partition_manager

	CREATE TABLE #MAP_CLM_TRX_ASLOB(
		[ClaimMasterReference] [char](15) NOT NULL,
		[ClaimTitle] [char](45) NOT NULL,
		[TransactionDate] [decimal](7, 0) NOT NULL,
		[ClaimMasterCode] [decimal](9, 0) NOT NULL,
		[ClaimSectionCode] [decimal](3, 0) NOT NULL,
		[ClaimTransHdrCode] [decimal](5, 0) NOT NULL,
		[ClaimTransAmtCode] [decimal](3, 0) NOT NULL,
		[MasterNumber] [char](6) NOT NULL,
		[MasterSequence] [char](3) NOT NULL,
		[CoverageTypeCode] [char](4) NOT NULL,
		[ASLOB] [decimal](5, 0) NOT NULL,
		[FBFBSS] [char](2) NOT NULL,
		[FBFBSD] [char](3) NOT NULL,
		[FBFBCV] [char](3) NOT NULL
	);
	
	INSERT  INTO #MAP_CLM_TRX_ASLOB
			( ClaimMasterReference 
			 , ClaimTitle 
			  ,TransactionDate 
			  ,ClaimMasterCode 
			  ,ClaimSectionCode 
			  ,ClaimTransHdrCode 
			  ,ClaimTransAmtCode 
			  ,MasterNumber 
			  ,MasterSequence 
			  ,CoverageTypeCode 
			  ,ASLOB 
			  ,FBFBSS 
			  ,FBFBSD 
			  ,FBFBCV
			)
		SELECT     DISTINCT
			ZKFA.FAFAMR --AS ClaimMasterReference 
			, ZKFA.FAFATL --AS ClaimTitle 
			, ZKG0.G0F3TD --AS TransactionDate 
			, ZKFA.FAFANO --AS ClaimMasterCode 
			, ZKFB.FBFBCD --AS ClaimSectionCode
			, ZKG0.G0F3CD --AS ClaimTransHdrCode 
			, ZKG3.G3F8CD --AS ClaimTransAmtCode 
			, ZKFA.FAFANU --AS MasterNumber 
			, ZKFA.FAFASE --AS MasterSequence 
			, ZKFB.FBFBCT --AS CoverageTypeCode 
			, CASE WHEN ZUCO.COCVN1 = '170' AND zuco.coctco = 'CAPM' 
					THEN '194'	-- Commercial Auto
				
					 WHEN ZUCO.COCVN1 = '110'  AND MAMNCD IN ( 'OCC' ) 
					 THEN '111' -- MedMal Occurence
				 
					 WHEN ZUCO.COCVN1 = '110'  AND MAMNCD IN ( 'CM', 'OCR' ) 
					 THEN '112' -- MedMal Claims Made
				 
					 WHEN ZUCO.COCVN1 = '170'  AND MAMNCD IN ( 'OCC' ) 
					 THEN '171' -- Other Liability Occurence
				 
					 WHEN ZUCO.COCVN1 = '170'  AND MAMNCD IN ( 'CM', 'OCR' ) 
					 THEN '172' -- Other Liability Claims Made
				 
					 WHEN ZUCO.COCVN1 = '180'  AND MAMNCD IN ( 'OCC' ) 
					 THEN '181' -- Products Liability Occurence
				 
					 WHEN ZUCO.COCVN1 = '180'  AND MAMNCD IN ( 'CM', 'OCR' ) 
					 THEN '182' -- Products Liability Claims Made
				 
					 WHEN ZUCO.COCVN1 = '190' 
					 THEN '194' -- Other 
				 
					 ELSE ZUCO.COCVN1
					 END AS ASLOB 
			, ZKFB.FBFBSS
			, ZKFB.FBFBSD 
			, ZKFB.FBFBCV
		FROM    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA        
				INNER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB 
					ON ZKFA.FAFANO = ZKFB.FBFANO
				INNER JOIN SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0 
					ON ZKFB.FBFANO = ZKG0.G0FANO
						 AND ZKFB.FBFBCD = ZKG0.G0FBCD
				INNER JOIN SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount ZKG3 
					ON ZKG0.G0FANO = ZKG3.G3FANO
						 AND ZKG0.G0FBCD = ZKG3.G3FBCD
						 AND ZKG0.G0F3CD = ZKG3.G3F3CD
				INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ZUCO 
					ON ZKFA.FAFANU = ZUCO.COMANU
						 AND ZKFA.FAFASE = ZUCO.COMASE
						 AND ZKFB.FBFBCT = ZUCO.COCTCO
						 AND ZKFB.FBFBSS = ZUCO.CORKRS
						 AND ZKFB.FBFBSD = ZUCO.COSDSQ
						 AND ZKFB.FBFBCV = ZUCO.COCVSQ
				INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 
					ON ZUCO.COMANU = ZUMA.MAMANU
						 AND ZUCO.COMASE = ZUMA.MAMASE
						 AND maporf NOT IN ( 'C007828/001',  'C007829/001', 'C008552/001' )
					   AND ZKFB.FBFBCV <> ''
					   AND COCVN1 <> '0'
		WHERE
			--CAST(CASE WHEN ZKG0.G0F3RP = '0' 
			--				THEN '01/01/1900'
			--				ELSE RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3RP), 2, 6))), 2) + '/' + '01' + '/20'
			--					+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3RP), 2, 6))), 2)
			--				END AS SMALLDATETIME) >=	DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@NumberOfDays,GETDATE())), 0)	
			CAST(CASE WHEN ZKG0.G0F3TD IS NULL 
					THEN '01/01/1900'
					ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), G0F3TD), 2, 6))), 4), 2) + '/'
							+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), G0F3TD), 2, 6))), 2) + '/20'
							+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), G0F3TD), 2, 6))), 2) END AS SMALLDATETIME)
					>=	DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@NumberOfDays,GETDATE())), 0)
		AND		
			(ZKFA.FAFAMR not like '200%' and LEN(ZKFA.FAFAMR) <> 7);


	INSERT  INTO #MAP_CLM_TRX_ASLOB
			( ClaimMasterReference ,
			  ClaimTitle ,
			  TransactionDate ,
			  ClaimMasterCode ,
			  ClaimSectionCode ,
			  ClaimTransHdrCode ,
			  ClaimTransAmtCode ,
			  MasterNumber ,
			  MasterSequence ,
			  CoverageTypeCode ,
			  ASLOB ,
			  FBFBSS ,
			  FBFBSD ,
			  FBFBCV
			)
			SELECT     DISTINCT
					ZKFA.FAFAMR --AS ClaimMasterReference 
					, ZKFA.FAFATL --AS ClaimTitle 
					, ZKG0.G0F3TD --AS TransactionDate 
					, ZKFA.FAFANO --AS ClaimMasterCode 
					, ZKFB.FBFBCD --AS ClaimSectionCode 
					, ZKG0.G0F3CD --AS ClaimTransHdrCode 
					, ZKG3.G3F8CD --AS ClaimTransAmtCode 
					, ZKFA.FAFANU --AS MasterNumber 
					, ZKFA.FAFASE --AS MasterSequence 
					, ZKFB.FBFBCT --AS CoverageTypeCode 
					, CASE  WHEN ZUCO.COCVN1 = '170' AND zuco.coctco = 'CAPM' 
							THEN '194'	-- Commercial Auto
						
							WHEN ZUCO.COCVN1 = '110' AND MAMNCD IN ( 'OCC' ) 
							THEN '111' -- MedMal Occurence
						 
							WHEN ZUCO.COCVN1 = '110' AND MAMNCD IN ( 'CM', 'OCR' ) 
							THEN '112' -- MedMal Claims Made
						
							WHEN ZUCO.COCVN1 = '170'AND MAMNCD IN ( 'OCC' ) 
							THEN '171' -- Other Liability Occurence
						
							WHEN ZUCO.COCVN1 = '170'  AND MAMNCD IN ( 'CM', 'OCR' ) 
							THEN '172' -- Other Liability Claims Made
						 
							WHEN ZUCO.COCVN1 = '180' AND MAMNCD IN ( 'OCC' ) 
							THEN '181' -- Products Liability Occurence
						
							WHEN ZUCO.COCVN1 = '180'  AND MAMNCD IN ( 'CM', 'OCR' ) 
							THEN '182' -- Products Liability Claims Made
						
							WHEN ZUCO.COCVN1 = '190' 
							THEN '194' -- Other 
						
							ELSE ZUCO.COCVN1
							END --AS ASLOB 
					, ZKFB.FBFBSS 
					, ZKFB.FBFBSD 
					, ZKFB.FBFBCV
			FROM    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA
						INNER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB 
							ON ZKFA.FAFANO = ZKFB.FBFANO
						INNER JOIN SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0 
							ON ZKFB.FBFANO = ZKG0.G0FANO
							   AND ZKFB.FBFBCD = ZKG0.G0FBCD
						INNER JOIN SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount ZKG3 
							ON ZKG0.G0FANO = ZKG3.G3FANO
							  AND ZKG0.G0FBCD = ZKG3.G3FBCD
							  AND ZKG0.G0F3CD = ZKG3.G3F3CD
						INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ZUCO 
							ON ZKFA.FAFANU = ZUCO.COMANU
							  AND ZKFA.FAFASE = ZUCO.COMASE
							  AND ZKFB.FBFBSS = ZUCO.CORKRS
							  AND ZKFB.FBFBSD = ZUCO.COSDSQ
						INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 
							ON ZUCO.COMANU = ZUMA.MAMANU
							   AND ZUCO.COMASE = ZUMA.MAMASE
							   AND maporf NOT IN ('C007828/001','C007829/001', 'C008552/001' )
							   AND ZKFB.FBFBCV = ''
							   AND COCVN1 <> '0'
			WHERE
			--CAST(CASE 
			--	WHEN ZKG0.G0F3RP = '0' THEN '01/01/1900'
			--	ELSE RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3RP), 2, 6))), 2) + '/' + '01' + '/20'
			--				+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3RP), 2, 6))), 2)
			--	END AS SMALLDATETIME) >=	DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@NumberOfDays,GETDATE())), 0)
			CAST(CASE WHEN ZKG0.G0F3TD IS NULL 
					THEN '01/01/1900'
					ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), G0F3TD), 2, 6))), 4), 2) + '/'
							+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), G0F3TD), 2, 6))), 2) + '/20'
							+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), G0F3TD), 2, 6))), 2) END AS SMALLDATETIME)
					>=	DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@NumberOfDays,GETDATE())), 0)

		AND		
			(ZKFA.FAFAMR not like '200%' and LEN(ZKFA.FAFAMR) <> 7)



--	TRUNCATE TABLE Genius.MAP_CLM_TXN_ASLOB_ISSUES

	CREATE TABLE #MAP_CLM_TXN_ASLOB_ISSUES(
		[ClaimMasterReference] [char](15) NOT NULL,
		[ClaimTitle] [char](45) NOT NULL,
		[TransactionDate] [decimal](7, 0) NOT NULL,
		[ClaimMasterCode] [decimal](9, 0) NOT NULL,
		[ClaimSectionCode] [decimal](3, 0) NOT NULL,
		[ClaimTransHdrCode] [decimal](5, 0) NOT NULL,
		[ClaimTransAmtCode] [decimal](3, 0) NOT NULL,
		[MasterNumber] [char](6) NOT NULL,
		[MasterSequence] [char](3) NOT NULL,
		[CoverageTypeCode] [char](4) NOT NULL,
		[ASLOB] [decimal](5, 0) NULL,
		[FBFBSS] [char](2) NOT NULL,
		[FBFBSD] [char](3) NOT NULL,
		[FBFBCV] [char](3) NOT NULL,
		[MACNCD] [char](8) NOT NULL,
		[COPRCO] [char](6) NULL,
		[mamapc] [char](6) NOT NULL,
		[coctco] [char](4) NULL
	)


	-- grabs records with issues (associated at section detail level rather than coverage level)
	INSERT INTO #MAP_CLM_TXN_ASLOB_ISSUES
			   ([ClaimMasterReference]
			   ,[ClaimTitle]
			   ,[TransactionDate]
			   ,[ClaimMasterCode]
			   ,[ClaimSectionCode]
			   ,[ClaimTransHdrCode]
			   ,[ClaimTransAmtCode]
			   ,[MasterNumber]
			   ,[MasterSequence]
			   ,[CoverageTypeCode]
			   ,[ASLOB]
			   ,[FBFBSS]
			   ,[FBFBSD]
			   ,[FBFBCV]
			   ,[MACNCD]
			   ,[COPRCO]
			   ,[mamapc]
			   ,[coctco])
		SELECT  ZKFA.FAFAMR --AS ClaimMasterReference 
				, ZKFA.FAFATL --AS ClaimTitle 
				, ZKG0.G0F3TD --AS TransactionDate 
				, ZKFA.FAFANO --AS ClaimMasterCode 
				, ZKFB.FBFBCD --AS ClaimSectionCode 
				, ZKG0.G0F3CD --AS ClaimTransHdrCode 
				, ZKG3.G3F8CD --AS ClaimTransAmtCode
				, ZKFA.FAFANU --AS MasterNumber 
				, ZKFA.FAFASE --AS MasterSequence 
				, ZKFB.FBFBCT --AS CoverageTypeCode 
				, ZUCO.COCVN1 --AS ASLOB 
				, ZKFB.FBFBSS 
				, ZKFB.FBFBSD 
				, ZKFB.FBFBCV 
				, ZUMA.MACNCD 
				, ZUCO.COPRCO 
				, mamapc 
				, zuco.coctco
		FROM    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA
					INNER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB 
						ON ZKFA.FAFANO = ZKFB.FBFANO
					INNER JOIN SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0 
						ON ZKFB.FBFANO = ZKG0.G0FANO
						 AND ZKFB.FBFBCD = ZKG0.G0FBCD
					INNER JOIN SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount ZKG3 
						ON ZKG0.G0FANO = ZKG3.G3FANO
						  AND ZKG0.G0FBCD = ZKG3.G3FBCD
						  AND ZKG0.G0F3CD = ZKG3.G3F3CD
					INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 
						ON ZKFA.FAFANU = ZUMA.MAMANU
							AND ZKFA.FAFASE = ZUMA.MAMASE

					LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ZUCO 
						ON ZKFA.FAFANU = ZUCO.COMANU
						  AND ZKFA.FAFASE = ZUCO.COMASE
						  AND ZKFB.FBFBCT = ZUCO.COCTCO
						  AND ZKFB.FBFBSS = ZUCO.CORKRS
						  AND ZKFB.FBFBSD = ZUCO.COSDSQ
						  AND ZKFB.FBFBCV = ZUCO.COCVSQ

			WHERE   ( ZUMA.MACNCD IN ( 'AWAU', 'NUIC' ) )
					AND (ZUCO.COCVN1 IS NULL)
									
					--AND	CAST(CASE WHEN ZKG0.G0F3RP = '0' 
					--					THEN '01/01/1900'
					--					ELSE RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3RP), 2, 6))), 2) + '/' + '01' + '/20'
					--						+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3RP), 2, 6))), 2)
					--					END AS SMALLDATETIME) >=	DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@NumberOfDays,GETDATE())), 0)			
					AND CAST(CASE WHEN ZKG0.G0F3TD IS NULL 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), G0F3TD), 2, 6))), 4), 2) + '/'
								+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), G0F3TD), 2, 6))), 2) + '/20'
								+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), G0F3TD), 2, 6))), 2) END AS SMALLDATETIME)
						>=	DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@NumberOfDays,GETDATE())), 0)
					AND		
						(ZKFA.FAFAMR not like '200%' and LEN(ZKFA.FAFAMR) <> 7)




	INSERT  INTO #MAP_CLM_TRX_ASLOB
			( ClaimMasterReference 
			  , ClaimTitle
			  , TransactionDate 
			  , ClaimMasterCode 
			  , ClaimSectionCode 
			  , ClaimTransHdrCode 
			  , ClaimTransAmtCode 
			  , MasterNumber 
			  , MasterSequence 
			  , CoverageTypeCode 
			  , ASLOB 
			  , FBFBSS 
			  , FBFBSD 
			  , FBFBCV
			)
			SELECT 
					ZKFA.FAFAMR --AS ClaimMasterReference 
					, ZKFA.FAFATL --AS ClaimTitle 
					, ZKG0.G0F3TD --AS TransactionDate 
					, ZKFA.FAFANO --AS ClaimMasterCode 
					, ZKFB.FBFBCD --AS ClaimSectionCode 
					, ZKG0.G0F3CD --AS ClaimTransHdrCode 
					, ZKG3.G3F8CD --AS ClaimTransAmtCode 
					, ZKFA.FAFANU --AS MasterNumber 
					, ZKFA.FAFASE --AS MasterSequence 
					, zuco.coctco --AS CoverageTypeCode 
					, CASE	WHEN ZUCO.COCVN1 = '170' AND zuco.coctco = 'CAPM' 
							THEN '194'	-- Commercial Auto
						
							 WHEN ZUCO.COCVN1 = '110'   AND MAMNCD IN ( 'OCC' ) 
							 THEN '111' -- MedMal Occurence
						 
							 WHEN ZUCO.COCVN1 = '110'   AND MAMNCD IN ( 'CM', 'OCR' ) 
							 THEN '112' -- MedMal Claims Made
						 
							 WHEN ZUCO.COCVN1 = '170'   AND MAMNCD IN ( 'OCC' ) 
							 THEN '171' -- Other Liability Occurence
						 
							 WHEN ZUCO.COCVN1 = '170'   AND MAMNCD IN ( 'CM', 'OCR' ) 
							 THEN '172' -- Other Liability Claims Made
						 
							 WHEN ZUCO.COCVN1 = '180'   AND MAMNCD IN ( 'OCC' ) 
							 THEN '181' -- Products Liability Occurence
						 
							 WHEN ZUCO.COCVN1 = '180'   AND MAMNCD IN ( 'CM', 'OCR' ) 
							 THEN '182' -- Products Liability Claims Made
						 
							 WHEN ZUCO.COCVN1 = '190' 
							 THEN '194' -- Other 
						 
							 ELSE ZUCO.COCVN1
							 END --AS ASLOB 
					, ZKFB.FBFBSS 
					, ZKFB.FBFBSD 
					, cocvsq --AS FBFBCV
			FROM    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA
						INNER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB 
							ON ZKFA.FAFANO = ZKFB.FBFANO
						INNER JOIN SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0 
							ON ZKFB.FBFANO = ZKG0.G0FANO
							   AND ZKFB.FBFBCD = ZKG0.G0FBCD
						INNER JOIN SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount ZKG3 
							ON ZKG0.G0FANO = ZKG3.G3FANO
							  AND ZKG0.G0FBCD = ZKG3.G3FBCD
							  AND ZKG0.G0F3CD = ZKG3.G3F3CD
						INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 
							ON ZKFA.FAFANU = ZUMA.MAMANU
							  AND ZKFA.FAFASE = ZUMA.MAMASE
						LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ZUCO 
							ON ZKFA.FAFANU = ZUCO.COMANU
							  AND ZKFA.FAFASE = ZUCO.COMASE
							  AND ZKFB.FBFBSS = ZUCO.CORKRS
							  AND ZKFB.FBFBSD = ZUCO.COSDSQ
			WHERE   ( ZUMA.MACNCD IN ( 'AWAU', 'NUIC' ) )
					AND fafamr IN ( SELECT DISTINCT   claimmasterreference FROM    #MAP_CLM_TXN_ASLOB_ISSUES )
					AND ( COPRCO = 'CASGP'
						  AND COCTCO = 'OPLP'
						  OR COPRCO = 'CASGU'
						  AND COCTCO = 'OPLP'
						  OR COPRCO = 'CASHU'
						  AND COCTCO = 'PREM'
						  OR COPRCO = 'CASPU'
						  AND COCTCO = 'PREM'
						  OR COPRCO = 'CASPP'
						  AND COCTCO = 'PREM'
						)
				--AND	CAST(CASE WHEN ZKG0.G0F3RP = '0' 
				--						THEN '01/01/1900'
				--						ELSE RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3RP), 2, 6))), 2) + '/' + '01' + '/20'
				--							+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3RP), 2, 6))), 2)
				--						END AS SMALLDATETIME) >=	DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@NumberOfDays,GETDATE())), 0)
				AND CAST(CASE WHEN ZKG0.G0F3TD IS NULL 
					THEN '01/01/1900'
					ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), G0F3TD), 2, 6))), 4), 2) + '/'
						+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), G0F3TD), 2, 6))), 2) + '/20'
						+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), G0F3TD), 2, 6))), 2) END AS SMALLDATETIME)
					>=	DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@NumberOfDays,GETDATE())), 0)							
				AND		
						(ZKFA.FAFAMR not like '200%' and LEN(ZKFA.FAFAMR) <> 7)


					
			-- Final Fix on dodgy aslob codes
			-- Tom Quinn 4-Dec-2012
			UPDATE ctaslob
				SET ASLOB = '0'
			FROM 
				#MAP_CLM_TRX_ASLOB ctaslob
			inner join 
				SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
			on 
				MAMANU = ctaslob.MasterNumber and MAMASE = ctaslob.MasterSequence
			inner join 
				EDW_Staging.dbo._USBranchMappings bm
			on 
				bm.Branch = MAMABN
			WHERE 
				bm.BranchGroup <> 'USA'



--END  MAP_CLM_TRX_ASLOB

CREATE TABLE #STG_CLM_TDS_TransactionBase(
	[ClaimsMasterCode] [decimal](9, 0) NOT NULL,
	[ClaimsSectionCode] [decimal](3, 0) NOT NULL,
	[ClaimsTrnHdrCode] [decimal](5, 0) NOT NULL,
	[ClaimsAmtCode] [decimal](3, 0) NOT NULL,
	[DirectMasterCode] [char](6) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[DirectMasterSeq] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[DirectSectionSeq] [char](2) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[Layer_CD] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[DirectSectionDetSeq] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[DirectCovSeq] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[RIMasterCode] [char](6) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[RIMasterSeq] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[RISectionSeq] [char](2) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[RIAttachSeq] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[StatsHdrSeq] [decimal](9, 0) NOT NULL,
	[StatsSecSeq] [decimal](3, 0) NOT NULL,
	[PaymentDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[EntryDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[ClaimsDatePaidFrom] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[ClaimsDatePaidTo] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[PostingDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[ReportingDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[TransDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[OrigCurrency] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[TransAmtUSD] [decimal](15, 2) NOT NULL,
	[MvmtAmtUSD] [decimal](15, 2) NOT NULL,
	[TransAmtOrig] [decimal](15, 2) NOT NULL,
	[MvmtAmtOrig] [decimal](15, 2) NOT NULL,
	[OutstandingPayment] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[OutstandingType] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[FGUAmount] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[MvmtType2] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[AuthStatus] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[OSStatus] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[Payee] [varchar](100) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[ClaimUserCode] [char](10) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[AmountRetainedFlag] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[SectionCode] [varchar](14) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[SectionDetailCode] [varchar](17) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[CoverageCode] [varchar](20) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[PaymentAuthorizer] [char](10) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[AuthorisedDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[AuthorisedTime] [varchar](8) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[ClaimTransactionASLOB] [decimal](5, 0) NOT NULL,
	[ClaimTransactionFXRate] [decimal](15, 8) NULL,
	[ICP] [decimal](18, 8) NULL,
	[ICPFlag] [varchar](20) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	PAYMENTMETHOD [varchar](25) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	PAYMENTDELIVERYTYPE [varchar](30) COLLATE SQL_Latin1_General_CP1_CI_AS NULL
) 



INSERT INTO #STG_CLM_TDS_TransactionBase
           ([ClaimsMasterCode]
           ,[ClaimsSectionCode]
           ,[ClaimsTrnHdrCode]
           ,[ClaimsAmtCode]
           ,[DirectMasterCode]
           ,[DirectMasterSeq]
           ,[DirectSectionSeq]
           ,[Layer_CD]
           ,[DirectSectionDetSeq]
           ,[DirectCovSeq]
           ,[RIMasterCode]
           ,[RIMasterSeq]
           ,[RISectionSeq]
           ,[RIAttachSeq]
           ,[StatsHdrSeq]
           ,[StatsSecSeq]
           ,[PaymentDate]
           ,[EntryDate]
           ,[ClaimsDatePaidFrom]
           ,[ClaimsDatePaidTo]
           ,[PostingDate]
           ,[ReportingDate]
           ,[TransDate]
           ,[OrigCurrency]
           ,[TransAmtUSD]
           ,[MvmtAmtUSD]
           ,[TransAmtOrig]
           ,[MvmtAmtOrig]
           ,[OutstandingPayment]
           ,[OutstandingType]
           ,[FGUAmount]
           ,[MvmtType2]
           ,[AuthStatus]
           ,[OSStatus]
           ,[Payee]
           ,[ClaimUserCode]
           ,[AmountRetainedFlag]
           ,[SectionCode]
           ,[SectionDetailCode]
           ,[CoverageCode]
           ,[PaymentAuthorizer]
           ,[AuthorisedDate]
           ,[AuthorisedTime]
           ,[ClaimTransactionASLOB]
           ,[ClaimTransactionFXRate]
           ,[ICP]
           ,[ICPFlag]
		   ,PAYMENTMETHOD 
		   ,PAYMENTDELIVERYTYPE )
SELECT DISTINCT ZKG0.G0FANO --AS ClaimsMasterCode ,
				, ZKG0.G0FBCD --AS ClaimsSectionCode ,
				, ZKG0.G0F3CD --AS ClaimsTrnHdrCode ,
				, ISNULL(ZKG3.G3F8CD, '0')-- AS ClaimsAmtCode ,
				, ZKG0.G0MANU --AS DirectMasterCode ,
				, ZKG0.G0MASE --AS DirectMasterSeq ,
				, ZKG0.G0RKRS --AS DirectSectionSeq ,
				, ZKFB.FBK91C --AS Layer_CD ,
				, ZKFB.FBFBSD --AS DirectSectionDetSeq ,
				, ZKFB.FBFBCV --AS DirectCovSeq ,
				, ZKG0.G0F3MN --AS RIMasterCode ,
				, ZKG0.G0F3MS --AS RIMasterSeq ,
				, ZKG0.G0F3SS --AS RISectionSeq ,
				, ZKG0.G0G0RI --AS RIAttachSeq ,
				, ZKG0.G0E0CD --AS StatsHdrSeq ,
				, ZKG0.G0E2CD --AS StatsSecSeq ,
-- payment date
				, CASE WHEN ZKG0.G0G0PD = '0' 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0PD), 2, 6))), 4), 2) + '/'
								+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0PD), 2, 6))), 2) + '/20'
								+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0PD),  2, 6))), 2)
						END --AS PaymentDate  
-- entry date
-- EDW-4245: Change Entry Date, originally mapped to the Claims Txn Header table (ZKG0.G0DJD1), to equal Authorised Date 
-- so txns from previous periods which are authorised in the current period will be be picked up by Procede
				,CASE WHEN ZKG3.G3G3PO = '0' 
				THEN 
				CASE WHEN lgc.LGDTDT IS NULL 
				THEN '01/01/1900'
				else

				LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), lgc.LGDTDT), 2, 6))), 4), 2) + '/'
								+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), lgc.LGDTDT), 2, 6))), 2) + '/20'
								+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), lgc.LGDTDT), 2, 6))), 2)
				END 
				ELSE
				CASE WHEN ZKT7.T7DJD1 IS NULL 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKT7.T7DJD1), 2, 6))), 4), 2) + '/'
								+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKT7.T7DJD1), 2, 6))), 2) + '/20'
								+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKT7.T7DJD1), 2, 6))), 2)
						END END   
--ClaimsDatePaidFrom
				, CASE WHEN ZKG0.G0G0FD = '0' 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0FD),2, 6))), 4), 2) + '/'                                                   
							 + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0FD),2, 6))), 2) + '/20'                                                
							 + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0FD),2, 6))), 2)
                                               
						END --AS ClaimsDatePaidFrom  
--ClaimsDatePaidTo
				, CASE WHEN ZKG0.G0G0DT = '0' 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0DT),2, 6))), 4), 2) + '/'                 
							+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0DT), 2, 6))), 2) + '/20'                                              
							+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0DT), 2, 6))), 2)
                                              
						END --AS ClaimsDatePaidTo  
--PostingDate
				,  CASE WHEN ZKG0.G0F3PD = '0' 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3PD),2, 6))), 4), 2) + '/'                                                   
							+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3PD),2, 6))), 2) + '/20'                                                
							+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3PD), 2, 6))), 2)
                                              
						END --AS PostingDate
--ReportingDate
				,  CASE WHEN ZKG0.G0F3RP = '0' 
						THEN '01/01/1900'
						ELSE RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3RP), 2, 6))), 2) + '/' + '01' + '/20'
							+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3RP), 2, 6))), 2)
						END --AS ReportingDate 
--Transdate
				, CASE WHEN ZKG0.G0F3TD = '0' 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3TD),  2, 6))), 4), 2) + '/'
							+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3TD),  2, 6))), 2) + '/20'
							+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3TD),  2, 6))), 2)
						END --AS TransDate 
				, ZKG0.G0F3OC --AS OrigCurrency ,
				, ISNULL(ZKG3.G3F8TB, '0') --AS TransAmtUSD ,
				, ISNULL(ZKG3.G3F8MB, '0') --AS MvmtAmtUSD ,
				, ISNULL(ZKG3.G3F8TO, '0') --AS TransAmtOrig ,
				, ISNULL(ZKG3.G3F8MO, '0') --AS MvmtAmtOrig ,
				, ISNULL(ZKG3.G3G3PO, '0') --AS OutstandingPayment ,
				, ISNULL(ZKG3.G3GGOT, '') --AS OutstandingType ,
				, ISNULL(ZKG3.G3G3P2, '') --AS FGUAmount ,
				, ISNULL(ZKG3.G3G3M2, '')-- AS MvmtType2 ,
				, ZKG0.G0CTHA --AS AuthStatus ,
				, ZKG0.G0G0P2 --AS OSStatus ,
				, edw_staging.dbo.IsNullOrBlank(ZKG0.G0G0PY, '-9999') --AS Payee ,
				, ZKG0.G0T8ID --AS ClaimUserCode ,
				, ISNULL(ZKG3.G3E3F1, '0') --AS AmountRetainedFlag ,
				, CASE WHEN ZKFB.FBK91C <> '*BK'
						THEN RTRIM(CONVERT(VARCHAR(14), ZKG0.G0MANU + ZKG0.G0MASE + ZKG0.G0RKRS + ZKFB.FBK91C))
						ELSE RTRIM(CONVERT(VARCHAR(11), ZKG0.G0MANU + ZKG0.G0MASE + ZKG0.G0RKRS))
						END --AS SectionCode 
				,  CASE WHEN ZKFB.FBK91C <> '*BK'
						THEN RTRIM(CONVERT(VARCHAR(17), ZKG0.G0MANU + ZKG0.G0MASE + ZKG0.G0RKRS + ZKFB.FBK91C + ZKFB.FBFBSD))
						ELSE RTRIM(CONVERT(VARCHAR(14), ZKG0.G0MANU + ZKG0.G0MASE + ZKG0.G0RKRS + ZKFB.FBFBSD))
						END --AS SectionDetailCode ,
				, CASE WHEN ZKFB.FBK91C <> '*BK'
						THEN RTRIM(CONVERT(VARCHAR(20), ZKG0.G0MANU + ZKG0.G0MASE + ZKG0.G0RKRS + ZKFB.FBK91C + ZKFB.FBFBSD + ZKFB.FBFBCV))
						ELSE RTRIM(CONVERT(VARCHAR(17), ZKG0.G0MANU + ZKG0.G0MASE + ZKG0.G0RKRS + ZKFB.FBFBSD + ZKFB.FBFBCV))
						END --AS CoverageCode ,
								----------------------
				, CASE WHEN ZKG3.G3G3PO = '0' THEN 
				CASE WHEN LTRIM(RTRIM(ISNULL(lgc.LGCUSR, '-9999'))) = '' THEN '-9999' ELSE ISNULL(lgc.LGCUSR, '-9999') end
				ELSE ISNULL(ZKT7.T7T8ID, '-9999') END AS PaymentAuthorizer 
				----------------------
				, CASE WHEN ZKG3.G3G3PO = '0' 
				THEN 
				CASE WHEN LGDTDT IS NULL 
				THEN '01/01/1900'
				else

				LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), LGDTDT), 2, 6))), 4), 2) + '/'
								+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), LGDTDT), 2, 6))), 2) + '/20'
								+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), LGDTDT), 2, 6))), 2)
				END 
				ELSE
				CASE WHEN T7DJD1 IS NULL 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), T7DJD1), 2, 6))), 4), 2) + '/'
								+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), T7DJD1), 2, 6))), 2) + '/20'
								+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), T7DJD1), 2, 6))), 2)
						END END 
						AS AuthorisedDate 
				, CASE WHEN ZKG3.G3G3PO = '0' 
				THEN 

				( 
				CASE WHEN lglgtm IS NULL 
						THEN '00:00:00'
				ELSE 
				LEFT(REPLICATE('0', 6 - LEN(LTRIM(RTRIM(lglgtm)))) + CONVERT(VARCHAR(6), lglgtm), 2) + ':'
								+ RIGHT(LEFT(REPLICATE('0', 6 - LEN(LTRIM(RTRIM(lglgtm))))+ CONVERT(VARCHAR(6), lglgtm), 4), 2) + ':'
								+ RIGHT(REPLICATE('0', 6 - LEN(LTRIM(RTRIM(lglgtm)))) + CONVERT(VARCHAR(6), lglgtm), 2) END )
				 else
				CASE WHEN T7ETIM IS NULL 
						THEN '00:00:00'
						ELSE ( LEFT(REPLICATE('0', 6 - LEN(LTRIM(RTRIM(T7ETIM)))) + CONVERT(VARCHAR(6), T7ETIM), 2) + ':'
								+ RIGHT(LEFT(REPLICATE('0', 6 - LEN(LTRIM(RTRIM(T7ETIM))))+ CONVERT(VARCHAR(6), T7ETIM), 4), 2) + ':'
								+ RIGHT(REPLICATE('0', 6 - LEN(LTRIM(RTRIM(T7ETIM)))) + CONVERT(VARCHAR(6), T7ETIM), 2) )
						END 
						END AS AuthorisedTime 
				------------------
				, ISNULL(ASLOB.ASLOB, '0') --AS ClaimTransactionASLOB ,
				, CAST(G0F3OA AS DECIMAL(15, 8)) --AS ClaimTransactionFXRate ,
				, CAST(0 AS DECIMAL(18, 8)) --AS ICP ,
				, CAST('Uncoded' AS VARCHAR(20)) --AS ICPFlag
				,pmt.RATAKB -- AS PAYMENTMETHOD, 
				,pmt.RATAKB -- AS PAYMENTDELIVERYTYPE 
FROM    #MAP_CLM_TRX_ASLOB ASLOB
			RIGHT OUTER JOIN src_genius_db.dbo.ZKG3DF00_ClaimTransAmount ZKG3 
				ON ASLOB.ClaimMasterCode = ZKG3.G3FANO
                   AND ASLOB.ClaimSectionCode = ZKG3.G3FBCD
                   AND ASLOB.ClaimTransHdrCode = ZKG3.G3F3CD
                   AND ASLOB.ClaimTransAmtCode = ZKG3.G3F8CD
			LEFT OUTER JOIN src_genius_db.dbo.ZKT7DF00_ClaimAuthEntries ZKT7
			INNER JOIN src_genius_db.dbo.ZKT8DF00_User ZKT8 
				ON ZKT7.T7T8ID = ZKT8.T8T8ID 
				ON ZKG3.G3FANO = ZKT7.T7FANO
                  AND ZKG3.G3FBCD = ZKT7.T7FBCD
                  AND ZKG3.G3F3CD = ZKT7.T7F3CD
			RIGHT OUTER JOIN src_genius_db.dbo.ZKG0DF00_ClaimTransHeader ZKG0 
				ON ZKG3.G3FANO = ZKG0.G0FANO
                   AND ZKG3.G3FBCD = ZKG0.G0FBCD
                   AND ZKG3.G3F3CD = ZKG0.G0F3CD
			LEFT OUTER JOIN src_genius_db.dbo.ZKFBDF00_ClaimSection ZKFB 
				ON ZKG0.G0FANO = ZKFB.FBFANO
                   AND ZKG0.G0FBCD = ZKFB.FBFBCD
            -- tq include to remove Nordeuropa
            LEFT OUTER JOIN src_genius_db.dbo.ZKFADF00_ClaimMaster ZKFA 
				ON ZKFB.FBFANO = ZKFA.FAFANO
			-- Payment info
			LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZARADF00 pmt
					ON pmt.RAFANO = ZKG0.G0FANO
                    AND pmt.RAFBCD = ZKG0.G0FBCD
                    AND pmt.RAF3CD = ZKG0.G0F3CD --AND pmt.RATAJC = '1'
		---- reserve auth joins
				left outer join SRC_GENIUS_DB.dbo.ZKLGDF00 lgc
				on LGFANO = G0FANO and LGFBCD = G0FBCD and LGF3CD = G0F3CD

				left outer join SRC_GENIUS_DB.dbo.ZASRDF00_User reserveAuth_user
				on reserveAuth_user.SRUSER = lgc.LGCUSR
				-------------

	WHERE 
		--CAST(CASE WHEN ZKG0.G0F3RP = '0' 
		--				THEN '01/01/1900'
		--				ELSE RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3RP), 2, 6))), 2) + '/' + '01' + '/20'
		--					+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3RP), 2, 6))), 2)
		--				END AS SMALLDATETIME) >=	DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@NumberOfDays,GETDATE())), 0)
		CAST(CASE WHEN ZKG0.G0F3TD IS NULL 
				THEN '01/01/1900'
				ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), G0F3TD), 2, 6))), 4), 2) + '/'
						+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), G0F3TD), 2, 6))), 2) + '/20'
						+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), G0F3TD), 2, 6))), 2) END AS SMALLDATETIME)
				>=	DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@NumberOfDays,GETDATE())), 0)
	AND		
		(FAFAMR not like '200%' and LEN(FAFAMR) <> 7)
	--  2020-02-19  Colin Daley		EDW-4245: Add logic to not load un-authorized payments / reserve movements
	AND ((ZKG0.G0CTHA ='1' AND ZKG3.G3G3PO =1)-- AUTH_STS authorised payments
	OR (ZKG0.G0G0P2 ='1' AND ZKG3.G3G3PO =0)) -- OS_STS authorised reserves  

-- Remove unauthorized/cancelled payments or reserves
/*DELETE #STG_CLM_TDS_TransactionBase WHERE AuthStatus='0' AND OSStatus IN ('5','6')  -- Unauthorized payments
DELETE #STG_CLM_TDS_TransactionBase WHERE AuthStatus='2'							-- Cancelled payments
DELETE #STG_CLM_TDS_TransactionBase WHERE OSStatus='2' -- Unauthorized reserves
*/
--comment out delete as this is handled in where clause
--DELETE #STG_CLM_TDS_TransactionBase WHERE AuthStatus='2'							-- Cancelled payments
--DELETE #STG_CLM_TDS_TransactionBase WHERE OSStatus='3'							-- OS Rejected

-----------------------------------------------------
-- END TDS Base load
-----------------------------------------------------


-- Final Load
TRUNCATE TABLE EDW_Staging.Genius.TDS_Claims

INSERT INTO EDW_Staging.Genius.TDS_Claims
(
    CLM_CD,
    SEC_CD,
    CLM_TRN_HDR_CD,
    CLM_TRN_AMT_CD,
    DIRECT_PLCY_CD,
    DIRECT_SECT_CD,
    DIRECT_SECT_DTL_CD,
    DIRECT_COV_CD,
    DIRECT_MSTR_PLCY_CD,
    DIRECT_MSTR_PLCY_SD_CD,
    RI_PLCY_CD,
    RI_SECT_CD,
    RI_ATTCH_SQ,
    ORIG_CURR,
    OUTSNG_PAYMNT,
    OUTSNG_TYP,
    FGU_AMT,
    CLM_MVMT_TYP2,
    STAT_HDR_SQ,
    STAT_SEC_SQ,
    PAYMNT_DT,
    ENTRY_DT,
    CLM_DT_PIAD_FROM,
    CLM_DT_PAID_TO,
    RPTNG_DT,
    POSTNG_DT,
    TRANS_DT,
    TRANS_AMT,
    MVMT_AMT,
    TRANS_AMT_USD,
    MVMT_AMT_USD,
    AUTH_STS,
    OS_STS,
    PAYEE_CD,
    CLM_USR_CD,
    AMT_RETAINED_FLAG,
    Genius_TRANS_DT,
    CLM_PMT_AUTH,
    CLM_PMT_AUTH_DATE,
    CLM_PMT_AUTH_TIME,
    CLM_TXN_ASLOB,
    ClaimTransactionFXRate,
    ICP,
    ICPFlag,
    hash_byte_audit_number,
    concatenated_audit_string,
    audit_number,
    edw_audit_number,
	source_key,
	PAYMENTMETHOD, 
	PAYMENTDELIVERYTYPE 
)
SELECT     
    CAST(ClaimsMasterCode AS VARCHAR(40)) AS CLM_CD,
    CAST(ClaimsMasterCode AS VARCHAR(40)) + CAST(ClaimsSectionCode AS VARCHAR(40)) AS SEC_CD,
    CAST(ClaimsTrnHdrCode AS VARCHAR(40)) AS CLM_TRN_HDR_CD,
    CAST(ClaimsAmtCode AS VARCHAR(40)) AS CLM_TRN_AMT_CD,
	CAST(DirectMasterCode + DirectMasterSeq AS VARCHAR(40)) AS DIRECT_PLCY_CD,
    CAST(CASE WHEN ISNULL(RTRIM(LTRIM((SectionCode))),'')='' THEN '-9999' ELSE SectionCode END AS VARCHAR(40)) AS DIRECT_SECT_CD,
    CAST(CASE WHEN ISNULL(RTRIM(LTRIM((SectionDetailCode))),'')='' THEN '-9999' ELSE SectionDetailCode END AS VARCHAR(40)) AS DIRECT_SECT_DTL_CD,
    CAST(CASE WHEN ISNULL(RTRIM(LTRIM((CoverageCode))),'')='' THEN '-9999' ELSE CoverageCode END AS VARCHAR(20)) AS DIRECT_COV_CD,
    CAST(CASE WHEN ISNULL(RTRIM(LTRIM((CoverageCode))),'')='' THEN '-9999' ELSE CoverageCode END AS VARCHAR(20)) AS DIRECT_MSTR_PLCY_CD,
    CASE WHEN ISNULL(RTRIM(LTRIM((CoverageCode))),'')='' THEN '-9999' ELSE CoverageCode END AS DIRECT_MSTR_PLCY_SD_CD,
    CAST(EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim ( RIMasterCode + RIMasterSeq,'-9999') AS VARCHAR(40)) AS RI_PLCY_CD,
    CAST(EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim ( RIMasterCode + RIMasterSeq + RISectionSeq ,'-9999') AS VARCHAR(40)) AS RI_SECT_CD,
    CAST(CASE WHEN ISNULL(RTRIM(LTRIM((RIAttachSeq))),'')='' THEN '-9999' ELSE LEFT(RIAttachSeq,1) END AS VARCHAR(5)) AS RI_ATTCH_SQ,
	CAST(OrigCurrency AS VARCHAR(40)) as    ORIG_CURR,
    CAST(OutstandingPayment AS VARCHAR(40)) AS OUTSNG_PAYMNT,
    CAST(CASE WHEN ISNULL(RTRIM(LTRIM((OutstandingType))),'')='' THEN '-9999' ELSE RTRIM(LTRIM((OutstandingType))) END AS VARCHAR(40)) AS OUTSNG_TYP,
    CAST(CASE WHEN ISNULL(RTRIM(LTRIM((FGUAmount))),'')='' THEN '-9999' ELSE FGUAmount END AS VARCHAR(40)) AS FGU_AMT,
    CAST(CASE WHEN ISNULL(RTRIM(LTRIM((MvmtType2))),'')='' THEN '-9999' ELSE MvmtType2 END AS VARCHAR(40)) as CLM_MVMT_TYP2,
    CAST(StatsHdrSeq AS VARCHAR(40)) AS STAT_HDR_SQ,
    CAST(StatsSecSeq AS VARCHAR(40)) AS STAT_SEC_SQ,
    CAST(CASE WHEN LEN(PaymentDate)<>10 THEN '1900M01D01' ELSE RIGHT(PaymentDate,4) + 'M' + SUBSTRING(PaymentDate,1,2) + 'D' + SUBSTRING(PaymentDate,4,2) END AS VARCHAR(40)) AS PAYMNT_DT,
    CAST(RIGHT(EntryDate,4) + 'M' + SUBSTRING(EntryDate,1,2) + 'D' + SUBSTRING(EntryDate,4,2) AS VARCHAR(40)) AS ENTRY_DT,
    CAST(CASE WHEN LEN(ClaimsDatePaidFrom) <> 10 THEN '1900M01D01' ELSE RIGHT(ClaimsDatePaidFrom,4) + 'M' + SUBSTRING(ClaimsDatePaidFrom,1,2) + 'D' + SUBSTRING(ClaimsDatePaidFrom,4,2) END AS VARCHAR(40)) AS CLM_DT_PIAD_FROM,
    CAST(CASE WHEN LEN(ClaimsDatePaidTo) <> 10 THEN '1900M01D01' ELSE RIGHT(ClaimsDatePaidTo,4) + 'M' + SUBSTRING(ClaimsDatePaidTo,1,2) + 'D' + SUBSTRING(ClaimsDatePaidTo,4,2) END AS VARCHAR(40)) as CLM_DT_PAID_TO,
    CAST(RIGHT(ReportingDate,4) + 'M' + SUBSTRING(ReportingDate,1,2) + 'D' + SUBSTRING(ReportingDate,4,2) AS VARCHAR(40)) AS RPTNG_DT,
    CAST(CASE WHEN LEN(PostingDate) <> 10 THEN '1900M01D01' ELSE RIGHT(PostingDate,4) + 'M' + SUBSTRING(PostingDate,1,2) + 'D' + SUBSTRING(PostingDate,4,2) END AS VARCHAR(40)) AS POSTNG_DT,
    CAST(EntryDate AS VARCHAR(40)) AS TRANS_DT,
    TransAmtOrig * -1 AS TRANS_AMT,
    MvmtAmtOrig * -1 AS MVMT_AMT,
    TransAmtUSD* -1 AS TRANS_AMT_USD,
    MvmtAmtUSD * -1 AS MVMT_AMT_USD,
    CAST(EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim (AuthStatus,'-9999') AS VARCHAR(40)) AS AUTH_STS,
    CAST(EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim (OSStatus,'-9999')  AS VARCHAR(40)) AS OS_STS,
    LTRIM(RTRIM((CAST(Payee AS VARCHAR(40))))) AS  PAYEE_CD,
    CAST(EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim (ClaimUserCode,'-9999') AS VARCHAR(40)) CLM_USR_CD,
    CAST(EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim (AmountRetainedFlag,'-9999') AS VARCHAR(1)) AMT_RETAINED_FLAG,
    CAST(RIGHT(TransDate,4) + 'M' + SUBSTRING(TransDate,1,2)  AS VARCHAR(40)) AS Genius_TRANS_DT,
    CAST(EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim (PaymentAuthorizer,'-9999') AS VARCHAR(40)) AS CLM_PMT_AUTH,
    CAST(EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim (AuthorisedDate,'-9999')  AS VARCHAR(40)) AS CLM_PMT_AUTH_DATE,
    CAST(EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim (AuthorisedTime,'-9999') AS VARCHAR(40)) AS CLM_PMT_AUTH_TIME,
    CAST(ClaimTransactionASLOB AS VARCHAR(40)) AS CLM_TXN_ASLOB,
    ClaimTransactionFXRate,
    ICP,
    ICPFlag,
    NULL AS hash_byte_audit_number,
    NULL AS concatenated_audit_string,
    NULL AS audit_number,
    NULL AS edw_audit_number,
	@source_key,
	CAST(PAYMENTMETHOD AS VARCHAR(25)),
	CAST(PAYMENTDELIVERYTYPE AS VARCHAR(30))
FROM 
	#STG_CLM_TDS_TransactionBase


--- Load Claims corrections (reversals and reloads)
INSERT INTO EDW_Staging.Genius.TDS_Claims
(
    CLM_CD,
    SEC_CD,
    CLM_TRN_HDR_CD,
    CLM_TRN_AMT_CD,
    DIRECT_PLCY_CD,
    DIRECT_SECT_CD,
    DIRECT_SECT_DTL_CD,
    DIRECT_COV_CD,
    DIRECT_MSTR_PLCY_CD,
    DIRECT_MSTR_PLCY_SD_CD,
    RI_PLCY_CD,
    RI_SECT_CD,
    RI_ATTCH_SQ,
    ORIG_CURR,
    OUTSNG_PAYMNT,
    OUTSNG_TYP,
    FGU_AMT,
    CLM_MVMT_TYP2,
    STAT_HDR_SQ,
    STAT_SEC_SQ,
    PAYMNT_DT,
    ENTRY_DT,
    CLM_DT_PIAD_FROM,
    CLM_DT_PAID_TO,
    RPTNG_DT,
    POSTNG_DT,
    TRANS_DT,
    TRANS_AMT,
    MVMT_AMT,
    TRANS_AMT_USD,
    MVMT_AMT_USD,
    AUTH_STS,
    OS_STS,
    PAYEE_CD,
    CLM_USR_CD,
    AMT_RETAINED_FLAG,
    Genius_TRANS_DT,
    CLM_PMT_AUTH,
    CLM_PMT_AUTH_DATE,
    CLM_PMT_AUTH_TIME,
    CLM_TXN_ASLOB,
    ClaimTransactionFXRate,
    ICP,
    ICPFlag,
    hash_byte_audit_number,
    concatenated_audit_string,
    audit_number,
    edw_audit_number,
	source_key,
	PAYMENTMETHOD, 
	PAYMENTDELIVERYTYPE 
)
SELECT CLM_CD,
    SEC_CD,
    CLM_TRN_HDR_CD,
    CLM_TRN_AMT_CD,
    DIRECT_PLCY_CD,
    DIRECT_SECT_CD,
    DIRECT_SECT_DTL_CD,
    DIRECT_COV_CD,
    DIRECT_MSTR_PLCY_CD,
    DIRECT_MSTR_PLCY_SD_CD,
    RI_PLCY_CD,
    RI_SECT_CD,
    RI_ATTCH_SQ,
    ORIG_CURR,
    OUTSNG_PAYMNT,
    OUTSNG_TYP,
    FGU_AMT,
    CLM_MVMT_TYP2,
    STAT_HDR_SQ,
    STAT_SEC_SQ,
    PAYMNT_DT,
    ENTRY_DT,
    CLM_DT_PIAD_FROM,
    CLM_DT_PAID_TO,
    RPTNG_DT,
    POSTNG_DT,
    TRANS_DT,
    TRANS_AMT,
    MVMT_AMT,
    TRANS_AMT_USD,
    MVMT_AMT_USD,
    AUTH_STS,
    OS_STS,
    PAYEE_CD,
    CLM_USR_CD,
    AMT_RETAINED_FLAG,
    Genius_TRANS_DT,
    CLM_PMT_AUTH,
    CLM_PMT_AUTH_DATE,
    CLM_PMT_AUTH_TIME,
    CLM_TXN_ASLOB,
    ClaimTransactionFXRate,
    ICP,
    ICPFlag,
    hash_byte_audit_number,
    concatenated_audit_string,
    audit_number,
    edw_audit_number,
	source_key, 
	PAYMENTMETHOD, 
	PAYMENTDELIVERYTYPE 
	FROM EDW_Staging.genius.TDS_Claims_Corrections

TRUNCATE TABLE EDW_Staging.genius.TDS_Claims_Corrections


--- END Load Claims corrections (reversals and reloads)


    /*-------------------------------------------------------------------*/
	-- select top 10 * from EDW_Staging.genius.TDS_Claims
    UPDATE EDW_Staging.genius.TDS_Claims
    SET hash_byte_audit_number = CAST(HASHBYTES(
                                                   'MD5',
                                                   CONCAT(
                                                             SEC_CD,
															 CLM_TRN_HDR_CD,
															 CLM_TRN_AMT_CD
                                                         )
                                               ) AS VARCHAR(32)),
        concatenated_audit_string = CONCAT(
                                              SEC_CD,
                                              '_',
                                              CLM_TRN_HDR_CD,
                                              '_',
                                              CLM_TRN_AMT_CD
                                          )
	WHERE 1=1

	/* CARRYING OVER [SSIS].[usp_STG_Aslob_Fix] LOGICS TO THIS PROC	*/
	UPDATE TDS_claims 
		SET CLM_TXN_ASLOB = '21'
		--SELECT TOP 10 CLM_TXN_ASLOB,* 
	FROM 
		EDW_Staging.Genius.TDS_claims TDS_claims 
	INNER JOIN 
		EDW_PREPROD.cognos.att_clm att_clm
			ON TDS_claims.CLM_CD = att_clm.clm_cd
		   --AND att_clm.source_key=2
		   AND att_clm.END_DATE='12/31/9999'
	WHERE att_clm.CLM_MSTR_REF IN ('U008753067-0024','U001180511-001','U001180511/-001','U001180926/-001','U001282838-001','U007470765/-006','U007567250-0001')

	--10
	UPDATE TDS_claims 
		SET CLM_TXN_ASLOB = '10'
		--SELECT TOP 10 CLM_TXN_ASLOB,* 
	FROM 
		EDW_Staging.Genius.TDS_claims TDS_claims 
	INNER JOIN 
		EDW_PREPROD.cognos.att_clm att_clm
			ON TDS_claims.CLM_CD = att_clm.clm_cd
		   --AND att_clm.source_key=2
		   AND att_clm.END_DATE='12/31/9999'
	WHERE att_clm.CLM_MSTR_REF IN ('U001180887-001A')

	/* WE WILL NOT CARRY OVER BELOW FROM [SSIS].[usp_STG_Aslob_Fix] TO THIS PROC

	UPDATE 
		TD
	SET
		TRANSACTION_ASLOB=TA.TRANSACTION_ASLOB--select top 10 *
	FROM         
		EDW_PREPROD.dbo.TDS_CLAIM TC INNER JOIN
		EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TD ON TC.STATSHEADERSEQ = TD.STATSHEADERSEQ AND 
			 TC.STATSSECTIONSEQ = TD.StatsSecSeq INNER JOIN
			EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB TA ON TC.CLM_TXN_ASLOB = TA.TRANSACTION_ASLOB_CODE
	WHERE     
	(TD.TRANSACTION_BRANCH IN (28546924, 28608159, 28608163, 28902594, 28902598, 29190454, 29209786, 
						  29209790, 29209794, 29209798)) 
	AND (TD.TRANSACTION_ASLOB = '42668115') 
	AND (TC.CLM_TXN_ASLOB <> '0')
	AND TA.END_DATE='12/31/9999'
	*/
	update EDW_Staging.Genius.tds_claims
	set clm_txn_aslob = '20'
	where clm_txn_aslob = '21'
	/* END OF CARRYING OVER [SSIS].[usp_STG_Aslob_Fix] LOGICS TO THIS PROC	*/

/*
-- Temporary process to remove claims already loaded by EDW1 until there is a cut-over to EDW2 claim load

SELECT DISTINCT CAST(clm.CLM_SECT_CD + rsc.clm_txn_HDR + rsc.clm_TXN_AMT AS VARCHAR(100)) ClmKey, clm.CLM_SECT_CD,clm_txn_hdr,clm_txn_amt
INTO #ClmLoaded
FROM 
	EDW_PREPROD.WHSUSR.rs_direct_claim RSC 
	JOIN EDW_PREPROD.dbo.map_clm_EDW clm
		ON rsc.clm_sect_oid=clm.be_id
WHERE 
	accounting_period_date>='2019-12-01' --@PartitionDate 
	AND rsc.source_key=2
	AND rsc.clm_txn_hdr NOT LIKE '%RI%'

DELETE EDW_Staging.Genius.TDS_Claims WHERE (clm_cd+CLM_TRN_HDR_CD+CLM_TRN_AMT_CD) COLLATE DATABASE_DEFAULT IN (SELECT DISTINCT clmkey FROM #ClmLoaded)
*/

    /*Gather info for etl_controller*/

    SET @vn_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

    SELECT @vdt_data_datetime =
    (
        SELECT sql_date FROM ETL.dbo.day WHERE today = 1
    );

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = NULL,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    COMMIT TRANSACTION;

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
    BEGIN
        ROLLBACK TRANSACTION;
    END;

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

    SET @vs_user_message
        = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
          + CAST(@vn_max_event_id AS VARCHAR) + '.';

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = @vs_user_message,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    /*Log error in error_log table */

    EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
                                  @object_name = @vs_object_name,
                                  @user_message = @vs_user_message,
                                  @status = 0,
                                  @remedy = 'Contact EDW team';

    /*Raise error to SQL Agent*/

    SET @vs_user_message = ERROR_MESSAGE();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();

    RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

END CATCH;
