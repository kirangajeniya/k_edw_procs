-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_TDS_Financials


CREATE   PROCEDURE  [Genius].[usp_load_TDS_Financials]
AS

/*************************************************************************************************
**		Date:		Author:					Description:
**		----------	------------	---------------------------------------
**		04/03/2020	CDA				Initial version
**		01/11/2023	MAS				Pick LOB from Class3 table for Trade Credit policies
**		07/02/2024	MAS				Pick LOB from Class3 table ONLY!!!! for Trade Credit policies						
**		09/30/2024	MAS				Update to use MAP_TRANSACTION_ASLOB_EDW table						
**************************************************************************************************/
    SET NOCOUNT ON;
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION; 

        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'Genius';

        DECLARE @vdt_partition_date DATETIME
			  SELECT  @vdt_partition_date = current_partition_date
			  FROM    EDW_PREPROD.dbo.partition_manager
			  WHERE   table_name = 'ALL'
        --SELECT @vdt_partition_date

--Step1 
	TRUNCATE  TABLE EDW_STAGING.genius.TDS_Financials

	CREATE TABLE #TDS_interTransactionBase(
		[MasterNumber] [char](6) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[MasterSequence] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[EndorsementNumber] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[SectionSequence] [char](2) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[Layer_CD] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[SectionDetailSequence] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[SectionDetailEndorsementNumber] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[CoverageSequence] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[CoverageEndorsementNumber] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[StatsHeaderSeq] [decimal](9, 0) NOT NULL,
		[StatsPostingSeq] [decimal](3, 0) NOT NULL,
		[TransactionTypeCode] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[JournalTypeCode] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[GrossRIFlag] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[TransactionOriginFlag] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[INCASAmountCode] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
		[INCASPremiumFlag] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[INCASAccumulationSequence] [decimal](5, 0) NULL,
		[Participant_Code] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
		[Participant_ShareOfWhole] [decimal](11, 7) NOT NULL,
		[TransactionAmount_Orig] [decimal](15, 2) NOT NULL,
		[TransactionAmount_USD] [decimal](15, 2) NOT NULL,
		[GGNStatsRISequence] [decimal](3, 0) NOT NULL,
		[RIMasterNumber] [char](6) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[RIMasterSequence] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[RISectionSequence] [char](2) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[RIInternalMasterType] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[RILevelFlag] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[TransactionDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[EntryDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[EntryTime] [decimal](4, 0) NULL,
		[AccountingDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ReportingDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ParticipationType] [varchar](5) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
		[OriginalCurrencyCode] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ExchangeRate] [decimal](15, 8) NULL,
		[AuditNumber] [int] NULL,
		[AccountedFromDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[AccountedToDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[AccountingPeriod] [varchar](7) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[GeniusTransactionDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[StatsLedgerSequence] [decimal](9, 0) NULL,
		[PayeeCode] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ClaimMasterCode] [decimal](9, 0) NULL,
		[ClaimSectionCode] [decimal](3, 0) NULL,
		[StatsSecSeq] [decimal](3, 0) NOT NULL,
		[StatsAmtSeq] [decimal](3, 0) NOT NULL,
		[OrigBrkrCode] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[TransactionBranchCode] [varchar](255) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[TransactionBrokerCode] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[TransactionInsurerCode] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[TransactionAssuredCode] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[NarrativeGroupCode] [decimal](9, 0) NULL,
		[TransDesc] [char](30) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[TransactionRef1] [char](15) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[TransactionRef2] [char](15) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ClosedAmtOrig] [decimal](15, 4) NULL,
		[ClosedAmtAcct] [decimal](15, 4) NULL,
		[TotAllocAmtOrig] [decimal](15, 4) NULL,
		[TotAllocAmtUSD] [decimal](15, 4) NULL,
		[SettXDiffUSD] [decimal](15, 4) NULL,
		[WriteOffOrig] [decimal](15, 4) NULL,
		[WriteOffUSD] [decimal](15, 4) NULL,
		[WriteOffSett] [decimal](15, 4) NULL,
		[WriteOffSettCurr] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[SettlementDueDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[AllocationStatus] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[PreAllocationGroup] [char](2) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[LineOfBusinessCode] [char](4) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[LineOfBusiness] [char](30) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[TransactionASLOB] [decimal](9, 0) NULL
)

	INSERT INTO #TDS_interTransactionBase
			   ([MasterNumber]
			   ,[MasterSequence]
			   ,[EndorsementNumber]
			   ,[SectionSequence]
			   ,[Layer_CD]
			   ,[SectionDetailSequence]
			   ,[SectionDetailEndorsementNumber]
			   ,[CoverageSequence]
			   ,[CoverageEndorsementNumber]
			   ,[StatsHeaderSeq]
			   ,[StatsPostingSeq]
			   ,[TransactionTypeCode]
			   ,[JournalTypeCode]
			   ,[GrossRIFlag]
			   ,[TransactionOriginFlag]
			   ,[INCASAmountCode]
			   ,[INCASPremiumFlag]
			   ,[INCASAccumulationSequence]
			   ,[Participant_Code]
			   ,[Participant_ShareOfWhole]
			   ,[TransactionAmount_Orig]
			   ,[TransactionAmount_USD]
			   ,[GGNStatsRISequence]
			   ,[RIMasterNumber]
			   ,[RIMasterSequence]
			   ,[RISectionSequence]
			   ,[RIInternalMasterType]
			   ,[RILevelFlag]
			   ,[TransactionDate]
			   ,[EntryDate]
			   ,[EntryTime]
			   ,[AccountingDate]
			   ,[ReportingDate]
			   ,[ParticipationType]
			   ,[OriginalCurrencyCode]
			   ,[ExchangeRate]
			   ,[AuditNumber]
			   ,[AccountedFromDate]
			   ,[AccountedToDate]
			   ,[AccountingPeriod]
			   ,[GeniusTransactionDate]
			   ,[StatsLedgerSequence]
			   ,[PayeeCode]
			   ,[ClaimMasterCode]
			   ,[ClaimSectionCode]
			   ,[StatsSecSeq]
			   ,[StatsAmtSeq]
			   ,[OrigBrkrCode]
			   ,[TransactionBranchCode]
			   ,[TransactionBrokerCode]
			   ,[TransactionInsurerCode]
			   ,[TransactionAssuredCode]
			   ,[NarrativeGroupCode]
			   ,[TransDesc]
			   ,[TransactionRef1]
			   ,[TransactionRef2]
			   ,[ClosedAmtOrig]
			   ,[ClosedAmtAcct]
			   ,[TotAllocAmtOrig]
			   ,[TotAllocAmtUSD]
			   ,[SettXDiffUSD]
			   ,[WriteOffOrig]
			   ,[WriteOffUSD]
			   ,[WriteOffSett]
			   ,[WriteOffSettCurr]
			   ,[SettlementDueDate]
			   ,[AllocationStatus]
			   ,[PreAllocationGroup]
			   ,[LineOfBusinessCode]
			   ,[LineOfBusiness]
			   ,[TransactionASLOB])
				
				SELECT  	ZSE2.E2MANU--[MasterNumber]
							, ZSE2.E2MASE--[MasterSequence]
							, ZSE2.E2MAEO --[EndorsementNumber]
							, ZSE2.E2RKRS --[SectionSequence]
							, ZSE2.E2SXCD--[Layer_CD]
							, ZSE2.E2SDSQ --SectionDetailSequence]
							, ZSE2.E2SFEN --[SectionDetailEndorsementNumber]
							, ZSE2.E2CVSQ --[CoverageSequence]
							, ZSE2.E2CVEN --[CoverageEndorsementNumber]
							, ZSE3.E3E0CD --[StatsHeaderSeq]
							, ZSE3.E3E6CD --[StatsPostingSeq]
							, ZSE5.E5TRRF --[TransactionTypeCode]
							, ZSE5.E5RXST-- [JournalTypeCode]
							, ZSE5.E5GRII-- [GrossRIFlag]
							, ZSE5.E5E0F8 --[TransactionOriginFlag]
							, ZSE3.E3AMCD --[INCASAmountCode]
							, CASE WHEN E3AMCD IN ('FSL','TRR') THEN 'Y' ELSE ICRUREP.IAPRFG END IAPRFG -- [INCASPremiumFlag]
							, ICRUREP.IADOSQ --[INCASAccumulationSequence]
							, ZSE3.E3SPPN --[Participant_Code]
							, ZSE3.E3SPSP --[Participant_ShareOfWhole]
							, ZSE3.E3E3A1 --[TransactionAmount_Orig]
							, ZSE3.E3E3A2 --[TransactionAmount_USD]
							, ZSE3.E3E4CD --[GGNStatsRISequence]
							, ZSE4.E4RIMN --[RIMasterNumber]
							, ZSE4.E4RIMS --[RIMasterSequence]
							, ZSE4.E4RISS --[RISectionSequence]
							, ZSE4.E4RIFC --[RIInternalMasterType]=
							, ZSE4.E4SSRI --[RILevelFlag]=	
							, LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5FGTD), 2, 6))), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5FGTD), 2, 6))), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5FGTD), 2, 6))), 2) --[TransactionDate]
							, LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5DJD1), 2, 6))), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5DJD1), 2, 6))), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5DJD1), 2, 6))), 2) --[EntryDate]
							, ZSE0.E0DJQ1 --[EntryTime]
							, LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5SQTX), 2, 5) + '01')), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5SQTX), 2, 5) + '01')), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5SQTX), 2, 5) + '01')), 2)--[AccountingDate]
							, LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FCRP), 2, 5) + '01')), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FCRP), 2, 5) + '01')), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FCRP), 2, 5) + '01')), 2)--[ReportingDate]
					---[EndorsementStartDate]=	CASE WHEN ZSE2.E2CVEN <>'' THEN (SELECT ELELED FROM ZUELDF00_EndorsementLog ZUEL WHERE      ZUEL.ELMANU = ZSE2.E2MANU AND ZUEL.ELMASE = ZSE2.E2MASE AND ZUEL.ELEDNO = ZSE2.E2CVEN) when ZSE2.E2SFEN<>'' THEN (SELECT ELELED FROM ZUELDF00_EndorsementLog ZUEL WHERE      ZUEL.ELMANU = ZSE2.E2MANU AND ZUEL.ELMASE = ZSE2.E2MASE AND ZUEL.ELEDNO = ZSE2.E2SFEN) ELSE (SELECT ELELED FROM ZUELDF00_EndorsementLog ZUEL WHERE ZUEL.ELMANU = ZSE2.E2MANU AND ZUEL.ELMASE = ZSE2.E2MASE AND ZUEL.ELEDNO = ZSE2.E2MAEO) END, 
					----[EndorsementStartTime]=	CASE WHEN ZSE2.E2CVEN <>'' THEN ZSE2.E2CVEN WHEN ZSE2.E2SFEN<>'' THEN ZSE2.E2SFEN ELSE ZSE2.E2MAEO END, 
							, '-9999' --[ParticipationType]=
							, ZSE5.E5M1CD --[OriginalCurrencyCode]
							, ZSE5.E5TARN --[ExchangeRate]
							, CONVERT(int, ZSE5.E5TAQV)--[AuditNumber]
							, LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE1.E1E1D1), 2, 6))), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE1.E1E1D1), 2, 6))), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE1.E1E1D1), 2, 6))), 2)--[AccountedFromDate]=
							, LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE1.E1E1D2), 2, 6))), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE1.E1E1D2), 2, 6))), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE1.E1E1D2), 2, 6))), 2) --
							, RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5SQTX), 2, 6))), 2) + '/20' + LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5SQTX), 2, 6))), 4), 2) --AccountingPeriod
							, LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5FGTD), 2, 6))), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5FGTD), 2, 6))), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5FGTD), 2, 6))), 2) --[GeniusTransactionDate]
							, ZSE5.E5MINB--[StatsLedgerSequence]
							, ZSE5.E5G0PY--PayeeCode 
 							, ZKG0DF00_ClaimTransHeader_1.G0FANO -- ClaimMasterCode 
							, ZKG0DF00_ClaimTransHeader_1.G0FBCD -- ClaimSectionCode
							, ZSE3.E3E2CD -- StatsSecSeq
							, ZSE3.E3E3CD -- StatsAmtSeq
       						, ZSE0.E0E0N2 -- OrigBrkrCode
						-- CASE WHEN E0CNCD in ('NUIC','AWAU') THEN RTRIM(LEFT(E0MABN,LEN(E0MABN)-1)) else RTRIM(E0MABN) end AS TransactionBranchCode
							, bmap.SUNBranch-- TransactionBranchCode
       					-- ZSE0.E0MABN AS TransactionBranchCode
							, ZSE5.E5BRNC --TransactionBrokerCode
							, ZSE5.E5CNCD -- TransactionInsurerCode
							, ZSE5.E5N1CD -- TransactionAssuredCode
							, ZSE5.E5NRGU -- NarrativeGroupCode
							-- Accounts Measures
							, ZSE5.E5PGTX -- TransDesc
							, ZSE5.E5TAQR -- TransactionRef1
							, ZSE5.E5TAQS --TransactionRef2
							, convert(decimal(15,4),ZSE5.E5TARC) -- ClosedAmtOrig
							, convert(decimal(15,4),ZSE5.E5TARA) -- ClosedAmtAcct
							, convert(decimal(15,4),ZSE5.E5TARH) -- TotAllocAmtOrig 
							, convert(decimal(15,4),ZSE5.E5TARE) --TotAllocAmtUSD 
							, convert(decimal(15,4),ZSE5.E5E5AA) --SettXDiffUSD
							, convert(decimal(15,4),ZSE5.E5E5A7) -- WriteOffOrig 
							, convert(decimal(15,4),ZSE5.E5E5A8) -- WriteOffUSD 
							, convert(decimal(15,4),ZSE5.E5B347) -- WriteOffSett 
							, ZSE5.E5N2CD -- WriteOffSettCurr
							,CASE WHEN LEN(E5SIDT) <> 7 
								THEN '01/01/1900' 
								ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9),E5SIDT), 2, 6))), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9),E5SIDT), 2, 6))), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9),E5SIDT), 2, 6))), 2) 
								END -- SettlementDueDate
							, ZSE5.E5TARI -- AllocationStatus
		-- Preallocation Group
							, ZSE5.E5D5BX -- PreAllocationGroup
		-- LOB Code 
							--, ZSE2.E2C2CD -- LineOfBusinessCode
							--, ZHC2.C2C2DS -- LineOfBusiness
							--, CASE ZSE2.E2C2CD WHEN '' THEN ISNULL(ZSE2.E2C3CD,'') ELSE ZSE2.E2C2CD END  -- LineOfBusinessCode
							--, ISNULL(ZHC2.C2C2DS, ZHC3.C3C3DS)   as LOB  -- LineOfBusiness

			--07/02/2024 use ZHC3DF00_Class3 ONLY(!!!!) for Trade Credit policies
							, CASE ZSE2.E2C2CD WHEN '' THEN 
							CASE	 WHEN ZSE5.E5TAQR like 'TC%'   THEN ISNULL(ZSE2.E2C3CD,'') 
									 WHEN ZSE5.E5TAQR like 'TM%'   THEN ISNULL(ZSE2.E2C3CD,'') 
							ELSE ZSE2.E2C2CD END 
							ELSE ZSE2.E2C2CD END -- LineOfBusinessCode
							, ISNULL(ZHC2.C2C2DS, CASE	 WHEN ZSE5.E5TAQR like 'TC%' THEN  ZHC3.C3C3DS WHEN ZSE5.E5TAQR like 'TM%' THEN ZHC3.C3C3DS ELSE ZHC2.C2C2DS END )  as LOB  -- LineOfBusiness
		
		-- Transaction ASLOB
		,CASE 
			WHEN E2CVN3 ='170' AND E2CTCO='CAPM' THEN '194'	-- Commercial Auto
			WHEN E2CVN3 ='110' AND MEMNCD IN('OCC') THEN '111' -- MedMal Occurence
			WHEN E2CVN3 ='110' AND MEMNCD IN('CM','OCR') THEN '112' -- MedMal Claims Made
			WHEN E2CVN3 ='170' AND MEMNCD IN('OCC') THEN '171' -- Other Liability Occurence
			WHEN E2CVN3 ='170' AND MEMNCD IN('CM','OCR') THEN '172' -- Other Liability Claims Made
			WHEN E2CVN3 ='180' AND MEMNCD IN('OCC') THEN '181' -- Products Liability Occurence
			WHEN E2CVN3 ='180' AND MEMNCD IN('CM','OCR') THEN '182' -- Products Liability Claims Made
			WHEN E2CVN3 ='190' THEN '194' -- Other
		ELSE 
			ZSE2.E2CVN3
		END -- TransactionASLOB --	ZSE2.E2CVN3 
        
	
	FROM	SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0DF00_ClaimTransHeader_1 
				RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE1DF00_StatisticsHeaderAC ZSE1 
				INNER JOIN  SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader ZSE0 
				INNER JOIN  SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection ZSE2 
								ON ZSE0.E0E0CD = ZSE2.E2E0CD 
								ON ZSE1.E1E0CD = ZSE0.E0E0CD 
								ON ZKG0DF00_ClaimTransHeader_1.G0E0CD = ZSE0.E0E0CD 
				LEFT OUTER JOIN  SRC_GENIUS_DB.dbo.ZHC2DF00_Class2 ZHC2 
								ON ZSE2.E2C2CD = ZHC2.C2C2CD 
				LEFT OUTER JOIN  SRC_GENIUS_DB.dbo.ZHC3DF00_Class3 ZHC3
								ON ZSE2.E2C3CD = ZHC3.C3C3CD
				RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ICRUREP_INCASRevenueCode ICRUREP 
				RIGHT OUTER JOIN  SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount ZSE3 
							ON ICRUREP.IAAMCD = ZSE3.E3AMCD 
							ON ZSE2.E2E2CD = ZSE3.E3E2CD 
								AND  ZSE2.E2E0CD = ZSE3.E3E0CD 
				LEFT OUTER JOIN  SRC_GENIUS_DB.dbo.ZSE4DF00_StatisticsRI ZSE4 
							ON ZSE3.E3E4CD = ZSE4.E4E4CD 
								AND ZSE3.E3E2CD = ZSE4.E4E2CD 
								AND ZSE3.E3E0CD = ZSE4.E4E0CD 
				LEFT OUTER JOIN   SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting ZSE5 
							ON ZSE5.E5E0CD = ZSE3.E3E0CD 
								AND ZSE5.E5E6CD = ZSE3.E3E6CD 
				LEFT OUTER JOIN  SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ZUME 
							ON ZSE2.E2MANU=ZUME.MEMANU 
								AND ZSE2.E2MASE=ZUME.MEMASE 
								AND ZSE2.E2MAEO=ZUME.MEEDNO
				left outer join EDW_STAGING.dbo._USBranchMappings bmap
							on ZSE0.E0MABN = bmap.Branch
		WHERE (ZSE3.E3E3F1 <> N'2') and (ZSE5.E5RZST = '1') 
		AND ZSE0.E0E0F3 = 1 -- Stats Update Status Flag - Added by RMG 18/02/2022 to avoid including unauthorised contras
        -- Using transaction date to determine current partition / accounting period doesn't work properly as accounting periods do not match calendar months
				--AND (LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5DJD1), 2, 6))), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5DJD1), 2, 6))), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5DJD1), 2, 6))), 2)
					--	 >= @vdt_partition_date)
        --Use source AccountingDate (Time_AccountingDate) to determine current partition / accounting period
        AND (CAST((LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5SQTX), 2, 5) + '01')), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5SQTX), 2, 5) + '01')), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5SQTX), 2, 5) + '01')), 2)) as datetime)
        		 >= @vdt_partition_date)

	GROUP BY ZSE3.E3E0CD, ZSE3.E3E6CD, ZSE2.E2MANU, ZSE2.E2MASE, ZSE2.E2RKRS, ZSE2.E2SDSQ, ZSE2.E2SFEN, ZSE2.E2CVSQ, ZSE2.E2MAEO, 
						  ZSE2.E2CVEN, ZSE5.E5TRRF, ZSE5.E5RXST, ZSE5.E5GRII, ZSE5.E5E0F8, ZSE3.E3AMCD, ICRUREP.IAPRFG, ICRUREP.IADOSQ, ZSE3.E3SPPN, 
						  ZSE3.E3SPSP, ZSE3.E3E3A1, ZSE3.E3E3A2, ZSE3.E3E4CD, ZSE4.E4RIMN, ZSE4.E4RIMS, ZSE4.E4RISS, ZSE4.E4RIFC, ZSE4.E4SSRI, ZSE5.E5FGTD, 
						  ZSE5.E5DJD1, ZSE0.E0DJQ1, ZSE5.E5SQTX, ZSE0.E0FCRP, ZSE5.E5TARN, CONVERT(int, ZSE5.E5TAQV), ZSE1.E1E1D1, ZSE1.E1E1D2, 
						  ZSE5.E5SQTX, ZSE5.E5MINB, ZSE5.E5M1CD, ZSE5.E5G0PY, ZKG0DF00_ClaimTransHeader_1.G0FANO, ZKG0DF00_ClaimTransHeader_1.G0FBCD, 
						  ZSE3.E3E2CD, ZSE3.E3E3CD, ZSE0.E0E0N1, ZSE0.E0E0N2
	--ZSE0.E0MABN,
							,bmap.SUNBranch
							,ZSE5.E5BRNC
							,ZSE5.E5CNCD,ZSE5.E5N1CD,ZSE5.E5NRGU
	-- accounts measures
							, ZSE5.E5PGTX,ZSE5.E5TAQR,ZSE5.E5TAQS,ZSE5.E5TARC,ZSE5.E5TARA, ZSE5.E5TARH, ZSE5.E5TARE, ZSE5.E5E5AA
							, ZSE5.E5E5A7, ZSE5.E5E5A8, ZSE5.E5B347, ZSE5.E5N2CD
							, CASE WHEN LEN(E5SIDT) <> 7 THEN '01/01/1900' ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9),E5SIDT), 2, 6))), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9),E5SIDT), 2, 6))), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9),E5SIDT), 2, 6))), 2) END
							, ZSE5.E5TARI, ZSE5.E5D5BX, E0CNCD, ZSE2.E2SXCD, ZSE2.E2C2CD, ZHC2.C2C2DS
							,CASE WHEN E2CVN3 ='170' AND E2CTCO='CAPM' THEN '194'	-- Commercial Auto
									WHEN E2CVN3 ='110' AND MEMNCD IN('OCC') THEN '111' -- MedMal Occurence
									WHEN E2CVN3 ='110' AND MEMNCD IN('CM','OCR') THEN '112' -- MedMal Claims Made
									WHEN E2CVN3 ='170' AND MEMNCD IN('OCC') THEN '171' -- Other Liability Occurence
									WHEN E2CVN3 ='170' AND MEMNCD IN('CM','OCR') THEN '172' -- Other Liability Claims Made
									WHEN E2CVN3 ='180' AND MEMNCD IN('OCC') THEN '181' -- Products Liability Occurence
									WHEN E2CVN3 ='180' AND MEMNCD IN('CM','OCR') THEN '182' -- Products Liability Claims Made
									WHEN E2CVN3 ='190' THEN '194' -- Other
								ELSE 
									ZSE2.E2CVN3
								END 
							,ZHC3.C3C3DS, ZHC3.C3C3CD, ZSE2.E2C3CD 

	--------------------------------------------------------------------------------------------------------------------------------------------------------------------------


	-- Bob Allen 3 x Healthcare Policies
	update #TDS_interTransactionBase
	set TransactionASLOB = '171'
	WHERE     MasterNumber + MasterSequence IN ('531507001', '531509001', '538988001')


	--
	CREATE TABLE #TDS_interTransactionBaseAllocationAmounts (
		[AuditNumber] [int] NULL,
		[ClosedAmtOrig] [decimal](15, 4) NULL,
		[ClosedAmtAcct] [decimal](15, 4) NULL,
		[TotAllocAmtOrig] [decimal](15, 4) NULL,
		[TotAllocAmtUSD] [decimal](15, 4) NULL,
		[SettXDiffUSD] [decimal](15, 4) NULL,
		[WriteOffOrig] [decimal](15, 4) NULL,
		[WriteOffUSD] [decimal](15, 4) NULL,
		[WriteOffSett] [decimal](15, 4) NULL,
		[Count_AccumulationSequence] [int] NULL
	)

	Insert into #TDS_interTransactionBaseAllocationAmounts
	(	[AuditNumber] 
		, [ClosedAmtOrig] 
		, [ClosedAmtAcct] 
		, [TotAllocAmtOrig] 
		, [TotAllocAmtUSD] 
		, [SettXDiffUSD] 
		, [WriteOffOrig] 
		, [WriteOffUSD] 
		, [WriteOffSett] 
		, [Count_AccumulationSequence] )
	
				SELECT AuditNumber 
						, round((SUM(ClosedAmtOrig) / COUNT(INCASAccumulationSequence)) / COUNT(INCASAccumulationSequence),4) --AS ClosedAmtOrig 
						, round((SUM(ClosedAmtAcct) / COUNT(INCASAccumulationSequence)) / COUNT(INCASAccumulationSequence),4) --AS ClosedAmtAcct 
						, round((SUM(TotAllocAmtOrig) / COUNT(INCASAccumulationSequence)) / COUNT(INCASAccumulationSequence),4) --AS TotAllocAmtOrig 
						, round((SUM(TotAllocAmtUSD) / COUNT(INCASAccumulationSequence)) / COUNT(INCASAccumulationSequence),4) --AS TotAllocAmtUSD 
						, round((SUM(SettXDiffUSD) / COUNT(INCASAccumulationSequence)) / COUNT(INCASAccumulationSequence),4) --AS SettXDiffUSD 
						, round((SUM(WriteOffOrig) / COUNT(INCASAccumulationSequence)) / COUNT(INCASAccumulationSequence),4) --AS WriteOffOrig 
						, round((SUM(WriteOffUSD) / COUNT(INCASAccumulationSequence)) / COUNT(INCASAccumulationSequence),4) --AS WriteOffUSD 
						, round((SUM(WriteOffSett) / COUNT(INCASAccumulationSequence)) / COUNT(INCASAccumulationSequence),4) --AS WriteOffSett 
						, COUNT(INCASAccumulationSequence) AS Count_AccumulationSequence
						FROM         #TDS_interTransactionBase
				GROUP BY AuditNumber


	-- updates account measures so no doubling occcurs
	UPDATE    #TDS_interTransactionBase
	SET              
		ClosedAmtOrig = amts.ClosedAmtOrig
		, ClosedAmtAcct = amts.ClosedAmtAcct
		, TotAllocAmtOrig = amts.TotAllocAmtOrig
		, TotAllocAmtUSD = amts.TotAllocAmtUSD
		, SettXDiffUSD = amts.SettXDiffUSD
		, WriteOffOrig = amts.WriteOffOrig
		, WriteOffUSD = amts.WriteOffUSD
		, WriteOffSett = amts.WriteOffSett
	FROM         #TDS_interTransactionBase trxbase 
					INNER JOIN  #TDS_interTransactionBaseAllocationAmounts amts 
						ON  trxbase.AuditNumber = amts.AuditNumber
	-- 

	-- Step 1a
	UPDATE    #TDS_interTransactionBase	
	SET              Participant_Code = 'RENA0001'
					, Participant_ShareOfWhole = '100'
	WHERE   RIMasterNumber = '500000'
			and RIMasterSequence='001' 
			and RISectionSequence='03'

	UPDATE    #TDS_interTransactionBase	
	SET              Participant_Code = 'EVER0002'
					, Participant_ShareOfWhole = '100'
	WHERE    RIMasterNumber = '503623'
			and RIMasterSequence='001' 
			and RISectionSequence='03'

	-- FIX Participant Code
	-- 2007-03-27
	CREATE TABLE #MAP_PARTICIPANT_NAME_FIX (
		[StatsHeaderSeq] [decimal](9, 0) NOT NULL,
		[StatsSecSeq] [decimal](3, 0) NOT NULL,
		[StatsAmtSeq] [decimal](3, 0) NOT NULL,
		[StatsPostingSeq] [decimal](3, 0) NOT NULL,
		[PartCode] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[MasterNumber] [char](6) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[MasterSequence] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[IHMPNB] [decimal](9, 0) NULL
	)

	INSERT INTO #MAP_PARTICIPANT_NAME_FIX
			   ([StatsHeaderSeq]
			   ,[StatsSecSeq]
			   ,[StatsAmtSeq]
			   ,[StatsPostingSeq]
			   ,[PartCode]
			   ,[MasterNumber]
			   ,[MasterSequence]
			   ,[IHMPNB])
	SELECT     ZSE3.E3E0CD --AS StatsHeaderSeq
				, ZSE3.E3E2CD --AS StatsSecSeq
				, ZSE3.E3E3CD --AS StatsAmtSeq
				, ZSE3.E3E6CD --AS StatsPostingSeq
				, MIN(ZNNU.NUNACD) --AS PartCode
				, ZUMA.MAMANU --AS MasterNumber
				, ZUMA.MAMASE --AS MasterSequence
				, ZIIH.IHMPNB

	FROM         SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 
					RIGHT OUTER JOIN  SRC_GENIUS_DB.dbo.ZIIHDF00_AccountLegacyTranslation ZIIH 
					INNER JOIN SRC_GENIUS_DB.dbo.ZNNUDF00_NameUsage ZNNU 
							ON ZIIH.IACOCD = ZNNU.NUCOCD 
								AND ZIIH.IALECD = ZNNU.NULECD 
								AND ZIIH.IAACID = ZNNU.NUACID 
								AND ZIIH.IASBCD = ZNNU.NUSBCD 
					RIGHT OUTER JOIN  SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting ZSE5 
							ON ZIIH.IHMPNB = ZSE5.E5MPNB 
					RIGHT OUTER JOIN   SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount ZSE3 
						ON ZSE5.E5E0CD = ZSE3.E3E0CD 
							AND ZSE5.E5E6CD = ZSE3.E3E6CD 
						ON ZUMA.MAPORF = ZSE5.E5TAQR
	WHERE     (ZSE3.E3SPPN = '') AND (ZSE3.E3E4CD > '0') AND (ZNNU.NUNUCD IN ('ARI', 'DDR', 'DRE', 'LDR', 'LRE', 'NRI', 'RET', 'RI', 'RIB'))
	GROUP BY ZSE3.E3E0CD, ZSE3.E3E2CD, ZSE3.E3E3CD, ZSE3.E3E6CD, ZUMA.MAMANU, ZUMA.MAMASE, ZIIH.IHMPNB

	-- Run Fix
	update #TDS_interTransactionBase
	set Participant_Code = map_part_fix_name.PartCode
		,Participant_ShareOfWhole = '100'
	FROM         #TDS_interTransactionBase tds 
					LEFT OUTER JOIN  #MAP_PARTICIPANT_NAME_FIX map_part_fix_name 
						ON tds.StatsHeaderSeq = map_part_fix_name.StatsHeaderSeq 
							AND   tds.StatsPostingSeq = map_part_fix_name.StatsPostingSeq 
							AND tds.StatsSecSeq = map_part_fix_name.StatsSecSeq 
							AND tds.StatsAmtSeq = map_part_fix_name.StatsAmtSeq
	WHERE     (tds.RIMasterNumber IS NOT NULL) AND (tds.Participant_Code = '') AND (map_part_fix_name.PartCode IS NOT NULL)

	--Step 2
	CREATE TABLE #TDS_interParticipant (
		[ParticipationGroupNumber] [decimal](11, 0) NOT NULL,
		[MasterNumber] [char](6) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
		[MasterSequence] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
		[MajorParticipationType] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ParticipationGroupSequence] [char](2) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ParticipationGroup_StartDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ParticipationGroup_EndDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ParticipantNameCode] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[MinorParticipationType] [varchar](100) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[SignedLinePercent] [decimal](11, 7) NULL,
		[ShareOfWholePercent] [decimal](11, 7) NULL
	)

	INSERT INTO #TDS_interParticipant
			   ([ParticipationGroupNumber]
			   ,[MasterNumber]
			   ,[MasterSequence]
			   ,[MajorParticipationType]
			   ,[ParticipationGroupSequence]
			   ,[ParticipationGroup_StartDate]
			   ,[ParticipationGroup_EndDate]
			   ,[ParticipantNameCode]
			   ,[MinorParticipationType]
			   ,[SignedLinePercent]
			   ,[ShareOfWholePercent])
           
					SELECT   ZUGS.GSGSGN --AS ParticipationGroupNumber
								, ZUGS.GSMANU --AS MasterNumber
								, ZUGS.GSMASE --AS MasterSequence
								, ZUGP.GPGPMT --AS MajorParticipationType
								, ZUGP.GPGPSQ --AS ParticipationGroupSequence
								, LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZUGP.GPGPSD), 2, 7))), 4), 2) 
										  + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZUGP.GPGPSD), 2, 7))), 2) 
										  + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZUGP.GPGPSD), 2, 7))), 2) --AS ParticipationGroup_StartDate 

								, LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZUGP.GPGPED), 2, 7))), 4), 2) 
										  + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZUGP.GPGPED), 2, 7))), 2) 
										  + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZUGP.GPGPED), 2, 7))), 2) --AS ParticipationGroup_EndDate 
								, ZUSP.SPSPPN --AS ParticipantNameCode, 
								, CASE 	WHEN  ZUGP.GPGPMT = 1 THEN 'Major'
										WHEN  ZUGP.GPGPMT = 2 THEN 'Minor'
										ELSE EDW_Staging.dbo.ISNullOrBlank(ZUGP.GPGPMT,'-9999')  
										END --AS MinorParticipationType
								, ZUSP.SPSPSL --AS SignedLinePercent 
								, ZUSP.SPSPSP --AS ShareOfWholePercent

					FROM         src_genius_db.dbo.ZUGPDF00_ParticipationGroupVers ZUGP 
									INNER JOIN  src_genius_db.dbo.ZUSPDF00_Participation ZUSP 
											ON ZUGP.GPGSGN = ZUSP.SPGSGN 
												AND ZUGP.GPGPMT = ZUSP.SPGPMT 
												AND ZUGP.GPGPSQ = ZUSP.SPGPSQ 
									RIGHT OUTER JOIN  src_genius_db.dbo.ZUGSDF00_ParticipationGroup ZUGS 
											ON ZUGP.GPGSGN = ZUGS.GSGSGN 

	--------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	--Step 3
	CREATE TABLE #TDS_interCededPremiumPercentageTotal (
		[MasterNumber] [char](6) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[MasterSequence] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[SectionSequence] [char](2) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[Layer_CD] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[SectionDetailSequence] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[CoverageSequence] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[StatsHeaderSeq] [decimal](9, 0) NOT NULL,
		[TotalCededPremium] [decimal](38, 0) NULL
	)

		INSERT INTO #TDS_interCededPremiumPercentageTotal
			   ([MasterNumber]
			   ,[MasterSequence]
			   ,[SectionSequence]
			   ,[Layer_CD]
			   ,[SectionDetailSequence]
			   ,[CoverageSequence]
			   ,[StatsHeaderSeq]
			   ,[TotalCededPremium])


				SELECT     MasterNumber
							, MasterSequence
							, SectionSequence
							, Layer_CD
							, SectionDetailSequence
							, CoverageSequence
							, StatsHeaderSeq
							, SUM(CONVERT(decimal, TransactionAmount_USD)) --AS TotalCededPremium
              
				FROM         #TDS_interTransactionBase
				WHERE     (GrossRIFlag = N'0') AND (JournalTypeCode = N'3')
				GROUP BY MasterNumber
						, MasterSequence
						, SectionSequence
						, Layer_CD
						, SectionDetailSequence
						, CoverageSequence
						, StatsHeaderSeq
				HAVING      (SUM(CONVERT(decimal, TransactionAmount_USD)) <> 0) 

	--------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	--Step 4
	CREATE TABLE #TDS_interTransactionBaseFinal (
		[MasterNumber] [char](6) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[MasterSequence] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[EndorsementNumber] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[SectionSequence] [char](2) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[Layer_CD] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[SectionDetailSequence] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[SectionDetailEndorsementNumber] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[CoverageSequence] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[CoverageEndorsementNumber] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[StatsHeaderSeq] [decimal](9, 0) NOT NULL,
		[StatsPostingSeq] [decimal](3, 0) NOT NULL,
		[TransactionTypeCode] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[JournalTypeCode] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[GrossRIFlag] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[TransactionOriginFlag] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[INCASAmountCode] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
		[INCASPremiumFlag] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[INCASAccumulationSequence] [decimal](5, 0) NULL,
		[Participant_Code] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
		[Participant_ShareOfWhole] [decimal](11, 7) NOT NULL,
		[TransactionAmount_Orig] [decimal](15, 2) NOT NULL,
		[TransactionAmount_USD] [decimal](15, 2) NOT NULL,
		[GGNStatsRISequence] [decimal](3, 0) NOT NULL,
		[RIMasterNumber] [char](6) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[RIMasterSequence] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[RISectionSequence] [char](2) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[RIInternalMasterType] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[RILevelFlag] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[TransactionDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[EntryDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[EntryTime] [decimal](4, 0) NULL,
		[AccountingDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ReportingDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ParticipationType] [varchar](100) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[OriginalCurrencyCode] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ExchangeRate] [decimal](15, 8) NULL,
		[AuditNumber] [int] NULL,
		[AccountedFromDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[AccountedToDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[AccountingPeriod] [varchar](7) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[GeniusTransactionDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[EarningsStart] [datetime] NULL,
		[EarningsEnd] [datetime] NULL,
		[CededPremiumPercentage] [decimal](38, 25) NOT NULL,
		[AdjAcctFromDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[TotalEarningDays] [varchar](100) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[StatsLedgerSeq] [decimal](9, 0) NULL,
		[PayeeCode] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ClaimMasterCode] [decimal](9, 0) NULL,
		[ClaimSectionCode] [decimal](3, 0) NULL,
		[StatsSecSeq] [decimal](3, 0) NOT NULL,
		[StatsAmtSeq] [decimal](3, 0) NOT NULL,
		[OrigBrkrCode] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[AcctCededPremUSD] [money] NULL,
		[AcctCededPremOrig] [money] NULL,
		[TransactionBranchCode] [varchar](255) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[TransactionBrokerCode] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[TransactionInsurerCode] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[TransactionAssuredCode] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[NarrativeGroupCode] [decimal](9, 0) NULL,
		[TransDesc] [char](30) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[TransactionRef1] [char](15) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[TransactionRef2] [char](15) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ClosedAmtOrig] [decimal](15, 4) NULL,
		[ClosedAmtAcct] [decimal](15, 4) NULL,
		[TotAllocAmtOrig] [decimal](15, 4) NULL,
		[TotAllocAmtUSD] [decimal](15, 4) NULL,
		[SettXDiffUSD] [decimal](15, 4) NULL,
		[WriteOffOrig] [decimal](15, 4) NULL,
		[WriteOffUSD] [decimal](15, 4) NULL,
		[WriteOffSett] [decimal](15, 4) NULL,
		[WriteOffSettCurr] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[SettlementDueDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[AllocationStatus] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[TotUnallocAmtOrig] [decimal](17, 4) NULL,
		[TotUnallocAmtUSD] [decimal](18, 4) NULL,
		[PreAllocationGroup] [char](2) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[LineOfBusinessCode] [char](4) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[LineOfBusiness] [char](30) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[TransactionASLOB] [decimal](9, 0) NULL
	)

	INSERT INTO #TDS_interTransactionBaseFinal
			   ([MasterNumber]
			   ,[MasterSequence]
			   ,[EndorsementNumber]
			   ,[SectionSequence]
			   ,[Layer_CD]
			   ,[SectionDetailSequence]
			   ,[SectionDetailEndorsementNumber]
			   ,[CoverageSequence]
			   ,[CoverageEndorsementNumber]
			   ,[StatsHeaderSeq]
			   ,[StatsPostingSeq]
			   ,[TransactionTypeCode]
			   ,[JournalTypeCode]
			   ,[GrossRIFlag]
			   ,[TransactionOriginFlag]
			   ,[INCASAmountCode]
			   ,[INCASPremiumFlag]
			   ,[INCASAccumulationSequence]
			   ,[Participant_Code]
			   ,[Participant_ShareOfWhole]
			   ,[TransactionAmount_Orig]
			   ,[TransactionAmount_USD]
			   ,[GGNStatsRISequence]
			   ,[RIMasterNumber]
			   ,[RIMasterSequence]
			   ,[RISectionSequence]
			   ,[RIInternalMasterType]
			   ,[RILevelFlag]
			   ,[TransactionDate]
			   ,[EntryDate]
			   ,[EntryTime]
			   ,[AccountingDate]
			   ,[ReportingDate]
			   ,[ParticipationType]
			   ,[OriginalCurrencyCode]
			   ,[ExchangeRate]
			   ,[AuditNumber]
			   ,[AccountedFromDate]
			   ,[AccountedToDate]
			   ,[AccountingPeriod]
			   ,[GeniusTransactionDate]
			   ,[EarningsStart]
			   ,[EarningsEnd]
			   ,[CededPremiumPercentage]
			   ,[AdjAcctFromDate]
			   ,[TotalEarningDays]
			   ,[StatsLedgerSeq]
			   ,[PayeeCode]
			   ,[ClaimMasterCode]
			   ,[ClaimSectionCode]
			   ,[StatsSecSeq]
			   ,[StatsAmtSeq]
			   ,[OrigBrkrCode]
			   ,[AcctCededPremUSD]
			   ,[AcctCededPremOrig]
			   ,[TransactionBranchCode]
			   ,[TransactionBrokerCode]
			   ,[TransactionInsurerCode]
			   ,[TransactionAssuredCode]
			   ,[NarrativeGroupCode]
			   ,[TransDesc]
			   ,[TransactionRef1]
			   ,[TransactionRef2]
			   ,[ClosedAmtOrig]
			   ,[ClosedAmtAcct]
			   ,[TotAllocAmtOrig]
			   ,[TotAllocAmtUSD]
			   ,[SettXDiffUSD]
			   ,[WriteOffOrig]
			   ,[WriteOffUSD]
			   ,[WriteOffSett]
			   ,[WriteOffSettCurr]
			   ,[SettlementDueDate]
			   ,[AllocationStatus]
			   ,[TotUnallocAmtOrig]
			   ,[TotUnallocAmtUSD]
			   ,[PreAllocationGroup]
			   ,[LineOfBusinessCode]
			   ,[LineOfBusiness]
			   ,[TransactionASLOB])

					SELECT    trx.MasterNumber
								, trx.MasterSequence
								, trx.EndorsementNumber
								, trx.SectionSequence
								, trx.Layer_CD
								, trx.SectionDetailSequence
								, trx.SectionDetailEndorsementNumber
								, trx.CoverageSequence
								, trx.CoverageEndorsementNumber
								, trx.StatsHeaderSeq
								, trx.StatsPostingSeq
								, trx.TransactionTypeCode
								, trx.JournalTypeCode
								, trx.GrossRIFlag
								, trx.TransactionOriginFlag
								, trx.INCASAmountCode
								, trx.INCASPremiumFlag
								, trx.INCASAccumulationSequence
								, trx.Participant_Code 
								, trx.Participant_ShareOfWhole 
								, trx.TransactionAmount_Orig
								, trx.TransactionAmount_USD 
								, trx.GGNStatsRISequence 
								, trx.RIMasterNumber
								, trx.RIMasterSequence
								, trx.RISectionSequence
								, trx.RIInternalMasterType
								, trx.RILevelFlag
								, trx.TransactionDate
								, trx.EntryDate
								, trx.EntryTime
								, trx.AccountingDate 
								, trx.ReportingDate
							--trx.EndorsementStartDate, 
							--trx.EndorsementStartTime, 
								, EDW_Staging.dbo.ISNullOrBlank(tpart.MinorParticipationType,'-9999') --AS ParticipationType, 
								, trx.OriginalCurrencyCode
								, trx.ExchangeRate
								, trx.AuditNumber
								, trx.AccountedFromDate
								, trx.AccountedToDate
								, trx.AccountingPeriod
								, trx.GeniusTransactionDate
								, convert(datetime,'') --As EarningsStart
								, convert(datetime,'') --As EarningsEnd,
								, case when (GrossRIFlag='0' and JournalTypeCode='3') then isnull((trx.TransactionAmount_USD / cedPremTotal.TotalCededPremium),0) else 0 end  --AS CededPremiumPercentage
								, CASE WHEN convert(datetime,trx.AccountedFromDate) > convert(datetime,trx.AccountedToDate) THEN trx.AccountedFromDate ELSE trx.AccountedToDate END --as AdjAcctFromDate
								, EDW_Staging.dbo.ISNullOrBlank(DateDiff(dd,convert(datetime,trx.AccountedFromDate),convert(datetime,trx.AccountedToDate)),0) --as TotalEarningDays
								, trx.StatsLedgerSequence --as StatsLedgerSeq
								, trx.PayeeCode --as PayeeCode
								, trx.ClaimMasterCode 
								, trx.ClaimSectionCode
								, trx.StatsSecSeq
								, trx.StatsAmtSeq 
								, trx.OrigBrkrCode
								, CASE WHEN GrossRIFlag=0 AND IncasPremiumFlag='Y' THEN convert(money,TransactionAmount_USD) ELSE 0 END --as AcctCededPremUSD
								, CASE WHEN GrossRIFlag=0 AND IncasPremiumFlag='Y' THEN convert(money,TransactionAmount_Orig) ELSE 0 END --as AcctCededPremOrig
       							, trx.TransactionBranchCode
								, trx.TransactionBrokerCode
								, trx.TransactionInsurerCode
								, trx.TransactionAssuredCode
								, trx.NarrativeGroupCode
	
								-- Accounts Measures
								, trx.TransDesc
								, trx.TransactionRef1
								, trx.TransactionRef2
								, trx.ClosedAmtOrig
								, trx.ClosedAmtAcct 
								, trx.TotAllocAmtOrig 
								, trx.TotAllocAmtUSD 
								, trx.SettXDiffUSD
								, trx.WriteOffOrig 
								, trx.WriteOffUSD 
								, trx.WriteOffSett 
								, trx.WriteOffSettCurr
								, trx.SettlementDueDate
								, trx.AllocationStatus
								, case when abs(ClosedAmtOrig - TotAllocAmtOrig - WriteOffOrig )<0.05 then 0 else round(ClosedAmtOrig - TotAllocAmtOrig - WriteOffOrig,2) end --as TotUnallocAmtOrig, 
								, case when abs(ClosedAmtAcct - TotAllocAmtUSD - WriteOffUSD - SettXDiffUSD)<0.05 then 0 else round(ClosedAmtAcct - TotAllocAmtUSD - WriteOffUSD - SettXDiffUSD,2) end --as TotUnallocAmtUSD,
								-- Preallocation Group
								, trx.PreAllocationGroup
							-- LOB Code
								, trx.LineOfBusinessCode
								, trx.LineOfBusiness
							-- transaction ASLOB
								, trx.TransactionASLOB
	
	FROM         #TDS_interTransactionBase trx 
					LEFT OUTER JOIN   #TDS_interCededPremiumPercentageTotal cedPremTotal 
						ON 	trx.MasterNumber = cedPremTotal.MasterNumber 
								AND trx.MasterSequence = cedPremTotal.MasterSequence 
								AND trx.SectionSequence = cedPremTotal.SectionSequence 
								AND trx.Layer_CD = cedPremTotal.Layer_CD 
								AND trx.SectionDetailSequence = cedPremTotal.SectionDetailSequence 
								AND trx.CoverageSequence = cedPremTotal.CoverageSequence 
								AND trx.StatsHeaderSeq = cedPremTotal.StatsHeaderSeq                      
					LEFT OUTER JOIN 	#TDS_interParticipant tpart 
						ON trx.RIMasterNumber = tpart.MasterNumber 
							AND trx.RIMasterSequence = tpart.MasterSequence
							AND trx.Participant_Code = tpart.ParticipantNameCode 
		-- AND CONVERT(datetime, trx.EntryDate) >= CONVERT(datetime, tpart.ParticipationGroup_StartDate) 
		-- AND CONVERT(datetime, trx.EntryDate) <= CONVERT(datetime, tpart.ParticipationGroup_EndDate) 
                     
	----------------------------------------------------------------------------------------------------------------------------------------------------------------------------

	CREATE TABLE #MAP_POLICY_ZUMA(
	[MasterNumber] [char](6) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[MasterSequence] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[EndorsementNumber] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[PolicyNumber] [varchar](15) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[PolicyStatus] [varchar](2) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[InceptionDate] [datetime] NULL,
	[ExpiryDate] [datetime] NULL,
	[NewRenewalCode] [varchar](1) COLLATE SQL_Latin1_General_CP1_CI_AS NULL
)


	INSERT #MAP_POLICY_ZUMA (MasterNumber, MasterSequence, EndorsementNumber, PolicyNumber, PolicyStatus, InceptionDate, ExpiryDate, NewRenewalCode)
			SELECT     
				MAMANU AS MasterNumber, 
				MAMASE AS MasterSequence, 
				MAMAEO AS EndorsementNumber, 
				rtrim(MAPORF) AS PolicyNumber, 
				rtrim(MASSCD) as PolicyStatus,
				convert(datetime,left(right(MAICDT,4),2) + '/' + right(MAICDT,2) + '/' + '20' + right(left(MAICDT,3),2)) as InceptionDate,
				convert(datetime,left(right(MAEKDT,4),2) + '/' + right(MAEKDT,2) + '/' + '20' + right(left(MAEKDT,3),2)) as ExpiryDate,
				rtrim(MAMANR) as NewRenewalCode
					FROM         SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA


	-- STEP 5

	UPDATE 
		#TDS_interTransactionBaseFinal

	SET
		EarningsStart=
		CASE 
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.LastUpdatedDate>=Policy.ExpiryDate) AND (PolicyEndorse.LastUpdatedDate <= Trx.AccountedToDate) and (Trx.AccountedToDate <=  Trx.AccountedFromDate) THEN PolicyEndorse.LastUpdatedDate
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.LastUpdatedDate>=Policy.ExpiryDate) AND (PolicyEndorse.LastUpdatedDate <=  Trx.AccountedFromDate) and ( Trx.AccountedFromDate <= Trx.AccountedToDate) THEN PolicyEndorse.LastUpdatedDate
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.LastUpdatedDate>=Policy.ExpiryDate) AND ( Trx.AccountedFromDate <= Trx.AccountedToDate) and (Trx.AccountedToDate <= PolicyEndorse.LastUpdatedDate) THEN  Trx.AccountedFromDate
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.LastUpdatedDate>=Policy.ExpiryDate) AND ( Trx.AccountedFromDate <= PolicyEndorse.LastUpdatedDate) and (PolicyEndorse.LastUpdatedDate <= Trx.AccountedToDate) THEN  Trx.AccountedFromDate
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.LastUpdatedDate>=Policy.ExpiryDate) AND (Trx.AccountedToDate <=  Trx.AccountedFromDate) and ( Trx.AccountedFromDate <= PolicyEndorse.LastUpdatedDate) THEN Trx.AccountedToDate
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.LastUpdatedDate>=Policy.ExpiryDate) AND (Trx.AccountedToDate <= PolicyEndorse.LastUpdatedDate) and (PolicyEndorse.LastUpdatedDate <=  Trx.AccountedFromDate) THEN Trx.AccountedToDate

		ELSE
			CASE 
				WHEN (Policy.ExpiryDate <= Trx.AccountedToDate) and (Trx.AccountedToDate <=  Trx.AccountedFromDate) THEN Policy.ExpiryDate
				WHEN (Policy.ExpiryDate <=  Trx.AccountedFromDate) and ( Trx.AccountedFromDate <= Trx.AccountedToDate) THEN Policy.ExpiryDate
				WHEN ( Trx.AccountedFromDate <= Trx.AccountedToDate) and (Trx.AccountedToDate <= Policy.ExpiryDate) THEN  Trx.AccountedFromDate
				WHEN ( Trx.AccountedFromDate <= Policy.ExpiryDate) and (Policy.ExpiryDate <= Trx.AccountedToDate) THEN  Trx.AccountedFromDate
				WHEN (Trx.AccountedToDate <=  Trx.AccountedFromDate) and ( Trx.AccountedFromDate <= Policy.ExpiryDate) THEN Trx.AccountedToDate
				WHEN (Trx.AccountedToDate <= Policy.ExpiryDate) and (Policy.ExpiryDate <=  Trx.AccountedFromDate) THEN Trx.AccountedToDate
				ELSE  Trx.AccountedFromDate
			END
		END, -- EarningsStart

		EarningsEnd=
	CASE 
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.LastUpdatedDate>=Policy.ExpiryDate) AND (PolicyEndorse.LastUpdatedDate <= Trx.AccountedToDate) and (Trx.AccountedToDate <=  Trx.AccountedFromDate) THEN PolicyEndorse.LastUpdatedDate
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.LastUpdatedDate>=Policy.ExpiryDate) AND (PolicyEndorse.LastUpdatedDate <=  Trx.AccountedFromDate) and ( Trx.AccountedFromDate <= Trx.AccountedToDate) THEN PolicyEndorse.LastUpdatedDate
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.LastUpdatedDate>=Policy.ExpiryDate) AND ( Trx.AccountedFromDate <= Trx.AccountedToDate) and (Trx.AccountedToDate <= PolicyEndorse.LastUpdatedDate) THEN Trx.AccountedToDate
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.LastUpdatedDate>=Policy.ExpiryDate) AND ( Trx.AccountedFromDate <= PolicyEndorse.LastUpdatedDate) and (PolicyEndorse.LastUpdatedDate <= Trx.AccountedToDate) THEN PolicyEndorse.LastUpdatedDate
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.LastUpdatedDate>=Policy.ExpiryDate) AND (Trx.AccountedToDate <=  Trx.AccountedFromDate) and ( Trx.AccountedFromDate <= PolicyEndorse.LastUpdatedDate) THEN Trx.AccountedToDate
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.LastUpdatedDate>=Policy.ExpiryDate) AND (Trx.AccountedToDate <= PolicyEndorse.LastUpdatedDate) and (PolicyEndorse.LastUpdatedDate <=  Trx.AccountedFromDate) THEN Trx.AccountedToDate
		ELSE
			CASE 
				WHEN (Policy.ExpiryDate <= Trx.AccountedToDate) and (Trx.AccountedToDate <=  Trx.AccountedFromDate) THEN Policy.ExpiryDate
				WHEN (Policy.ExpiryDate <=  Trx.AccountedFromDate) and ( Trx.AccountedFromDate <= Trx.AccountedToDate) THEN Policy.ExpiryDate
				WHEN ( Trx.AccountedFromDate <= Trx.AccountedToDate) and (Trx.AccountedToDate <= Policy.ExpiryDate) THEN Trx.AccountedToDate
				WHEN ( Trx.AccountedFromDate <= Policy.ExpiryDate) and (Policy.ExpiryDate <= Trx.AccountedToDate) THEN Policy.ExpiryDate
				WHEN (Trx.AccountedToDate <=  Trx.AccountedFromDate) and ( Trx.AccountedFromDate <= Policy.ExpiryDate) THEN Trx.AccountedToDate
				WHEN (Trx.AccountedToDate <= Policy.ExpiryDate) and (Policy.ExpiryDate <=  Trx.AccountedFromDate) THEN Trx.AccountedToDate
				ELSE Trx.AccountedToDate
			END
		END -- as EarningsEnd -- EarningsEnd


		FROM         #MAP_POLICY_ZUMA Policy INNER JOIN
						  #TDS_interTransactionBaseFinal Trx ON Policy.MasterNumber + Policy.MasterSequence = Trx.MasterNumber + Trx.MasterSequence 
				INNER JOIN
						  EDW_Staging.genius.Policy PolicyEndorse ON Policy.PolicyNumber = PolicyEndorse.PolicyReferenceID AND 
						  Policy.EndorsementNumber = PolicyEndorse.PolicyEndorsementNumber

  --additional update for EarningsStart and EarningsEnd, so that any records for which we didn't get earnings dates in the previous update
  -- (because their policy records are not in edw_staging.genius.Policy) will get values from edw_preprod.cognos.att_plcy
	UPDATE 
		#TDS_interTransactionBaseFinal

	SET
		EarningsStart=
		CASE 
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.last_updt_dt>=Policy.ExpiryDate) AND (PolicyEndorse.last_updt_dt <= Trx.AccountedToDate) and (Trx.AccountedToDate <=  Trx.AccountedFromDate) THEN PolicyEndorse.last_updt_dt
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.last_updt_dt>=Policy.ExpiryDate) AND (PolicyEndorse.last_updt_dt <=  Trx.AccountedFromDate) and ( Trx.AccountedFromDate <= Trx.AccountedToDate) THEN PolicyEndorse.last_updt_dt
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.last_updt_dt>=Policy.ExpiryDate) AND ( Trx.AccountedFromDate <= Trx.AccountedToDate) and (Trx.AccountedToDate <= PolicyEndorse.last_updt_dt) THEN  Trx.AccountedFromDate
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.last_updt_dt>=Policy.ExpiryDate) AND ( Trx.AccountedFromDate <= PolicyEndorse.last_updt_dt) and (PolicyEndorse.last_updt_dt <= Trx.AccountedToDate) THEN  Trx.AccountedFromDate
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.last_updt_dt>=Policy.ExpiryDate) AND (Trx.AccountedToDate <=  Trx.AccountedFromDate) and ( Trx.AccountedFromDate <= PolicyEndorse.last_updt_dt) THEN Trx.AccountedToDate
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.last_updt_dt>=Policy.ExpiryDate) AND (Trx.AccountedToDate <= PolicyEndorse.last_updt_dt) and (PolicyEndorse.last_updt_dt <=  Trx.AccountedFromDate) THEN Trx.AccountedToDate

		ELSE
			CASE 
				WHEN (Policy.ExpiryDate <= Trx.AccountedToDate) and (Trx.AccountedToDate <=  Trx.AccountedFromDate) THEN Policy.ExpiryDate
				WHEN (Policy.ExpiryDate <=  Trx.AccountedFromDate) and ( Trx.AccountedFromDate <= Trx.AccountedToDate) THEN Policy.ExpiryDate
				WHEN ( Trx.AccountedFromDate <= Trx.AccountedToDate) and (Trx.AccountedToDate <= Policy.ExpiryDate) THEN  Trx.AccountedFromDate
				WHEN ( Trx.AccountedFromDate <= Policy.ExpiryDate) and (Policy.ExpiryDate <= Trx.AccountedToDate) THEN  Trx.AccountedFromDate
				WHEN (Trx.AccountedToDate <=  Trx.AccountedFromDate) and ( Trx.AccountedFromDate <= Policy.ExpiryDate) THEN Trx.AccountedToDate
				WHEN (Trx.AccountedToDate <= Policy.ExpiryDate) and (Policy.ExpiryDate <=  Trx.AccountedFromDate) THEN Trx.AccountedToDate
				ELSE  Trx.AccountedFromDate
			END
		END, -- EarningsStart

		EarningsEnd=
	CASE 
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.last_updt_dt>=Policy.ExpiryDate) AND (PolicyEndorse.last_updt_dt <= Trx.AccountedToDate) and (Trx.AccountedToDate <=  Trx.AccountedFromDate) THEN PolicyEndorse.last_updt_dt
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.last_updt_dt>=Policy.ExpiryDate) AND (PolicyEndorse.last_updt_dt <=  Trx.AccountedFromDate) and ( Trx.AccountedFromDate <= Trx.AccountedToDate) THEN PolicyEndorse.last_updt_dt
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.last_updt_dt>=Policy.ExpiryDate) AND ( Trx.AccountedFromDate <= Trx.AccountedToDate) and (Trx.AccountedToDate <= PolicyEndorse.last_updt_dt) THEN Trx.AccountedToDate
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.last_updt_dt>=Policy.ExpiryDate) AND ( Trx.AccountedFromDate <= PolicyEndorse.last_updt_dt) and (PolicyEndorse.last_updt_dt <= Trx.AccountedToDate) THEN PolicyEndorse.last_updt_dt
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.last_updt_dt>=Policy.ExpiryDate) AND (Trx.AccountedToDate <=  Trx.AccountedFromDate) and ( Trx.AccountedFromDate <= PolicyEndorse.last_updt_dt) THEN Trx.AccountedToDate
		WHEN (Policy.PolicyStatus='CA' AND PolicyEndorse.last_updt_dt>=Policy.ExpiryDate) AND (Trx.AccountedToDate <= PolicyEndorse.last_updt_dt) and (PolicyEndorse.last_updt_dt <=  Trx.AccountedFromDate) THEN Trx.AccountedToDate
		ELSE
			CASE 
				WHEN (Policy.ExpiryDate <= Trx.AccountedToDate) and (Trx.AccountedToDate <=  Trx.AccountedFromDate) THEN Policy.ExpiryDate
				WHEN (Policy.ExpiryDate <=  Trx.AccountedFromDate) and ( Trx.AccountedFromDate <= Trx.AccountedToDate) THEN Policy.ExpiryDate
				WHEN ( Trx.AccountedFromDate <= Trx.AccountedToDate) and (Trx.AccountedToDate <= Policy.ExpiryDate) THEN Trx.AccountedToDate
				WHEN ( Trx.AccountedFromDate <= Policy.ExpiryDate) and (Policy.ExpiryDate <= Trx.AccountedToDate) THEN Policy.ExpiryDate
				WHEN (Trx.AccountedToDate <=  Trx.AccountedFromDate) and ( Trx.AccountedFromDate <= Policy.ExpiryDate) THEN Trx.AccountedToDate
				WHEN (Trx.AccountedToDate <= Policy.ExpiryDate) and (Policy.ExpiryDate <=  Trx.AccountedFromDate) THEN Trx.AccountedToDate
				ELSE Trx.AccountedToDate
			END
		END -- as EarningsEnd -- EarningsEnd


		FROM         #MAP_POLICY_ZUMA Policy INNER JOIN
						  #TDS_interTransactionBaseFinal Trx ON Policy.MasterNumber + Policy.MasterSequence = Trx.MasterNumber + Trx.MasterSequence 
				INNER JOIN
              edw_preprod.cognos.att_plcy PolicyEndorse
              ON PolicyEndorse.source_key = 2
              AND PolicyEndorse.end_date = '9999-12-31 00:00:00.000'
              AND PolicyEndorse.plcy_cd = Policy.MasterNumber + Policy.MasterSequence
						  AND PolicyEndorse.plcy_endrsmnt_num = Policy.EndorsementNumber
    WHERE (EarningsStart = '01/01/1900 00:00:00' OR EarningsEnd = '01/01/1900 00:00:00')
	                    
