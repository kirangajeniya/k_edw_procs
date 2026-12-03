-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_RI_Trx


CREATE PROCEDURE [SSIS].[usp_DRW_RI_Trx]
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_DRW_RI_Trx
	**		Desc:	Builds ATT_PLCY_DRW and MAP_POLICY_DRW tables for Darwin


* -----------------------------------------------------------------------------------------------------------
* Date		Name				Comments
* -----------------------------------------------------------------------------------------------------------
07/24/2009	rmotiani
09/11/2009 rmotiani			Added dynamic sql to preserve collation in EDW_PREPROD
* 01/23/12	Vikram Bade			Initial Script
* 01/23/12	Vikram Bade			Added a Delete Statement on LINE 211 to DELETE data after the Cut Off Date
* 04/12/12	Vikram Bade			Changed the Cut Off Date to 01-Mar-2012
* 04/30/12	Vikram Bade			Changed the Cut Off Date to 01-Apr-2012 while deploying to PROD
* 11/27/12	Tom Pickrell		Eliminate import of ceded premium data from dragon, as that data is frozen as of 3/31/12
  1/2/13	rmm					template
  1/30/13	tap					performance tune
  2/13/13	tap					remove stat creation
* 11/20/2013 mas 				modified ATT_PART_EDW, MAP_PARTICIPANT_EDW inserts to be column specific
* 10/13/2014 tq 				Fixed PART_CTRY
**
  **    06/03/2015  Robert Mc Gonigle  Moved code that effects edw_preprod.dbo.map_participant_edw
  **                                   from edw_preprod.dbo.usp_lloyds_post_build
  **                                   to this proc for easier maintenance.
  **                                   AccuRev 1454, INC0210119, CCB #5163.
  **    06/29/2015  Robert Mc Gonigle  Moved code that effects openbox data in
  **                                   edw_preprod.dbo.map_participant_edw
  **                                   from this proc to SRC_LLOYDS_DB.SSIS.usp_LLYDS_RI_Att_Participant.
  **                                   AccuRev 1527, INC0215860, CCB #5266.

**		2017-08-10	Gray Eastaugh	Update to remove the TRUNCATE for MAP_PARTICIPANT_EDW as it's impacting the Premium/FirstGen loads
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
/****DISABLE Dragon for EDW 2****/		
--			DELETE EDW_PREPROD.dbo.ATT_PART_EDW WHERE NOT (BE_ID LIKE 'P%' OR BE_ID LIKE 'D%')

--			INSERT INTO EDW_PREPROD.dbo.ATT_PART_EDW
--				( [BE_ID]
--				,[START_DATE]
--				,[END_DATE]
--				,[BE_NAME]
--				,[PART_CD]
--				,[PART_REG]
--				,[PART_CTRY]
--				,[PART_ST]
--				,[PART_NAIC]
--				,[PART_LEGAL_NM]
--				,[PART_ADDR_NM]
--				,[PART_ADDR]
--				,[PART_POSTAL_CD]
--				,[PART_FORTUNE_500]
--				,[PART_MKT_CAP]
--				,[PART_ANN_REV]
--				,[PART_D_AND_B]
--				,[PART_PHONE_NER]
--				,[PARTT_FAX_NBR]
--				,[PART_TICKER]
--				,[PART_AM_BEST]) 
--			SELECT [BE_ID]
--				,[START_DATE]
--				,[END_DATE]
--				,[BE_NAME]
--				,[PART_CD]
--				,[PART_REG]
--				,[PART_CTRY]
--				,[PART_ST]
--				,[PART_NAIC]
--				,[PART_LEGAL_NM]
--				,[PART_ADDR_NM]
--				,[PART_ADDR]
--				,[PART_POSTAL_CD]
--				,[PART_FORTUNE_500]
--				,[PART_MKT_CAP]
--				,[PART_ANN_REV]
--				,[PART_D_AND_B]
--				,[PART_PHONE_NER]
--				,[PARTT_FAX_NBR]
--				,[PART_TICKER]
--				,[PART_AM_BEST]
--			FROM [EDW_PREPROD].[dbo].[ATT_PART]
--			WHERE END_DATE = '12/31/9999'

--			INSERT INTO EDW_PREPROD.dbo.ATT_PART_EDW
--				( [BE_ID]
--				,[START_DATE]
--				,[END_DATE]
--				,[BE_NAME]
--				,[PART_CD]
--				,[PART_REG]
--				,[PART_CTRY]
--				,[PART_ST]
--				,[PART_NAIC]
--				,[PART_LEGAL_NM]
--				,[PART_ADDR_NM]
--				,[PART_ADDR]
--				,[PART_POSTAL_CD]
--				,[PART_FORTUNE_500]
--				,[PART_MKT_CAP]
--				,[PART_ANN_REV]
--				,[PART_D_AND_B]
--				,[PART_PHONE_NER]
--				,[PARTT_FAX_NBR]
--				,[PART_TICKER]
--				,[PART_AM_BEST]) 
--			SELECT
--				REINSURERID_EDW,
--				CAST('01/01/1753' as datetime),
--				CAST('12/31/9999' as datetime),
--				REINSURERNAME,
--				REINSURERID_EDW,
--				NULL,
--				NULL,
--				NULL,
--				NAICNUMBER,
--				REINSURERNAME,
--				NULL,
--				DOMICILED,
--				NULL,
--				NULL,
--				NULL,
--				NULL,
--				NULL,
--				NULL,
--				NULL,
--				NULL,
--				NULL
--			FROM
--				src_drw_db.dbo.V_EDW_RI_REINSURERS

--			DELETE EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW WHERE NOT (BE_ID LIKE 'P%' OR BE_ID LIKE 'D%')

--			INSERT INTO EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW
--			(BE_ID, START_DATE, END_DATE, PART, PART_NAME, PART_CD, 
--			 PART_NAIC, PART_ADDR, PART_AM_BEST, PART_LEGAL_NM,PART_CTRY)
--			SELECT BE_ID, START_DATE, END_DATE, PART, PART_NAME, PART_CD, 
--			 PART_NAIC, PART_ADDR, PART_AM_BEST, PART_LEGAL_NM,PART_CTRY 
--			FROM EDW_PREPROD.dbo.MAP_PARTICIPANT
--			WHERE END_DATE='12/31/9999'

--			INSERT INTO EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW
--			(BE_ID, START_DATE, END_DATE, PART, PART_NAME, PART_CD, 
--			 PART_NAIC, PART_ADDR, PART_AM_BEST, PART_LEGAL_NM,PART_CTRY)
--			SELECT
--				REINSURERID_EDW,
--				CAST('01/01/1753' as datetime),
--				CAST('12/31/9999' as datetime),
--				REINSURERID_EDW,
--				REINSURERNAME,
--				REINSURERID_EDW,
--				NAICNUMBER,
--				DOMICILED,
--				AMBESTRATING, 
--				REINSURERNAME,
--CASE 
--				WHEN DOMICILED = 'BD' THEN 'BERMUDA'
--				WHEN DOMICILED = 'UK' THEN 'UNITED KINGDOM'
--				WHEN DOMICILED = 'WB' THEN 'GERMANY'
--					WHEN DOMICILED = 'IR' THEN 'IRELAND'
--				WHEN DOMICILED in ('CT','DE','IL','MD','MI','NE','NY','PA','RI','TX','NJ') then 'UNITED STATES OF AMERICA'
--ELSE 'UNCODED' END AS PART_CTRY
--			FROM
--				src_drw_db.dbo.V_EDW_RI_REINSURERS

--			IF  EXISTS (SELECT 1 FROM EDW_Staging.sys.indexes WHERE object_id = OBJECT_ID(N'EDW_Staging.dbo.MAP_DRW_RI_TRX') AND name = N'idx_DRW_RI_Trx')
--			ALTER INDEX idx_DRW_RI_Trx ON EDW_Staging.dbo.MAP_DRW_RI_TRX  DISABLE

--			TRUNCATE TABLE EDW_Staging.dbo.MAP_DRW_RI_TRX

