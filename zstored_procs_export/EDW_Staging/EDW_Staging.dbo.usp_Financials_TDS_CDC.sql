-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_Financials_TDS_CDC


CREATE PROCEDURE dbo.usp_Financials_TDS_CDC
AS 

  /*****************************************************************************
            **   Name:   [dbo].[usp_Financials_TDS_CDC]
            **   Desc:     updates table
            **   Tables:   EDW_Staging.dbo.STG_TDS_Financials*
            **          EDW_STAGING.dbo.STG_TDS_interTransactionBase     
            **
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    9Jan2012    Suzanne Hirbour       Conversion from legacy .sql file
            **	18-Oct-16		Tom Quinn			Logic for FSL and TRR to be premiumflag=Y
            **
 ******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
                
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

 IF NOT EXISTS (
                  SELECT etl_controller_key 
                  FROM   ETL.dbo.etl_controller
                  WHERE   process_name = @vs_process_name
                  )
                  
BEGIN
              
        SET @vs_user_message = 'Error: Initial logging failed '
            + @vs_process_name  + '.  Process was halted.'
                            
            /*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

            /*Raise error to SQL Agent*/
        
            
            SET @vn_error_severity = 1;
            SET @vn_error_state = 10 ;
			RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
END

ELSE
BEGIN


			BEGIN TRY 

					BEGIN TRANSACTION 
                                
                                            


--Step1 


	TRUNCATE  TABLE EDW_STAGING.dbo.STG_TDS_interTransactionBase	
	TRUNCATE  TABLE EDW_Staging.dbo.STG_TDS_interTransactionBaseAllocationAmounts	
	TRUNCATE  TABLE edw_staging.dbo.MAP_PARTICIPANT_NAME_FIX	
	TRUNCATE  TABLE EDW_STAGING.dbo.STG_TDS_interParticipant
	TRUNCATE  TABLE EDW_STAGING.dbo.STG_TDS_interCededPremiumPercentageTotal
	TRUNCATE  TABLE EDW_Staging.dbo.STG_TDS_interTransactionBaseFinal
	TRUNCATE  TABLE EDW_Staging.dbo.STG_TDS_Financials





INSERT INTO [EDW_Staging].[dbo].[STG_TDS_interTransactionBase]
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
						, RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5SQTX), 2, 6))), 2) + '/20' + LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5SQTX), 2, 6))), 4), 2) --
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
						, ZSE2.E2C2CD -- LineOfBusinessCode
						, ZHC2.C2C2DS -- LineOfBusiness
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
			AND (LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5DJD1), 2, 6))), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5DJD1), 2, 6))), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZSE5.E5DJD1), 2, 6))), 2)
					 >= 
                          (SELECT     CONVERT(datetime,etlData)
                            FROM          EDW_STAGING.dbo._ETLControl
                            WHERE      etlKey = 'CDC_Date'))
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

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------


-- Bob Allen 3 x Healthcare Policies
update EDW_STAGING.dbo.STG_TDS_interTransactionBase
set TransactionASLOB = '171'
WHERE     MasterNumber + MasterSequence IN ('531507001', '531509001', '538988001')
--



Insert into EDW_Staging.dbo.STG_TDS_interTransactionBaseAllocationAmounts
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
					FROM         EDW_STAGING.dbo.STG_TDS_interTransactionBase
			GROUP BY AuditNumber


-- updates account measures so no doubling occcurs
UPDATE    EDW_Staging.dbo.STG_TDS_interTransactionBase
SET              
	ClosedAmtOrig = amts.ClosedAmtOrig
	, ClosedAmtAcct = amts.ClosedAmtAcct
	, TotAllocAmtOrig = amts.TotAllocAmtOrig
	, TotAllocAmtUSD = amts.TotAllocAmtUSD
	, SettXDiffUSD = amts.SettXDiffUSD
	, WriteOffOrig = amts.WriteOffOrig
	, WriteOffUSD = amts.WriteOffUSD
	, WriteOffSett = amts.WriteOffSett
FROM         EDW_Staging.dbo.STG_TDS_interTransactionBase trxbase 
				INNER JOIN  EDW_Staging.dbo.STG_TDS_interTransactionBaseAllocationAmounts amts 
					ON  trxbase.AuditNumber = amts.AuditNumber