--SELECT * FROM #TDS_interTransactionBaseFinal
  --SELECT COUNT(*) FROM #TDS_interTransactionBaseFinal

	----------------------------------------------------------------------------------------------------------------------------------------------------------------------------
	-- STEP 6
	INSERT INTO [EDW_Staging].genius.TDS_Financials
			   ([PolicyCode]
         ,[PolicyCoverageCode]
			   ,[RIPolicyCoverageCode]
			   ,[PolicySectionDetailCode]
			   ,[RIPolicySectionDetailCode]
			   ,[Time_TransactionDate]
			   ,[Time_AccountingDate]
			   ,[Time_ReportingDate]
			   ,[Time_EntryDate]
			   ,[Time_AccountedFromDate]
			   ,[Time_AccountedToDate]
			   ,[Time_AccountingPeriod]
			   ,[Time_GeniusTransactionDate]
			   ,[Participant_MajorParticipantCode]
			   ,[Participant_MinorParticipantCode]
			   ,[JournalTypeCode]
			   ,[TransactionTypeCode]
			   ,[RevenueCode]
			   ,[OrigCurrencyCode]
			   ,[GrossRICode]
			   ,[PremiumFlag]
			   ,[AccumulationSequence]
			   ,[TransactionAmount]
			   ,[TransactionAmountUSD]
			   ,[ExchangeRate]
			   ,[AuditNumber]
			   ,[CededPremiumPercentage]
			   ,[StatsLedgerSeq]
			   ,[EarningsStart]
			   ,[EarningsEnd]
			   ,[TotalEarningDays]
			   ,[Participant_ShareOfWhole]
			   ,[StatsHeaderSeq]
			   ,[PayeeCode]
			   ,[ClaimsSectionCode]
			   ,[StatsSecSeq]
			   ,[StatsAmtSeq]
			   ,[StatsPostingSeq]
			   ,[OrigBrkrCode]
			   ,[TransactionBranchCode]
			   ,[TransactionBrokerCode]
			   ,[TransactionInsurerCode]
			   ,[TransactionAssuredCode]
			   ,[NarrativeGroupCode]
			   ,[TransDesc]
			   ,[TransactionRef1]
			   ,[TransactionRef2]
			   ,[ClosedAmtOrig]
			   ,[ClosedAmtAcct]
			   ,[TotAllocAmtOrig]
			   ,[TotAllocAmtUSD]
			   ,[SettXDiffUSD]
			   ,[WriteOffOrig]
			   ,[WriteOffUSD]
			   ,[WriteOffSett]
			   ,[WriteOffSettCurr]
			   ,[SettlementDueDate]
			   ,[AllocationStatus]
			   ,[TotUnallocAmtOrig]
			   ,[TotUnallocAmtUSD]
			   ,[PreAllocationGroup]
			   ,[LineOfBusinessCode]
			   ,[LineOfBusiness]
			   ,[TransactionASLOB]
			   ,[ICP]
			   ,[ICPFlag]
			   ,source_key)

	SELECT     DISTINCT
	 rtrim(convert(varchar(17),MasterNumber + MasterSequence)) --AS PolicyCode, 
  ,case when Layer_CD <> '*BK' then rtrim(convert(varchar(17),MasterNumber + MasterSequence + SectionSequence + LAYER_CD + SectionDetailSequence + CoverageSequence)) else rtrim(convert(varchar(17),MasterNumber + MasterSequence + SectionSequence + SectionDetailSequence + CoverageSequence)) end --AS PolicyCoverageCode, 
	,case when RIMasterNumber is null then '-9999' else rtrim(convert(varchar(17),RIMasterNumber + RIMasterSequence + RISectionSequence + '001001')) end --AS RIPolicyCoverageCode, 
	-- policysectiondetailcode
	,case when Layer_CD <> '*BK' then rtrim(convert(varchar(17),MasterNumber + MasterSequence + SectionSequence + LAYER_CD + SectionDetailSequence)) else rtrim(convert(varchar(17),MasterNumber + MasterSequence + SectionSequence + SectionDetailSequence)) end --AS PolicySectionDetailCode, 
	,case when RIMasterNumber is null then '-9999' else rtrim(convert(varchar(17),RIMasterNumber + RIMasterSequence + RISectionSequence + '001')) end --AS RIPolicySectionDetailCode,


	,CASE WHEN EntryDate Is Null then '-9999' ELSE EntryDate + ' ' + '00:00:00'  END --AS Time_TransactionDate,
	, right(AccountingDate,4)+'M'+left(AccountingDate,2) + 'D' + substring(AccountingDate,4,2) --as Time_AccountingDate,
	, case when ReportingDate is null then '1900M01D01' else right(ReportingDate,4)+'M'+left(ReportingDate,2) + 'D' + substring(ReportingDate,4,2) end --as Time_ReportingDate,
	, right(EntryDate,4)+'M'+left(EntryDate,2) + 'D' + substring(EntryDate,4,2) --as Time_EntryDate,
	, case when AccountedFromDate is null then '1900M01D01' else right(AccountedFromDate,4)+'M'+left(AccountedFromDate,2) + 'D' + substring(AccountedFromDate,4,2) end --as Time_AccountedFromDate,
	, case when accountedtodate is null then '1900M01D01' else right(AccountedToDate,4)+'M'+left(AccountedToDate,2) + 'D' + substring(AccountedToDate,4,2) end --as Time_AccountedToDate,
	, right(AccountingPeriod,4)+'M'+left(AccountingPeriod,2) --as Time_AccountingPeriod,
	, right(GeniusTransactionDate,4)+'M'+left(GeniusTransactionDate,2) + 'D' + substring(GeniusTransactionDate,4,2) --as Time_GeniusTransactionDate,
	, CASE WHEN ParticipationType = 'MAJOR' THEN Participant_Code ELSE '-9999' END --AS Participant_MajorParticipantCode, 
	, CASE WHEN ParticipationType = 'MINOR' THEN Participant_Code ELSE '-9999' END --AS Participant_MinorParticipantCode, 
	, EDW_Staging.dbo.IsNullOrBlank(JournalTypeCode, '-9999')--AS JournalTypeCode, 
	, EDW_Staging.dbo.IsNullOrBlank(TransactionTypeCode, '-9999') --AS TransactionTypeCode, 
	, EDW_Staging.dbo.IsNullOrBlank(INCASAmountCode, '-9999') --AS RevenueCode, 
	, EDW_Staging.dbo.IsNullOrBlank(OriginalCurrencyCode, '-9999') --AS OrigCurrencyCode, 
	, EDW_Staging.dbo.IsNullOrBlank(GrossRIFlag, '-9999') --AS GrossRICode, 
	, EDW_Staging.dbo.IsNullOrBlank(INCASPremiumFlag, '-9999') --AS PremiumFlag, 
	, EDW_Staging.dbo.IsNullOrBlank(INCASAccumulationSequence, '-9999') --AS AccumulationSequence, 
	, IsNull(TransactionAmount_Orig,'0') --AS TransactionAmount, 
	, IsNull(TransactionAmount_USD,'0') --AS TransactionAmountUSD, 
	, ExchangeRate A--S ExchangeRate, 
	, AuditNumber --as AuditNumber, 
	, CededPremiumPercentage --AS CededPremiumPercentage,
	, StatsLedgerSeq
	, replicate('0',2-len(datepart(mm,EarningsStart))) + convert(varchar(2),datepart(mm,EarningsStart)) + '/' + replicate('0',2-len(datepart(dd,EarningsStart))) + convert(varchar(2),datepart(dd,earningsstart)) + '/' + convert(varchar(4),datepart(yy,earningsstart)) + ' 00:00:00' --AS EarningsStart, 
	, replicate('0',2-len(datepart(mm,EarningsEnd))) + convert(varchar(2),datepart(mm,EarningsEnd)) + '/' + replicate('0',2-len(datepart(dd,EarningsEnd))) + convert(varchar(2),datepart(dd,EarningsEnd)) + '/' + convert(varchar(4),datepart(yy,earningsend)) + ' 00:00:00' --AS EarningsEnd, 
	, TotalEarningDays
	, Participant_ShareOfWhole
	, StatsHeaderSeq
	, LTRIM(RTRIM(EDW_Staging.dbo.IsNullOrBlank(PayeeCode,'-9999'))) --AS PayeeCode
	, EDW_Staging.dbo.IsNullOrBlank((Convert(VARCHAR(15),ClaimMasterCode)+ Convert(VARCHAR(5),ClaimSectionCode)),'-9999') --As ClaimsSectionCode
	, StatsSecSeq
	, StatsAmtSeq
	, StatsPostingSeq 
	, EDW_Staging.dbo.IsNullOrBlank(OrigBrkrCode,'-9999')  --As OrigBrkrCode,
	, EDW_Staging.dbo.IsNullOrBlank(TransactionBranchCode,'-9999')  --As TransactionBranchCode,
	, EDW_Staging.dbo.IsNullOrBlank(TransactionBrokerCode,'-9999')  --As TransactionBrokerCode,
	, LTRIM(RTRIM(EDW_Staging.dbo.IsNullOrBlank(TransactionInsurerCode,'-9999'))) -- As TransactionInsurerCode,
	, EDW_Staging.dbo.IsNullOrBlank(TransactionAssuredCode,'-9999')  --As TransactionAssuredCode,
	, CASE RTRIM(NarrativeGroupCode) when '0' then '-9999' else RTRIM(NarrativeGroupCode) end --As NarrativeGroupCode,

	-- Accounts Measures
		, TransDesc
		, TransactionRef1
		, TransactionRef2
		, IsNull(ClosedAmtOrig,'0') --as ClosedAmtOrig,
		, isnull(ClosedAmtAcct, '0') --as ClosedAmtAcct, 
		, isnull(TotAllocAmtOrig, '0') --as TotAllocAmtOrig, 
		, isnull(TotAllocAmtUSD, '0') --as TotAllocAmtUSD, 	
		, isnull(SettXDiffUSD, '0') --as SettXDiffUSD, 	
		, isnull(WriteOffOrig, '0') --as WriteOffOrig, 	
		, isnull(WriteOffUSD, '0') --as WriteOffUSD, 	
		, isnull(WriteOffSett, '0') --as WriteOffSett, 	
		, EDW_Staging.dbo.ISNullOrBlank(WriteOffSettCurr ,'-9999') --as WriteOffSettCurr,
		, SettlementDueDate --as SettlementDueDate,
		, EDW_Staging.dbo.ISNullOrBlank(AllocationStatus,'-9999') --as AllocationStatus,
		, isnull(TotUnallocAmtOrig, '0') --as TotUnallocAmtOrig, 
		, isnull(TotUnallocAmtUSD, '0') --as TotUnallocAmtUSD,
		, EDW_Staging.dbo.ISNullOrBlank(PreAllocationGroup ,'-9999') --as PreAllocationGroup,
	-- LOB Code 
		, LTRIM(RTRIM(EDW_Staging.dbo.ISNullOrBlank(LineOfBusinessCode,'-9999')))-- as LineOfBusinessCode,
		, EDW_Staging.dbo.ISNullOrBlank(LineOfBusiness,'-9999') --as LineOfBusiness,
	-- TransactionASLOB
		, EDW_Staging.dbo.ISNullOrBlank(TransactionASLOB,'-9999') --as TransactionASLOB,
		, CAST(0 AS DECIMAL(18,8)) --as ICP,
		, CAST('Uncoded' AS VARCHAR(20)) --as ICPFlag
		,@source_key
               
                      
	FROM         #TDS_interTransactionBaseFinal
	where MasterNumber is not null
	----------------------------------------------------------------------------------------------------------------------------------------------------------------------------                      

	UPDATE    EDW_Staging.genius.TDS_Financials
	SET              Participant_MinorParticipantCode = 'RENA0001'
	WHERE     (RIPolicyCoverageCode = '50000000103001001')

	UPDATE    EDW_Staging.genius.TDS_Financials
	SET              Participant_MinorParticipantCode = 'EVER0002'
	WHERE     (RIPolicyCoverageCode = '50362300103001001')


	-- Fix early policies
	UPDATE EDW_Staging.genius.TDS_Financials SET PolicySectionDetailCode='00009800199' WHERE PolicySectionDetailCode = '00009800104001';
	UPDATE EDW_Staging.genius.TDS_Financials SET PolicySectionDetailCode='00009800199' WHERE PolicySectionDetailCode = '00009800104002';
	UPDATE EDW_Staging.genius.TDS_Financials SET PolicySectionDetailCode='00031100199' WHERE PolicySectionDetailCode = '00031100103001';
	UPDATE EDW_Staging.genius.TDS_Financials SET PolicySectionDetailCode='00037300199' WHERE PolicySectionDetailCode = '00037300105001';
	UPDATE EDW_Staging.genius.TDS_Financials SET PolicySectionDetailCode='00037300199' WHERE PolicySectionDetailCode = '00037300105002';
	UPDATE EDW_Staging.genius.TDS_Financials SET PolicySectionDetailCode='00040300199' WHERE PolicySectionDetailCode = '00040300102001';
	UPDATE EDW_Staging.genius.TDS_Financials SET PolicySectionDetailCode='00040300199' WHERE PolicySectionDetailCode = '00040300102002';
	UPDATE EDW_Staging.genius.TDS_Financials SET PolicySectionDetailCode='00040900603' WHERE PolicySectionDetailCode = '00040900603001';
	UPDATE EDW_Staging.genius.TDS_Financials SET PolicySectionDetailCode='00041000299' WHERE PolicySectionDetailCode = '00041000203001';
	UPDATE EDW_Staging.genius.TDS_Financials SET PolicySectionDetailCode='00064900299' WHERE PolicySectionDetailCode = '00064900203001';
	UPDATE EDW_Staging.genius.TDS_Financials SET PolicySectionDetailCode='00064900299' WHERE PolicySectionDetailCode = '00064900203001002';
	UPDATE EDW_Staging.genius.TDS_Financials SET PolicySectionDetailCode='50488100403' WHERE PolicySectionDetailCode = '50488100403002';
	UPDATE EDW_Staging.genius.TDS_Financials SET PolicySectionDetailCode='50844600199' WHERE PolicySectionDetailCode = '50844600102001';
	-- ceded policies below
	UPDATE EDW_Staging.genius.TDS_Financials SET RIPolicySectionDetailCode='511292001' WHERE RIPolicySectionDetailCode = '51129200103001';
	UPDATE EDW_Staging.genius.TDS_Financials SET RIPolicySectionDetailCode='511293001' WHERE RIPolicySectionDetailCode = '51129300103001';
	UPDATE EDW_Staging.genius.TDS_Financials SET RIPolicySectionDetailCode='511964001' WHERE RIPolicySectionDetailCode = '51196400103001';
	UPDATE EDW_Staging.genius.TDS_Financials SET RIPolicySectionDetailCode='514352001' WHERE RIPolicySectionDetailCode = '51435200103001';
	UPDATE EDW_Staging.genius.TDS_Financials SET RIPolicySectionDetailCode='514353001' WHERE RIPolicySectionDetailCode = '51435300103001';
	UPDATE EDW_Staging.genius.TDS_Financials SET RIPolicySectionDetailCode='514667001' WHERE RIPolicySectionDetailCode = '51466700103001';
	UPDATE EDW_Staging.genius.TDS_Financials SET RIPolicySectionDetailCode='515252001' WHERE RIPolicySectionDetailCode = '51525200103001';
	UPDATE EDW_Staging.genius.TDS_Financials SET RIPolicySectionDetailCode='515255001' WHERE RIPolicySectionDetailCode = '51525500103001';
	UPDATE EDW_Staging.genius.TDS_Financials SET RIPolicySectionDetailCode='515276001' WHERE RIPolicySectionDetailCode = '51527600103001';
	UPDATE EDW_Staging.genius.TDS_Financials SET RIPolicySectionDetailCode='515279001' WHERE RIPolicySectionDetailCode = '51527900103001';
	UPDATE EDW_Staging.genius.TDS_Financials SET RIPolicySectionDetailCode='515282001' WHERE RIPolicySectionDetailCode = '51528200103001';
	UPDATE EDW_Staging.genius.TDS_Financials SET RIPolicySectionDetailCode='515285001' WHERE RIPolicySectionDetailCode = '51528500103001';
	UPDATE EDW_Staging.genius.TDS_Financials SET RIPolicySectionDetailCode='515503001' WHERE RIPolicySectionDetailCode = '51550300103001';
	UPDATE EDW_Staging.genius.TDS_Financials SET RIPolicySectionDetailCode='515633001' WHERE RIPolicySectionDetailCode = '51563300103001';
	UPDATE EDW_Staging.genius.TDS_Financials SET RIPolicySectionDetailCode='515881001' WHERE RIPolicySectionDetailCode = '51588100103001';
	UPDATE EDW_Staging.genius.TDS_Financials SET RIPolicySectionDetailCode='516002001' WHERE RIPolicySectionDetailCode = '51600200103001';
	UPDATE EDW_Staging.genius.TDS_Financials SET RIPolicySectionDetailCode='516681001' WHERE RIPolicySectionDetailCode = '51668100103001';
	UPDATE EDW_Staging.genius.TDS_Financials SET RIPolicySectionDetailCode='516890001' WHERE RIPolicySectionDetailCode = '51689000103001';
	UPDATE EDW_Staging.genius.TDS_Financials SET RIPolicySectionDetailCode='517229001' WHERE RIPolicySectionDetailCode = '51722900103001';

	/*-- Adjusted Accounting Period - Default set to Accounting Period on Load
	ALTER TABLE EDW_Staging.genius.TDS_Financials ADD Time_AdjustedAccountingPeriod VARCHAR(7) NULL
	*/
	UPDATE 
		EDW_Staging.genius.TDS_Financials
	SET
		Time_AdjustedAccountingPeriod=Time_AccountingPeriod

  --update moved from SRC_GENIUS_DB.dbo.usp_DataCleanup
	UPDATE 
		EDW_Staging.genius.TDS_Financials
	SET
		Time_AccountedToDate = '2005M08D25'
  WHERE STATSHEADERSEQ = '223013'