--			-- ceded prem first
--			INSERT INTO EDW_Staging.dbo.MAP_DRW_RI_TRX(
--			[PolicyCoverageCode],				
--			[RIPolicyCoverageCode],				
--			[PolicySectionDetailCode],			
--			[RIPolicySectionDetailCode],			
--			[Time_TransactionDate],				
--			[Time_AccountingDate],				
--			[Time_ReportingDate],				
--			[Time_EntryDate],					
--			[Time_AccountedFromDate],			
--			[Time_AccountedToDate],				
--			[Time_AccountingPeriod],				
--			[Time_GeniusTransactionDate],		
--			[Participant_MajorParticipantCode],	
--			[Participant_MinorParticipantCode],	
--			[JournalTypeCode],					
--			[TransactionTypeCode],				
--			[RevenueCode],						
--			[OrigCurrencyCode],					
--			[GrossRICode],						
--			[PremiumFlag],						
--			[AccumulationSequence],				
--			[TransactionAmount],					
--			[TransactionAmountUSD],				
--			[ExchangeRate],						
--			[AuditNumber],						
--			[CededPremiumPercentage],			
--			[StatsLedgerSeq],					
--			[EarningsStart],						
--			[EarningsEnd],						
--			[TotalEarningDays],					
--			[Participant_ShareOfWhole],			
--			[StatsHeaderSeq],					
--			[PayeeCode],							
--			[ClaimsSectionCode],					
--			[StatsSecSeq],						
--			[StatsAmtSeq],						
--			[StatsPostingSeq],					
--			[OrigBrkrCode],						
--			[TransactionBranchCode],				
--			[TransactionBrokerCode],				
--			[TransactionInsurerCode],			
--			[TransactionAssuredCode],			
--			[NarrativeGroupCode],				
--			[TransDesc],							
--			[TransactionRef1],					
--			[TransactionRef2],					
--			[ClosedAmtOrig],						
--			[ClosedAmtAcct],						
--			[TotAllocAmtOrig],					
--			[TotAllocAmtUSD],					
--			[SettXDiffUSD],						
--			[WriteOffOrig],						
--			[WriteOffUSD],						
--			[WriteOffSett],						
--			[WriteOffSettCurr],					
--			[SettlementDueDate],					
--			[AllocationStatus],					
--			[TotUnallocAmtOrig],					
--			[TotUnallocAmtUSD],					
--			[PreAllocationGroup],				
--			[LineOfBusinessCode],				
--			[LineOfBusiness],					
--			[TransactionASLOB],					
--			[Time_AdjustedAccountingPeriod],	
--			[PolicyCode],
--			[ICP],
--			[ICP_Flag],
--			[CededPolicyCode],
--			[PolicyState],
--			[FinProdGroup],
--			ReserveGroup,
--			TXN_PROD_DEPT_CD,
--			DARWIN_TRX_ID,
--			COVERAGE,
--			SUBJECTPREMIUM
--			)
--			select 
--			[PolicyCoverageCode]				= convert(varchar(20),trx.policy_subid) + '01001' + trx.policy_account_state + '001',
--			[RIPolicyCoverageCode]				= cast(('DRI_' + convert(varchar(20),replicate('0',6-len(TRX.TREATY_ID))+TRX.TREATY_ID) + replicate('0',2-len(TRX.LAYER_NUM))+TRX.LAYER_NUM) + '001001' as varchar(30)),
--			[PolicySectionDetailCode]			= convert(varchar(20),trx.policy_subid) + '01001' + trx.policy_account_state,
--			[RIPolicySectionDetailCode]			= cast(('DRI_' + convert(varchar(20),replicate('0',6-len(TRX.TREATY_ID))+TRX.TREATY_ID) + replicate('0',2-len(TRX.LAYER_NUM))+TRX.LAYER_NUM) + '001' as varchar(30)),
--			[Time_TransactionDate]				= case when month(getdate()) < 10 then '0' else '' end + convert(varchar(2),month(getdate())) + '/' + case when day(getdate()) < 10 then '0' else '' end + convert(varchar(2),day(getdate())) + '/' + convert(varchar(4),year(getdate()))  + ' 00:00:00' ,
--			[Time_AccountingDate]				= convert(varchar(4),year(trx_master.policy_trx_booking_date)) + 'M' + case when month(trx_master.policy_trx_booking_date) < 10 then '0' else '' end + convert(varchar(2),month(trx_master.policy_trx_booking_date)) + 'D' + case when day(trx_master.policy_trx_booking_date) < 10 then '0' else '' end + convert(varchar(2),day(trx_master.policy_trx_booking_date))  ,
--			[Time_ReportingDate]				= convert(varchar(4),year(trx_master.policy_trx_booking_date)) + 'M' + case when month(trx_master.policy_trx_booking_date) < 10 then '0' else '' end + convert(varchar(2),month(trx_master.policy_trx_booking_date)) + 'D' + case when day(trx_master.policy_trx_booking_date) < 10 then '0' else '' end + convert(varchar(2),day(trx_master.policy_trx_booking_date))  ,
--			[Time_EntryDate]					= convert(varchar(4),year(trx_master.policy_trx_process_date)) + 'M' + case when month(trx_master.policy_trx_process_date) < 10 then '0' else '' end + convert(varchar(2),month(trx_master.policy_trx_process_date)) + 'D' + case when day(trx_master.policy_trx_process_date) < 10 then '0' else '' end + convert(varchar(2),day(trx_master.policy_trx_process_date))  , -- done key date field for deltas
--			[Time_AccountedFromDate]			= convert(varchar(4),year(TRX.policy_trx_eff_date)) + 'M' + case when month(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),month(TRX.policy_trx_eff_date)) + 'D' + case when day(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),day(TRX.policy_trx_eff_date))  , -- done key date field for deltas policy_trx_eff_date, -- good
--			[Time_AccountedToDate]				= convert(varchar(4),year(TRX.policy_earnings_end_date)) + 'M' + case when month(TRX.policy_earnings_end_date) < 10 then '0' else '' end + convert(varchar(2),month(TRX.policy_earnings_end_date)) + 'D' + case when day(TRX.policy_earnings_end_date) < 10 then '0' else '' end + convert(varchar(2),day(TRX.policy_earnings_end_date))  , -- done key date field for deltas policy_trx_eff_date, -- good policy_earnings_end_date, -- good
--			[Time_AccountingPeriod]				= convert(varchar(4),year(TRX.accounting_period)) + 'M' + case when month(TRX.accounting_period) < 10 then '0' else '' end + convert(varchar(2),month(TRX.accounting_period))  , --policy_trx_booking_date, 
--			[Time_GeniusTransactionDate]		= convert(varchar(4),year(TRX.policy_trx_eff_date)) + 'M' + case when month(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),month(TRX.policy_trx_eff_date)) + 'D' + case when day(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),day(TRX.policy_trx_eff_date))  , -- good policy_trx_eff_date, --good
--			[Participant_MajorParticipantCode]	= '-9999',
--			[Participant_MinorParticipantCode]	= REINSURERID_EDW,
--			[JournalTypeCode]					= '3', -- premium, 1=csh, 2=jnl, 4=clm
--			[TransactionTypeCode]				= upper(left(replace(replace(replace(replace(trx_master.policy_trx_type,' ',''),'/',''),'-',''),'&',''),25)),
--			[RevenueCode]						= CAST('PRM' AS VARCHAR(5)),
--			[OrigCurrencyCode]					= 'USD',
--			[GrossRICode]						= '0', -- gross 0=RI
--			[PremiumFlag]						= convert(varchar(20),'Y'),
--			[AccumulationSequence]				= '1',
--			[TransactionAmount]					= cast(isnull(cededpremium,0) as MONEY) * -1,
--			[TransactionAmountUSD]				= cast(isnull(cededpremium,0) as MONEY) * -1,
--			[ExchangeRate]						= '1.00000000',
--			[AuditNumber]						= 'DTRI' + convert(varchar(10),TRX.darwin_trx_id) +  '-' + cast(cededpremid as varchar(20)) + '1',
--			[CededPremiumPercentage]			= CAST(
--			CAST(
--				CASE WHEN CAST(SUBJECTPREMIUM as MONEY) <> 0 THEN (
--				CAST(CEDEDPREMIUM as FLOAT) / CAST(SUBJECTPREMIUM as FLOAT))
--				 ELSE 0 END 
--				 as FLOAT) as NUMERIC(38,15)) ,
--			[StatsLedgerSeq]					= 'DTRI' + convert(varchar(10),TRX.darwin_trx_id) +  '-' + cast(cededpremid as varchar(20)) + '1',
--			[EarningsStart]						= case when month(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),month(TRX.policy_trx_eff_date)) + '/' + case when day(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),day(TRX.policy_trx_eff_date)) + '/' + convert(varchar(4),year(TRX.policy_trx_eff_date))  + ' 00:00:00' ,
--			[EarningsEnd]						= case when month(TRX.policy_earnings_end_date) < 10 then '0' else '' end + convert(varchar(2),month(TRX.policy_earnings_end_date)) + '/' + case when day(TRX.policy_earnings_end_date) < 10 then '0' else '' end + convert(varchar(2),day(TRX.policy_earnings_end_date)) + '/' + convert(varchar(4),year(TRX.policy_earnings_end_date))  + ' 00:00:00' ,
--			[TotalEarningDays]					= datediff(day,TRX.policy_trx_eff_date,TRX.policy_earnings_end_date),
--			[Participant_ShareOfWhole]			= CAST(
--			CAST(
--				CASE WHEN CAST(SUBJECTPREMIUM as MONEY) <> 0 THEN (
--				CAST(CEDEDPREMIUM as FLOAT) / CAST(SUBJECTPREMIUM as FLOAT))
--				 ELSE 0 END 
--				 as FLOAT) as NUMERIC(38,15)) ,
--			[StatsHeaderSeq]					= 'DTRI' + convert(varchar(10),TRX.darwin_trx_id) +  '-' + cast(cededpremid as varchar(20)) + '1',
--			[PayeeCode]							= 'DRP' + trx_master.policy_producer_number, 
--			[ClaimsSectionCode]					= '-9999',
--			[StatsSecSeq]						= '1',
--			[StatsAmtSeq]						= '2',
--			[StatsPostingSeq]					= '1',
--			[OrigBrkrCode]						= '-9999',
--			[TransactionBranchCode]				= isnull(brch.branchcode,'-9999'),-- get branch code,
--			[TransactionBrokerCode]				= 'DRP' + trx_master.policy_producer_number ,-- get broker code, 
--			[TransactionInsurerCode]			= isnull(CARRIER_EDW,'-9999'), -- get carrier
--			[TransactionAssuredCode]			= 'DRA' + TRX.policy_account_number, --get assured
--			[NarrativeGroupCode]				= '-9999',
--			[TransDesc]							= 'RI - ' + trx_master.policy_trx_type,
--			[TransactionRef1]					= trx.policy_number,
--			[TransactionRef2]					= trx.darwin_trx_id,
--			[ClosedAmtOrig]						= 0,
--			[ClosedAmtAcct]						= 0,
--			[TotAllocAmtOrig]					= 0,
--			[TotAllocAmtUSD]					= 0,
--			[SettXDiffUSD]						= 0,
--			[WriteOffOrig]						= 0,
--			[WriteOffUSD]						= 0,
--			[WriteOffSett]						= 0,
--			[WriteOffSettCurr]					= 0,
--			[SettlementDueDate]					= '01/01/1900',
--			[AllocationStatus]					= '2', -- fully allocated
--			[TotUnallocAmtOrig]					= 0,
--			[TotUnallocAmtUSD]					= 0,
--			[PreAllocationGroup]				= '-9999', 
--			[LineOfBusinessCode]				= pol.LineOfBusinessCode, 
--			[LineOfBusiness]					= lob.LineOfBusinessName,
--			[TransactionASLOB]					= trx.ASLOB,
--			[Time_AdjustedAccountingPeriod]		= convert(varchar(4),year(accounting_period)) + 'M' + case when month(accounting_period) < 10 then '0' else '' end + convert(varchar(2),month(policy_trx_booking_date)),   --policy_trx_booking_date, 				
--			[PolicyCode]						= pol.PolicyCode,
--			[ICP]								= case when CARRIER_ABBREV = 'AWAU' then
--				case 
--					-- LEXINGTON is N/A for Dragon
--					-- when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '07/01/2004' and  CONVERT(DATETIME,trx.POLICY_EFF_DATE) <= '12/31/2004' then  '0' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) < '01/01/2008' then  '0.85' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) > '12/31/2007' then  '0.7' 
--					else '0'
--				end
--			when CARRIER_ABBREV = 'AWNAC' then
--				case
--					-- LEXINGTON is N/A for Dragon
--					-- when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '07/01/2004' and  CONVERT(DATETIME,trx.POLICY_EFF_DATE) <= '12/31/2004' then  '0' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '12/31/2006' and  trx.POLICY_ACCOUNT_STATE = 'FL' then  '0.50' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) < '01/01/2008'  and  trx.POLICY_ACCOUNT_STATE <> 'FL' then  '0.85' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) > '12/31/2007'  and  trx.POLICY_ACCOUNT_STATE <> 'FL' then  '0.70' 
--					else '0'
--				end
--			when CARRIER_ABBREV = 'AWRE' then
--				case
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) > '02/29/2008' and  trx.POLICY_ACCOUNT_STATE = 'FL'  then  '0.50' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) > '02/29/2008' and  trx.POLICY_ACCOUNT_STATE <> 'FL'  then  '0.70' 
--					else '0'
--				end
--			when CARRIER_ABBREV in ( 'DNA', 'CIC', 'CSIC', 'PRIC', 'GAIC') then
--				case
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) < '10/20/2008' then  '0' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '10/20/2008' and  trx.POLICY_ACCOUNT_STATE = 'FL'  then  '0.50' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '10/20/2008' and  trx.POLICY_ACCOUNT_STATE <> 'FL'  then  '0.70' 
--					else '0'
--				end
--			when CARRIER_ABBREV in ( 'DSI') then
--				case
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) < '10/20/2008' then  '0' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '10/20/2008' and  CONVERT(DATETIME,trx.POLICY_EFF_DATE) < '01/01/2010' then  '0.63' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '01/01/2010' then  '0.70' 
--					else '0'
--				end
--			else '0'
--			end,