-- 

-- Step 1a
UPDATE    EDW_STAGING.dbo.STG_TDS_interTransactionBase	
SET              Participant_Code = 'RENA0001'
				, Participant_ShareOfWhole = '100'
WHERE   RIMasterNumber = '500000'
		and RIMasterSequence='001' 
		and RISectionSequence='03'

UPDATE    EDW_STAGING.dbo.STG_TDS_interTransactionBase	
SET              Participant_Code = 'EVER0002'
				, Participant_ShareOfWhole = '100'
WHERE    RIMasterNumber = '503623'
		and RIMasterSequence='001' 
		and RISectionSequence='03'

-- FIX Participant Code
-- 2007-03-27
-- Build table

INSERT INTO [EDW_Staging].[dbo].[MAP_PARTICIPANT_NAME_FIX]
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
update edw_staging.dbo.STG_TDS_interTransactionBase
set Participant_Code = map_part_fix_name.PartCode
	,Participant_ShareOfWhole = '100'
FROM         edw_staging.dbo.STG_TDS_interTransactionBase tds 
				LEFT OUTER JOIN  edw_staging.dbo.MAP_PARTICIPANT_NAME_FIX map_part_fix_name 
					ON tds.StatsHeaderSeq = map_part_fix_name.StatsHeaderSeq 
						AND   tds.StatsPostingSeq = map_part_fix_name.StatsPostingSeq 
						AND tds.StatsSecSeq = map_part_fix_name.StatsSecSeq 
						AND tds.StatsAmtSeq = map_part_fix_name.StatsAmtSeq
WHERE     (tds.RIMasterNumber IS NOT NULL) AND (tds.Participant_Code = '') AND (map_part_fix_name.PartCode IS NOT NULL)


--Step 2


INSERT INTO [EDW_Staging].[dbo].[STG_TDS_interParticipant]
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
	INSERT INTO [EDW_Staging].[dbo].[STG_TDS_interCededPremiumPercentageTotal]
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
              
			FROM         EDW_STAGING.dbo.STG_TDS_interTransactionBase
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

INSERT INTO [EDW_Staging].[dbo].[STG_TDS_interTransactionBaseFinal]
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
	
FROM         EDW_Staging.dbo.STG_TDS_interTransactionBase trx 
				LEFT OUTER JOIN   EDW_Staging.dbo.STG_TDS_interCededPremiumPercentageTotal cedPremTotal 
					ON 	trx.MasterNumber = cedPremTotal.MasterNumber 
							AND trx.MasterSequence = cedPremTotal.MasterSequence 
							AND trx.SectionSequence = cedPremTotal.SectionSequence 
							AND trx.Layer_CD = cedPremTotal.Layer_CD 
							AND trx.SectionDetailSequence = cedPremTotal.SectionDetailSequence 
							AND trx.CoverageSequence = cedPremTotal.CoverageSequence 
							AND trx.StatsHeaderSeq = cedPremTotal.StatsHeaderSeq                      
				LEFT OUTER JOIN 	EDW_Staging.dbo.STG_TDS_interParticipant tpart 
					ON trx.RIMasterNumber = tpart.MasterNumber 
						AND trx.RIMasterSequence = tpart.MasterSequence
						AND trx.Participant_Code = tpart.ParticipantNameCode 
	-- AND CONVERT(datetime, trx.EntryDate) >= CONVERT(datetime, tpart.ParticipationGroup_StartDate) 
	-- AND CONVERT(datetime, trx.EntryDate) <= CONVERT(datetime, tpart.ParticipationGroup_EndDate) 
                     
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- STEP 5