/*
-- this code block is redundant as EDW_Staging.dbo.STG_ADJUSTED_ACCOUNTING_PERIOD is not maintained
	UPDATE 
		EDW_Staging.genius.TDS_Financials
	SET	
		Time_AdjustedAccountingPeriod=CAST(YEAR(Adj.AdjustedAccountingDate) AS CHAR(4)) + 'M' + CASE WHEN MONTH(Adj.AdjustedAccountingDate)<10 THEN ('0' + CAST(MONTH(Adj.AdjustedAccountingDate) AS CHAR(1))) ELSE CAST(MONTH(Adj.AdjustedAccountingDate) AS CHAR(2)) END
	FROM
		EDW_Staging.genius.TDS_Financials FIN INNER JOIN
		EDW_Staging.dbo.STG_ADJUSTED_ACCOUNTING_PERIOD ADJ ON convert(varchar(20),FIN.AuditNumber)=ADJ.AuditNumber
*/

  -- Populate TXN_PROD_DEPT_CD_TABLE column
  IF EXISTS ( SELECT  *
                FROM    tempdb.dbo.sysobjects
                WHERE   id = OBJECT_ID('tempdb.dbo.##TXN_PROD_DEPT_CD_TABLE') )
    DROP TABLE ##TXN_PROD_DEPT_CD_TABLE;

  SELECT  MEPORF AS PolicyNumber ,
          CONVERT(VARCHAR(30), E0E0CD) AS StatsHeaderSeq ,
          CONVERT(VARCHAR(30), E2E2CD) AS StatsSecSeq ,
          CONVERT(VARCHAR(30), E3E3CD) AS StatsAmtSeq ,
          CONVERT(VARCHAR(30), E5E6CD) AS StatsPostingSeq ,
          CONVERT(VARCHAR(30), E5TAQV) AS AUDIT_NBR ,
          CONVERT(VARCHAR(30), E5MINB) AS StatsLedgerSeq ,
          dp.DEPT_CD AS TXN_PROD_DEPT_CD ,
          dp.DEPT_NAME AS TXN_PROD_DEPT_NM
  INTO    ##TXN_PROD_DEPT_CD_TABLE
  FROM    SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0DF00_ClaimTransHeader_1
          RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE1DF00_StatisticsHeaderAC ZSE1
          INNER JOIN SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader ZSE0
          INNER JOIN SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection ZSE2 ON ZSE0.E0E0CD = ZSE2.E2E0CD ON ZSE1.E1E0CD = ZSE0.E0E0CD ON ZKG0DF00_ClaimTransHeader_1.G0E0CD = ZSE0.E0E0CD
          LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHC2DF00_Class2 ZHC2 ON ZSE2.E2C2CD = ZHC2.C2C2CD
          RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ICRUREP_INCASRevenueCode ICRUREP
          RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount ZSE3 ON ICRUREP.IAAMCD = ZSE3.E3AMCD ON ZSE2.E2E2CD = ZSE3.E3E2CD
          AND ZSE2.E2E0CD = ZSE3.E3E0CD
          LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE4DF00_StatisticsRI ZSE4 ON ZSE3.E3E4CD = ZSE4.E4E4CD
          AND ZSE3.E3E2CD = ZSE4.E4E2CD
          AND ZSE3.E3E0CD = ZSE4.E4E0CD
          LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting ZSE5 ON ZSE5.E5E0CD = ZSE3.E3E0CD
          AND ZSE5.E5E6CD = ZSE3.E3E6CD
          LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ZUME ON ZSE2.E2MANU = ZUME.MEMANU
          AND ZSE2.E2MASE = ZUME.MEMASE
          AND ZSE2.E2MAEO = ZUME.MEEDNO
          LEFT OUTER JOIN EDW_Staging.dbo._USBranchMappings bmap ON ZSE0.E0MABN = bmap.Branch
          INNER JOIN EDW_Staging.genius.Department dp ON E2C1CD = dp.DEPT_CD
	WHERE   ( ZSE3.E3E3F1 <> N'2' )
			AND ( ZSE5.E5RZST = '1' )
			AND ZSE0.E0E0F3 = 1 --Stats Update Status Flag - Added by RMG 18/02/2022 to avoid including unauthorised contras
		  --AND CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(( E0FCRP
          --* 100 ) + 1)) >= @vdt_partition_date
          AND CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(( E0FCRP
          * 100 ) + 1)) >= @vdt_partition_date

	UPDATE 
		FIN
	SET	
		TXN_PROD_DEPT_CD = ISNULL(tpdc.TXN_PROD_DEPT_CD, '-9999')
	FROM
		EDW_Staging.genius.TDS_Financials FIN LEFT JOIN
		##TXN_PROD_DEPT_CD_TABLE tpdc
  ON FIN.AuditNumber = tpdc.AUDIT_NBR
  AND FIN.STATSHEADERSEQ = tpdc.StatsHeaderSeq
  AND FIN.StatsSecSeq = tpdc.StatsSecSeq
  AND FIN.StatsLedgerSeq = tpdc.StatsLedgerSeq
  AND FIN.StatsAmtSeq = tpdc.StatsAmtSeq
  AND FIN.StatsPostingSeq = tpdc.StatsPostingSeq



  -- Populate FairFax_Worldwide column
  UPDATE tds
  SET FairFax_Worldwide = ffww.FairFax_Worldwide
  --SELECT tds.TransactionRef1, tds.AuditNumber, ffww.FairFax_Worldwide
  FROM edw_staging.Genius.TDS_financials tds
  JOIN [SRC_GENIUS_DB].[dbo].[VW_FWW_Genius] ffww
  ON tds.AuditNumber = ffww.Audit_nbr
  AND tds.TransactionRef1 = ffww.Policy_nbr


  -- We want RSDU records to be at the section detail level
  --so set the PolicyCoverageCode to '-9999' this will
  --mean the EDW2 solution will use PolicySectionDetailCode instead
  UPDATE tds
  SET PolicyCoverageCode = '-9999'
  --SELECT tds.TransactionRef1, tds.AuditNumber, ffww.FairFax_Worldwide
  FROM edw_staging.Genius.TDS_financials tds

	/* CARRYING OVER [SSIS].[usp_STG_Aslob_Fix] LOGICS TO THIS PROC	*/
		UPDATE
			EDW_Staging.Genius.TDS_Financials
		SET
			TransactionASLOB = '171'--select count(1)
		FROM
			EDW_Staging.Genius.TDS_Financials TDS INNER JOIN
			EDW_PREPROD.cognos.ATT_PLCY ATT ON att.MSTR_PLCY_CD collate database_default = TDS.PolicyCode and att.end_date = '12/31/9999'
		WHERE
			att.PLCY_NBR IN ('C000470/006','C000470/007','U007556549/001','U007556123/001')	
	
		--172
		UPDATE
			EDW_Staging.Genius.TDS_Financials
		SET
			TransactionASLOB = '172'--select count(1)
		FROM
			EDW_Staging.Genius.TDS_Financials TDS INNER JOIN
			EDW_PREPROD.cognos.ATT_PLCY ATT ON att.MSTR_PLCY_CD collate database_default = TDS.PolicyCode and att.end_date = '12/31/9999'
		WHERE
			att.PLCY_NBR IN ('C006751/001','U004130120/001')	
	
		--181
		UPDATE
			EDW_Staging.Genius.TDS_Financials
		SET
			TransactionASLOB = '181'--select count(1)
		FROM
			EDW_Staging.Genius.TDS_Financials TDS INNER JOIN
			EDW_PREPROD.cognos.ATT_PLCY ATT ON att.MSTR_PLCY_CD collate database_default = TDS.PolicyCode and att.end_date = '12/31/9999'
		WHERE
			att.PLCY_NBR IN ('U000221025/001','U000506892/001')
	
		--194
		UPDATE
			EDW_Staging.Genius.TDS_Financials
		SET
			TransactionASLOB = '194'--select count(1)
		FROM
			EDW_Staging.Genius.TDS_Financials TDS INNER JOIN
			EDW_PREPROD.cognos.ATT_PLCY ATT ON att.MSTR_PLCY_CD collate database_default = TDS.PolicyCode and att.end_date = '12/31/9999'
		WHERE
			att.PLCY_NBR IN ('U003257996/001','U007183733/001')

		--CDA 02_23_2022: Include from usp_STG_Aslob_Fix
		UPDATE
			TD
		SET TD.TRANSACTIONASLOB = TA.TRANSACTION_ASLOB_CODE
		FROM         
			EDW_Staging.genius.TDS_Claims TC INNER JOIN
			EDW_Staging.genius.TDS_Financials TD ON TC.STAT_HDR_SQ = TD.StatsHeaderSeq AND 
				 TC.STAT_SEC_SQ = TD.StatsSecSeq INNER JOIN
				EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW TA ON TC.CLM_TXN_ASLOB = TA.TRANSACTION_ASLOB_CODE COLLATE DATABASE_DEFAULT
			JOIN EDW_PREPROD.cognos.att_txn_brch TB ON TD.TransactionBranchCode = TB.txn_brch_cd COLLATE DATABASE_DEFAULT
		WHERE     
		(TB.old_be_id IN ('28546924', '28608159', '28608163', '28902594', '28902598', '29190454', '29209786', 
							  '29209790', '29209794', '29209798')) 
		AND (TD.TRANSACTIONASLOB = '0') 
		AND (TC.CLM_TXN_ASLOB <> '0')
		AND TA.END_DATE='12/31/9999'

		/* BELOW UPDATE SCRIPT IS NOT NECESSARY HOWEVER I ADDED IT TO THIS PROC IN CASE LATER IF WE CHANGED OUR MIND

		-- BEGIN - Gray Eastaugh - June 25, 2008
		-- Fix to 0 aslob codes on underwriting for claim transactions
		UPDATE 
			TD
		SET
			TRANSACTION_ASLOB=TA.TRANSACTION_ASLOB
		FROM         
			EDW_PREPROD.dbo.TDS_CLAIM TC INNER JOIN
			EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TD ON TC.STATSHEADERSEQ = TD.STATSHEADERSEQ AND 
				 TC.STATSSECTIONSEQ = TD.StatsSecSeq INNER JOIN
				EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW TA ON TC.CLM_TXN_ASLOB = TA.TRANSACTION_ASLOB_CODE
		WHERE     
		(TD.TRANSACTION_BRANCH IN (28546924, 28608159, 28608163, 28902594, 28902598, 29190454, 29209786, 
							  29209790, 29209794, 29209798)) 
		AND (TD.TRANSACTION_ASLOB = '42668115') 
		AND (TC.CLM_TXN_ASLOB <> '0')
		AND TA.END_DATE='12/31/9999'

		-- END
		*/
		/*
		UPDATE
			TDS
		SET	
			TRANSACTION_ASLOB=
				CASE 
				WHEN TRANSACTION_ASLOB_CODE='170' AND COV_TYPE='Commercial Auto Liability' THEN '55613551'-- Commercial Auto
				WHEN TRANSACTION_ASLOB_CODE ='170' AND PLCY_COV_TYPE_CD IN('OCC','OCR') THEN '45418220' -- Other Liability Occurence
				WHEN TRANSACTION_ASLOB_CODE ='170' AND PLCY_COV_TYPE_CD ='CM' THEN '45418230' -- Other Liability Claims Made
				WHEN TRANSACTION_ASLOB_CODE ='180' AND PLCY_COV_TYPE_CD IN('OCC','OCR') THEN '45418240' -- Products Liability Occurence
				WHEN TRANSACTION_ASLOB_CODE ='180' AND PLCY_COV_TYPE_CD ='CM' THEN '45418250' -- Products Liability Claims Made
				ELSE 
					TDS.TRANSACTION_ASLOB
				END
		FROM
			EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS INNER JOIN 
			EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW ASLOB ON TDS.TRANSACTION_ASLOB=ASLOB.BE_ID AND ASLOB.[end_date] = '12/31/9999'  	INNER JOIN
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT POLICY ON TDS.DIRECT_MASTER_POLICY=POLICY.BE_ID AND POLICY.[end_date] = '12/31/9999'   INNER JOIN
			EDW_PREPROD.dbo.ATT_COV ATT_COV ON POLICY.COV = ATT_COV.BE_ID AND ATT_COV.[end_date] = '12/31/9999'  
		WHERE
			TRANSACTION_ASLOB_CODE IN ('170','180')
		*/
		--ABOVE SCRIPT WAS THE OLD VERSION OF BELOW SCRIPT
		UPDATE TDS
			SET	
				TRANSACTIONASLOB=
					CASE 
					WHEN TRANSACTION_ASLOB_CODE='170' AND COV_TYPE='Commercial Auto Liability' THEN '55613551'-- Commercial Auto
					WHEN TRANSACTION_ASLOB_CODE ='170' AND PLCY_COV_TYPE_CD IN('OCC','OCR') THEN '45418220' -- Other Liability Occurence
					WHEN TRANSACTION_ASLOB_CODE ='170' AND PLCY_COV_TYPE_CD ='CM' THEN '45418230' -- Other Liability Claims Made
					WHEN TRANSACTION_ASLOB_CODE ='180' AND PLCY_COV_TYPE_CD IN('OCC','OCR') THEN '45418240' -- Products Liability Occurence
					WHEN TRANSACTION_ASLOB_CODE ='180' AND PLCY_COV_TYPE_CD ='CM' THEN '45418250' -- Products Liability Claims Made
					ELSE 
						TDS.TRANSACTIONASLOB
					END--select *
		FROM EDW_Staging.Genius.TDS_Financials TDS  
		INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POLICY ON TDS.policycode COLLATE DATABASE_DEFAULT=POLICY.MSTR_PLCY_CD AND POLICY.[end_date] = '12/31/9999'
		--INNER JOIN EDW_PREPROD.cognos.ATT_COV ATT_COV ON POLICY.COV = ATT_COV.BE_ID AND ATT_COV.[end_date] = '12/31/9999' 
    INNER JOIN EDW_PREPROD.cognos.ATT_COV ATT_COV ON POLICY.COV = ATT_COV.OLD_BE_ID AND ATT_COV.[end_date] = '12/31/9999' 
		INNER JOIN EDW_PREPROD.cognos.att_TRANSACTION_ASLOB ATT_TRX_ASLOB ON TDS.TransactionASLOB COLLATE DATABASE_DEFAULT=ATT_TRX_ASLOB.transaction_aslob_code
		WHERE ATT_TRX_ASLOB.TRANSACTION_ASLOB_CODE IN ('170','180')

		/* SKIP BELOW STATEMENT

		UPDATE
			RS
		SET	
			TRANSACTION_ASLOB_OID=TDS.TRANSACTION_ASLOB
		FROM
			EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS INNER JOIN	
			EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS ON RS.transaction_reference=tds.transaction_ref INNER JOIN
			EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW ASLOB ON RS.TRANSACTION_ASLOB_OID=ASLOB.BE_ID AND ASLOB.[end_date] = '12/31/9999'
		WHERE
			TRANSACTION_ASLOB_CODE IN ('170','180')
	
		[SSIS].[usp_STG_Aslob_Fix] HAS ABOVE SCRIPT BUT NO NEED TO CARRY IT OVER
		*/
		--20
		UPDATE TDS 
			SET TDS.TransactionASLOB = '20'
		--SELECT TOP 10 * 
		FROM EDW_Staging.Genius.TDS_Financials AS TDS
		WHERE  TDS.TransactionASLOB in ('21')

		--172
		UPDATE
			EDW_Staging.Genius.TDS_Financials
		SET
			TransactionASLOB = '172'--select count(1)
		FROM
			EDW_Staging.Genius.TDS_Financials TDS 
			INNER JOIN EDW_PREPROD.cognos.ATT_PLCY ATT ON att.MSTR_PLCY_CD collate database_default = TDS.PolicyCode and att.end_date = '12/31/9999'
			AND TDS.TransactionASLOB ='112'
		WHERE
			att.PLCY_NBR IN ('C010443/001')

		--171
		UPDATE
			EDW_Staging.Genius.TDS_Financials
		SET
			TransactionASLOB = '171'--select count(1)
		FROM
			EDW_Staging.Genius.TDS_Financials TDS INNER JOIN
			EDW_PREPROD.cognos.ATT_PLCY ATT ON att.MSTR_PLCY_CD collate database_default = TDS.PolicyCode and att.end_date = '12/31/9999'
			AND TDS.TransactionASLOB ='194'
		WHERE
			att.PLCY_NBR IN ('C008636/002' , 'C009031/001', 'C009279/001' ,'C009309/001','C009796/001','C010635/001')

		--171
		UPDATE
			EDW_Staging.Genius.TDS_Financials
		SET
			TransactionASLOB = '171'--select count(1)
		FROM
			EDW_Staging.Genius.TDS_Financials TDS INNER JOIN
			EDW_PREPROD.cognos.ATT_PLCY ATT ON att.MSTR_PLCY_CD collate database_default = TDS.PolicyCode and att.end_date = '12/31/9999'
			AND TDS.TransactionASLOB ='10'
		WHERE att.PLCY_NBR IN ('P009169/001N' , 'P010839/001N')

		--171
		UPDATE
			EDW_Staging.Genius.TDS_Financials
		SET
			TransactionASLOB = '171'--select count(1)
		FROM
			EDW_Staging.Genius.TDS_Financials TDS INNER JOIN
			EDW_PREPROD.cognos.ATT_PLCY ATT ON att.MSTR_PLCY_CD collate database_default = TDS.PolicyCode and att.end_date = '12/31/9999'
			AND TDS.TransactionASLOB ='20'
		WHERE
			att.PLCY_NBR IN ('P009169/001N' , 'P010839/001N')
	/* END OF CARRYING OVER [SSIS].[usp_STG_Aslob_Fix] LOGICS TO THIS PROC	*/

	DROP  TABLE #TDS_interTransactionBase
	DROP  TABLE #TDS_interTransactionBaseAllocationAmounts	
	DROP  TABLE #MAP_PARTICIPANT_NAME_FIX	
	DROP  TABLE #TDS_interParticipant
	DROP  TABLE #TDS_interCededPremiumPercentageTotal
	DROP  TABLE #TDS_interTransactionBaseFinal
  DROP  TABLE #MAP_POLICY_ZUMA

------------------------------------------------------------------------------------
		
	   UPDATE  EDW_Staging.genius.TDS_Financials
        SET     HASH_BYTE_AUDIT_NUMBER = CAST(HASHBYTES('MD5',CONCAT(
                      PolicySectionDetailCode,
                      LTRIM(RTRIM(TransactionRef1)),
											RevenueCode,
											AuditNumber,
											StatsLedgerSeq,
											CAST(Time_TransactionDate AS DATE),
                      TransactionAmount
											)) AS VARCHAR(20)),
				CONCATENATED_AUDIT_STRING = CAST(CONCAT(PolicySectionDetailCode,'_',
											LTRIM(RTRIM(TransactionRef1)),'_',
											RevenueCode,'_',
											AuditNumber,'_',
                      StatsLedgerSeq,'_',
											CAST(Time_TransactionDate AS DATE),
                      TransactionAmount
											)	AS VARCHAR(200))
        WHERE   source_key = 2


		/*Gather info for etl_controller*/
			  SELECT @vn_rows_processed = COUNT(*) FROM edw_staging.Genius.TDS_financials
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

  BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );


    END CATCH;	
	