--			ICP_FLAG							= case when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '01/01/2008' then 'Gross' else 'Net' end,
--			CededPolicyCode						= cast((convert(varchar(20),replicate('0',6-len(TRX.TREATY_ID))+ TRX.TREATY_ID) + replicate('0',2-len(TRX.LAYER_NUM)) + TRX.LAYER_NUM) as varchar(30)),
--			PolicyState							= trx.policy_account_state,
--			FinProdGroup						= trx.finprodgroup,
--			RESERVEGROUP						= trx.reservegroup,
--			TXN_PROD_DEPT_CD					= trx_master.AWLOBCODE,
--			DARWIN_TRX_ID						= CAST(trx.darwin_trx_id as INT),
--			COVERAGE							= trx.COVERAGE_CODE,
--			SUBJECTPREMIUM						= CAST(0 as MONEY)
--			from SRC_DRW_DB.dbo.V_EDW_CEDED_PREMIUM_FULL trx INNER JOIN
--			SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx_master ON trx_master.darwin_trx_id=trx.darwin_trx_id AND trx_master.coverage=trx.coverage_code 
--			left outer join EDW_Staging.dbo.MAP_DRW_POLICY pol on pol.drsubmissionID = trx.policy_subid
--			left outer join EDW_Staging.dbo.STG_CBE_LineOfBusiness lob on pol.LineOfBusinessCode = lob.LineOfBusinessCode
--			left outer join (select * from edw_staging.dbo.stg_cbe_branch where BranchCode <> 'BDA') brch on trx.branchdesc=brch.branchname
--			where trx.CEDEDPREMIUM <> '0' -- 51165