UPDATE 
	EDW_Staging.dbo.STG_TDS_interTransactionBaseFinal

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


	FROM         EDW_Staging.dbo.MAP_POLICY_ZUMA Policy INNER JOIN
                      EDW_Staging.dbo.STG_TDS_interTransactionBaseFinal Trx ON Policy.MasterNumber + Policy.MasterSequence = Trx.MasterNumber + Trx.MasterSequence 
			INNER JOIN
                      EDW_Staging.dbo.STG_CBE_Policy PolicyEndorse ON Policy.PolicyNumber = PolicyEndorse.PolicyReferenceID AND 
                      Policy.EndorsementNumber = PolicyEndorse.PolicyEndorsementNumber
			                    
                      
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- STEP 6
INSERT INTO [EDW_Staging].[dbo].[STG_TDS_Financials]
           ([PolicyCoverageCode]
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
           ,[ICPFlag])

SELECT     DISTINCT
case when Layer_CD <> '*BK' then rtrim(convert(varchar(17),MasterNumber + MasterSequence + SectionSequence + LAYER_CD + SectionDetailSequence + CoverageSequence)) else rtrim(convert(varchar(17),MasterNumber + MasterSequence + SectionSequence + SectionDetailSequence + CoverageSequence)) end --AS PolicyCoverageCode, 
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
, EDW_Staging.dbo.IsNullOrBlank(PayeeCode,'-9999') --AS PayeeCode
, EDW_Staging.dbo.IsNullOrBlank((Convert(VARCHAR(15),ClaimMasterCode)+ Convert(VARCHAR(5),ClaimSectionCode)),'-9999') --As ClaimsSectionCode
, StatsSecSeq
, StatsAmtSeq
, StatsPostingSeq 
, EDW_Staging.dbo.IsNullOrBlank(OrigBrkrCode,'-9999')  --As OrigBrkrCode,
, EDW_Staging.dbo.IsNullOrBlank(TransactionBranchCode,'-9999')  --As TransactionBranchCode,
, EDW_Staging.dbo.IsNullOrBlank(TransactionBrokerCode,'-9999')  --As TransactionBrokerCode,
, EDW_Staging.dbo.IsNullOrBlank(TransactionInsurerCode,'-9999') -- As TransactionInsurerCode,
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
	, EDW_Staging.dbo.ISNullOrBlank(LineOfBusinessCode,'-9999')-- as LineOfBusinessCode,
	, EDW_Staging.dbo.ISNullOrBlank(LineOfBusiness,'-9999') --as LineOfBusiness,
-- TransactionASLOB
	, EDW_Staging.dbo.ISNullOrBlank(TransactionASLOB,'-9999') --as TransactionASLOB,
	, CAST(0 AS DECIMAL(18,8)) --as ICP,
	, CAST('Uncoded' AS VARCHAR(20)) --as ICPFlag
               
                      
FROM         EDW_Staging.dbo.STG_TDS_interTransactionBaseFinal
where MasterNumber is not null
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------                      

UPDATE    EDW_Staging.dbo.STG_TDS_Financials
SET              Participant_MinorParticipantCode = 'RENA0001'
WHERE     (RIPolicyCoverageCode = '50000000103001001')

UPDATE    EDW_Staging.dbo.STG_TDS_Financials
SET              Participant_MinorParticipantCode = 'EVER0002'
WHERE     (RIPolicyCoverageCode = '50362300103001001')


