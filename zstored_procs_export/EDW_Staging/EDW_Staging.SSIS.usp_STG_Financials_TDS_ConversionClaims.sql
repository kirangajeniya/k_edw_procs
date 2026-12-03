-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_STG_Financials_TDS_ConversionClaims

 
CREATE PROCEDURE SSIS.usp_STG_Financials_TDS_ConversionClaims
AS /*****************************************************************************
	**		Name:	SSIS.usp_STG_Financials_TDS_ConversionClaims
				07/24/2009	rmotiani	Conversion SP for d:\ETL_Staging_Scripts\Financials_TDS_ConversionClaims.sql 
				12/28/12	rmm			proc template
	******************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
	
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
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    DECLARE @vsSQL AS NVARCHAR(MAX)


    BEGIN TRY 

        BEGIN TRANSACTION 

        SELECT  CAST(StatsHeaderSeq AS VARCHAR(10))
                + CAST(StatsSecSeq AS VARCHAR(3))
                + CAST(StatsAmtSeq AS VARCHAR(3))
                + CAST(StatsPostingSeq AS VARCHAR(3)) AS KeyField
        INTO    #tmpClaimFixKeyFields
        FROM    edw_preprod.dbo.tds_direct_underwriting	


        CREATE CLUSTERED INDEX idxTmpClaimFix ON #tmpClaimFixKeyFields(KeyField)


        IF EXISTS ( SELECT  *
                    FROM    EDW_STAGING.dbo.sysobjects
                    WHERE   name = 'STG_TDS_interTransactionBaseFix' ) 
            DROP TABLE EDW_STAGING.dbo.STG_TDS_interTransactionBaseFix
			
        SELECT  [MasterNumber] = ZSE2.E2MANU ,
                [MasterSequence] = ZSE2.E2MASE ,
                [EndorsementNumber] = ZSE2.E2MAEO ,
                [SectionSequence] = ZSE2.E2RKRS ,
                [Layer_CD] = ZSE2.E2SXCD ,
                [SectionDetailSequence] = ZSE2.E2SDSQ ,
                [SectionDetailEndorsementNumber] = ZSE2.E2SFEN ,
                [CoverageSequence] = ZSE2.E2CVSQ ,
                [CoverageEndorsementNumber] = ZSE2.E2CVEN ,
                [StatsHeaderSeq] = ZSE3.E3E0CD ,
                [StatsPostingSeq] = ZSE3.E3E6CD ,
                [TransactionTypeCode] = CASE WHEN ZSE3.E3AMCD IN ( 'ADJ',
                                                              'APR', 'CNL',
                                                              'QSH', 'RET',
                                                              'BRK', 'CED',
                                                              'PRM' )
                                             THEN 'PRM'
                                             WHEN ZSE3.E3AMCD IN ( 'RFD',
                                                              'SAL', 'CLM',
                                                              'LAE' )
                                             THEN 'CLM'
                                        END ,
                [JournalTypeCode] = CASE WHEN ZSE3.E3AMCD IN ( 'RFD', 'SAL',
                                                              'CLM', 'LAE' )
                                         THEN 4
                                         ELSE 3
                                    END ,
                [GrossRIFlag] = CASE E3E4CD
                                  WHEN 0 THEN 1
                                  ELSE 0
                                END ,
                [TransactionOriginFlag] = ZSE0.E0E0F8 ,
                [INCASAmountCode] = ZSE3.E3AMCD ,
                [INCASPremiumFlag] = ICRUREP.IAPRFG ,
                [INCASAccumulationSequence] = ICRUREP.IADOSQ ,
                [Participant_Code] = ZSE3.E3SPPN ,
                [Participant_ShareOfWhole] = ZSE3.E3SPSP ,
                [TransactionAmount_Orig] = ZSE3.E3E3A1 ,
                [TransactionAmount_USD] = ZSE3.E3E3A2 ,
                [GGNStatsRISequence] = ZSE3.E3E4CD ,
                [RIMasterNumber] = ZSE4.E4RIMN ,
                [RIMasterSequence] = ZSE4.E4RIMS ,
                [RISectionSequence] = ZSE4.E4RISS ,
                [RIInternalMasterType] = ZSE4.E4RIFC ,
                [RILevelFlag] = ZSE4.E4SSRI ,
                [TransactionDate] = LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FGTD),
                                                              2, 6))), 4), 2)
                + '/'
                + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FGTD),
                                              2, 6))), 2) + '/20'
                + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FGTD),
                                             2, 6))), 2) ,
                [EntryDate] = LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0DJD1),
                                                              2, 6))), 4), 2)
                + '/'
                + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0DJD1),
                                              2, 6))), 2) + '/20'
                + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0DJD1),
                                             2, 6))), 2) ,
                [EntryTime] = ZSE0.E0DJQ1 ,
                [AccountingDate] = LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0DJD1),
                                                              2, 6))), 4), 2)
                + '/'
                + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0DJD1),
                                              2, 6))), 2) + '/20'
                + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0DJD1),
                                             2, 6))), 2) ,
                [ReportingDate] = LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FCRP),
                                                              2, 5) + '01')),
                                             4), 2) + '/'
                + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FCRP),
                                              2, 5) + '01')), 2) + '/20'
                + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FCRP),
                                             2, 5) + '01')), 2) , 
	---[EndorsementStartDate]=	CASE WHEN ZSE2.E2CVEN <>'' THEN (SELECT ELELED FROM ZUELDF00_EndorsementLog ZUEL WHERE      ZUEL.ELMANU = ZSE2.E2MANU AND ZUEL.ELMASE = ZSE2.E2MASE AND ZUEL.ELEDNO = ZSE2.E2CVEN) when ZSE2.E2SFEN<>'' THEN (SELECT ELELED FROM ZUELDF00_EndorsementLog ZUEL WHERE      ZUEL.ELMANU = ZSE2.E2MANU AND ZUEL.ELMASE = ZSE2.E2MASE AND ZUEL.ELEDNO = ZSE2.E2SFEN) ELSE (SELECT ELELED FROM ZUELDF00_EndorsementLog ZUEL WHERE ZUEL.ELMANU = ZSE2.E2MANU AND ZUEL.ELMASE = ZSE2.E2MASE AND ZUEL.ELEDNO = ZSE2.E2MAEO) END, 
	----[EndorsementStartTime]=	CASE WHEN ZSE2.E2CVEN <>'' THEN ZSE2.E2CVEN WHEN ZSE2.E2SFEN<>'' THEN ZSE2.E2SFEN ELSE ZSE2.E2MAEO END, 
                [ParticipationType] = '-9999' ,
                [OriginalCurrencyCode] = 'USD' ,
                [ExchangeRate] = 1 ,
                [AuditNumber] = CAST('999' + CAST(E3E0CD AS VARCHAR(10))
                + CAST(E3E2CD AS VARCHAR(3)) + CAST(E3E3CD AS VARCHAR(3)) AS VARCHAR(20)) ,
                [AccountedFromDate] = LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE1.E1E1D1),
                                                              2, 6))), 4), 2)
                + '/'
                + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE1.E1E1D1),
                                              2, 6))), 2) + '/20'
                + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE1.E1E1D1),
                                             2, 6))), 2) , 
	--[AccountedToDate]=	LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE1.E1E1D2), 2, 6))), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE1.E1E1D2), 2, 6))), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE1.E1E1D2), 2, 6))), 2), 
                [AccountedToDate] = CASE WHEN E1E1D2 = '0'
                                         THEN LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), MEEKDT),
                                                              2, 6))), 4), 2)
                                              + '/'
                                              + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), MEEKDT),
                                                              2, 6))), 2)
                                              + '/20'
                                              + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), MEEKDT),
                                                              2, 6))), 2)
                                         ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE1.E1E1D2),
                                                              2, 6))), 4), 2)
                                              + '/'
                                              + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE1.E1E1D2),
                                                              2, 6))), 2)
                                              + '/20'
                                              + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE1.E1E1D2),
                                                              2, 6))), 2)
                                    END ,
                [AccountingPeriod] = RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FCRP),
                                                              2, 6))), 2)
                + '/20'
                + LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FCRP),
                                                   2, 6))), 4), 2) ,
                [GeniusTransactionDate] = LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FGTD),
                                                              2, 6))), 4), 2)
                + '/'
                + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FGTD),
                                              2, 6))), 2) + '/20'
                + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FGTD),
                                             2, 6))), 2) ,
                [StatsLedgerSequence] = NULL ,
                PayeeCode = ZKG0DF00_ClaimTransHeader_1.G0G0PY ,
                ZKG0DF00_ClaimTransHeader_1.G0FANO AS ClaimMasterCode ,
                ZKG0DF00_ClaimTransHeader_1.G0FBCD AS ClaimSectionCode ,
                ZSE3.E3E2CD AS StatsSecSeq ,
                ZSE3.E3E3CD AS StatsAmtSeq ,
                ZSE0.E0E0N2 AS OrigBrkrCode ,
                CASE WHEN E0CNCD IN ( 'NUIC', 'AWAU' )
                     THEN RTRIM(LEFT(E0MABN, LEN(E0MABN) - 1))
                     ELSE RTRIM(E0MABN)
                END AS TransactionBranchCode ,
       	--ZSE0.E0MABN AS TransactionBranchCode,
                ZSE0.E0BRNC AS TransactionBrokerCode ,
                ZUME.MECNCD AS TransactionInsurerCode ,
                ZSE0.E0PNSN AS TransactionAssuredCode ,
                '-9999' AS NarrativeGroupCode ,
	-- Accounts Measures
                NULL AS TransDesc ,
                NULL AS TransactionRef1 ,
                NULL AS TransactionRef2 ,
                SUM(--CONVERT(DECIMAL(18, 8), 
				ZSE3.E3E3A1--)) 
				)AS ClosedAmtOrig ,
                SUM(
				--CONVERT(DECIMAL(18, 8), 
				ZSE3.E3E3A1)
				--) AS 
				ClosedAmtAcct ,
                SUM(--CONVERT(DECIMAL(18, 8), 
				ZSE3.E3E3A1)--) 
				AS TotAllocAmtOrig ,
                SUM(--CONVERT(DECIMAL(18, 8), 
				ZSE3.E3E3A1--)
				) AS TotAllocAmtUSD ,
                0 AS SettXDiffUSD ,
                0 AS WriteOffOrig ,
                0 AS WriteOffUSD ,
                0 AS WriteOffSett ,
                'USD' AS WriteOffSettCurr ,
                CASE WHEN LEN(ZSE0.E0FGTD) <> 7 THEN '01/01/1900'
                     ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FGTD),
                                                           2, 6))), 4), 2)
                          + '/'
                          + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FGTD),
                                                        2, 6))), 2) + '/20'
                          + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FGTD),
                                                       2, 6))), 2)
                END AS SettlementDueDate ,
                2 AS AllocationStatus ,
	-- Preallocation Group
                NULL AS PreAllocationGroup ,
	-- LOB Code 
                ZSE2.E2C2CD AS LineOfBusinessCode ,
                ZHC2.C2C2DS AS LineOfBusiness ,
	-- Transaction ASLOB
                CASE WHEN E2CVN3 = '170'
                          AND E2CTCO = 'CAPM' THEN '194'	-- Commercial Auto
                     WHEN E2CVN3 = '110'
                          AND MEMNCD IN ( 'OCC' ) THEN '111' -- MedMal Occurence
                     WHEN E2CVN3 = '110'
                          AND MEMNCD IN ( 'CM', 'OCR' ) THEN '112' -- MedMal Claims Made
                     WHEN E2CVN3 = '170'
                          AND MEMNCD IN ( 'OCC' ) THEN '171' -- Other Liability Occurence
                     WHEN E2CVN3 = '170'
                          AND MEMNCD IN ( 'CM', 'OCR' ) THEN '172' -- Other Liability Claims Made
                     WHEN E2CVN3 = '180'
                          AND MEMNCD IN ( 'OCC' ) THEN '181' -- Products Liability Occurence
                     WHEN E2CVN3 = '180'
                          AND MEMNCD IN ( 'CM', 'OCR' ) THEN '182' -- Products Liability Claims Made
                     WHEN E2CVN3 = '190' THEN '194' -- Other
                     ELSE ZSE2.E2CVN3
                END AS TransactionASLOB
        INTO    EDW_STAGING.dbo.STG_TDS_interTransactionBaseFix
        FROM    SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0DF00_ClaimTransHeader_1
                RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE1DF00_StatisticsHeaderAC ZSE1
                INNER JOIN SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader ZSE0
                INNER JOIN SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection ZSE2 ON ZSE0.E0E0CD = ZSE2.E2E0CD ON ZSE1.E1E0CD = ZSE0.E0E0CD ON ZKG0DF00_ClaimTransHeader_1.G0E0CD = ZSE0.E0E0CD
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ZUME ON ZUME.MEMANU = ZSE0.E0MANU
                                                              AND ZUME.MEMASE = ZSE0.E0MASE
                                                              AND ZSE2.E2MAEO = ZUME.MEEDNO
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHC2DF00_Class2 ZHC2 ON ZSE2.E2C2CD = ZHC2.C2C2CD
                RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ICRUREP_INCASRevenueCode ICRUREP
                RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount ZSE3 ON ICRUREP.IAAMCD = ZSE3.E3AMCD ON ZSE2.E2E2CD = ZSE3.E3E2CD
                                                              AND ZSE2.E2E0CD = ZSE3.E3E0CD
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE4DF00_StatisticsRI ZSE4 ON ZSE3.E3E4CD = ZSE4.E4E4CD
                                                              AND ZSE3.E3E2CD = ZSE4.E4E2CD
                                                              AND ZSE3.E3E0CD = ZSE4.E4E0CD
        WHERE   ( ZSE3.E3E3F1 <> N'2' )
                AND ( CAST(E3E0CD AS VARCHAR(10)) + CAST(E3E2CD AS VARCHAR(3))
                      + CAST(E3E3CD AS VARCHAR(3))
                      + CAST(E3E6CD AS VARCHAR(3)) ) NOT IN (
                SELECT  KeyField
                FROM    #tmpClaimFixKeyFields )
-- 	AND MAMALU IN ('cnv', 'conv') 
                AND ( RTRIM(CAST(ZSE3.E3E0CD AS VARCHAR(9))) ) NOT IN (
                SELECT DISTINCT
                        RTRIM(CAST(E5E0CD AS VARCHAR(9)))
                FROM    SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting )
--	and E1E1D2 = 0

AND 
CAST(LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FGTD),
                                                              2, 6))), 4), 2)
                + '/'
                + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FGTD),
                                              2, 6))), 2) + '/20'
                + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE0.E0FGTD),
                                             2, 6))), 2) AS SMALLDATETIME) <'2015-01-01'
GROUP BY        ZSE3.E3E0CD ,
                ZSE3.E3E6CD ,
                ZSE2.E2MANU ,
                ZSE2.E2MASE ,
                ZSE2.E2RKRS ,
                ZSE2.E2SDSQ ,
                ZSE2.E2SFEN ,
                ZSE2.E2CVSQ ,
                ZSE2.E2MAEO ,
                ZSE2.E2CVEN ,
                CASE WHEN ZSE3.E3AMCD IN ( 'ADJ', 'APR', 'CNL', 'QSH', 'RET',
                                           'BRK', 'CED', 'PRM' ) THEN 'PRM'
                     WHEN ZSE3.E3AMCD IN ( 'RFD', 'SAL', 'CLM', 'LAE' )
                     THEN 'CLM'
                END ,
                CASE WHEN ZSE3.E3AMCD IN ( 'RFD', 'SAL', 'CLM', 'LAE' ) THEN 4
                     ELSE 3
                END ,
                CASE E3E4CD
                  WHEN 0 THEN 1
                  ELSE 0
                END ,
                ZSE0.E0E0F8 ,
                ZSE3.E3AMCD ,
                ICRUREP.IAPRFG ,
                ICRUREP.IADOSQ ,
                ZSE3.E3SPPN ,
                ZSE3.E3SPSP ,
                ZSE3.E3E3A1 ,
                ZSE3.E3E3A2 ,
                ZSE3.E3E4CD ,
                ZSE4.E4RIMN ,
                ZSE4.E4RIMS ,
                ZSE4.E4RISS ,
                ZSE4.E4RIFC ,
                ZSE4.E4SSRI ,
                ZSE0.E0FGTD ,
                ZSE0.E0DJD1 ,
                ZSE0.E0DJQ1 ,
                ZSE0.E0FCRP ,
                ZSE1.E1E1D1 ,
                ZSE1.E1E1D2 ,
                G0G0PY ,
                ZKG0DF00_ClaimTransHeader_1.G0FANO ,
                ZKG0DF00_ClaimTransHeader_1.G0FBCD ,
                ZSE3.E3E2CD ,
                ZSE3.E3E3CD ,
                ZSE0.E0E0N1 ,
                ZSE0.E0E0N2 ,
                ZSE0.E0MABN ,
                CASE WHEN E0CNCD IN ( 'NUIC', 'AWAU' )
                     THEN RTRIM(LEFT(E0MABN, LEN(E0MABN) - 1))
                     ELSE RTRIM(E0MABN)
                END ,
                ZSE0.E0BRNC ,
                ZSE0.E0PNSN ,
                ZSE2.E2SXCD ,
                ZSE2.E2C2CD ,
                ZHC2.C2C2DS ,
                MECNCD ,
                MEEKDT ,
                CASE WHEN E2CVN3 = '170'
                          AND E2CTCO = 'CAPM' THEN '194'	-- Commercial Auto
                     WHEN E2CVN3 = '110'
                          AND MEMNCD IN ( 'OCC' ) THEN '111' -- MedMal Occurence
                     WHEN E2CVN3 = '110'
                          AND MEMNCD IN ( 'CM', 'OCR' ) THEN '112' -- MedMal Claims Made
                     WHEN E2CVN3 = '170'
                          AND MEMNCD IN ( 'OCC' ) THEN '171' -- Other Liability Occurence
                     WHEN E2CVN3 = '170'
                          AND MEMNCD IN ( 'CM', 'OCR' ) THEN '172' -- Other Liability Claims Made
                     WHEN E2CVN3 = '180'
                          AND MEMNCD IN ( 'OCC' ) THEN '181' -- Products Liability Occurence
                     WHEN E2CVN3 = '180'
                          AND MEMNCD IN ( 'CM', 'OCR' ) THEN '182' -- Products Liability Claims Made
                     WHEN E2CVN3 = '190' THEN '194' -- Other
                     ELSE E2CVN3
                END

			ALTER TABLE STG_TDS_interTransactionBaseFix ALTER COLUMN TotAllocAmtUSD DECIMAL(15, 4)
			ALTER TABLE STG_TDS_interTransactionBaseFix ALTER COLUMN TotAllocAmtOrig DECIMAL(15, 4)
			ALTER TABLE STG_TDS_interTransactionBaseFix ALTER COLUMN ClosedAmtOrig DECIMAL(15, 4)
			ALTER TABLE STG_TDS_interTransactionBaseFix ALTER COLUMN ClosedAmtAcct DECIMAL(15, 4)
			

-- DELETE  from EDW_STAGING.dbo.STG_TDS_interTransactionBaseFix WHERE isdate([AccountedToDate]) = 0

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------


        DROP TABLE #tmpClaimFixKeyFields


-- Bob Allen 3 x Healthcare Policies
        UPDATE  EDW_STAGING.dbo.STG_TDS_interTransactionBaseFix
        SET     TransactionASLOB = '171'
        WHERE   MasterNumber + MasterSequence IN ( '531507001', '531509001',
                                                   '538988001' )
--


-- create temp table for allocations calculations

        IF EXISTS ( SELECT  *
                    FROM    EDW_STAGING.dbo.sysobjects
                    WHERE   name = 'STG_TDS_interTransactionBaseAllocationAmountsFix' ) 
            DROP TABLE EDW_Staging.dbo.STG_TDS_interTransactionBaseAllocationAmountsFix;


        CREATE TABLE EDW_Staging.dbo.STG_TDS_interTransactionBaseAllocationAmountsFix
            (
              [AuditNumber] VARCHAR(20) NULL ,
              [ClosedAmtOrig] [decimal](15, 4) NULL ,
              [ClosedAmtAcct] [decimal](15, 4) NULL ,
              [TotAllocAmtOrig] [decimal](15, 4) NULL ,
              [TotAllocAmtUSD] [decimal](15, 4) NULL ,
              [SettXDiffUSD] [decimal](15, 4) NULL ,
              [WriteOffOrig] [decimal](15, 4) NULL ,
              [WriteOffUSD] [decimal](15, 4) NULL ,
              [WriteOffSett] [decimal](15, 4) NULL ,
              [Count_AccumulationSequence] [int] NULL
            )
        ON  [PRIMARY]


        INSERT  INTO EDW_Staging.dbo.STG_TDS_interTransactionBaseAllocationAmountsFix
                SELECT  AuditNumber ,
                        ROUND(( SUM(ClosedAmtOrig)
                                / COUNT(INCASAccumulationSequence) )
                              / COUNT(INCASAccumulationSequence), 4) AS ClosedAmtOrig ,
                        ROUND(( SUM(ClosedAmtAcct)
                                / COUNT(INCASAccumulationSequence) )
                              / COUNT(INCASAccumulationSequence), 4) AS ClosedAmtAcct ,
                        ROUND(( SUM(TotAllocAmtOrig)
                                / COUNT(INCASAccumulationSequence) )
                              / COUNT(INCASAccumulationSequence), 4) AS TotAllocAmtOrig ,
                        ROUND(( SUM(TotAllocAmtUSD)
                                / COUNT(INCASAccumulationSequence) )
                              / COUNT(INCASAccumulationSequence), 4) AS TotAllocAmtUSD ,
                        ROUND(( SUM(SettXDiffUSD)
                                / COUNT(INCASAccumulationSequence) )
                              / COUNT(INCASAccumulationSequence), 4) AS SettXDiffUSD ,
                        ROUND(( SUM(WriteOffOrig)
                                / COUNT(INCASAccumulationSequence) )
                              / COUNT(INCASAccumulationSequence), 4) AS WriteOffOrig ,
                        ROUND(( SUM(WriteOffUSD)
                                / COUNT(INCASAccumulationSequence) )
                              / COUNT(INCASAccumulationSequence), 4) AS WriteOffUSD ,
                        ROUND(( SUM(WriteOffSett)
                                / COUNT(INCASAccumulationSequence) )
                              / COUNT(INCASAccumulationSequence), 4) AS WriteOffSett ,
                        COUNT(INCASAccumulationSequence) AS Count_AccumulationSequence
                FROM    EDW_STAGING.dbo.STG_TDS_interTransactionBaseFix
                GROUP BY AuditNumber;



-- updates account measures so no doubling occcurs
        UPDATE  EDW_Staging.dbo.STG_TDS_interTransactionBaseFix
        SET     ClosedAmtOrig = amts.ClosedAmtOrig ,
                ClosedAmtAcct = amts.ClosedAmtAcct ,
                TotAllocAmtOrig = amts.TotAllocAmtOrig ,
                TotAllocAmtUSD = amts.TotAllocAmtUSD ,
                SettXDiffUSD = amts.SettXDiffUSD ,
                WriteOffOrig = amts.WriteOffOrig ,
                WriteOffUSD = amts.WriteOffUSD ,
                WriteOffSett = amts.WriteOffSett
        FROM    EDW_Staging.dbo.STG_TDS_interTransactionBaseFix trxbase
                INNER JOIN EDW_Staging.dbo.STG_TDS_interTransactionBaseAllocationAmountsFix amts ON trxbase.AuditNumber = amts.AuditNumber

-- 
-- Step 1a
        UPDATE  EDW_STAGING.dbo.STG_TDS_interTransactionBaseFix
        SET     Participant_Code = 'RENA0001' ,
                Participant_ShareOfWhole = '100'
        WHERE   RIMasterNumber = '500000'
                AND RIMasterSequence = '001'
                AND RISectionSequence = '03'

        UPDATE  EDW_STAGING.dbo.STG_TDS_interTransactionBaseFix
        SET     Participant_Code = 'EVER0002' ,
                Participant_ShareOfWhole = '100'
        WHERE   RIMasterNumber = '503623'
                AND RIMasterSequence = '001'
                AND RISectionSequence = '03'

-- FIX Participant Code
-- 2007-03-27
-- Build table
        IF EXISTS ( SELECT  *
                    FROM    EDW_STAGING.dbo.sysobjects
                    WHERE   name = 'MAP_PARTICIPANT_NAME_FIXUS' ) 
            DROP TABLE edw_staging.dbo.MAP_PARTICIPANT_NAME_FIXUS;


        SELECT  ZSE3.E3E0CD AS StatsHeaderSeq ,
                ZSE3.E3E2CD AS StatsSecSeq ,
                ZSE3.E3E3CD AS StatsAmtSeq ,
                ZSE3.E3E6CD AS StatsPostingSeq ,
                MIN(ZNNU.NUNACD) AS PartCode ,
                ZUMA.MAMANU AS MasterNumber ,
                ZUMA.MAMASE AS MasterSequence ,
                ZIIH.IHMPNB
        INTO    edw_staging.dbo.MAP_PARTICIPANT_NAME_FIXUS
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA
                RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZIIHDF00_AccountLegacyTranslation ZIIH
                INNER JOIN SRC_GENIUS_DB.dbo.ZNNUDF00_NameUsage ZNNU ON ZIIH.IACOCD = ZNNU.NUCOCD
                                                              AND ZIIH.IALECD = ZNNU.NULECD
                                                              AND ZIIH.IAACID = ZNNU.NUACID
                                                              AND ZIIH.IASBCD = ZNNU.NUSBCD
                RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting ZSE5 ON ZIIH.IHMPNB = ZSE5.E5MPNB
                RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount ZSE3 ON ZSE5.E5E0CD = ZSE3.E3E0CD
                                                              AND ZSE5.E5E6CD = ZSE3.E3E6CD ON ZUMA.MAPORF = ZSE5.E5TAQR
        WHERE   ( ZSE3.E3SPPN = '' )
                AND ( ZSE3.E3E4CD > '0' )
                AND ( ZNNU.NUNUCD IN ( 'ARI', 'DDR', 'DRE', 'LDR', 'LRE',
                                       'NRI', 'RET', 'RI', 'RIB' ) )
        GROUP BY ZSE3.E3E0CD ,
                ZSE3.E3E2CD ,
                ZSE3.E3E3CD ,
                ZSE3.E3E6CD ,
                ZUMA.MAMANU ,
                ZUMA.MAMASE ,
                ZIIH.IHMPNB

-- Run Fix
        UPDATE  edw_staging.dbo.STG_TDS_interTransactionBaseFix
        SET     Participant_Code = map_part_fix_name.PartCode ,
                Participant_ShareOfWhole = '100'
        FROM    edw_staging.dbo.STG_TDS_interTransactionBaseFix tds
                LEFT OUTER JOIN edw_staging.dbo.MAP_PARTICIPANT_NAME_FIX map_part_fix_name ON tds.StatsHeaderSeq = map_part_fix_name.StatsHeaderSeq
                                                              AND tds.StatsPostingSeq = map_part_fix_name.StatsPostingSeq
                                                              AND tds.StatsSecSeq = map_part_fix_name.StatsSecSeq
                                                              AND tds.StatsAmtSeq = map_part_fix_name.StatsAmtSeq
        WHERE   ( tds.RIMasterNumber IS NOT NULL )
                AND ( tds.Participant_Code = '' )
                AND ( map_part_fix_name.PartCode IS NOT NULL )



--Step 2

        IF EXISTS ( SELECT  *
                    FROM    EDW_STAGING.dbo.sysobjects
                    WHERE   name = 'STG_TDS_interParticipantFix' ) 
            DROP TABLE EDW_STAGING.dbo.STG_TDS_interParticipantFix;


        SELECT  ZUGS.GSGSGN AS ParticipationGroupNumber ,
                ZUGS.GSMANU AS MasterNumber ,
                ZUGS.GSMASE AS MasterSequence ,
                ZUGP.GPGPMT AS MajorParticipationType ,
                ZUGP.GPGPSQ AS ParticipationGroupSequence ,
                LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZUGP.GPGPSD),
                                                 2, 7))), 4), 2) + '/'
                + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZUGP.GPGPSD),
                                              2, 7))), 2) + '/20'
                + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZUGP.GPGPSD),
                                             2, 7))), 2) AS ParticipationGroup_StartDate ,
                LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZUGP.GPGPED),
                                                 2, 7))), 4), 2) + '/'
                + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZUGP.GPGPED),
                                              2, 7))), 2) + '/20'
                + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZUGP.GPGPED),
                                             2, 7))), 2) AS ParticipationGroup_EndDate ,
                ZUSP.SPSPPN AS ParticipantNameCode ,
                CASE WHEN ZUGP.GPGPMT = 1 THEN 'Major'
                     WHEN ZUGP.GPGPMT = 2 THEN 'Minor'
                     ELSE EDW_Staging.dbo.ISNullOrBlank(ZUGP.GPGPMT, '-9999')
                END AS MinorParticipationType ,
                ZUSP.SPSPSL AS SignedLinePercent ,
                ZUSP.SPSPSP AS ShareOfWholePercent ,
                ZUSP.SPSPSQ AS ParticipationSequence
        INTO    EDW_STAGING.dbo.STG_TDS_interParticipantFix
        FROM    SRC_GENIUS_DB.dbo.ZUGPDF00_ParticipationGroupVers ZUGP
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSPDF00_Participation ZUSP ON ZUGP.GPGSGN = ZUSP.SPGSGN
                                                              AND ZUGP.GPGPMT = ZUSP.SPGPMT
                                                              AND ZUGP.GPGPSQ = ZUSP.SPGPSQ
                RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZUGSDF00_ParticipationGroup ZUGS ON ZUGP.GPGSGN = ZUGS.GSGSGN;

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Step 3
        IF EXISTS ( SELECT  *
                    FROM    EDW_STAGING.dbo.sysobjects
                    WHERE   name = 'STG_TDS_interCededPremiumPercentageTotalFix' ) 
            DROP TABLE EDW_STAGING.dbo.STG_TDS_interCededPremiumPercentageTotalFix;


        SELECT  MasterNumber ,
                MasterSequence ,
                SectionSequence ,
                Layer_CD ,
                SectionDetailSequence ,
                CoverageSequence ,
                StatsHeaderSeq ,
                SUM(CONVERT(DECIMAL, TransactionAmount_USD)) AS TotalCededPremium
        INTO    EDW_STAGING.dbo.STG_TDS_interCededPremiumPercentageTotalFix
        FROM    EDW_STAGING.dbo.STG_TDS_interTransactionBaseFix
        WHERE   ( GrossRIFlag = N'0' )
                AND ( JournalTypeCode = N'3' )
        GROUP BY MasterNumber ,
                MasterSequence ,
                SectionSequence ,
                Layer_CD ,
                SectionDetailSequence ,
                CoverageSequence ,
                StatsHeaderSeq
        HAVING  ( SUM(CONVERT(DECIMAL, TransactionAmount_USD)) <> 0 );

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------
--Step 4

        IF EXISTS ( SELECT  *
                    FROM    EDW_STAGING.dbo.sysobjects
                    WHERE   name = 'STG_TDS_interTransactionBaseFinalFix' ) 
            DROP TABLE EDW_Staging.dbo.STG_TDS_interTransactionBaseFinalFix;


        SELECT  trx.MasterNumber ,
                trx.MasterSequence ,
                trx.EndorsementNumber ,
                trx.SectionSequence ,
                trx.Layer_CD ,
                trx.SectionDetailSequence ,
                trx.SectionDetailEndorsementNumber ,
                trx.CoverageSequence ,
                trx.CoverageEndorsementNumber ,
                trx.StatsHeaderSeq ,
                trx.StatsPostingSeq ,
                trx.TransactionTypeCode ,
                trx.JournalTypeCode ,
                trx.GrossRIFlag ,
                trx.TransactionOriginFlag ,
                trx.INCASAmountCode ,
                trx.INCASPremiumFlag ,
                trx.INCASAccumulationSequence ,
                trx.Participant_Code ,
                trx.Participant_ShareOfWhole ,
                trx.TransactionAmount_Orig ,
                trx.TransactionAmount_USD ,
                trx.GGNStatsRISequence ,
                trx.RIMasterNumber ,
                trx.RIMasterSequence ,
                trx.RISectionSequence ,
                trx.RIInternalMasterType ,
                trx.RILevelFlag ,
                trx.TransactionDate ,
                trx.EntryDate ,
                trx.EntryTime ,
                trx.AccountingDate ,
                trx.ReportingDate , 
	--trx.EndorsementStartDate, 
	--trx.EndorsementStartTime, 
                EDW_Staging.dbo.ISNullOrBlank(tpart.MinorParticipationType,
                                              '-9999') AS ParticipationType ,
                trx.OriginalCurrencyCode ,
                trx.ExchangeRate ,
                trx.AuditNumber ,
                trx.AccountedFromDate ,
                trx.AccountedToDate ,
                trx.AccountingPeriod ,
                trx.GeniusTransactionDate ,
                CONVERT(DATETIME, '') AS EarningsStart ,
                CONVERT(DATETIME, '') AS EarningsEnd ,
                CASE WHEN ( GrossRIFlag = '0'
                            AND JournalTypeCode = '3'
                          )
                     THEN ISNULL(( trx.TransactionAmount_USD
                                   / cedPremTotal.TotalCededPremium ), 0)
                     ELSE 0
                END AS CededPremiumPercentage ,
                CASE WHEN CONVERT(DATETIME, trx.AccountedFromDate) > CONVERT(DATETIME, trx.AccountedToDate)
                     THEN trx.AccountedFromDate
                     ELSE trx.AccountedToDate
                END AS AdjAcctFromDate ,
                EDW_Staging.dbo.ISNullOrBlank(DATEDIFF(dd,
                                                       CONVERT(DATETIME, trx.AccountedFromDate),
                                                       CONVERT(DATETIME, trx.AccountedToDate)),
                                              0) AS TotalEarningDays ,
                trx.StatsLedgerSequence AS StatsLedgerSeq ,
                trx.PayeeCode AS PayeeCode ,
                trx.ClaimMasterCode ,
                trx.ClaimSectionCode ,
                trx.StatsSecSeq ,
                trx.StatsAmtSeq ,
                trx.OrigBrkrCode ,
                CASE WHEN GrossRIFlag = 0
                          AND IncasPremiumFlag = 'Y'
                     THEN CONVERT(MONEY, TransactionAmount_USD)
                     ELSE 0
                END AS AcctCededPremUSD ,
                CASE WHEN GrossRIFlag = 0
                          AND IncasPremiumFlag = 'Y'
                     THEN CONVERT(MONEY, TransactionAmount_Orig)
                     ELSE 0
                END AS AcctCededPremOrig ,
                trx.TransactionBranchCode ,
                trx.TransactionBrokerCode ,
                trx.TransactionInsurerCode ,
                trx.TransactionAssuredCode ,
                trx.NarrativeGroupCode ,
	-- Accounts Measures
                trx.TransDesc ,
                trx.TransactionRef1 ,
                trx.TransactionRef2 ,
                trx.ClosedAmtOrig ,
                trx.ClosedAmtAcct ,
                trx.TotAllocAmtOrig ,
                trx.TotAllocAmtUSD ,
                trx.SettXDiffUSD ,
                trx.WriteOffOrig ,
                trx.WriteOffUSD ,
                trx.WriteOffSett ,
                trx.WriteOffSettCurr ,
                trx.SettlementDueDate ,
                trx.AllocationStatus ,
                CASE WHEN ABS(ClosedAmtOrig - TotAllocAmtOrig - WriteOffOrig) < 0.05
                     THEN 0
                     ELSE ROUND(ClosedAmtOrig - TotAllocAmtOrig - WriteOffOrig,
                                2)
                END AS TotUnallocAmtOrig ,
                CASE WHEN ABS(ClosedAmtAcct - TotAllocAmtUSD - WriteOffUSD
                              - SettXDiffUSD) < 0.05 THEN 0
                     ELSE ROUND(ClosedAmtAcct - TotAllocAmtUSD - WriteOffUSD
                                - SettXDiffUSD, 2)
                END AS TotUnallocAmtUSD ,
                trx.PreAllocationGroup ,
-- LOB Code
                trx.LineOfBusinessCode ,
                trx.LineOfBusiness ,
-- transaction ASLOB
                trx.TransactionASLOB
        INTO    EDW_Staging.dbo.STG_TDS_interTransactionBaseFinalFix
        FROM    EDW_Staging.dbo.STG_TDS_interTransactionBaseFix trx
                LEFT OUTER JOIN EDW_Staging.dbo.STG_TDS_interCededPremiumPercentageTotalFix cedPremTotal ON trx.MasterNumber = cedPremTotal.MasterNumber
                                                              AND trx.MasterSequence = cedPremTotal.MasterSequence
                                                              AND trx.SectionSequence = cedPremTotal.SectionSequence
                                                              AND trx.Layer_CD = cedPremTotal.Layer_CD
                                                              AND trx.SectionDetailSequence = cedPremTotal.SectionDetailSequence
                                                              AND trx.CoverageSequence = cedPremTotal.CoverageSequence
                                                              AND trx.StatsHeaderSeq = cedPremTotal.StatsHeaderSeq
                LEFT OUTER JOIN EDW_Staging.dbo.STG_TDS_interParticipantFix tpart ON trx.RIMasterNumber = tpart.MasterNumber
                                                              AND trx.RIMasterSequence = tpart.MasterSequence
                                                              AND trx.Participant_Code = tpart.ParticipantNameCode 
	--AND CONVERT(datetime, trx.EntryDate) >= CONVERT(datetime, tpart.ParticipationGroup_StartDate) 
	--AND CONVERT(datetime, trx.EntryDate) <= CONVERT(datetime, tpart.ParticipationGroup_EndDate) 
                     
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- STEP 5

-- policy count should be 26k +
-- select count(0) from edw_staging.dbo.stg_cbe_policy

        UPDATE  EDW_Staging.dbo.STG_TDS_interTransactionBaseFinalFix
        SET     EarningsStart = CASE WHEN ( Policy.PolicyStatus = 'CA'
                                            AND PolicyEndorse.LastUpdatedDate >= Policy.ExpiryDate
                                          )
                                          AND ( PolicyEndorse.LastUpdatedDate <= Trx.AccountedToDate )
                                          AND ( Trx.AccountedToDate <= Trx.AccountedFromDate )
                                     THEN PolicyEndorse.LastUpdatedDate
                                     WHEN ( Policy.PolicyStatus = 'CA'
                                            AND PolicyEndorse.LastUpdatedDate >= Policy.ExpiryDate
                                          )
                                          AND ( PolicyEndorse.LastUpdatedDate <= Trx.AccountedFromDate )
                                          AND ( Trx.AccountedFromDate <= Trx.AccountedToDate )
                                     THEN PolicyEndorse.LastUpdatedDate
                                     WHEN ( Policy.PolicyStatus = 'CA'
                                            AND PolicyEndorse.LastUpdatedDate >= Policy.ExpiryDate
                                          )
                                          AND ( Trx.AccountedFromDate <= Trx.AccountedToDate )
                                          AND ( Trx.AccountedToDate <= PolicyEndorse.LastUpdatedDate )
                                     THEN Trx.AccountedFromDate
                                     WHEN ( Policy.PolicyStatus = 'CA'
                                            AND PolicyEndorse.LastUpdatedDate >= Policy.ExpiryDate
                                          )
                                          AND ( Trx.AccountedFromDate <= PolicyEndorse.LastUpdatedDate )
                                          AND ( PolicyEndorse.LastUpdatedDate <= Trx.AccountedToDate )
                                     THEN Trx.AccountedFromDate
                                     WHEN ( Policy.PolicyStatus = 'CA'
                                            AND PolicyEndorse.LastUpdatedDate >= Policy.ExpiryDate
                                          )
                                          AND ( Trx.AccountedToDate <= Trx.AccountedFromDate )
                                          AND ( Trx.AccountedFromDate <= PolicyEndorse.LastUpdatedDate )
                                     THEN Trx.AccountedToDate
                                     WHEN ( Policy.PolicyStatus = 'CA'
                                            AND PolicyEndorse.LastUpdatedDate >= Policy.ExpiryDate
                                          )
                                          AND ( Trx.AccountedToDate <= PolicyEndorse.LastUpdatedDate )
                                          AND ( PolicyEndorse.LastUpdatedDate <= Trx.AccountedFromDate )
                                     THEN Trx.AccountedToDate
                                     ELSE CASE WHEN ( Policy.ExpiryDate <= Trx.AccountedToDate )
                                                    AND ( Trx.AccountedToDate <= Trx.AccountedFromDate )
                                               THEN Policy.ExpiryDate
                                               WHEN ( Policy.ExpiryDate <= Trx.AccountedFromDate )
                                                    AND ( Trx.AccountedFromDate <= Trx.AccountedToDate )
                                               THEN Policy.ExpiryDate
                                               WHEN ( Trx.AccountedFromDate <= Trx.AccountedToDate )
                                                    AND ( Trx.AccountedToDate <= Policy.ExpiryDate )
                                               THEN Trx.AccountedFromDate
                                               WHEN ( Trx.AccountedFromDate <= Policy.ExpiryDate )
                                                    AND ( Policy.ExpiryDate <= Trx.AccountedToDate )
                                               THEN Trx.AccountedFromDate
                                               WHEN ( Trx.AccountedToDate <= Trx.AccountedFromDate )
                                                    AND ( Trx.AccountedFromDate <= Policy.ExpiryDate )
                                               THEN Trx.AccountedToDate
                                               WHEN ( Trx.AccountedToDate <= Policy.ExpiryDate )
                                                    AND ( Policy.ExpiryDate <= Trx.AccountedFromDate )
                                               THEN Trx.AccountedToDate
                                               ELSE Trx.AccountedFromDate
                                          END
                                END , -- EarningsStart
                EarningsEnd = CASE WHEN ( Policy.PolicyStatus = 'CA'
                                          AND PolicyEndorse.LastUpdatedDate >= Policy.ExpiryDate
                                        )
                                        AND ( PolicyEndorse.LastUpdatedDate <= Trx.AccountedToDate )
                                        AND ( Trx.AccountedToDate <= Trx.AccountedFromDate )
                                   THEN PolicyEndorse.LastUpdatedDate
                                   WHEN ( Policy.PolicyStatus = 'CA'
                                          AND PolicyEndorse.LastUpdatedDate >= Policy.ExpiryDate
                                        )
                                        AND ( PolicyEndorse.LastUpdatedDate <= Trx.AccountedFromDate )
                                        AND ( Trx.AccountedFromDate <= Trx.AccountedToDate )
                                   THEN PolicyEndorse.LastUpdatedDate
                                   WHEN ( Policy.PolicyStatus = 'CA'
                                          AND PolicyEndorse.LastUpdatedDate >= Policy.ExpiryDate
                                        )
                                        AND ( Trx.AccountedFromDate <= Trx.AccountedToDate )
                                        AND ( Trx.AccountedToDate <= PolicyEndorse.LastUpdatedDate )
                                   THEN Trx.AccountedToDate
                                   WHEN ( Policy.PolicyStatus = 'CA'
                                          AND PolicyEndorse.LastUpdatedDate >= Policy.ExpiryDate
                                        )
                                        AND ( Trx.AccountedFromDate <= PolicyEndorse.LastUpdatedDate )
                                        AND ( PolicyEndorse.LastUpdatedDate <= Trx.AccountedToDate )
                                   THEN PolicyEndorse.LastUpdatedDate
                                   WHEN ( Policy.PolicyStatus = 'CA'
                                          AND PolicyEndorse.LastUpdatedDate >= Policy.ExpiryDate
                                        )
                                        AND ( Trx.AccountedToDate <= Trx.AccountedFromDate )
                                        AND ( Trx.AccountedFromDate <= PolicyEndorse.LastUpdatedDate )
                                   THEN Trx.AccountedToDate
                                   WHEN ( Policy.PolicyStatus = 'CA'
                                          AND PolicyEndorse.LastUpdatedDate >= Policy.ExpiryDate
                                        )
                                        AND ( Trx.AccountedToDate <= PolicyEndorse.LastUpdatedDate )
                                        AND ( PolicyEndorse.LastUpdatedDate <= Trx.AccountedFromDate )
                                   THEN Trx.AccountedToDate
                                   ELSE CASE WHEN ( Policy.ExpiryDate <= Trx.AccountedToDate )
                                                  AND ( Trx.AccountedToDate <= Trx.AccountedFromDate )
                                             THEN Policy.ExpiryDate
                                             WHEN ( Policy.ExpiryDate <= Trx.AccountedFromDate )
                                                  AND ( Trx.AccountedFromDate <= Trx.AccountedToDate )
                                             THEN Policy.ExpiryDate
                                             WHEN ( Trx.AccountedFromDate <= Trx.AccountedToDate )
                                                  AND ( Trx.AccountedToDate <= Policy.ExpiryDate )
                                             THEN Trx.AccountedToDate
                                             WHEN ( Trx.AccountedFromDate <= Policy.ExpiryDate )
                                                  AND ( Policy.ExpiryDate <= Trx.AccountedToDate )
                                             THEN Policy.ExpiryDate
                                             WHEN ( Trx.AccountedToDate <= Trx.AccountedFromDate )
                                                  AND ( Trx.AccountedFromDate <= Policy.ExpiryDate )
                                             THEN Trx.AccountedToDate
                                             WHEN ( Trx.AccountedToDate <= Policy.ExpiryDate )
                                                  AND ( Policy.ExpiryDate <= Trx.AccountedFromDate )
                                             THEN Trx.AccountedToDate
                                             ELSE Trx.AccountedToDate
                                        END
                              END -- as EarningsEnd -- EarningsEnd
        FROM    EDW_Staging.dbo.MAP_POLICY_ZUMA Policy
                INNER JOIN EDW_Staging.dbo.STG_TDS_interTransactionBaseFinalFix Trx ON Policy.MasterNumber
                                                              + Policy.MasterSequence = Trx.MasterNumber
                                                              + Trx.MasterSequence
                INNER JOIN EDW_Staging.dbo.STG_CBE_Policy PolicyEndorse ON Policy.PolicyNumber = PolicyEndorse.PolicyReferenceID
                                                              AND Policy.EndorsementNumber = PolicyEndorse.PolicyEndorsementNumber
			                    

                      
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- STEP 6
        IF EXISTS ( SELECT  *
                    FROM    EDW_STAGING.dbo.sysobjects
                    WHERE   name = 'STG_TDS_FinancialsFix' ) 
            DROP TABLE EDW_Staging.dbo.STG_TDS_FinancialsFix;


        SELECT     DISTINCT
                CASE WHEN Layer_CD <> '*BK'
                     THEN RTRIM(CONVERT(VARCHAR(17), MasterNumber
                                + MasterSequence + SectionSequence + LAYER_CD
                                + SectionDetailSequence + CoverageSequence))
                     ELSE RTRIM(CONVERT(VARCHAR(17), MasterNumber
                                + MasterSequence + SectionSequence
                                + SectionDetailSequence + CoverageSequence))
                END AS PolicyCoverageCode ,
                CASE WHEN RIMasterNumber IS NULL THEN '-9999'
                     ELSE RTRIM(CONVERT(VARCHAR(17), RIMasterNumber
                                + RIMasterSequence + RISectionSequence
                                + '001001'))
                END AS RIPolicyCoverageCode , 
-- policysectiondetailcode
                CASE WHEN Layer_CD <> '*BK'
                     THEN RTRIM(CONVERT(VARCHAR(17), MasterNumber
                                + MasterSequence + SectionSequence + LAYER_CD
                                + SectionDetailSequence))
                     ELSE RTRIM(CONVERT(VARCHAR(17), MasterNumber
                                + MasterSequence + SectionSequence
                                + SectionDetailSequence))
                END AS PolicySectionDetailCode ,
                CASE WHEN RIMasterNumber IS NULL THEN '-9999'
                     ELSE RTRIM(CONVERT(VARCHAR(17), RIMasterNumber
                                + RIMasterSequence + RISectionSequence + '001'))
                END AS RIPolicySectionDetailCode ,
                CASE WHEN EntryDate IS NULL THEN '-9999'
                     ELSE EntryDate + ' ' + '00:00:00'
                END AS Time_TransactionDate ,
                RIGHT(AccountingDate, 4) + 'M' + LEFT(AccountingDate, 2) + 'D'
                + SUBSTRING(AccountingDate, 4, 2) AS Time_AccountingDate ,
                CASE WHEN ReportingDate IS NULL THEN '1900M01D01'
                     ELSE RIGHT(ReportingDate, 4) + 'M' + LEFT(ReportingDate,
                                                              2) + 'D'
                          + SUBSTRING(ReportingDate, 4, 2)
                END AS Time_ReportingDate ,
                RIGHT(EntryDate, 4) + 'M' + LEFT(EntryDate, 2) + 'D'
                + SUBSTRING(EntryDate, 4, 2) AS Time_EntryDate ,
                CASE WHEN AccountedFromDate IS NULL THEN '1900M01D01'
                     ELSE RIGHT(AccountedFromDate, 4) + 'M'
                          + LEFT(AccountedFromDate, 2) + 'D'
                          + SUBSTRING(AccountedFromDate, 4, 2)
                END AS Time_AccountedFromDate ,
                CASE WHEN accountedtodate IS NULL THEN '1900M01D01'
                     ELSE RIGHT(AccountedToDate, 4) + 'M'
                          + LEFT(AccountedToDate, 2) + 'D'
                          + SUBSTRING(AccountedToDate, 4, 2)
                END AS Time_AccountedToDate ,
                RIGHT(AccountingPeriod, 4) + 'M' + LEFT(AccountingPeriod, 2) AS Time_AccountingPeriod ,
                RIGHT(GeniusTransactionDate, 4) + 'M'
                + LEFT(GeniusTransactionDate, 2) + 'D'
                + SUBSTRING(GeniusTransactionDate, 4, 2) AS Time_GeniusTransactionDate ,
                CASE WHEN ParticipationType = 'MAJOR' THEN Participant_Code
                     ELSE '-9999'
                END AS Participant_MajorParticipantCode ,
                CASE WHEN ParticipationType = 'MINOR' THEN Participant_Code
                     ELSE '-9999'
                END AS Participant_MinorParticipantCode ,
                EDW_Staging.dbo.IsNullOrBlank(JournalTypeCode, '-9999') AS JournalTypeCode ,
                EDW_Staging.dbo.IsNullOrBlank(TransactionTypeCode, '-9999') AS TransactionTypeCode ,
                EDW_Staging.dbo.IsNullOrBlank(INCASAmountCode, '-9999') AS RevenueCode ,
                EDW_Staging.dbo.IsNullOrBlank(OriginalCurrencyCode, '-9999') AS OrigCurrencyCode ,
                EDW_Staging.dbo.IsNullOrBlank(GrossRIFlag, '-9999') AS GrossRICode ,
                EDW_Staging.dbo.IsNullOrBlank(INCASPremiumFlag, '-9999') AS PremiumFlag ,
                EDW_Staging.dbo.IsNullOrBlank(INCASAccumulationSequence,
                                              '-9999') AS AccumulationSequence ,
                ISNULL(TransactionAmount_Orig, '0') AS TransactionAmount ,
                ISNULL(TransactionAmount_USD, '0') AS TransactionAmountUSD ,
                ExchangeRate AS ExchangeRate ,
                AuditNumber AS AuditNumber ,
                CededPremiumPercentage AS CededPremiumPercentage ,
                StatsLedgerSeq ,
                REPLICATE('0', 2 - LEN(DATEPART(mm, EarningsStart)))
                + CONVERT(VARCHAR(2), DATEPART(mm, EarningsStart)) + '/'
                + REPLICATE('0', 2 - LEN(DATEPART(dd, EarningsStart)))
                + CONVERT(VARCHAR(2), DATEPART(dd, earningsstart)) + '/'
                + CONVERT(VARCHAR(4), DATEPART(yy, earningsstart))
                + ' 00:00:00' AS EarningsStart ,
                REPLICATE('0', 2 - LEN(DATEPART(mm, EarningsEnd)))
                + CONVERT(VARCHAR(2), DATEPART(mm, EarningsEnd)) + '/'
                + REPLICATE('0', 2 - LEN(DATEPART(dd, EarningsEnd)))
                + CONVERT(VARCHAR(2), DATEPART(dd, EarningsEnd)) + '/'
                + CONVERT(VARCHAR(4), DATEPART(yy, earningsend)) + ' 00:00:00' AS EarningsEnd ,
                TotalEarningDays ,
                Participant_ShareOfWhole ,
                StatsHeaderSeq ,
                EDW_Staging.dbo.IsNullOrBlank(PayeeCode, '-9999') AS PayeeCode ,
                EDW_Staging.dbo.IsNullOrBlank(( CONVERT(VARCHAR(15), ClaimMasterCode)
                                                + CONVERT(VARCHAR(5), ClaimSectionCode) ),
                                              '-9999') AS ClaimsSectionCode ,
                StatsSecSeq ,
                StatsAmtSeq ,
                StatsPostingSeq ,
                EDW_Staging.dbo.IsNullOrBlank(OrigBrkrCode, '-9999') AS OrigBrkrCode ,
                EDW_Staging.dbo.IsNullOrBlank(TransactionBranchCode, '-9999') AS TransactionBranchCode ,
                EDW_Staging.dbo.IsNullOrBlank(TransactionBrokerCode, '-9999') AS TransactionBrokerCode ,
                EDW_Staging.dbo.IsNullOrBlank(TransactionInsurerCode, '-9999') AS TransactionInsurerCode ,
                EDW_Staging.dbo.IsNullOrBlank(TransactionAssuredCode, '-9999') AS TransactionAssuredCode ,
                CASE RTRIM(NarrativeGroupCode)
                  WHEN '0' THEN '-9999'
                  ELSE RTRIM(NarrativeGroupCode)
                END AS NarrativeGroupCode ,
	
	-- Accounts Measures
                TransDesc ,
                TransactionRef1 ,
                TransactionRef2 ,
                ISNULL(ClosedAmtOrig, '0') AS ClosedAmtOrig ,
                ISNULL(ClosedAmtAcct, '0') AS ClosedAmtAcct ,
                ISNULL(TotAllocAmtOrig, '0') AS TotAllocAmtOrig ,
                ISNULL(TotAllocAmtUSD, '0') AS TotAllocAmtUSD ,
                ISNULL(SettXDiffUSD, '0') AS SettXDiffUSD ,
                ISNULL(WriteOffOrig, '0') AS WriteOffOrig ,
                ISNULL(WriteOffUSD, '0') AS WriteOffUSD ,
                ISNULL(WriteOffSett, '0') AS WriteOffSett ,
                EDW_Staging.dbo.ISNullOrBlank(WriteOffSettCurr, '-9999') AS WriteOffSettCurr ,
                SettlementDueDate AS SettlementDueDate ,
                EDW_Staging.dbo.ISNullOrBlank(AllocationStatus, '-9999') AS AllocationStatus ,
                ISNULL(TotUnallocAmtOrig, '0') AS TotUnallocAmtOrig ,
                ISNULL(TotUnallocAmtUSD, '0') AS TotUnallocAmtUSD ,
                EDW_Staging.dbo.ISNullOrBlank(PreAllocationGroup, '-9999') AS PreAllocationGroup ,
-- LOB Code 
                EDW_Staging.dbo.ISNullOrBlank(LineOfBusinessCode, '-9999') AS LineOfBusinessCode ,
                EDW_Staging.dbo.ISNullOrBlank(LineOfBusiness, '-9999') AS LineOfBusiness ,
-- TransactionASLOB
                EDW_Staging.dbo.ISNullOrBlank(TransactionASLOB, '-9999') AS TransactionASLOB ,
                CAST(0 AS DECIMAL(18, 8)) AS ICP ,
                CAST('Uncoded' AS VARCHAR(20)) AS ICPFlag ,
                CAST(NULL AS VARCHAR(7)) AS Time_AdjustedAccountingPeriod -- add here, removed ALTER TABLE below
        INTO    EDW_Staging.dbo.STG_TDS_FinancialsFix
        FROM    EDW_Staging.dbo.STG_TDS_interTransactionBaseFinalFix
        WHERE   MasterNumber IS NOT NULL
                AND ( GrossRIFlag <> '0'
                      AND AccountingDate < '1/1/2013'
                    )
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------                      


-- UPDATE PARTICIPANTS
        UPDATE  EDW_Staging.dbo.STG_TDS_FinancialsFix
        SET     Participant_MinorParticipantCode = 'RENA0001'
        WHERE   ( RIPolicyCoverageCode = '50000000103001001' )


        UPDATE  EDW_Staging.dbo.STG_TDS_FinancialsFix
        SET     Participant_MinorParticipantCode = 'EVER0002'
        WHERE   ( RIPolicyCoverageCode = '50362300103001001' )

-- Fix early policies
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     PolicySectionDetailCode = '00009800199'
        WHERE   PolicySectionDetailCode = '00009800104001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     PolicySectionDetailCode = '00009800199'
        WHERE   PolicySectionDetailCode = '00009800104002';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     PolicySectionDetailCode = '00031100199'
        WHERE   PolicySectionDetailCode = '00031100103001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     PolicySectionDetailCode = '00037300199'
        WHERE   PolicySectionDetailCode = '00037300105001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     PolicySectionDetailCode = '00037300199'
        WHERE   PolicySectionDetailCode = '00037300105002';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     PolicySectionDetailCode = '00040300199'
        WHERE   PolicySectionDetailCode = '00040300102001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     PolicySectionDetailCode = '00040300199'
        WHERE   PolicySectionDetailCode = '00040300102002';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     PolicySectionDetailCode = '00040900603'
        WHERE   PolicySectionDetailCode = '00040900603001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     PolicySectionDetailCode = '00041000299'
        WHERE   PolicySectionDetailCode = '00041000203001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     PolicySectionDetailCode = '00064900299'
        WHERE   PolicySectionDetailCode = '00064900203001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     PolicySectionDetailCode = '00064900299'
        WHERE   PolicySectionDetailCode = '00064900203001002';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     PolicySectionDetailCode = '50488100403'
        WHERE   PolicySectionDetailCode = '50488100403002';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     PolicySectionDetailCode = '50844600199'
        WHERE   PolicySectionDetailCode = '50844600102001';
-- ceded policies below
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     RIPolicySectionDetailCode = '511292001'
        WHERE   RIPolicySectionDetailCode = '51129200103001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     RIPolicySectionDetailCode = '511293001'
        WHERE   RIPolicySectionDetailCode = '51129300103001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     RIPolicySectionDetailCode = '511964001'
        WHERE   RIPolicySectionDetailCode = '51196400103001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     RIPolicySectionDetailCode = '514352001'
        WHERE   RIPolicySectionDetailCode = '51435200103001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     RIPolicySectionDetailCode = '514353001'
        WHERE   RIPolicySectionDetailCode = '51435300103001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     RIPolicySectionDetailCode = '514667001'
        WHERE   RIPolicySectionDetailCode = '51466700103001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     RIPolicySectionDetailCode = '515252001'
        WHERE   RIPolicySectionDetailCode = '51525200103001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     RIPolicySectionDetailCode = '515255001'
        WHERE   RIPolicySectionDetailCode = '51525500103001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     RIPolicySectionDetailCode = '515276001'
        WHERE   RIPolicySectionDetailCode = '51527600103001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     RIPolicySectionDetailCode = '515279001'
        WHERE   RIPolicySectionDetailCode = '51527900103001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     RIPolicySectionDetailCode = '515282001'
        WHERE   RIPolicySectionDetailCode = '51528200103001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     RIPolicySectionDetailCode = '515285001'
        WHERE   RIPolicySectionDetailCode = '51528500103001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     RIPolicySectionDetailCode = '515503001'
        WHERE   RIPolicySectionDetailCode = '51550300103001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     RIPolicySectionDetailCode = '515633001'
        WHERE   RIPolicySectionDetailCode = '51563300103001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     RIPolicySectionDetailCode = '515881001'
        WHERE   RIPolicySectionDetailCode = '51588100103001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     RIPolicySectionDetailCode = '516002001'
        WHERE   RIPolicySectionDetailCode = '51600200103001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     RIPolicySectionDetailCode = '516681001'
        WHERE   RIPolicySectionDetailCode = '51668100103001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     RIPolicySectionDetailCode = '516890001'
        WHERE   RIPolicySectionDetailCode = '51689000103001';
        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     RIPolicySectionDetailCode = '517229001'
        WHERE   RIPolicySectionDetailCode = '51722900103001';

--INSERT INTO EDW_Staging.dbo.STG_TDS_FINANCIALSFix SELECT * FROM EDW_Staging.dbo.STG_TDS_FINANCIALSFix
--

        UPDATE  EDW_Staging.dbo.STG_TDS_FINANCIALSFix
        SET     Time_AccountedToDate = '2019M12D31'
        WHERE   CAST(LEFT(Time_AccountedToDate, 4) AS INT) > 2019 



-- Adjusted Accounting Period - Default set to Accounting Period on Load
--IF NOT exists (select * from EDW_Staging.dbo.syscolumns WHERE id=object_id('EDW_Staging.dbo.STG_TDS_FINANCIALSFix') and name='Time_AdjustedAccountingPeriod')
--ALTER TABLE EDW_Staging.dbo.STG_TDS_FINANCIALSFix 



        SET @vsSQL = '

UPDATE 
	EDW_Staging.dbo.STG_TDS_FINANCIALSFix
SET
	Time_AdjustedAccountingPeriod=Time_AccountingPeriod


UPDATE 
	EDW_Staging.dbo.STG_TDS_FINANCIALSFix
SET	
	Time_AdjustedAccountingPeriod=CAST(YEAR(Adj.AdjustedAccountingDate) AS CHAR(4)) + ''M'' + CASE WHEN MONTH(Adj.AdjustedAccountingDate)<10 THEN (''0'' + CAST(MONTH(Adj.AdjustedAccountingDate) AS CHAR(1))) ELSE CAST(MONTH(Adj.AdjustedAccountingDate) AS CHAR(2)) END
FROM
	EDW_Staging.dbo.STG_TDS_FINANCIALSFix FIN INNER JOIN
	EDW_Staging.dbo.STG_ADJUSTED_ACCOUNTING_PERIOD ADJ ON FIN.AuditNumber=CAST(ADJ.AuditNumber as VARCHAR(20))




UPDATE 
	EDW_STAGING.dbo.STG_TDS_FINANCIALSFix
SET
	ICP=	
		CASE
		   WHEN TransactionInsurerCode=''NUIC'' AND CAST(INCEPT__1 AS DATETIME)>''12/31/2006'' AND RISK_LOC_ST=''FL'' THEN 0.50
		   WHEN TransactionInsurerCode IN (''AWAU'',''NUIC'',''AWACUS'') AND PLCY_PROD_SECT_CD collate database_default IN (SELECT SectionCode FROM EDW_STAGING.dbo.stg_cbe_productgroup WHERE (SectionName like ''%Lexington%'') OR (ProductDepartmentName like ''%Lexington%'')) AND ASSMD_DIRECT_CD=''A'' AND (CAST(INCEPT__1 AS DATETIME) BETWEEN ''07/01/2004'' AND ''12/31/2004'') THEN 0
		   WHEN TransactionInsurerCode IN (''AWAR'') AND LOB_CD IN (''C1A'',''ENERGY'',''ENER'') AND CAST(INCEPT__1 AS DATETIME)  BETWEEN ''10/01/2004'' AND ''05/31/2006'' THEN 14.0000/34.0000
		   WHEN TransactionInsurerCode IN (''AWAR'') AND LOB_CD IN (''C1A'',''ENERGY'',''ENER'') AND CAST(INCEPT__1 AS DATETIME)  BETWEEN ''06/01/2006'' AND ''05/31/2007'' THEN 21.5000/41.5000
		   WHEN TransactionInsurerCode IN (''AWAR'') AND LOB_CD IN (''C1A'',''ENERGY'',''ENER'') AND CAST(INCEPT__1 AS DATETIME)  BETWEEN ''06/01/2007'' AND ''12/31/2007'' THEN .80
	  	   WHEN TransactionInsurerCode IN (''AWAR'') AND CAST(INCEPT__1 AS DATETIME) BETWEEN ''10/01/2004'' AND ''09/30/2005'' THEN 35.0000/55.0000
		   WHEN TransactionInsurerCode IN (''AWAR'') AND CAST(INCEPT__1 AS DATETIME)  BETWEEN ''10/01/2005'' AND ''03/31/2006'' THEN 45.0000/65.0000
		   WHEN TransactionInsurerCode IN (''AWAR'') AND CAST(INCEPT__1 AS DATETIME)  BETWEEN ''04/01/2006'' AND ''10/31/2006'' THEN 35.0000/55.0000
		   WHEN TransactionInsurerCode IN (''AWAR'') AND CAST(INCEPT__1 AS DATETIME)  < ''10/01/2004'' THEN 0.8500
		   WHEN TransactionInsurerCode IN (''AWAR'') AND CAST(INCEPT__1 AS DATETIME)  BETWEEN ''10/01/2004'' AND ''1/1/2008''  THEN 25.0000/45.0000
	 	   WHEN TransactionInsurerCode IN (''AWAU'',''NUIC'',''AWACUS'',''AWAE'') AND CAST(INCEPT__1 AS DATETIME)  < ''1/1/2008'' THEN 0.85
	 	   WHEN TransactionInsurerCode IN (''AWAE'',''AWAR'') AND CAST(INCEPT__1 AS DATETIME)  > ''12/31/2007'' THEN 0.85
	 	   WHEN TransactionInsurerCode IN (''AWAU'',''NUIC'',''AWACUS'') AND CAST(INCEPT__1 AS DATETIME)  > ''12/31/2007'' THEN 0.70
		   WHEN TransactionInsurerCode=''AWAC'' THEN 1.0
		END,
	ICPFLAG=
		CASE
		   WHEN CAST(INCEPT__1 AS DATETIME)>''12/31/2008'' THEN ''Gross''
		   ELSE ''Net''
		END 
FROM
	EDW_STAGING.dbo.STG_TDS_FINANCIALSFix STG_TDS_Financials LEFT OUTER JOIN
	EDW_PREPROD.dbo.ATT_PLCY_SECT_DET SD ON STG_TDS_Financials.PolicySectionDetailCode  collate database_default=SD.PLCY_SECT_DET_CD INNER JOIN
	EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON SD.BE_ID=MP.PLCY_SECT_DET AND SD.END_DATE=''12/31/9999''


UPDATE
	EDW_STAGING.dbo.STG_TDS_FINANCIALSFix
SET
	ICP=ICPValue
FROM
	EDW_STAGING.dbo.STG_TDS_FINANCIALSFix STG_TDS_Financials LEFT OUTER JOIN
	EDW_PREPROD.dbo.ATT_PLCY_SECT_DET SD ON STG_TDS_Financials.PolicySectionDetailCode  collate database_default=SD.PLCY_SECT_DET_CD INNER JOIN
	EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON SD.BE_ID=MP.PLCY_SECT_DET AND SD.END_DATE=''12/31/9999'' INNER JOIN 
	EDW_STAGING.dbo.STG_Policy_ICP_SpecialCases SC ON MP.PLCY_NBR=SC.PolicyReferenceID collate database_default

'

        EXEC (@vsSQL)


						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	