--			-- now ceding comm
--			INSERT INTO EDW_Staging.dbo.MAP_DRW_RI_TRX(
--			[PolicyCoverageCode],				
--			[RIPolicyCoverageCode],				
--			[PolicySectionDetailCode],			
--			[RIPolicySectionDetailCode],			
--			[Time_TransactionDate],				
--			[Time_AccountingDate],				
--			[Time_ReportingDate],				
--			[Time_EntryDate],					
--			[Time_AccountedFromDate],			
--			[Time_AccountedToDate],				
--			[Time_AccountingPeriod],				
--			[Time_GeniusTransactionDate],		
--			[Participant_MajorParticipantCode],	
--			[Participant_MinorParticipantCode],	
--			[JournalTypeCode],					
--			[TransactionTypeCode],				
--			[RevenueCode],						
--			[OrigCurrencyCode],					
--			[GrossRICode],						
--			[PremiumFlag],						
--			[AccumulationSequence],				
--			[TransactionAmount],					
--			[TransactionAmountUSD],				
--			[ExchangeRate],						
--			[AuditNumber],						
--			[CededPremiumPercentage],			
--			[StatsLedgerSeq],					
--			[EarningsStart],						
--			[EarningsEnd],						
--			[TotalEarningDays],					
--			[Participant_ShareOfWhole],			
--			[StatsHeaderSeq],					
--			[PayeeCode],							
--			[ClaimsSectionCode],					
--			[StatsSecSeq],						
--			[StatsAmtSeq],						
--			[StatsPostingSeq],					
--			[OrigBrkrCode],						
--			[TransactionBranchCode],				
--			[TransactionBrokerCode],				
--			[TransactionInsurerCode],			
--			[TransactionAssuredCode],			
--			[NarrativeGroupCode],				
--			[TransDesc],							
--			[TransactionRef1],					
--			[TransactionRef2],					
--			[ClosedAmtOrig],						
--			[ClosedAmtAcct],						
--			[TotAllocAmtOrig],					
--			[TotAllocAmtUSD],					
--			[SettXDiffUSD],						
--			[WriteOffOrig],						
--			[WriteOffUSD],						
--			[WriteOffSett],						
--			[WriteOffSettCurr],					
--			[SettlementDueDate],					
--			[AllocationStatus],					
--			[TotUnallocAmtOrig],					
--			[TotUnallocAmtUSD],					
--			[PreAllocationGroup],				
--			[LineOfBusinessCode],				
--			[LineOfBusiness],					
--			[TransactionASLOB],					
--			[Time_AdjustedAccountingPeriod],	
--			[PolicyCode],
--			[ICP],
--			[ICP_Flag],
--			[CededPolicyCode],
--			[PolicyState],
--			[FinProdGroup],
--			ReserveGroup,
--			TXN_PROD_DEPT_CD,
--			DARWIN_TRX_ID,
--			COVERAGE,
--			SUBJECTPREMIUM
--			)
--			select 
--			[PolicyCoverageCode]				= convert(varchar(20),trx.policy_subid) + '01001' + trx.policy_account_state + '001',
--			[RIPolicyCoverageCode]				= cast(('DRI_' + convert(varchar(20),replicate('0',6-len(TRX.TREATY_ID))+TRX.TREATY_ID) + replicate('0',2-len(TRX.LAYER_NUM))+TRX.LAYER_NUM) + '001001' as varchar(30)),
--			[PolicySectionDetailCode]			= convert(varchar(20),trx.policy_subid) + '01001' + trx.policy_account_state,
--			[RIPolicySectionDetailCode]			= cast(('DRI_' + convert(varchar(20),replicate('0',6-len(TRX.TREATY_ID))+TRX.TREATY_ID) + replicate('0',2-len(TRX.LAYER_NUM))+TRX.LAYER_NUM) + '001' as varchar(30)),
--			[Time_TransactionDate]				= case when month(getdate()) < 10 then '0' else '' end + convert(varchar(2),month(getdate())) + '/' + case when day(getdate()) < 10 then '0' else '' end + convert(varchar(2),day(getdate())) + '/' + convert(varchar(4),year(getdate()))  + ' 00:00:00' ,
--			[Time_AccountingDate]				= convert(varchar(4),year(trx_master.policy_trx_booking_date)) + 'M' + case when month(trx_master.policy_trx_booking_date) < 10 then '0' else '' end + convert(varchar(2),month(trx_master.policy_trx_booking_date)) + 'D' + case when day(trx_master.policy_trx_booking_date) < 10 then '0' else '' end + convert(varchar(2),day(trx_master.policy_trx_booking_date))  ,
--			[Time_ReportingDate]				= convert(varchar(4),year(trx_master.policy_trx_booking_date)) + 'M' + case when month(trx_master.policy_trx_booking_date) < 10 then '0' else '' end + convert(varchar(2),month(trx_master.policy_trx_booking_date)) + 'D' + case when day(trx_master.policy_trx_booking_date) < 10 then '0' else '' end + convert(varchar(2),day(trx_master.policy_trx_booking_date))  ,
--			[Time_EntryDate]					= convert(varchar(4),year(trx_master.policy_trx_process_date)) + 'M' + case when month(trx_master.policy_trx_process_date) < 10 then '0' else '' end + convert(varchar(2),month(trx_master.policy_trx_process_date)) + 'D' + case when day(trx_master.policy_trx_process_date) < 10 then '0' else '' end + convert(varchar(2),day(trx_master.policy_trx_process_date))  , -- done key date field for deltas
--			[Time_AccountedFromDate]			= convert(varchar(4),year(TRX.policy_trx_eff_date)) + 'M' + case when month(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),month(TRX.policy_trx_eff_date)) + 'D' + case when day(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),day(TRX.policy_trx_eff_date))  , -- done key date field for deltas policy_trx_eff_date, -- good
--			[Time_AccountedToDate]				= convert(varchar(4),year(TRX.policy_earnings_end_date)) + 'M' + case when month(TRX.policy_earnings_end_date) < 10 then '0' else '' end + convert(varchar(2),month(TRX.policy_earnings_end_date)) + 'D' + case when day(TRX.policy_earnings_end_date) < 10 then '0' else '' end + convert(varchar(2),day(TRX.policy_earnings_end_date))  , -- done key date field for deltas policy_trx_eff_date, -- good policy_earnings_end_date, -- good
--			[Time_AccountingPeriod]				= convert(varchar(4),year(TRX.accounting_period)) + 'M' + case when month(TRX.accounting_period) < 10 then '0' else '' end + convert(varchar(2),month(TRX.accounting_period))  , --policy_trx_booking_date, 
--			[Time_GeniusTransactionDate]		= convert(varchar(4),year(TRX.policy_trx_eff_date)) + 'M' + case when month(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),month(TRX.policy_trx_eff_date)) + 'D' + case when day(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),day(TRX.policy_trx_eff_date))  , -- good policy_trx_eff_date, --good
--			[Participant_MajorParticipantCode]	= '-9999',
--			[Participant_MinorParticipantCode]	= REINSURERID_EDW,
--			[JournalTypeCode]					= '3', -- premium, 1=csh, 2=jnl, 4=clm
--			[TransactionTypeCode]				= upper(left(replace(replace(replace(replace(trx_master.policy_trx_type,' ',''),'/',''),'-',''),'&',''),25)),
--			[RevenueCode]						= 'COM',
--			[OrigCurrencyCode]					= 'USD',
--			[GrossRICode]						= '0', -- gross 0=RI
--			[PremiumFlag]						= convert(varchar(20),'N'),
--			[AccumulationSequence]				= '2',
--			[TransactionAmount]					= cast(isnull(cededcommission,0) as MONEY) ,
--			[TransactionAmountUSD]				= cast(isnull(cededcommission,0) as MONEY) ,
--			[ExchangeRate]						= '1.00000000',
--			[AuditNumber]						= 'DTRI' + convert(varchar(10),TRX.darwin_trx_id) +  '-' + cast(cededpremid as varchar(20)) + '2',
--			[CededPremiumPercentage]			= CAST(
--			CAST(
--				CASE WHEN CAST(SUBJECTPREMIUM as MONEY) <> 0 THEN (
--				CAST(CEDEDPREMIUM as FLOAT) / CAST(SUBJECTPREMIUM as FLOAT))
--				 ELSE 0 END 
--				 as FLOAT) as NUMERIC(38,15)),
--			[StatsLedgerSeq]					= 'DTRI' + convert(varchar(10),TRX.darwin_trx_id) +  '-' + cast(cededpremid as varchar(20)) + '2',
--			[EarningsStart]						= case when month(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),month(TRX.policy_trx_eff_date)) + '/' + case when day(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),day(TRX.policy_trx_eff_date)) + '/' + convert(varchar(4),year(TRX.policy_trx_eff_date))  + ' 00:00:00' ,
--			[EarningsEnd]						= case when month(TRX.policy_earnings_end_date) < 10 then '0' else '' end + convert(varchar(2),month(TRX.policy_earnings_end_date)) + '/' + case when day(TRX.policy_earnings_end_date) < 10 then '0' else '' end + convert(varchar(2),day(TRX.policy_earnings_end_date)) + '/' + convert(varchar(4),year(TRX.policy_earnings_end_date))  + ' 00:00:00' ,
--			[TotalEarningDays]					= datediff(day,TRX.policy_trx_eff_date,TRX.policy_earnings_end_date),
--			[Participant_ShareOfWhole]			= CAST(
--			CAST(
--				CASE WHEN CAST(SUBJECTPREMIUM as MONEY) <> 0 THEN (
--				CAST(CEDEDPREMIUM as FLOAT) / CAST(SUBJECTPREMIUM as FLOAT))
--				 ELSE 0 END 
--				 as FLOAT) as NUMERIC(38,15)),
--			[StatsHeaderSeq]					= 'DTRI' + convert(varchar(10),TRX.darwin_trx_id) +  '-' + cast(cededpremid as varchar(20)) + '2',
--			[PayeeCode]							= 'DRP' + trx_master.policy_producer_number, 
--			[ClaimsSectionCode]					= '-9999',
--			[StatsSecSeq]						= '1',
--			[StatsAmtSeq]						= '2',
--			[StatsPostingSeq]					= '1',
--			[OrigBrkrCode]						= '-9999',
--			[TransactionBranchCode]				= isnull(brch.branchcode,'-9999'),-- get branch code,
--			[TransactionBrokerCode]				= 'DRP' + trx_master.policy_producer_number ,-- get broker code, 
--			[TransactionInsurerCode]			= isnull(CARRIER_EDW,'-9999'), -- get carrier
--			[TransactionAssuredCode]			= 'DRA' + TRX.policy_account_number, --get assured
--			[NarrativeGroupCode]				= '-9999',
--			[TransDesc]							= 'RI - ' + trx_master.policy_trx_type,
--			[TransactionRef1]					= trx.policy_number,
--			[TransactionRef2]					= trx.darwin_trx_id,
--			[ClosedAmtOrig]						= 0,
--			[ClosedAmtAcct]						= 0,
--			[TotAllocAmtOrig]					= 0,
--			[TotAllocAmtUSD]					= 0,
--			[SettXDiffUSD]						= 0,
--			[WriteOffOrig]						= 0,
--			[WriteOffUSD]						= 0,
--			[WriteOffSett]						= 0,
--			[WriteOffSettCurr]					= 0,
--			[SettlementDueDate]					= '01/01/1900',
--			[AllocationStatus]					= '2', -- fully allocated
--			[TotUnallocAmtOrig]					= 0,
--			[TotUnallocAmtUSD]					= 0,
--			[PreAllocationGroup]				= '-9999', 
--			[LineOfBusinessCode]				= pol.LineOfBusinessCode, 
--			[LineOfBusiness]					= lob.LineOfBusinessName,
--			[TransactionASLOB]					= trx.ASLOB,
--			[Time_AdjustedAccountingPeriod]		= convert(varchar(4),year(accounting_period)) + 'M' + case when month(accounting_period) < 10 then '0' else '' end + convert(varchar(2),month(policy_trx_booking_date)),   --policy_trx_booking_date, 				
--			[PolicyCode]						= pol.PolicyCode,
--			[ICP]								= case when CARRIER_ABBREV = 'AWAU' then
--				case 
--					-- LEXINGTON is N/A for Dragon
--					-- when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '07/01/2004' and  CONVERT(DATETIME,trx.POLICY_EFF_DATE) <= '12/31/2004' then  '0' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) < '01/01/2008' then  '0.85' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) > '12/31/2007' then  '0.7' 
--					else '0'
--				end
--			when CARRIER_ABBREV = 'AWNAC' then
--				case
--					-- LEXINGTON is N/A for Dragon
--					-- when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '07/01/2004' and  CONVERT(DATETIME,trx.POLICY_EFF_DATE) <= '12/31/2004' then  '0' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '12/31/2006' and  trx.POLICY_ACCOUNT_STATE = 'FL' then  '0.50' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) < '01/01/2008'  and  trx.POLICY_ACCOUNT_STATE <> 'FL' then  '0.85' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) > '12/31/2007'  and  trx.POLICY_ACCOUNT_STATE <> 'FL' then  '0.70' 
--					else '0'
--				end
--			when CARRIER_ABBREV = 'AWRE' then
--				case
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) > '02/29/2008' and  trx.POLICY_ACCOUNT_STATE = 'FL'  then  '0.50' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) > '02/29/2008' and  trx.POLICY_ACCOUNT_STATE <> 'FL'  then  '0.70' 
--					else '0'
--				end
--			when CARRIER_ABBREV in ( 'DNA', 'CIC', 'CSIC', 'PRIC', 'GAIC') then
--				case
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) < '10/20/2008' then  '0' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '10/20/2008' and  trx.POLICY_ACCOUNT_STATE = 'FL'  then  '0.50' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '10/20/2008' and  trx.POLICY_ACCOUNT_STATE <> 'FL'  then  '0.70' 
--					else '0'
--				end
--			when CARRIER_ABBREV in ( 'DSI') then
--				case
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) < '10/20/2008' then  '0' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '10/20/2008' and  CONVERT(DATETIME,trx.POLICY_EFF_DATE) < '01/01/2010' then  '0.63' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '01/01/2010' then  '0.70' 
--					else '0'
--				end
--			else '0'
--			end,