-- Fix early policies
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET PolicySectionDetailCode='00009800199' WHERE PolicySectionDetailCode = '00009800104001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET PolicySectionDetailCode='00009800199' WHERE PolicySectionDetailCode = '00009800104002';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET PolicySectionDetailCode='00031100199' WHERE PolicySectionDetailCode = '00031100103001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET PolicySectionDetailCode='00037300199' WHERE PolicySectionDetailCode = '00037300105001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET PolicySectionDetailCode='00037300199' WHERE PolicySectionDetailCode = '00037300105002';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET PolicySectionDetailCode='00040300199' WHERE PolicySectionDetailCode = '00040300102001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET PolicySectionDetailCode='00040300199' WHERE PolicySectionDetailCode = '00040300102002';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET PolicySectionDetailCode='00040900603' WHERE PolicySectionDetailCode = '00040900603001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET PolicySectionDetailCode='00041000299' WHERE PolicySectionDetailCode = '00041000203001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET PolicySectionDetailCode='00064900299' WHERE PolicySectionDetailCode = '00064900203001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET PolicySectionDetailCode='00064900299' WHERE PolicySectionDetailCode = '00064900203001002';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET PolicySectionDetailCode='50488100403' WHERE PolicySectionDetailCode = '50488100403002';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET PolicySectionDetailCode='50844600199' WHERE PolicySectionDetailCode = '50844600102001';
-- ceded policies below
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET RIPolicySectionDetailCode='511292001' WHERE RIPolicySectionDetailCode = '51129200103001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET RIPolicySectionDetailCode='511293001' WHERE RIPolicySectionDetailCode = '51129300103001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET RIPolicySectionDetailCode='511964001' WHERE RIPolicySectionDetailCode = '51196400103001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET RIPolicySectionDetailCode='514352001' WHERE RIPolicySectionDetailCode = '51435200103001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET RIPolicySectionDetailCode='514353001' WHERE RIPolicySectionDetailCode = '51435300103001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET RIPolicySectionDetailCode='514667001' WHERE RIPolicySectionDetailCode = '51466700103001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET RIPolicySectionDetailCode='515252001' WHERE RIPolicySectionDetailCode = '51525200103001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET RIPolicySectionDetailCode='515255001' WHERE RIPolicySectionDetailCode = '51525500103001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET RIPolicySectionDetailCode='515276001' WHERE RIPolicySectionDetailCode = '51527600103001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET RIPolicySectionDetailCode='515279001' WHERE RIPolicySectionDetailCode = '51527900103001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET RIPolicySectionDetailCode='515282001' WHERE RIPolicySectionDetailCode = '51528200103001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET RIPolicySectionDetailCode='515285001' WHERE RIPolicySectionDetailCode = '51528500103001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET RIPolicySectionDetailCode='515503001' WHERE RIPolicySectionDetailCode = '51550300103001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET RIPolicySectionDetailCode='515633001' WHERE RIPolicySectionDetailCode = '51563300103001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET RIPolicySectionDetailCode='515881001' WHERE RIPolicySectionDetailCode = '51588100103001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET RIPolicySectionDetailCode='516002001' WHERE RIPolicySectionDetailCode = '51600200103001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET RIPolicySectionDetailCode='516681001' WHERE RIPolicySectionDetailCode = '51668100103001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET RIPolicySectionDetailCode='516890001' WHERE RIPolicySectionDetailCode = '51689000103001';
UPDATE EDW_Staging.dbo.STG_TDS_Financials SET RIPolicySectionDetailCode='517229001' WHERE RIPolicySectionDetailCode = '51722900103001';

/*-- Adjusted Accounting Period - Default set to Accounting Period on Load
ALTER TABLE EDW_Staging.dbo.STG_TDS_FINANCIALS ADD Time_AdjustedAccountingPeriod VARCHAR(7) NULL
*/
UPDATE 
	EDW_Staging.dbo.STG_TDS_FINANCIALS
SET
	Time_AdjustedAccountingPeriod=Time_AccountingPeriod

UPDATE 
	EDW_Staging.dbo.STG_TDS_FINANCIALS
SET	
	Time_AdjustedAccountingPeriod=CAST(YEAR(Adj.AdjustedAccountingDate) AS CHAR(4)) + 'M' + CASE WHEN MONTH(Adj.AdjustedAccountingDate)<10 THEN ('0' + CAST(MONTH(Adj.AdjustedAccountingDate) AS CHAR(1))) ELSE CAST(MONTH(Adj.AdjustedAccountingDate) AS CHAR(2)) END
FROM
	EDW_Staging.dbo.STG_TDS_FINANCIALS FIN INNER JOIN
	EDW_Staging.dbo.STG_ADJUSTED_ACCOUNTING_PERIOD ADJ ON convert(varchar(20),FIN.AuditNumber)=ADJ.AuditNumber
	
	
	
	
                                                                                                
                                /*Gather info for etl_controller*/
                                                
					SET @vn_rows_processed = ROWCOUNT_BIG()
					SET @vn_last_processed_event_id = SCOPE_IDENTITY()
					SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
					SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
													 @vn_max_event_id)
			                                         
					 SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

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
                ROLLBACK TRANSACTION ;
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

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

		END CATCH     

END