--			ICP_FLAG							= case when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '01/01/2008' then 'Gross' else 'Net' end,
--			CededPolicyCode						= cast((convert(varchar(20),replicate('0',6-len(TRX.TREATY_ID))+ TRX.TREATY_ID) + replicate('0',2-len(TRX.LAYER_NUM)) + TRX.LAYER_NUM) as varchar(30)),
--			PolicyState							= trx.policy_account_state,
--			FinProdGroup						= trx.finprodgroup,
--			RESERVEGROUP						= trx.reservegroup,
--			TXN_PROD_DEPT_CD					= trx_master.AWLOBCODE,
--			DARWIN_TRX_ID						= CAST(trx.darwin_trx_id as INT),
--			COVERAGE							= trx.COVERAGE_CODE,
--			SUBJECTPREMIUM						= CAST(0 as MONEY)
--			from SRC_DRW_DB.dbo.V_EDW_CEDED_PREMIUM_FULL trx INNER JOIN
--			SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx_master ON trx_master.darwin_trx_id=trx.darwin_trx_id AND trx_master.coverage=trx.coverage_code 
--			left outer join EDW_Staging.dbo.MAP_DRW_POLICY pol on pol.drsubmissionID = trx.policy_subid
--			left outer join EDW_Staging.dbo.STG_CBE_LineOfBusiness lob on pol.LineOfBusinessCode = lob.LineOfBusinessCode
--			left outer join (select * from edw_staging.dbo.stg_cbe_branch where BranchCode <> 'BDA') brch on trx.branchdesc=brch.branchname
--			where trx.CEDEDCOMMISSION <> '0'



--			-- now ceded acquisition cost
--			INSERT INTO EDW_Staging.dbo.MAP_DRW_RI_TRX(
--			[PolicyCoverageCode],				
--			[RIPolicyCoverageCode],				
--			[PolicySectionDetailCode],			
--			[RIPolicySectionDetailCode],			
--			[Time_TransactionDate],				
--			[Time_AccountingDate],				
--			[Time_ReportingDate],				
--			[Time_EntryDate],					
--			[Time_AccountedFromDate],			
--			[Time_AccountedToDate],				
--			[Time_AccountingPeriod],				
--			[Time_GeniusTransactionDate],		
--			[Participant_MajorParticipantCode],	
--			[Participant_MinorParticipantCode],	
--			[JournalTypeCode],					
--			[TransactionTypeCode],				
--			[RevenueCode],						
--			[OrigCurrencyCode],					
--			[GrossRICode],						
--			[PremiumFlag],						
--			[AccumulationSequence],				
--			[TransactionAmount],					
--			[TransactionAmountUSD],				
--			[ExchangeRate],						
--			[AuditNumber],						
--			[CededPremiumPercentage],			
--			[StatsLedgerSeq],					
--			[EarningsStart],						
--			[EarningsEnd],						
--			[TotalEarningDays],					
--			[Participant_ShareOfWhole],			
--			[StatsHeaderSeq],					
--			[PayeeCode],							
--			[ClaimsSectionCode],					
--			[StatsSecSeq],						
--			[StatsAmtSeq],						
--			[StatsPostingSeq],					
--			[OrigBrkrCode],						
--			[TransactionBranchCode],				
--			[TransactionBrokerCode],				
--			[TransactionInsurerCode],			
--			[TransactionAssuredCode],			
--			[NarrativeGroupCode],				
--			[TransDesc],							
--			[TransactionRef1],					
--			[TransactionRef2],					
--			[ClosedAmtOrig],						
--			[ClosedAmtAcct],						
--			[TotAllocAmtOrig],					
--			[TotAllocAmtUSD],					
--			[SettXDiffUSD],						
--			[WriteOffOrig],						
--			[WriteOffUSD],						
--			[WriteOffSett],						
--			[WriteOffSettCurr],					
--			[SettlementDueDate],					
--			[AllocationStatus],					
--			[TotUnallocAmtOrig],					
--			[TotUnallocAmtUSD],					
--			[PreAllocationGroup],				
--			[LineOfBusinessCode],				
--			[LineOfBusiness],					
--			[TransactionASLOB],					
--			[Time_AdjustedAccountingPeriod],	
--			[PolicyCode],
--			[ICP],
--			[ICP_Flag],
--			[CededPolicyCode],
--			[PolicyState],
--			[FinProdGroup],
--			ReserveGroup,
--			TXN_PROD_DEPT_CD,
--			DARWIN_TRX_ID,
--			COVERAGE,
--			SUBJECTPREMIUM
--			)
--			select 
--			[PolicyCoverageCode]				= convert(varchar(20),trx.policy_subid) + '01001' + trx.policy_account_state + '001',
--			[RIPolicyCoverageCode]				= cast(('DRI_' + convert(varchar(20),replicate('0',6-len(TRX.TREATY_ID))+TRX.TREATY_ID) + replicate('0',2-len(TRX.LAYER_NUM))+TRX.LAYER_NUM) + '001001' as varchar(30)),
--			[PolicySectionDetailCode]			= convert(varchar(20),trx.policy_subid) + '01001' + trx.policy_account_state,
--			[RIPolicySectionDetailCode]			= cast(('DRI_' + convert(varchar(20),replicate('0',6-len(TRX.TREATY_ID))+TRX.TREATY_ID) + replicate('0',2-len(TRX.LAYER_NUM))+TRX.LAYER_NUM) + '001' as varchar(30)),
--			[Time_TransactionDate]				= case when month(getdate()) < 10 then '0' else '' end + convert(varchar(2),month(getdate())) + '/' + case when day(getdate()) < 10 then '0' else '' end + convert(varchar(2),day(getdate())) + '/' + convert(varchar(4),year(getdate()))  + ' 00:00:00' ,
--			[Time_AccountingDate]				= convert(varchar(4),year(trx_master.policy_trx_booking_date)) + 'M' + case when month(trx_master.policy_trx_booking_date) < 10 then '0' else '' end + convert(varchar(2),month(trx_master.policy_trx_booking_date)) + 'D' + case when day(trx_master.policy_trx_booking_date) < 10 then '0' else '' end + convert(varchar(2),day(trx_master.policy_trx_booking_date))  ,
--			[Time_ReportingDate]				= convert(varchar(4),year(trx_master.policy_trx_booking_date)) + 'M' + case when month(trx_master.policy_trx_booking_date) < 10 then '0' else '' end + convert(varchar(2),month(trx_master.policy_trx_booking_date)) + 'D' + case when day(trx_master.policy_trx_booking_date) < 10 then '0' else '' end + convert(varchar(2),day(trx_master.policy_trx_booking_date))  ,
--			[Time_EntryDate]					= convert(varchar(4),year(trx_master.policy_trx_process_date)) + 'M' + case when month(trx_master.policy_trx_process_date) < 10 then '0' else '' end + convert(varchar(2),month(trx_master.policy_trx_process_date)) + 'D' + case when day(trx_master.policy_trx_process_date) < 10 then '0' else '' end + convert(varchar(2),day(trx_master.policy_trx_process_date))  , -- done key date field for deltas
--			[Time_AccountedFromDate]			= convert(varchar(4),year(TRX.policy_trx_eff_date)) + 'M' + case when month(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),month(TRX.policy_trx_eff_date)) + 'D' + case when day(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),day(TRX.policy_trx_eff_date))  , -- done key date field for deltas policy_trx_eff_date, -- good
--			[Time_AccountedToDate]				= convert(varchar(4),year(TRX.policy_earnings_end_date)) + 'M' + case when month(TRX.policy_earnings_end_date) < 10 then '0' else '' end + convert(varchar(2),month(TRX.policy_earnings_end_date)) + 'D' + case when day(TRX.policy_earnings_end_date) < 10 then '0' else '' end + convert(varchar(2),day(TRX.policy_earnings_end_date))  , -- done key date field for deltas policy_trx_eff_date, -- good policy_earnings_end_date, -- good
--			[Time_AccountingPeriod]				= convert(varchar(4),year(TRX.accounting_period)) + 'M' + case when month(TRX.accounting_period) < 10 then '0' else '' end + convert(varchar(2),month(TRX.accounting_period))  , --policy_trx_booking_date, 
--			[Time_GeniusTransactionDate]		= convert(varchar(4),year(TRX.policy_trx_eff_date)) + 'M' + case when month(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),month(TRX.policy_trx_eff_date)) + 'D' + case when day(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),day(TRX.policy_trx_eff_date))  , -- good policy_trx_eff_date, --good
--			[Participant_MajorParticipantCode]	= '-9999',
--			[Participant_MinorParticipantCode]	= REINSURERID_EDW,
--			[JournalTypeCode]					= '3', -- premium, 1=csh, 2=jnl, 4=clm
--			[TransactionTypeCode]				= upper(left(replace(replace(replace(replace(trx_master.policy_trx_type,' ',''),'/',''),'-',''),'&',''),25)),
--			[RevenueCode]						= 'BRK',
--			[OrigCurrencyCode]					= 'USD',
--			[GrossRICode]						= '0', -- gross 0=RI
--			[PremiumFlag]						= convert(varchar(20),'N'),
--			[AccumulationSequence]				= '2',
--			[TransactionAmount]					= cast(isnull(CEDEDAQUISITIONCOST,0) as MONEY) ,
--			[TransactionAmountUSD]				= cast(isnull(CEDEDAQUISITIONCOST,0) as MONEY) ,
--			[ExchangeRate]						= '1.00000000',
--			[AuditNumber]						= 'DTRI' + convert(varchar(10),TRX.darwin_trx_id) +  '-' + cast(cededpremid as varchar(20)) + '3',
--			[CededPremiumPercentage]			= CAST(
--			CAST(
--				CASE WHEN CAST(SUBJECTPREMIUM as MONEY) <> 0 THEN (
--				CAST(CEDEDPREMIUM as FLOAT) / CAST(SUBJECTPREMIUM as FLOAT))
--				 ELSE 0 END 
--				 as FLOAT) as NUMERIC(38,15)),
--			[StatsLedgerSeq]					= 'DTRI' + convert(varchar(10),TRX.darwin_trx_id) +  '-' + cast(cededpremid as varchar(20)) + '3',
--			[EarningsStart]						= case when month(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),month(TRX.policy_trx_eff_date)) + '/' + case when day(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),day(TRX.policy_trx_eff_date)) + '/' + convert(varchar(4),year(TRX.policy_trx_eff_date))  + ' 00:00:00' ,
--			[EarningsEnd]						= case when month(TRX.policy_earnings_end_date) < 10 then '0' else '' end + convert(varchar(2),month(TRX.policy_earnings_end_date)) + '/' + case when day(TRX.policy_earnings_end_date) < 10 then '0' else '' end + convert(varchar(2),day(TRX.policy_earnings_end_date)) + '/' + convert(varchar(4),year(TRX.policy_earnings_end_date))  + ' 00:00:00' ,
--			[TotalEarningDays]					= datediff(day,TRX.policy_trx_eff_date,TRX.policy_earnings_end_date),
--			[Participant_ShareOfWhole]			= CAST(
--			CAST(
--				CASE WHEN CAST(SUBJECTPREMIUM as MONEY) <> 0 THEN (
--				CAST(CEDEDPREMIUM as FLOAT) / CAST(SUBJECTPREMIUM as FLOAT))
--				 ELSE 0 END 
--				 as FLOAT) as NUMERIC(38,15)) ,
--			[StatsHeaderSeq]					= 'DTRI' + convert(varchar(10),TRX.darwin_trx_id) +  '-' + cast(cededpremid as varchar(20)) + '3',
--			[PayeeCode]							= 'DRP' + trx_master.policy_producer_number, 
--			[ClaimsSectionCode]					= '-9999',
--			[StatsSecSeq]						= '1',
--			[StatsAmtSeq]						= '2',
--			[StatsPostingSeq]					= '1',
--			[OrigBrkrCode]						= '-9999',
--			[TransactionBranchCode]				= isnull(brch.branchcode,'-9999'),-- get branch code,
--			[TransactionBrokerCode]				= 'DRP' + trx_master.policy_producer_number ,-- get broker code, 
--			[TransactionInsurerCode]			= isnull(CARRIER_EDW,'-9999'), -- get carrier
--			[TransactionAssuredCode]			= 'DRA' + TRX.policy_account_number, --get assured
--			[NarrativeGroupCode]				= '-9999',
--			[TransDesc]							= 'RI - ' + trx_master.policy_trx_type,
--			[TransactionRef1]					= trx.policy_number,
--			[TransactionRef2]					= trx.darwin_trx_id,
--			[ClosedAmtOrig]						= 0,
--			[ClosedAmtAcct]						= 0,
--			[TotAllocAmtOrig]					= 0,
--			[TotAllocAmtUSD]					= 0,
--			[SettXDiffUSD]						= 0,
--			[WriteOffOrig]						= 0,
--			[WriteOffUSD]						= 0,
--			[WriteOffSett]						= 0,
--			[WriteOffSettCurr]					= 0,
--			[SettlementDueDate]					= '01/01/1900',
--			[AllocationStatus]					= '2', -- fully allocated
--			[TotUnallocAmtOrig]					= 0,
--			[TotUnallocAmtUSD]					= 0,
--			[PreAllocationGroup]				= '-9999', 
--			[LineOfBusinessCode]				= pol.LineOfBusinessCode, 
--			[LineOfBusiness]					= lob.LineOfBusinessName,
--			[TransactionASLOB]					= trx.ASLOB,
--			[Time_AdjustedAccountingPeriod]		= convert(varchar(4),year(accounting_period)) + 'M' + case when month(accounting_period) < 10 then '0' else '' end + convert(varchar(2),month(policy_trx_booking_date)),   --policy_trx_booking_date, 				
--			[PolicyCode]						= pol.PolicyCode,
--			[ICP]								= case when CARRIER_ABBREV = 'AWAU' then
--				case 
--					-- LEXINGTON is N/A for Dragon
--					-- when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '07/01/2004' and  CONVERT(DATETIME,trx.POLICY_EFF_DATE) <= '12/31/2004' then  '0' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) < '01/01/2008' then  '0.85' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) > '12/31/2007' then  '0.7' 
--					else '0'
--				end
--			when CARRIER_ABBREV = 'AWNAC' then
--				case
--					-- LEXINGTON is N/A for Dragon
--					-- when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '07/01/2004' and  CONVERT(DATETIME,trx.POLICY_EFF_DATE) <= '12/31/2004' then  '0' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '12/31/2006' and  trx.POLICY_ACCOUNT_STATE = 'FL' then  '0.50' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) < '01/01/2008'  and  trx.POLICY_ACCOUNT_STATE <> 'FL' then  '0.85' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) > '12/31/2007'  and  trx.POLICY_ACCOUNT_STATE <> 'FL' then  '0.70' 
--					else '0'
--				end
--			when CARRIER_ABBREV = 'AWRE' then
--				case
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) > '02/29/2008' and  trx.POLICY_ACCOUNT_STATE = 'FL'  then  '0.50' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) > '02/29/2008' and  trx.POLICY_ACCOUNT_STATE <> 'FL'  then  '0.70' 
--					else '0'
--				end
--			when CARRIER_ABBREV in ( 'DNA', 'CIC', 'CSIC', 'PRIC', 'GAIC') then
--				case
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) < '10/20/2008' then  '0' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '10/20/2008' and  trx.POLICY_ACCOUNT_STATE = 'FL'  then  '0.50' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '10/20/2008' and  trx.POLICY_ACCOUNT_STATE <> 'FL'  then  '0.70' 
--					else '0'
--				end
--			when CARRIER_ABBREV in ( 'DSI') then
--				case
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) < '10/20/2008' then  '0' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '10/20/2008' and  CONVERT(DATETIME,trx.POLICY_EFF_DATE) < '01/01/2010' then  '0.63' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '01/01/2010' then  '0.70' 
--					else '0'
--				end
--			else '0'
--			end,

--			ICP_FLAG							= case when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '01/01/2008' then 'Gross' else 'Net' end,
--			CededPolicyCode						= cast((convert(varchar(20),replicate('0',6-len(TRX.TREATY_ID))+ TRX.TREATY_ID) + replicate('0',2-len(TRX.LAYER_NUM)) + TRX.LAYER_NUM) as varchar(30)),
--			PolicyState							= trx.policy_account_state,
--			FinProdGroup						= trx.finprodgroup,
--			RESERVEGROUP						= trx.reservegroup,
--			TXN_PROD_DEPT_CD					= trx_master.AWLOBCODE,
--			DARWIN_TRX_ID						= CAST(trx.darwin_trx_id as INT),
--			COVERAGE							= trx.COVERAGE_CODE,
--			SUBJECTPREMIUM						= CAST(0 as MONEY)
--			from SRC_DRW_DB.dbo.V_EDW_CEDED_PREMIUM_FULL trx INNER JOIN
--			SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx_master ON trx_master.darwin_trx_id=trx.darwin_trx_id AND trx_master.coverage=trx.coverage_code 
--			left outer join EDW_Staging.dbo.MAP_DRW_POLICY pol on pol.drsubmissionID = trx.policy_subid
--			left outer join EDW_Staging.dbo.STG_CBE_LineOfBusiness lob on pol.LineOfBusinessCode = lob.LineOfBusinessCode
--			left outer join (select * from edw_staging.dbo.stg_cbe_branch where BranchCode <> 'BDA') brch on trx.branchdesc=brch.branchname
--			where trx.CEDEDAQUISITIONCOST <> '0'

--			-- now SUBJECT PREMIUM ROWS
--			INSERT INTO EDW_Staging.dbo.MAP_DRW_RI_TRX(
--			[PolicyCoverageCode],				
--			[RIPolicyCoverageCode],				
--			[PolicySectionDetailCode],			
--			[RIPolicySectionDetailCode],			
--			[Time_TransactionDate],				
--			[Time_AccountingDate],				
--			[Time_ReportingDate],				
--			[Time_EntryDate],					
--			[Time_AccountedFromDate],			
--			[Time_AccountedToDate],				
--			[Time_AccountingPeriod],				
--			[Time_GeniusTransactionDate],		
--			[Participant_MajorParticipantCode],	
--			[Participant_MinorParticipantCode],	
--			[JournalTypeCode],					
--			[TransactionTypeCode],				
--			[RevenueCode],						
--			[OrigCurrencyCode],					
--			[GrossRICode],						
--			[PremiumFlag],						
--			[AccumulationSequence],				
--			[TransactionAmount],					
--			[TransactionAmountUSD],				
--			[ExchangeRate],						
--			[AuditNumber],						
--			[CededPremiumPercentage],			
--			[StatsLedgerSeq],					
--			[EarningsStart],						
--			[EarningsEnd],						
--			[TotalEarningDays],					
--			[Participant_ShareOfWhole],			
--			[StatsHeaderSeq],					
--			[PayeeCode],							
--			[ClaimsSectionCode],					
--			[StatsSecSeq],						
--			[StatsAmtSeq],						
--			[StatsPostingSeq],					
--			[OrigBrkrCode],						
--			[TransactionBranchCode],				
--			[TransactionBrokerCode],				
--			[TransactionInsurerCode],			
--			[TransactionAssuredCode],			
--			[NarrativeGroupCode],				
--			[TransDesc],							
--			[TransactionRef1],					
--			[TransactionRef2],					
--			[ClosedAmtOrig],						
--			[ClosedAmtAcct],						
--			[TotAllocAmtOrig],					
--			[TotAllocAmtUSD],					
--			[SettXDiffUSD],						
--			[WriteOffOrig],						
--			[WriteOffUSD],						
--			[WriteOffSett],						
--			[WriteOffSettCurr],					
--			[SettlementDueDate],					
--			[AllocationStatus],					
--			[TotUnallocAmtOrig],					
--			[TotUnallocAmtUSD],					
--			[PreAllocationGroup],				
--			[LineOfBusinessCode],				
--			[LineOfBusiness],					
--			[TransactionASLOB],					
--			[Time_AdjustedAccountingPeriod],	
--			[PolicyCode],
--			[ICP],
--			[ICP_Flag],
--			[CededPolicyCode],
--			[PolicyState],
--			[FinProdGroup],
--			ReserveGroup,
--			TXN_PROD_DEPT_CD,
--			DARWIN_TRX_ID,
--			COVERAGE,
--			SUBJECTPREMIUM
--			)
--			select 
--			[PolicyCoverageCode]				= convert(varchar(20),trx.policy_subid) + '01001' + trx.policy_account_state + '001',
--			[RIPolicyCoverageCode]				= cast(('DRI_' + convert(varchar(20),replicate('0',6-len(TRX.TREATY_ID))+TRX.TREATY_ID) + replicate('0',2-len(TRX.LAYER_NUM))+TRX.LAYER_NUM) + '001001' as varchar(30)),
--			[PolicySectionDetailCode]			= convert(varchar(20),trx.policy_subid) + '01001' + trx.policy_account_state,
--			[RIPolicySectionDetailCode]			= cast(('DRI_' + convert(varchar(20),replicate('0',6-len(TRX.TREATY_ID))+TRX.TREATY_ID) + replicate('0',2-len(TRX.LAYER_NUM))+TRX.LAYER_NUM) + '001' as varchar(30)),
--			[Time_TransactionDate]				= case when month(getdate()) < 10 then '0' else '' end + convert(varchar(2),month(getdate())) + '/' + case when day(getdate()) < 10 then '0' else '' end + convert(varchar(2),day(getdate())) + '/' + convert(varchar(4),year(getdate()))  + ' 00:00:00' ,
--			[Time_AccountingDate]				= convert(varchar(4),year(trx_master.policy_trx_booking_date)) + 'M' + case when month(trx_master.policy_trx_booking_date) < 10 then '0' else '' end + convert(varchar(2),month(trx_master.policy_trx_booking_date)) + 'D' + case when day(trx_master.policy_trx_booking_date) < 10 then '0' else '' end + convert(varchar(2),day(trx_master.policy_trx_booking_date))  ,
--			[Time_ReportingDate]				= convert(varchar(4),year(trx_master.policy_trx_booking_date)) + 'M' + case when month(trx_master.policy_trx_booking_date) < 10 then '0' else '' end + convert(varchar(2),month(trx_master.policy_trx_booking_date)) + 'D' + case when day(trx_master.policy_trx_booking_date) < 10 then '0' else '' end + convert(varchar(2),day(trx_master.policy_trx_booking_date))  ,
--			[Time_EntryDate]					= convert(varchar(4),year(trx_master.policy_trx_process_date)) + 'M' + case when month(trx_master.policy_trx_process_date) < 10 then '0' else '' end + convert(varchar(2),month(trx_master.policy_trx_process_date)) + 'D' + case when day(trx_master.policy_trx_process_date) < 10 then '0' else '' end + convert(varchar(2),day(trx_master.policy_trx_process_date))  , -- done key date field for deltas
--			[Time_AccountedFromDate]			= convert(varchar(4),year(TRX.policy_trx_eff_date)) + 'M' + case when month(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),month(TRX.policy_trx_eff_date)) + 'D' + case when day(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),day(TRX.policy_trx_eff_date))  , -- done key date field for deltas policy_trx_eff_date, -- good
--			[Time_AccountedToDate]				= convert(varchar(4),year(TRX.policy_earnings_end_date)) + 'M' + case when month(TRX.policy_earnings_end_date) < 10 then '0' else '' end + convert(varchar(2),month(TRX.policy_earnings_end_date)) + 'D' + case when day(TRX.policy_earnings_end_date) < 10 then '0' else '' end + convert(varchar(2),day(TRX.policy_earnings_end_date))  , -- done key date field for deltas policy_trx_eff_date, -- good policy_earnings_end_date, -- good
--			[Time_AccountingPeriod]				= convert(varchar(4),year(TRX.accounting_period)) + 'M' + case when month(TRX.accounting_period) < 10 then '0' else '' end + convert(varchar(2),month(TRX.accounting_period))  , --policy_trx_booking_date, 
--			[Time_GeniusTransactionDate]		= convert(varchar(4),year(TRX.policy_trx_eff_date)) + 'M' + case when month(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),month(TRX.policy_trx_eff_date)) + 'D' + case when day(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),day(TRX.policy_trx_eff_date))  , -- good policy_trx_eff_date, --good
--			[Participant_MajorParticipantCode]	= '-9999',
--			[Participant_MinorParticipantCode]	= REINSURERID_EDW,
--			[JournalTypeCode]					= '3', -- premium, 1=csh, 2=jnl, 4=clm
--			[TransactionTypeCode]				= upper(left(replace(replace(replace(replace(trx_master.policy_trx_type,' ',''),'/',''),'-',''),'&',''),25)),
--			[RevenueCode]						= '-9999',
--			[OrigCurrencyCode]					= 'USD',
--			[GrossRICode]						= '0', -- gross 0=RI
--			[PremiumFlag]						= convert(varchar(20),'N'),
--			[AccumulationSequence]				= '2',
--			[TransactionAmount]					= cast(0 as MONEY) ,
--			[TransactionAmountUSD]				= cast(0 as MONEY) ,
--			[ExchangeRate]						= '1.00000000',
--			[AuditNumber]						= 'DTRI' + convert(varchar(10),TRX.darwin_trx_id) +  '-' + cast(cededpremid as varchar(20)) + '5',
--			[CededPremiumPercentage]			= CAST(
--			CAST(
--				CASE WHEN CAST(SUBJECTPREMIUM as MONEY) <> 0 THEN (
--				CAST(CEDEDPREMIUM as FLOAT) / CAST(SUBJECTPREMIUM as FLOAT))
--				 ELSE 0 END 
--				 as FLOAT) as NUMERIC(38,15)) ,
--			[StatsLedgerSeq]					= 'DTRI' + convert(varchar(10),TRX.darwin_trx_id) +  '-' + cast(cededpremid as varchar(20)) + '5',
--			[EarningsStart]						= case when month(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),month(TRX.policy_trx_eff_date)) + '/' + case when day(TRX.policy_trx_eff_date) < 10 then '0' else '' end + convert(varchar(2),day(TRX.policy_trx_eff_date)) + '/' + convert(varchar(4),year(TRX.policy_trx_eff_date))  + ' 00:00:00' ,
--			[EarningsEnd]						= case when month(TRX.policy_earnings_end_date) < 10 then '0' else '' end + convert(varchar(2),month(TRX.policy_earnings_end_date)) + '/' + case when day(TRX.policy_earnings_end_date) < 10 then '0' else '' end + convert(varchar(2),day(TRX.policy_earnings_end_date)) + '/' + convert(varchar(4),year(TRX.policy_earnings_end_date))  + ' 00:00:00' ,
--			[TotalEarningDays]					= datediff(day,TRX.policy_trx_eff_date,TRX.policy_earnings_end_date),
--			[Participant_ShareOfWhole]			= CAST(
--			CAST(
--				CASE WHEN CAST(SUBJECTPREMIUM as MONEY) <> 0 THEN (
--				CAST(CEDEDPREMIUM as FLOAT) / CAST(SUBJECTPREMIUM as FLOAT))
--				 ELSE 0 END 
--				 as FLOAT) as NUMERIC(38,15)),
--			[StatsHeaderSeq]					= 'DTRI' + convert(varchar(10),TRX.darwin_trx_id) +  '-' + cast(cededpremid as varchar(20)) + '5',
--			[PayeeCode]							= 'DRP' + trx_master.policy_producer_number, 
--			[ClaimsSectionCode]					= '-9999',
--			[StatsSecSeq]						= '1',
--			[StatsAmtSeq]						= '2',
--			[StatsPostingSeq]					= '1',
--			[OrigBrkrCode]						= '-9999',
--			[TransactionBranchCode]				= isnull(brch.branchcode,'-9999'),-- get branch code,
--			[TransactionBrokerCode]				= 'DRP' + trx_master.policy_producer_number ,-- get broker code, 
--			[TransactionInsurerCode]			= isnull(CARRIER_EDW,'-9999'), -- get carrier
--			[TransactionAssuredCode]			= 'DRA' + TRX.policy_account_number, --get assured
--			[NarrativeGroupCode]				= '-9999',
--			[TransDesc]							= 'RI - ' + trx_master.policy_trx_type,
--			[TransactionRef1]					= trx.policy_number,
--			[TransactionRef2]					= trx.darwin_trx_id,
--			[ClosedAmtOrig]						= 0,
--			[ClosedAmtAcct]						= 0,
--			[TotAllocAmtOrig]					= 0,
--			[TotAllocAmtUSD]					= 0,
--			[SettXDiffUSD]						= 0,
--			[WriteOffOrig]						= 0,
--			[WriteOffUSD]						= 0,
--			[WriteOffSett]						= 0,
--			[WriteOffSettCurr]					= 0,
--			[SettlementDueDate]					= '01/01/1900',
--			[AllocationStatus]					= '2', -- fully allocated
--			[TotUnallocAmtOrig]					= 0,
--			[TotUnallocAmtUSD]					= 0,
--			[PreAllocationGroup]				= '-9999', 
--			[LineOfBusinessCode]				= pol.LineOfBusinessCode, 
--			[LineOfBusiness]					= lob.LineOfBusinessName,
--			[TransactionASLOB]					= trx.ASLOB,
--			[Time_AdjustedAccountingPeriod]		= convert(varchar(4),year(accounting_period)) + 'M' + case when month(accounting_period) < 10 then '0' else '' end + convert(varchar(2),month(policy_trx_booking_date)),   --policy_trx_booking_date, 				
--			[PolicyCode]						= pol.PolicyCode,
--			[ICP]								= case when CARRIER_ABBREV = 'AWAU' then
--				case 
--					-- LEXINGTON is N/A for Dragon
--					-- when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '07/01/2004' and  CONVERT(DATETIME,trx.POLICY_EFF_DATE) <= '12/31/2004' then  '0' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) < '01/01/2008' then  '0.85' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) > '12/31/2007' then  '0.7' 
--					else '0'
--				end
--			when CARRIER_ABBREV = 'AWNAC' then
--				case
--					-- LEXINGTON is N/A for Dragon
--					-- when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '07/01/2004' and  CONVERT(DATETIME,trx.POLICY_EFF_DATE) <= '12/31/2004' then  '0' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '12/31/2006' and  trx.POLICY_ACCOUNT_STATE = 'FL' then  '0.50' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) < '01/01/2008'  and  trx.POLICY_ACCOUNT_STATE <> 'FL' then  '0.85' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) > '12/31/2007'  and  trx.POLICY_ACCOUNT_STATE <> 'FL' then  '0.70' 
--					else '0'
--				end
--			when CARRIER_ABBREV = 'AWRE' then
--				case
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) > '02/29/2008' and  trx.POLICY_ACCOUNT_STATE = 'FL'  then  '0.50' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) > '02/29/2008' and  trx.POLICY_ACCOUNT_STATE <> 'FL'  then  '0.70' 
--					else '0'
--				end
--			when CARRIER_ABBREV in ( 'DNA', 'CIC', 'CSIC', 'PRIC', 'GAIC') then
--				case
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) < '10/20/2008' then  '0' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '10/20/2008' and  trx.POLICY_ACCOUNT_STATE = 'FL'  then  '0.50' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '10/20/2008' and  trx.POLICY_ACCOUNT_STATE <> 'FL'  then  '0.70' 
--					else '0'
--				end
--			when CARRIER_ABBREV in ( 'DSI') then
--				case
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) < '10/20/2008' then  '0' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '10/20/2008' and  CONVERT(DATETIME,trx.POLICY_EFF_DATE) < '01/01/2010' then  '0.63' 
--					when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '01/01/2010' then  '0.70' 
--					else '0'
--				end
--			else '0'
--			end,

--			ICP_FLAG							= case when CONVERT(DATETIME,trx.POLICY_EFF_DATE) >= '01/01/2008' then 'Gross' else 'Net' end,
--			CededPolicyCode						= cast((convert(varchar(20),replicate('0',6-len(TRX.TREATY_ID))+ TRX.TREATY_ID) + replicate('0',2-len(TRX.LAYER_NUM)) + TRX.LAYER_NUM) as varchar(30)),
--			PolicyState							= trx.policy_account_state,
--			FinProdGroup						= trx.finprodgroup,
--			RESERVEGROUP						= trx.reservegroup,
--			TXN_PROD_DEPT_CD					= trx_master.AWLOBCODE,
--			DARWIN_TRX_ID						= CAST(trx.darwin_trx_id as INT),
--			COVERAGE							= trx.COVERAGE_CODE,
--			SUBJECTPREMIUM						= CAST(trx.SUBJECTPREMIUM as MONEY)
--			from SRC_DRW_DB.dbo.V_EDW_CEDED_PREMIUM_FULL trx INNER JOIN
--			SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx_master ON trx_master.darwin_trx_id=trx.darwin_trx_id AND trx_master.coverage=trx.coverage_code 
--			left outer join EDW_Staging.dbo.MAP_DRW_POLICY pol on pol.drsubmissionID = trx.policy_subid
--			left outer join EDW_Staging.dbo.STG_CBE_LineOfBusiness lob on pol.LineOfBusinessCode = lob.LineOfBusinessCode
--			left outer join (select * from edw_staging.dbo.stg_cbe_branch where BranchCode <> 'BDA') brch on trx.branchdesc=brch.branchname
--			where trx.SUBJECTPREMIUM <> '0'

--			UPDATE  EDW_Staging.dbo.MAP_DRW_RI_TRX
--			SET     TransactionASLOB = RIGHT(transactionaslob ,LEN(transactionaslob) - 1)
--			WHERE   LEFT(transactionaslob , 1) = '0'

--			IF  EXISTS (SELECT 1 FROM EDW_Staging.sys.indexes WHERE object_id = OBJECT_ID(N'EDW_Staging.dbo.MAP_DRW_RI_TRX') AND name = N'idx_DRW_RI_Trx')
--				BEGIN
--					ALTER INDEX idx_DRW_RI_Trx ON EDW_Staging.dbo.MAP_DRW_RI_TRX REBUILD
--					WITH (MAXDOP=8  , SORT_IN_TEMPDB = ON, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON, FILLFACTOR = 80)
--				END
--			ELSE
--				BEGIN
--					CREATE INDEX idx_DRW_RI_Trx ON EDW_Staging.dbo.MAP_DRW_RI_TRX (auditnumber)
--        			WITH (PAD_INDEX  = OFF, MAXDOP=8  , SORT_IN_TEMPDB = ON, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON, FILLFACTOR = 100)
--				END
							
--			TRUNCATE TABLE EDW_Staging.dbo.STG_TDS_Financials_DRW_RI 

--			INSERT INTO EDW_Staging.dbo.STG_TDS_Financials_DRW_RI
--			SELECT
--			[PolicyCoverageCode],				
--			[RIPolicyCoverageCode],				
--			[PolicySectionDetailCode],			
--			[RIPolicySectionDetailCode],			
--			[Time_TransactionDate],				
--			[Time_AccountingDate],				
--			[Time_ReportingDate],				
--			[Time_EntryDate],					
--			[Time_AccountedFromDate],			
--			[Time_AccountedToDate],				
--			[Time_AccountingPeriod],				
--			[Time_GeniusTransactionDate],		
--			[Participant_MajorParticipantCode],	
--			[Participant_MinorParticipantCode],	
--			[JournalTypeCode],					
--			[TransactionTypeCode],				
--			[RevenueCode],						
--			[OrigCurrencyCode],					
--			[GrossRICode],						
--			[PremiumFlag],						
--			[AccumulationSequence],				
--			[TransactionAmount],					
--			[TransactionAmountUSD],				
--			[ExchangeRate],						
--			[AuditNumber],						
--			[CededPremiumPercentage],			
--			[StatsLedgerSeq],					
--			[EarningsStart],						
--			[EarningsEnd],						
--			[TotalEarningDays],					
--			[Participant_ShareOfWhole],			
--			[StatsHeaderSeq],					
--			[PayeeCode],							
--			[ClaimsSectionCode],					
--			[StatsSecSeq],						
--			[StatsAmtSeq],						
--			[StatsPostingSeq],					
--			[OrigBrkrCode],						
--			[TransactionBranchCode],				
--			[TransactionBrokerCode],				
--			[TransactionInsurerCode],			
--			[TransactionAssuredCode],			
--			[NarrativeGroupCode],				
--			[TransDesc],							
--			[TransactionRef1],					
--			[TransactionRef2],					
--			[ClosedAmtOrig],						
--			[ClosedAmtAcct],						
--			[TotAllocAmtOrig],					
--			[TotAllocAmtUSD],					
--			[SettXDiffUSD],						
--			[WriteOffOrig],						
--			[WriteOffUSD],						
--			[WriteOffSett],						
--			[WriteOffSettCurr],					
--			[SettlementDueDate],					
--			[AllocationStatus],					
--			[TotUnallocAmtOrig],					
--			[TotUnallocAmtUSD],					
--			[PreAllocationGroup],				
--			[LineOfBusinessCode],				
--			[LineOfBusiness],					
--			[TransactionASLOB],					
--			[Time_AdjustedAccountingPeriod],
--			[PolicyCode],
--			[ICP],
--			[ICP_Flag],
--			[CededPolicyCode],
--			[PolicyState],
--			[FinProdGroup],
--			ReserveGroup,
--			TXN_PROD_DEPT_CD,
--			DARWIN_TRX_ID,
--			COVERAGE,
--			SUBJECTPREMIUM
--			FROM
--				EDW_Staging.dbo.MAP_DRW_RI_TRX	

                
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

