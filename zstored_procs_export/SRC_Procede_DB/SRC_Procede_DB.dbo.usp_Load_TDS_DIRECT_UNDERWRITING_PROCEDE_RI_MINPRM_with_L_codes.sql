-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_Load_TDS_DIRECT_UNDERWRITING_PROCEDE_RI_MINPRM_with_L_codes



CREATE PROCEDURE [dbo].usp_Load_TDS_DIRECT_UNDERWRITING_PROCEDE_RI_MINPRM_with_L_codes

AS 
	/*****************************************************************************
	**		Name:	usp_Load_TDS_DIRECT_UNDERWRITING_PROCEDE_RI_MINPRM_with_L_codes
	**		Desc:	Data Source to split Ceded Net Premium by the L codes proportioanlly based on the actual ceded numbers.
	**
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		03/07/2013	Masha Shtaveman		initial verstion
	**		2024-08-29	Kanagavel		    Adding rptcurr1 and rptcurr1_cd update for mincede source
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
		DECLARE @CurrentPartitionDate datetime,
		@AccountingPeriod_Date datetime
		

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

		-- Get Accounting period to use - check if we have value in the control table
		IF   NOT EXISTS ( SELECT accounting_period_date FROM  src_procede_db.dbo.MinCededPrem_accounting_period WHERE accounting_period_date IS NOT NULL) 
		BEGIN 
			SELECT TOP 1 @AccountingPeriod_Date = current_partition_date 
			FROM EDW_PREPROD.dbo.partition_manager
			WHERE   table_name = 'ALL'
		END
 
		ELSE
		BEGIN 
			SELECT TOP 1 @AccountingPeriod_Date = accounting_period_date 
			FROM  src_procede_db.dbo.MinCededPrem_accounting_period 
			WHERE accounting_period_date IS NOT NULL
		END

		
		IF  EXISTS (Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#temp_work') AND Type = 'U') 
		BEGIN
			DROP TABLE #temp_work
		END

			DELETE TDS
			FROM EDW_Staging.[Procede].TDS_DIRECT_UNDERWRITING_PROCEDE_MinPrem_Detail TDS
			WHERE accounting_period_date=@AccountingPeriod_Date

			;
			with CTE as
				(SELECT distinct CEDED_MASTER_PoLiCY, TRANS_REF1
				FROM EDW_Staging.[Procede].TDS_DIRECT_UNDERWRITING_PROCEDE_MinPrem_Summary
				JOIN EDW_PREPROD.dbo.MAP_TIME mtap ON ACCOUNTING_PERIOD_MONTH = mtap.BE_ID
				WHERE    mtap.K1PERIOD_OF_TIME =@AccountingPeriod_Date)

				select --"CEDED_MSTR_PLCY_OID",
				CEDED_MASTER_PoLiCY, CTE.TRANS_REF1, 
				"RS_Direct_Underwriting"."TXN_BRCH_OID",
				"RS_Direct_Underwriting".TXN_PROD_DEPT_CD,
				"RS_Direct_Underwriting".[TRANSACTION_LOB_OID]  ,
				"RS_Direct_Underwriting".TRANSACTION_INSURER_OID,
				"RS_Direct_Underwriting"."L01" AS "L01___Entity" ,
				"RS_Direct_Underwriting"."L02" AS "L02___Segment_AD" ,
				"RS_Direct_Underwriting"."L03" AS "L03___Department_LOB" ,
				"RS_Direct_Underwriting"."L06" AS "L06___Branch" ,
				"RS_Direct_Underwriting"."L10" AS "L10___Local_Reporting_Year",
				"RS_Direct_Underwriting"."L04"  ,
				"RS_Direct_Underwriting"."L07" ,
				MBU,
				
				SUM("RS_Direct_Underwriting"."CEDEDPREMIUMUSD") AS "Ceded_Premium__USD_" ,
				SUM("RS_Direct_Underwriting"."CEDEDPREMIUM") AS "Ceded_Premium__Original_" ,
				SUM("RS_Direct_Underwriting"."CEDED_ACQUISITION_COST_US") AS "Ceded_Acquisition_Cost__USD" ,
				SUM("RS_Direct_Underwriting"."CEDED_ACQUISITION_COST") AS "Ceded_Acquisition_Cost__ORG" 
				,cast (0/1000000 as decimal(18, 9))  as Percentage
				,CAST (0.00 AS  decimal(18,2)) as Sum_By_Layer
			INTO #temp_work
			from CTE 
			JOIN  "EDW_PREPROD"."dbo"."MAP_POLICY_RI" PLCY  ON  PLCY.PLCY_NBR = CTE.TRANS_REF1
			JOIN "EDW_PREPROD"."WHSUSR"."RS_DIRECT_UNDERWRITING" "RS_Direct_Underwriting"
			ON "RS_Direct_Underwriting"."CEDED_MSTR_PLCY_OID" = PLCY.BE_ID
			WHERE    accounting_period_date  <= @AccountingPeriod_Date
			--	WHERE accounting_period_date <= '2021-06-01 00:00:00.000'
				group by --"CEDED_MSTR_PLCY_OID",
				"RS_Direct_Underwriting"."TXN_BRCH_OID",
				"RS_Direct_Underwriting".TXN_PROD_DEPT_CD,
				"RS_Direct_Underwriting".[TRANSACTION_LOB_OID]  ,
				"RS_Direct_Underwriting".TRANSACTION_INSURER_OID,
				"RS_Direct_Underwriting"."L01" ,
				"RS_Direct_Underwriting"."L02" ,
				"RS_Direct_Underwriting"."L03"  ,
				"RS_Direct_Underwriting"."L06"  ,
				"RS_Direct_Underwriting"."L10" ,
				"RS_Direct_Underwriting"."L04"  ,
				"RS_Direct_Underwriting"."L07" ,
				 MBU, 
				 CEDED_MASTER_PoLiCY, 
				 CTE.TRANS_REF1
			
				--select distinct "CEDED_MSTR_PLCY_OID", PLCY_NBR from #temp_work2
			
				;
				WITH CTE AS (	
					SELECT CEDED_MASTER_PoLiCY , sum ("Ceded_Premium__USD_") as layer_s 
					FROM #temp_work
					GROUP BY CEDED_MASTER_PoLiCY) 
				UPDATE #temp_work
				SET  Percentage = cast("Ceded_Premium__USD_"/ layer_s  as decimal(18,9)) ,
				sum_by_layer = layer_s
				FROM CTE JOIN #temp_work ON #temp_work.CEDED_MASTER_PoLiCY =  CTE.CEDED_MASTER_PoLiCY

			--select * from #temp_work
			--	 quick check
				--select "CEDED_MSTR_PLCY_OID", Sum_By_Layer, sum(percentage) from #temp_work
				--group by "CEDED_MSTR_PLCY_OID", Sum_By_Layer
				--order by "CEDED_MSTR_PLCY_OID", Sum_By_Layer
		
			
			INSERT INTO EDW_Staging.[Procede].TDS_DIRECT_UNDERWRITING_PROCEDE_MinPrem_Detail
			(	
			[AD_ID]							,
			[BATCH_ID]						 ,
			[TRANSACTION_ID]				, 
			[TRANSACTION_DATE]				,
			[TRANSACTION_REF]				,
			[TRANSACTION_NOTE]				,
			[SUB_BATCH_ID]					,
			[ORIGINAL_BROKER]				,
			[PAYEE] ,
			[DIRECT_MASTER_POLICY]			,
			[ACCOUNTING_DAY]				,
			[PARTICIPANT]					, 
			[GROSS_RI]						, 
			ACCUMULATION_SEQUENCE	,
			[PREMIUM_FLAG]	,
			[ORIG_ORIGINAL_CURRENCY]		 , 
			[REVENUE_CODE]					,
			[TRANSACTION_TYPE]				,
			[JOURNAL_TYPE]					, 
			[TRANSACTION_BRANCH]			,
			[TRANSACTION_AMOUNT]			,
			[TRANSACTION_AMOUNT_UOM]		,
			[TRANSACTION_AMOUNT__USD_]		,
			[TRANSACTION_AMOUNT__USD__UOM]	,
			[FINANCIALS_EXCHANGE_RATE]		,
			[FINANCIALS_EXCHANGE_RATE_UOM]	,
			[CEDED_PREMIUM_PERCENTAGE]		,
			[CEDED_PREMIUM_PERCENTAGE_UOM]	,
			[SHARE_OF_WHOLE_PERCENT]		,
			[SHARE_OF_WHOLE_PERCENT_UOM]	,
			[CLAIM_SECTION]					, 
			[ACCOUNTING_PERIOD_MONTH]		, 
			[REPORTING_DAY]					,
			[TRANSACTION_DATE_DAY]			,
			[ACCOUNTED_FROM_DAY]			,
			[ACCOUNTED_TO_DAY]				,
			[ENTRY_DATE_DAY]				,
			[AUDIT_NBR]						,
			[TOTAL_EARNINGS_DAYS]			,
			[EARNINGS_START_DATE]			,
			[EARNINGS_END_DATE]				,
			[STATSHEADERSEQ]				,
			[StatsSecSeq]					,
			[StatsAmtSeq]					,
			[StatsLedgerSeq]				,
			[StatsPostingSeq]				,
			[CEDED_MASTER_POLICY]			,
			[TRANSACTION_INSURER]			,
			[TRANSACTION_BROKER]		, 
			[TRANSACTION_ASSURED] ,
			[NARRATIVE]						,
			[ALLOCATION_STATUS]				,
			[CLOSED_AMT_ORIG]			,
			[CLOSEDAMTORIG_UOM]				,
			[CLOSED_AMT_USD]			,
			[CLOSEDAMTUSD_UOM]				,
			[SETTLE_EXC_DIFF_USD]			,
			[SETTLEEXCDIFFUSD_UOM]			,
			[TOT_ALLOC_AMT_ORIG]			,
			[TOTALLOCAMTORIG_UOM]			,
			[TOT_ALLOC_AMT_USD]			,
			[TOTALLOCAMTUSD_UOM]			,
			[WRITEOFF_AMT_ORIG]				,
			[WRITEOFFAMTORIG_UOM]			,
			[WRITEOFF_AMT_SETT]				,
			[WRITEOFFAMTSETT_UOM]			,
			[WRITEOFF_AMT_USD]				,
			[WRITEOFFAMTUSD_UOM]			,
			[TRANS_DESC]					 ,
			[TRANS_REF1]					 ,
			[TRANS_REF2]					 ,
			[SETTL_DUE_DT]					 ,
			[WOFF_SETTL_CURR]				, 
			[TOT_UNALLOCATED_ORIG]			,
			[TOT_UNALLOCATED_ORIG_UOM]		,
			[TOT_UNALLOCATED_USD]			,
			[TOT_UNALLOCATED_USD_UOM],
			[TRANSACTION_LOB]			,
			[TRANSACTION_ASLOB] , 
			[PREALLOCATION_GROUP]	, 
			[ADJ_ACCT_PERIOD_MONTH]			,
			[TRANSACTIONICPFLAG]			,
			[TRANSACTIONICP]				,
			--[FINPRODGROUP]					,
			--ReserveGroup					,
			TXN_PROD_DEPT_CD				,
			DARWIN_TRX_ID					,
			COVERAGE						,
			[UnallocatedTranAmount]	,
			[UnallocatedTranAmountUSD]		,
			[CededContractLayerCode] ,
			[REINSDESIGNATIONCODE1]  ,
			[REINSDESIGNATIONCODE2] ,
			IRSourceCode,
			MBU ,
			L01___Entity ,
			L02___Segment_AD ,
			L03___Department_LOB ,
			L04,
			L06___Branch   ,
			L07  ,
			L10___Local_Reporting_Year,
			accounting_period_date
		 )
	
			
			SELECT 
						[AD_ID]							,
			[BATCH_ID]						 ,
			[TRANSACTION_ID]				, 
			[TRANSACTION_DATE]				,
			[TRANSACTION_REF]				,
			[TRANSACTION_NOTE]				,
			[SUB_BATCH_ID]					,
			[ORIGINAL_BROKER]				,
			[PAYEE] ,
			[DIRECT_MASTER_POLICY]			,
			[ACCOUNTING_DAY]				,
			[PARTICIPANT]					, 
			[GROSS_RI]						, 
			ACCUMULATION_SEQUENCE	,
			[PREMIUM_FLAG]	,
			[ORIG_ORIGINAL_CURRENCY]		 , 
			[REVENUE_CODE]					,
			[TRANSACTION_TYPE]				,
			[JOURNAL_TYPE]					, 
			"TXN_BRCH_OID"			,
			[TRANSACTION_AMOUNT]	= 	ISNULL(CAST (Percentage*[TRANSACTION_AMOUNT]  AS  decimal(18,2)), 0.00), --calculate
			[TRANSACTION_AMOUNT_UOM]		,
			[TRANSACTION_AMOUNT__USD_]	= ISNULL(CAST(Percentage*[TRANSACTION_AMOUNT__USD_] AS  decimal(18,2)),0.00)	,--calculate
			[TRANSACTION_AMOUNT__USD__UOM]	,
			[FINANCIALS_EXCHANGE_RATE]		,
			[FINANCIALS_EXCHANGE_RATE_UOM]	,
			[CEDED_PREMIUM_PERCENTAGE]		,
			[CEDED_PREMIUM_PERCENTAGE_UOM]	,
			[SHARE_OF_WHOLE_PERCENT]		,
			[SHARE_OF_WHOLE_PERCENT_UOM]	,
			[CLAIM_SECTION]					, 
			[ACCOUNTING_PERIOD_MONTH]		, 
			[REPORTING_DAY]					,
			[TRANSACTION_DATE_DAY]			,
			[ACCOUNTED_FROM_DAY]			,
			[ACCOUNTED_TO_DAY]				,
			[ENTRY_DATE_DAY]				,
			[AUDIT_NBR]						,
			[TOTAL_EARNINGS_DAYS]			,
			[EARNINGS_START_DATE]			,
			[EARNINGS_END_DATE]				,
			[STATSHEADERSEQ]				,
			[StatsSecSeq]					,
			[StatsAmtSeq]					,
			[StatsLedgerSeq]				,
			[StatsPostingSeq]				,
			TDS.[CEDED_MASTER_POLICY]			,
			TRANSACTION_INSURER_OID			,
			[TRANSACTION_BROKER]		, 
			[TRANSACTION_ASSURED] ,
			[NARRATIVE]						,
			[ALLOCATION_STATUS]				,
			[CLOSED_AMT_ORIG]			,
			[CLOSEDAMTORIG_UOM]				,
			[CLOSED_AMT_USD]			,
			[CLOSEDAMTUSD_UOM]				,
			[SETTLE_EXC_DIFF_USD]			,
			[SETTLEEXCDIFFUSD_UOM]			,
			[TOT_ALLOC_AMT_ORIG]			, 
			[TOTALLOCAMTORIG_UOM]			,
			[TOT_ALLOC_AMT_USD]			,
			[TOTALLOCAMTUSD_UOM]			,
			[WRITEOFF_AMT_ORIG]				,
			[WRITEOFFAMTORIG_UOM]			,
			[WRITEOFF_AMT_SETT]				,
			[WRITEOFFAMTSETT_UOM]			,
			[WRITEOFF_AMT_USD]				,
			[WRITEOFFAMTUSD_UOM]			,
			[TRANS_DESC]					 ,
			TDS.[TRANS_REF1]					 ,
			[TRANS_REF2]					 ,
			[SETTL_DUE_DT]					 ,
			[WOFF_SETTL_CURR]				, 
			[TOT_UNALLOCATED_ORIG]			,
			[TOT_UNALLOCATED_ORIG_UOM]		,
			[TOT_UNALLOCATED_USD]			,
			[TOT_UNALLOCATED_USD_UOM],
			[TRANSACTION_LOB_OID]			,
			[TRANSACTION_ASLOB] , 
			[PREALLOCATION_GROUP]	, 
			[ADJ_ACCT_PERIOD_MONTH]			,
			[TRANSACTIONICPFLAG]			,
			[TRANSACTIONICP]				,
			--[FINPRODGROUP]					,
			--ReserveGroup					,
			T.TXN_PROD_DEPT_CD				,
			DARWIN_TRX_ID					,
			COVERAGE						,
			[UnallocatedTranAmount]	,
			[UnallocatedTranAmountUSD]		,
			[CededContractLayerCode] ,
			[REINSDESIGNATIONCODE1]  ,
			[REINSDESIGNATIONCODE2] ,
			IRSourceCode,
			MBU ,
			L01___Entity ,
			L02___Segment_AD ,
			L03___Department_LOB ,
			L04,
			L06___Branch   ,
			L07  ,
			L10___Local_Reporting_Year,
			@AccountingPeriod_Date
			--,[TRANSACTION_AMOUNT] as prt_amt, --debug
			--Percentage --debug
			--drop table #temp_dtl --debug
			--into #temp_dtl --debug
			from #temp_work T
			JOIN EDW_Staging.[Procede].TDS_DIRECT_UNDERWRITING_PROCEDE_MinPrem_Summary TDS
			ON TDS.CEDED_MASTER_PoLiCY = T.CEDED_MASTER_PoLiCY
			JOIN EDW_PREPROD.dbo.MAP_TIME mtap ON tds.ACCOUNTING_PERIOD_MONTH = mtap.BE_ID
			WHERE    mtap.K1PERIOD_OF_TIME =@AccountingPeriod_Date

			--check
			--select [CEDED_MASTER_POLICY], [PARTICIPANT], sum([TRANSACTION_AMOUNT]), prt_amt, prt_amt-sum([TRANSACTION_AMOUNT])
			--from #temp_dtl
			--group by CEDED_MASTER_POLICY, [PARTICIPANT], prt_amt
			--order by [CEDED_MASTER_POLICY], [PARTICIPANT]
	
	
			UPDATE TDS
			SET [TOT_ALLOC_AMT_ORIG]	=[TRANSACTION_AMOUNT]	,
				[TOT_ALLOC_AMT_USD]	=[TRANSACTION_AMOUNT__USD_]	
			FROM EDW_Staging.[Procede].TDS_DIRECT_UNDERWRITING_PROCEDE_MinPrem_Detail TDS
			JOIN EDW_PREPROD.dbo.MAP_TIME mtap ON tds.ACCOUNTING_PERIOD_MONTH = mtap.BE_ID
			WHERE   accounting_period_date =@AccountingPeriod_Date

	
	/******  Calculate Australian Taxes  3%  ******/
			INSERT INTO EDW_Staging.[Procede].TDS_DIRECT_UNDERWRITING_PROCEDE_MinPrem_Detail
					(	
					[AD_ID]							,
					[BATCH_ID]						 ,
					[TRANSACTION_ID]				, 
					[TRANSACTION_DATE]				,
					[TRANSACTION_REF]				,
					[TRANSACTION_NOTE]				,
					[SUB_BATCH_ID]					,
					[ORIGINAL_BROKER]				,
					[PAYEE] ,
					[DIRECT_MASTER_POLICY]			,
					[ACCOUNTING_DAY]				,
					[PARTICIPANT]					, 
					[GROSS_RI]						, 
					ACCUMULATION_SEQUENCE	,
					[PREMIUM_FLAG]	,
					[ORIG_ORIGINAL_CURRENCY]		 , 
					[REVENUE_CODE]					,
					[TRANSACTION_TYPE]				,
					[JOURNAL_TYPE]					, 
					[TRANSACTION_BRANCH]			,
					[TRANSACTION_AMOUNT]			,
					[TRANSACTION_AMOUNT_UOM]		,
					[TRANSACTION_AMOUNT__USD_]		,
					[TRANSACTION_AMOUNT__USD__UOM]	,
					[FINANCIALS_EXCHANGE_RATE]		,
					[FINANCIALS_EXCHANGE_RATE_UOM]	,
					[CEDED_PREMIUM_PERCENTAGE]		,
					[CEDED_PREMIUM_PERCENTAGE_UOM]	,
					[SHARE_OF_WHOLE_PERCENT]		,
					[SHARE_OF_WHOLE_PERCENT_UOM]	,
					[CLAIM_SECTION]					, 
					[ACCOUNTING_PERIOD_MONTH]		, 
					[REPORTING_DAY]					,
					[TRANSACTION_DATE_DAY]			,
					[ACCOUNTED_FROM_DAY]			,
					[ACCOUNTED_TO_DAY]				,
					[ENTRY_DATE_DAY]				,
					[AUDIT_NBR]						,
					[TOTAL_EARNINGS_DAYS]			,
					[EARNINGS_START_DATE]			,
					[EARNINGS_END_DATE]				,
					[STATSHEADERSEQ]				,
					[StatsSecSeq]					,
					[StatsAmtSeq]					,
					[StatsLedgerSeq]				,
					[StatsPostingSeq]				,
					[CEDED_MASTER_POLICY]			,
					[TRANSACTION_INSURER]			,
					[TRANSACTION_BROKER]		, 
					[TRANSACTION_ASSURED] ,
					[NARRATIVE]						,
					[ALLOCATION_STATUS]				,
					[CLOSED_AMT_ORIG]			,
					[CLOSEDAMTORIG_UOM]				,
					[CLOSED_AMT_USD]			,
					[CLOSEDAMTUSD_UOM]				,
					[SETTLE_EXC_DIFF_USD]			,
					[SETTLEEXCDIFFUSD_UOM]			,
					[TOT_ALLOC_AMT_ORIG]			,
					[TOTALLOCAMTORIG_UOM]			,
					[TOT_ALLOC_AMT_USD]			,
					[TOTALLOCAMTUSD_UOM]			,
					[WRITEOFF_AMT_ORIG]				,
					[WRITEOFFAMTORIG_UOM]			,
					[WRITEOFF_AMT_SETT]				,
					[WRITEOFFAMTSETT_UOM]			,
					[WRITEOFF_AMT_USD]				,
					[WRITEOFFAMTUSD_UOM]			,
					[TRANS_DESC]					 ,
					[TRANS_REF1]					 ,
					[TRANS_REF2]					 ,
					[SETTL_DUE_DT]					 ,
					[WOFF_SETTL_CURR]				, 
					[TOT_UNALLOCATED_ORIG]			,
					[TOT_UNALLOCATED_ORIG_UOM]		,
					[TOT_UNALLOCATED_USD]			,
					[TOT_UNALLOCATED_USD_UOM],
					[TRANSACTION_LOB]			,
					[TRANSACTION_ASLOB] , 
					[PREALLOCATION_GROUP]	, 
					[ADJ_ACCT_PERIOD_MONTH]			,
					[TRANSACTIONICPFLAG]			,
					[TRANSACTIONICP]				,
					--[FINPRODGROUP]					,
					--ReserveGroup					,
					TXN_PROD_DEPT_CD				,
					DARWIN_TRX_ID					,
					COVERAGE						,
					[UnallocatedTranAmount]	,
					[UnallocatedTranAmountUSD]		,
					[CededContractLayerCode] ,
					[REINSDESIGNATIONCODE1]  ,
					[REINSDESIGNATIONCODE2] ,
					IRSourceCode,
					MBU ,
					L01___Entity ,
					L02___Segment_AD ,
					L03___Department_LOB ,
					L04,
					L06___Branch   ,
					L07  ,
					L10___Local_Reporting_Year,
					accounting_period_date )
	

		SELECT 
		[AD_ID]							,
					[BATCH_ID]						 ,
					[TRANSACTION_ID]				, 
					[TRANSACTION_DATE]				,
					[TRANSACTION_REF]				,
					[TRANSACTION_NOTE]				,
					[SUB_BATCH_ID]					,
					[ORIGINAL_BROKER]				,
					[PAYEE] ,
					[DIRECT_MASTER_POLICY]			,
					[ACCOUNTING_DAY]				,
					[PARTICIPANT]					, 
					[GROSS_RI]						, 
					ACCUMULATION_SEQUENCE	,
					[PREMIUM_FLAG]	,
					[ORIG_ORIGINAL_CURRENCY]		 , 
					[REVENUE_CODE]					,
					[TRANSACTION_TYPE]				,
					[JOURNAL_TYPE]					, 
					[TRANSACTION_BRANCH]			,
					[TRANSACTION_AMOUNT]			,
					[TRANSACTION_AMOUNT_UOM]		,
					[TRANSACTION_AMOUNT__USD_]		,
					[TRANSACTION_AMOUNT__USD__UOM]	,
					[FINANCIALS_EXCHANGE_RATE]		,
					[FINANCIALS_EXCHANGE_RATE_UOM]	,
					[CEDED_PREMIUM_PERCENTAGE]		,
					[CEDED_PREMIUM_PERCENTAGE_UOM]	,
					[SHARE_OF_WHOLE_PERCENT]		,
					[SHARE_OF_WHOLE_PERCENT_UOM]	,
					[CLAIM_SECTION]					, 
					[ACCOUNTING_PERIOD_MONTH]		, 
					[REPORTING_DAY]					,
					[TRANSACTION_DATE_DAY]			,
					[ACCOUNTED_FROM_DAY]			,
					[ACCOUNTED_TO_DAY]				,
					[ENTRY_DATE_DAY]				,
					[AUDIT_NBR]						,
					[TOTAL_EARNINGS_DAYS]			,
					[EARNINGS_START_DATE]			,
					[EARNINGS_END_DATE]				,
					[STATSHEADERSEQ]				,
					[StatsSecSeq]					,
					[StatsAmtSeq]					,
					[StatsLedgerSeq]				,
					[StatsPostingSeq]				,
					[CEDED_MASTER_POLICY]			,
					[TRANSACTION_INSURER]			,
					[TRANSACTION_BROKER]		, 
					[TRANSACTION_ASSURED] ,
					[NARRATIVE]						,
					[ALLOCATION_STATUS]				,
					[CLOSED_AMT_ORIG]			,
					[CLOSEDAMTORIG_UOM]				,
					[CLOSED_AMT_USD]			,
					[CLOSEDAMTUSD_UOM]				,
					[SETTLE_EXC_DIFF_USD]			,
					[SETTLEEXCDIFFUSD_UOM]			,
					[TOT_ALLOC_AMT_ORIG]			,
					[TOTALLOCAMTORIG_UOM]			,
					[TOT_ALLOC_AMT_USD]			,
					[TOTALLOCAMTUSD_UOM]			,
					[WRITEOFF_AMT_ORIG]				,
					[WRITEOFFAMTORIG_UOM]			,
					[WRITEOFF_AMT_SETT]				,
					[WRITEOFFAMTSETT_UOM]			,
					[WRITEOFF_AMT_USD]				,
					[WRITEOFFAMTUSD_UOM]			,
					[TRANS_DESC]					 ,
					[TRANS_REF1]					 ,
					[TRANS_REF2]					 ,
					[SETTL_DUE_DT]					 ,
					[WOFF_SETTL_CURR]				, 
					[TOT_UNALLOCATED_ORIG]			,
					[TOT_UNALLOCATED_ORIG_UOM]		,
					[TOT_UNALLOCATED_USD]			,
					[TOT_UNALLOCATED_USD_UOM],
					[TRANSACTION_LOB]			,
					[TRANSACTION_ASLOB] , 
					[PREALLOCATION_GROUP]	, 
					[ADJ_ACCT_PERIOD_MONTH]			,
					[TRANSACTIONICPFLAG]			,
					[TRANSACTIONICP]				,
					--[FINPRODGROUP]					,
					--ReserveGroup					,
					TXN_PROD_DEPT_CD				,
					DARWIN_TRX_ID					,
					COVERAGE						,
					[UnallocatedTranAmount]	,
					[UnallocatedTranAmountUSD]		,
					[CededContractLayerCode] ,
					[REINSDESIGNATIONCODE1]  ,
					[REINSDESIGNATIONCODE2] ,
					IRSourceCode,
					MBU ,
					L01___Entity ,
					L02___Segment_AD ,
					L03___Department_LOB ,
					L04,
					L06___Branch   ,
					L07  ,
					L10___Local_Reporting_Year,
					accounting_period_date
		FROM (
		select 
		[AD_ID]							,
					[BATCH_ID]						 ,
					Replace( [TRANSACTION_ID],'PCMINNETPRM', 'PCMINNETTAX' 	)	[TRANSACTION_ID]		, 
					[TRANSACTION_DATE]				,
					Replace( [TRANSACTION_REF],'PCMINNETPRM', 'PCMINNETTAX' 	) [TRANSACTION_REF],
					[TRANSACTION_NOTE]				,
					[SUB_BATCH_ID]					,
					[ORIGINAL_BROKER]				,
					[PAYEE] ,
					[DIRECT_MASTER_POLICY]			,
					[ACCOUNTING_DAY]				,
					[PARTICIPANT]					, 
					[GROSS_RI]						, 
					ACCUMULATION_SEQUENCE	,
					[PREMIUM_FLAG]	,
					[ORIG_ORIGINAL_CURRENCY]		 , 
					'P196' as [REVENUE_CODE]		, -- replace with the new
					[TRANSACTION_TYPE]				,
					[JOURNAL_TYPE]					, 
					[TRANSACTION_BRANCH]			,
					ISNULL(cast ([TRANSACTION_AMOUNT]	*0.03	as decimal(18,2))*-1, 0.00)	[TRANSACTION_AMOUNT],
					[TRANSACTION_AMOUNT_UOM]		,
					ISNULL(cast ([TRANSACTION_AMOUNT__USD_]	*0.03	as decimal(18,2))*-1,0.00) [TRANSACTION_AMOUNT__USD_],
					[TRANSACTION_AMOUNT__USD__UOM]	,
					[FINANCIALS_EXCHANGE_RATE]		,
					[FINANCIALS_EXCHANGE_RATE_UOM]	,
					[CEDED_PREMIUM_PERCENTAGE]		,
					[CEDED_PREMIUM_PERCENTAGE_UOM]	,
					[SHARE_OF_WHOLE_PERCENT]		,
					[SHARE_OF_WHOLE_PERCENT_UOM]	,
					[CLAIM_SECTION]					, 
					[ACCOUNTING_PERIOD_MONTH]		, 
					[REPORTING_DAY]					,
					[TRANSACTION_DATE_DAY]			,
					[ACCOUNTED_FROM_DAY]			,
					[ACCOUNTED_TO_DAY]				,
					[ENTRY_DATE_DAY]				,
					Replace( [AUDIT_NBR],'PCMINNETPRM', 'PCMINNETTAX' 	) [AUDIT_NBR],
					[TOTAL_EARNINGS_DAYS]			,
					[EARNINGS_START_DATE]			,
					[EARNINGS_END_DATE]				,
					Replace( [STATSHEADERSEQ],'PCMINNETPRM', 'PCMINNETTAX' 	) [STATSHEADERSEQ],
					[StatsSecSeq]					,
					[StatsAmtSeq]					,
					Replace( [StatsLedgerSeq],'PCMINNETPRM', 'PCMINNETTAX' 	) [StatsLedgerSeq],
					[StatsPostingSeq]				,
					[CEDED_MASTER_POLICY]			,
					[TRANSACTION_INSURER]			,
					[TRANSACTION_BROKER]		, 
					[TRANSACTION_ASSURED] ,
					[NARRATIVE]						,
					[ALLOCATION_STATUS]				,
					[CLOSED_AMT_ORIG]			,
					[CLOSEDAMTORIG_UOM]				,
					[CLOSED_AMT_USD]			,
					[CLOSEDAMTUSD_UOM]				,
					[SETTLE_EXC_DIFF_USD]			,
					[SETTLEEXCDIFFUSD_UOM]			,
					ISNULL(cast ([TOT_ALLOC_AMT_ORIG] *0.03	as decimal(18,2))*-1, 0.00)	[TOT_ALLOC_AMT_ORIG],
					[TOTALLOCAMTORIG_UOM]			,
					ISNULL(cast ([TOT_ALLOC_AMT_USD]	*0.03	as decimal(18,2))*-1,  0.00)	[TOT_ALLOC_AMT_USD],
					[TOTALLOCAMTUSD_UOM]			,
					[WRITEOFF_AMT_ORIG]				,
					[WRITEOFFAMTORIG_UOM]			,
					[WRITEOFF_AMT_SETT]				,
					[WRITEOFFAMTSETT_UOM]			,
					[WRITEOFF_AMT_USD]				,
					[WRITEOFFAMTUSD_UOM]			,
					'PCMINNETTAX'  as [TRANS_DESC]			 ,
					[TRANS_REF1]					 ,
					[TRANS_REF2]					 ,
					[SETTL_DUE_DT]					 ,
					[WOFF_SETTL_CURR]				, 
					[TOT_UNALLOCATED_ORIG]			,
					[TOT_UNALLOCATED_ORIG_UOM]		,
					[TOT_UNALLOCATED_USD]			,
					[TOT_UNALLOCATED_USD_UOM],
					[TRANSACTION_LOB]			,
					[TRANSACTION_ASLOB] , 
					[PREALLOCATION_GROUP]	, 
					[ADJ_ACCT_PERIOD_MONTH]			,
					[TRANSACTIONICPFLAG]			,
					[TRANSACTIONICP]				,
					--[FINPRODGROUP]					,
					--ReserveGroup					,
					TXN_PROD_DEPT_CD				,
					DARWIN_TRX_ID					,
					COVERAGE						,
					[UnallocatedTranAmount]	,
					[UnallocatedTranAmountUSD]		,
					[CededContractLayerCode] ,
					[REINSDESIGNATIONCODE1]  ,
					[REINSDESIGNATIONCODE2] ,
					IRSourceCode,
					MBU ,
					L01___Entity ,
					L02___Segment_AD ,
					L03___Department_LOB ,
					L04,
					L06___Branch   ,
					L07  ,
					L10___Local_Reporting_Year,
					accounting_period_date 
		from EDW_Staging.[Procede].TDS_DIRECT_UNDERWRITING_PROCEDE_MinPrem_Detail
		where L01___Entity='AOZ'
		and TRANS_DESC='PCMINNETPRM'
		and accounting_period_date=@AccountingPeriod_Date
		UNION
		select 
		[AD_ID]							,
					[BATCH_ID]						 ,
					Replace( [TRANSACTION_ID],'PCMINNETPRMEXP', 'PCMINNETTAXEXP' 	)	[TRANSACTION_ID]		, 
					[TRANSACTION_DATE]				,
					Replace( [TRANSACTION_REF],'PCMINNETPRMEXP', 'PCMINNETTAXEXP' 	) [TRANSACTION_REF],
					[TRANSACTION_NOTE]				,
					[SUB_BATCH_ID]					,
					[ORIGINAL_BROKER]				,
					[PAYEE] ,
					[DIRECT_MASTER_POLICY]			,
					[ACCOUNTING_DAY]				,
					[PARTICIPANT]					, 
					[GROSS_RI]						, 
					ACCUMULATION_SEQUENCE	,
					[PREMIUM_FLAG]	,
					[ORIG_ORIGINAL_CURRENCY]		 , 
					'P197' as [REVENUE_CODE]		, -- replace with the new
					[TRANSACTION_TYPE]				,
					[JOURNAL_TYPE]					, 
					[TRANSACTION_BRANCH]			,
					ISNULL(cast ([TRANSACTION_AMOUNT]	*0.03 as decimal(18,2))*-1, 0.00)		[TRANSACTION_AMOUNT]	,
					[TRANSACTION_AMOUNT_UOM]		,
					ISNULL(cast ([TRANSACTION_AMOUNT__USD_]	*0.03 as decimal(18,2))*-1, 0.00)		[TRANSACTION_AMOUNT__USD_],
					[TRANSACTION_AMOUNT__USD__UOM]	,
					[FINANCIALS_EXCHANGE_RATE]		,
					[FINANCIALS_EXCHANGE_RATE_UOM]	,
					[CEDED_PREMIUM_PERCENTAGE]		,
					[CEDED_PREMIUM_PERCENTAGE_UOM]	,
					[SHARE_OF_WHOLE_PERCENT]		,
					[SHARE_OF_WHOLE_PERCENT_UOM]	,
					[CLAIM_SECTION]					, 
					[ACCOUNTING_PERIOD_MONTH]		, 
					[REPORTING_DAY]					,
					[TRANSACTION_DATE_DAY]			,
					[ACCOUNTED_FROM_DAY]			,
					[ACCOUNTED_TO_DAY]				,
					[ENTRY_DATE_DAY]				,
					Replace( [AUDIT_NBR],'PCMINNETPRMEXP', 'PCMINNETTAXEXP' 	) [AUDIT_NBR],
					[TOTAL_EARNINGS_DAYS]			,
					[EARNINGS_START_DATE]			,
					[EARNINGS_END_DATE]				,
					Replace( [STATSHEADERSEQ],'PCMINNETPRMEXP', 'PCMINNETTAXEXP' 	) [STATSHEADERSEQ],
					[StatsSecSeq]					,
					[StatsAmtSeq]					,
					Replace( [StatsLedgerSeq],'PCMINNETPRMEXP', 'PCMINNETTAXEXP' 	) [StatsLedgerSeq],
					[StatsPostingSeq]				,
					[CEDED_MASTER_POLICY]			,
					[TRANSACTION_INSURER]			,
					[TRANSACTION_BROKER]		, 
					[TRANSACTION_ASSURED] ,
					[NARRATIVE]						,
					[ALLOCATION_STATUS]				,
					[CLOSED_AMT_ORIG]			,
					[CLOSEDAMTORIG_UOM]				,
					[CLOSED_AMT_USD]			,
					[CLOSEDAMTUSD_UOM]				,
					[SETTLE_EXC_DIFF_USD]			,
					[SETTLEEXCDIFFUSD_UOM]			,
					ISNULL(cast ([TOT_ALLOC_AMT_ORIG] *0.03	as decimal(18,2))*-1, 0.00)		[TOT_ALLOC_AMT_ORIG] ,
					[TOTALLOCAMTORIG_UOM]			,
					ISNULL(cast ([TOT_ALLOC_AMT_USD]	*0.03	as decimal(18,2))*-1, 0.00)		[TOT_ALLOC_AMT_USD],
					[TOTALLOCAMTUSD_UOM]			,
					[WRITEOFF_AMT_ORIG]				,
					[WRITEOFFAMTORIG_UOM]			,
					[WRITEOFF_AMT_SETT]				,
					[WRITEOFFAMTSETT_UOM]			,
					[WRITEOFF_AMT_USD]				,
					[WRITEOFFAMTUSD_UOM]			,
					'PCMINNETTAXEXP'  as [TRANS_DESC]			 ,
					[TRANS_REF1]					 ,
					[TRANS_REF2]					 ,
					[SETTL_DUE_DT]					 ,
					[WOFF_SETTL_CURR]				, 
					[TOT_UNALLOCATED_ORIG]			,
					[TOT_UNALLOCATED_ORIG_UOM]		,
					[TOT_UNALLOCATED_USD]			,
					[TOT_UNALLOCATED_USD_UOM],
					[TRANSACTION_LOB]			,
					[TRANSACTION_ASLOB] , 
					[PREALLOCATION_GROUP]	, 
					[ADJ_ACCT_PERIOD_MONTH]			,
					[TRANSACTIONICPFLAG]			,
					[TRANSACTIONICP]				,
					--[FINPRODGROUP]					,
					--ReserveGroup					,
					TXN_PROD_DEPT_CD				,
					DARWIN_TRX_ID					,
					COVERAGE						,
					[UnallocatedTranAmount]	,
					[UnallocatedTranAmountUSD]		,
					[CededContractLayerCode] ,
					[REINSDESIGNATIONCODE1]  ,
					[REINSDESIGNATIONCODE2] ,
					IRSourceCode,
					MBU ,
					L01___Entity ,
					L02___Segment_AD ,
					L03___Department_LOB ,
					L04,
					L06___Branch   ,
					L07  ,
					L10___Local_Reporting_Year,
					accounting_period_date 
		from EDW_Staging.[Procede].TDS_DIRECT_UNDERWRITING_PROCEDE_MinPrem_Detail
		where L01___Entity='AOZ'
		and TRANS_DESC='PCMINNETPRMEXP'
		and accounting_period_date=@AccountingPeriod_Date) T
		WHERE ([TRANSACTION_AMOUNT] <> 0.00 OR [TRANSACTION_AMOUNT__USD_]<>0.00)
	
	/**************************INSERT RS_DIRECT_UNDERWRITING ***************************************
	*********************************************************************
	***********************************************************************/		
	--need to add same insert to the IN table to run daily
	DELETE FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
	WHERE [AUDIT_NBR] like 'PR-MINPRM%' 
	AND accounting_period_date=@AccountingPeriod_Date
			
	--check Bussiness Type code columm?		
	--(28833 row(s) affected)
		INSERT  INTO EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
        ( DIRECT_MSTR_PLCY_OID ,
          CEDED_MSTR_PLCY_OID ,
          ACCOUNTED_FROM_DAY__OID ,
          ACCOUNTED_TO_DAY__OID ,
          ACCOUNTING_DAY__OID ,
          ACCOUNTING_PERIOD_MONTH__ ,
          ACC_SEQ_OID ,
          ENTRY_DATE_DAY__OID ,
          GROSS_RI_OID ,
          JRNL_OID ,
          ORIG_ORIG_CURR_OID ,
          PART_OID ,
          PAYEE_OID ,
          PREM_FLG_OID ,
          REPORTING_DAY__OID ,
          REV_CD_OID ,
          TRANSACTION_DATE_DAY__OID ,
          TXN_TYPE_OID ,
          ORIGN_BRKR_OID ,
          CLM_SECT_OID ,
          TXN_BRCH_OID ,
          TRANSACTION_ASSURED_OID ,
          TRANSACTION_BROKER_OID ,
          TRANSACTION_INSURER_OID ,
          NARRATIVE_OID ,
          ALLOC_STATUS_OID ,
          SETTLEMENT_ORIG_CURR_OID ,
          TRANSACTION_LOB_OID ,
          TRANSACTION_ASLOB_OID ,
          PREALLOCATION_GROUP_OID ,
          ADJ_ACCT_PERIOD_MONTH__OI ,
          TRANSACTION_DATE ,
          TRANSACTION_REFERENCE ,
          AUDIT_NBR ,
          TOTAL_EARNINGS_DAYS ,
          EARNINGS_START_DATE ,
          EARNINGS_END_DATE ,
          STATSHEADERSEQ ,
          StatsSecSeq ,
          StatsAmtSeq ,
          StatsLedgerSeq ,
          StatsPostingSeq ,
          TRANS_DESC ,
          TRANS_REF1 ,
          TRANS_REF2 ,
          SETTL_DUE_DT ,
          TRANSACTIONICPFLAG ,
          TRANSACTIONICP ,
          MISC_EXP ,
          MISC_EXP_USD ,
          DIRECT_TAX ,
          CLSD_AMT_ORIG ,
          WRITE_OFF_AMT_ORIG ,
          WRITEOFFAMTSETT ,
          WRITE_OFF_AMT_USD ,
          CLSD_AMT_USD ,
          SETTLE_EXC_DIFF_USD ,
          TOT_ALLOC_AMT_ORIG ,
          TOT_ALLOC_AMT_USD ,
          TOT_UNALLOCATED_ORIG_CALC ,
          TOT_UNALLOCATED_USD_CALC ,
          DIRECT_TAX_USD ,
          CEDING_FUNDS_WH ,
          CEDING_FUNDS_WH_USD ,
          CEDING_RNDNG_ERR ,
          ACQUISITIONCOST ,
          ACQUISITION_COST_USD ,
          AWAC_RI_OVERRIDE ,
          AWAC_RI_OVERRIDE_USD ,
          BROKERAGEUSD ,
          CEDED_ACQUISITION_COST ,
          CEDED_ACQUISITION_COST_US ,
          CEDED_AWAC_RI_OVERRIDE ,
          CEDED_AWAC_RI_OVERRRIDE_U ,
          CEDED_BROKERAGE ,
          CEDED_BROKERAGE_USD ,
          CEDED_COMMISSION ,
          CEDED_COMMISSION_USD ,
          AUTH_CLM_PD ,
          AUTH_CLM_PD_RI ,
          AUTH_CLM_PD_RIUSD ,
          AUTH_CLM_PD_USD ,
          CEDING_COMMISSION ,
          CEDING_COMMISSION_USD ,
          CEDED_INSURANCE_TAX ,
          CEDED_INSURANCE_TAX__USD_ ,
          PREMIUM_TAX ,
          PREMIUM_TAX_USD ,
          RNDNG_ERR ,
          RNDNG_ERR_USD ,
          CEDED_FEE_INCOME ,
          CEDED_FEE_INCOME_USD ,
          CEDED_FET_DED ,
          CEDED_FET_DED_USD ,
          CEDED_MISC_EXP ,
          CEDED_MISC_EXP_USD ,
          CEDED_PREM_TAX_AS_DED ,
          CEDED_PREM_TAX_DED_USD ,
          TOT_UNALLOCATED_ORIG ,
          TOT_UNALLOCATED_USD ,
          BROKERAGE ,
          CEDING_RNDNG_ERR_USD ,
          CEDEDPREMIUM ,
          CEDEDPREMIUMUSD ,
          COMMISION ,
          COMMISSIONUSD ,
          FINANCIALS_EXCHANGE_RATE ,
          INSURANCE_PREMIUM_TAX ,
          INSURANCE_PREMIUM_TAX_USD ,
          INSURANCE_TAX ,
          INS_TX_ADD_ORIG ,
          INS_TX_ADD_USD ,
          INS_TX_DED_ORIG ,
          INS_TX_DED_USD ,
          INSURANCE_TAX_USD ,
          LAE ,
          LAE_USD ,
          NETPREMIUM ,
          NETPREMIUMUSD ,
          PREMIUM ,
          PREMIUMUSD ,
          SHARE_OF_WHOLE_PCT ,
          TRANSACTION_AMOUNT ,
          TRANSACTION_AMOUNT__USD_ ,
          CEDED_TAX_USD ,
          CEDED_INS_TAX_ADD_ORIG ,
          CEDED_INS_TAX_ADD_USD ,
          CEDED_INS_TAX_DEDUCT_ORIG ,
          CEDED_INS_TAX_DEDUCT_USD ,
          CEDED_TAX ,
          FEE_INCOME ,
          FEE_INCOME_USD ,
          FET_DEDUTION ,
          CEDEDNETPREMIUM ,
          CEDEDNETPREMIUMUSD ,
          FET_DEDUTION_USD ,
          FUNDS_WH ,
          FUNDS_WH_USD ,
          CEDED_LAE ,
          CEDED_LAE_USD ,
          CEDED_PREMIUM_PERCENTAGE ,
          FINPRODGROUP ,
          RESERVEGROUP ,
          TXN_PROD_DEPT_CD ,
          TXN_PROD_DEPT_NM ,
          DARWIN_TRX_ID ,
          COVERAGE ,
          DRW_SUBJECT_PREMIUM_USD ,
          DRW_SUBJECT_PREMIUM_ORIG ,
          REINSDESIGNATIONCODE1 ,
          REINSDESIGNATIONCODE2 ,
         -- BUSINESSTYPECODE ,
          accounting_period_date ,
          source_key ,
          is_procede ,
		  MBU ,
		L01 ,
		L02 ,
		L03 ,
		L04,
		L06 ,
		L07 ,
		L10,
		GD1
        )
        SELECT  DIRECT_MSTR_PLCY_OID ,
                CEDED_MSTR_PLCY_OID ,
                ACCOUNTED_FROM_DAY__OID ,
                ACCOUNTED_TO_DAY__OID ,
                ACCOUNTING_DAY__OID ,
                ACCOUNTING_PERIOD_MONTH__ ,
                ACC_SEQ_OID ,
                ENTRY_DATE_DAY__OID ,
                GROSS_RI_OID ,
                JRNL_OID ,
                ORIG_ORIG_CURR_OID ,
                PART_OID ,
                PAYEE_OID ,
                PREM_FLG_OID ,
                REPORTING_DAY__OID ,
                REV_CD_OID ,
                TRANSACTION_DATE_DAY__OID ,
                TXN_TYPE_OID ,
                ORIGN_BRKR_OID ,
                CLM_SECT_OID ,
                TXN_BRCH_OID ,
                TRANSACTION_ASSURED_OID ,
                TRANSACTION_BROKER_OID ,
                TRANSACTION_INSURER_OID ,
                NARRATIVE_OID ,
                ALLOC_STATUS_OID ,
                SETTLEMENT_ORIG_CURR_OID ,
                TRANSACTION_LOB_OID ,
                TRANSACTION_ASLOB_OID ,
                PREALLOCATION_GROUP_OID ,
                ADJ_ACCT_PERIOD_MONTH__OI ,
                TRANSACTION_DATE ,
                TRANSACTION_REFERENCE ,
                AUDIT_NBR ,
                TOTAL_EARNINGS_DAYS ,
                EARNINGS_START_DATE ,
                EARNINGS_END_DATE ,
                STATSHEADERSEQ ,
                StatsSecSeq ,
                StatsAmtSeq ,
                StatsLedgerSeq ,
                StatsPostingSeq ,
                TRANS_DESC ,
                TRANS_REF1 ,
                TRANS_REF2 ,
                SETTL_DUE_DT ,
                TRANSACTIONICPFLAG ,
                TRANSACTIONICP ,
                MISC_EXP ,
                MISC_EXP_USD ,
                DIRECT_TAX ,
                CLSD_AMT_ORIG ,
                WRITE_OFF_AMT_ORIG ,
                WRITEOFFAMTSETT ,
                WRITE_OFF_AMT_USD ,
                CLSD_AMT_USD ,
                SETTLE_EXC_DIFF_USD ,
                TOT_ALLOC_AMT_ORIG ,
                TOT_ALLOC_AMT_USD ,
                TOT_UNALLOCATED_ORIG_CALC ,
                TOT_UNALLOCATED_USD_CALC ,
                DIRECT_TAX_USD ,
                CEDING_FUNDS_WH ,
                CEDING_FUNDS_WH_USD ,
                CEDING_RNDNG_ERR ,
                ACQUISITIONCOST ,
                ACQUISITION_COST_USD ,
                AWAC_RI_OVERRIDE ,
                AWAC_RI_OVERRIDE_USD ,
                BROKERAGEUSD ,
                CEDED_ACQUISITION_COST ,
                CEDED_ACQUISITION_COST_US ,
                CEDED_AWAC_RI_OVERRIDE ,
                CEDED_AWAC_RI_OVERRRIDE_U ,
                CEDED_BROKERAGE ,
                CEDED_BROKERAGE_USD ,
                CEDED_COMMISSION ,
                CEDED_COMMISSION_USD ,
                AUTH_CLM_PD ,
                AUTH_CLM_PD_RI ,
                AUTH_CLM_PD_RIUSD ,
                AUTH_CLM_PD_USD ,
                CEDING_COMMISSION ,
                CEDING_COMMISSION_USD ,
                CEDED_INSURANCE_TAX ,
                CEDED_INSURANCE_TAX__USD_ ,
                PREMIUM_TAX ,
                PREMIUM_TAX_USD ,
                RNDNG_ERR ,
                RNDNG_ERR_USD ,
                CEDED_FEE_INCOME ,
                CEDED_FEE_INCOME_USD ,
                CEDED_FET_DED ,
                CEDED_FET_DED_USD ,
                CEDED_MISC_EXP ,
                CEDED_MISC_EXP_USD ,
                CEDED_PREM_TAX_AS_DED ,
                CEDED_PREM_TAX_DED_USD ,
                TOT_UNALLOCATED_ORIG ,
                TOT_UNALLOCATED_USD ,
                BROKERAGE ,
                CEDING_RNDNG_ERR_USD ,
                CEDEDPREMIUM ,
                CEDEDPREMIUMUSD ,
                COMMISION ,
                COMMISSIONUSD ,
                FINANCIALS_EXCHANGE_RATE ,
                INSURANCE_PREMIUM_TAX ,
                INSURANCE_PREMIUM_TAX_USD ,
                INSURANCE_TAX ,
                INS_TX_ADD_ORIG ,
                INS_TX_ADD_USD ,
                INS_TX_DED_ORIG ,
                INS_TX_DED_USD ,
                INSURANCE_TAX_USD ,
                LAE ,
                LAE_USD ,
                NETPREMIUM ,
                NETPREMIUMUSD ,
                PREMIUM ,
                PREMIUMUSD ,
                SHARE_OF_WHOLE_PCT ,
                TRANSACTION_AMOUNT ,
                TRANSACTION_AMOUNT__USD_ ,
                CEDED_TAX_USD ,
                CEDED_INS_TAX_ADD_ORIG ,
                CEDED_INS_TAX_ADD_USD ,
                CEDED_INS_TAX_DEDUCT_ORIG ,
                CEDED_INS_TAX_DEDUCT_USD ,
                CEDED_TAX ,
                FEE_INCOME ,
                FEE_INCOME_USD ,
                FET_DEDUTION ,
                CEDEDNETPREMIUM ,
                CEDEDNETPREMIUMUSD ,
                FET_DEDUTION_USD ,
                FUNDS_WH ,
                FUNDS_WH_USD ,
                CEDED_LAE ,
                CEDED_LAE_USD ,
                CEDED_PREMIUM_PERCENTAGE ,
                FINPRODGROUP ,
                RESERVEGROUP ,
                TXN_PROD_DEPT_CD ,
                TXN_PROD_DEPT_NM ,
                DARWIN_TRX_ID ,
                COVERAGE ,
                DRW_SUBJECT_PREMIUM_USD ,
                DRW_SUBJECT_PREMIUM_ORIG ,
                REINSDESIGNATIONCODE1 ,
                REINSDESIGNATIONCODE2 ,
            --    BUSINESSTYPECODE ,
                accounting_period_date ,
                source_key ,
                is_procede,
				MBU ,
			L01___Entity ,
			L02___Segment_AD ,
			L03___Department_LOB ,
			L04,
			L06___Branch   ,
			L07  ,
			L10___Local_Reporting_Year ,
			'MINCEDE'
        FROM    ( 
		--ACCUMULATION_SEQUENCE	PREMIUM_FLAG
			--264927	7061474	 comm
			--6829448	486793	
		SELECT    [DIRECT_MSTR_PLCY_OID] = [DIRECT_MASTER_POLICY] ,
                            [CEDED_MSTR_PLCY_OID] = [CEDED_MASTER_POLICY] ,
                            [ACCOUNTED_FROM_DAY__OID] = [ACCOUNTED_FROM_DAY] ,
                            [ACCOUNTED_TO_DAY__OID] = [ACCOUNTED_TO_DAY] ,
                            [ACCOUNTING_DAY__OID] = [ACCOUNTING_DAY] ,
                            [ACCOUNTING_PERIOD_MONTH__] = [ACCOUNTING_PERIOD_MONTH] ,
                            [ACC_SEQ_OID] = [ACCUMULATION_SEQUENCE] ,
                            [ENTRY_DATE_DAY__OID] = [ENTRY_DATE_DAY] ,
                            [GROSS_RI_OID] = [GROSS_RI] ,
                            [JRNL_OID] = [JOURNAL_TYPE] ,
                            [ORIG_ORIG_CURR_OID] = [ORIG_ORIGINAL_CURRENCY] ,
                            [PART_OID] = [PARTICIPANT] ,
	                        [PAYEE_OID] = CONVERT(VARCHAR(10), CASE TRANSACTION_BROKER
                                                              WHEN '22963066'
                                                              THEN [PARTICIPANT]
                                                              ELSE TRANSACTION_BROKER
                                                              END) ,  --06/14/12
                            [PREM_FLG_OID] = [PREMIUM_FLAG] ,
                            [REPORTING_DAY__OID] = [REPORTING_DAY] ,
                            [REV_CD_OID] = [REVENUE_CODE] ,
                            [TRANSACTION_DATE_DAY__OID] = [TRANSACTION_DATE_DAY] ,
                            [TXN_TYPE_OID] = [TRANSACTION_TYPE] ,
                            [ORIGN_BRKR_OID] = [ORIGINAL_BROKER] ,
                            [CLM_SECT_OID] = [CLAIM_SECTION] ,
                            [TXN_BRCH_OID] = [TRANSACTION_BRANCH] ,
                            [TRANSACTION_ASSURED_OID] = [TRANSACTION_ASSURED] ,
                            [TRANSACTION_BROKER_OID] = [TRANSACTION_BROKER] ,
                            [TRANSACTION_INSURER_OID] = [TRANSACTION_INSURER] ,
                            [NARRATIVE_OID] = [NARRATIVE] ,
                            [ALLOC_STATUS_OID] = [ALLOCATION_STATUS] ,
                            [SETTLEMENT_ORIG_CURR_OID] = WOFF_SETTL_CURR ,
                            [TRANSACTION_LOB_OID] = TRANSACTION_LOB ,
                            [TRANSACTION_ASLOB_OID] = TRANSACTION_ASLOB ,
                            [PREALLOCATION_GROUP_OID] = PREALLOCATION_GROUP ,
                            [ADJ_ACCT_PERIOD_MONTH__OI] = ADJ_ACCT_PERIOD_MONTH ,
                            [TRANSACTION_DATE] = TRANSACTION_DATE ,
                            [TRANSACTION_REFERENCE] = TRANSACTION_REF ,
                            [AUDIT_NBR] = AUDIT_NBR ,
                            [TOTAL_EARNINGS_DAYS] = TOTAL_EARNINGS_DAYS ,
                            [EARNINGS_START_DATE] = EARNINGS_START_DATE ,
                            [EARNINGS_END_DATE] = EARNINGS_END_DATE ,
                            [STATSHEADERSEQ] = STATSHEADERSEQ ,
                            [StatsSecSeq] = StatsSecSeq ,
                            [StatsAmtSeq] = StatsAmtSeq ,
                            [StatsLedgerSeq] = StatsLedgerSeq ,
                            [StatsPostingSeq] = StatsPostingSeq ,
                            [TRANS_DESC] = CONVERT(VARCHAR(255), TRANS_DESC) ,
                            [TRANS_REF1] = CONVERT(VARCHAR(255), TRANS_REF1),
                            [TRANS_REF2] = TRANS_REF2 ,
                            [SETTL_DUE_DT] = SETTL_DUE_DT ,
                            [TRANSACTIONICPFLAG] = TRANSACTIONICPFLAG ,
                            [TRANSACTIONICP] = TRANSACTIONICP ,
                            [MISC_EXP] = 0 ,
                            [MISC_EXP_USD] = 0 ,
                            [DIRECT_TAX] = 0 ,
                            [CLSD_AMT_ORIG] = [CLOSED_AMT_ORIG] ,
                            [WRITE_OFF_AMT_ORIG] = 0 ,
                            [WRITEOFFAMTSETT] = 0 ,
                            [WRITE_OFF_AMT_USD] = 0 ,
                            [CLSD_AMT_USD] = [CLOSED_AMT_USD] ,
                            [SETTLE_EXC_DIFF_USD] = 0 ,
                            [TOT_ALLOC_AMT_ORIG] = [TOT_ALLOC_AMT_ORIG] ,
                            [TOT_ALLOC_AMT_USD] = [TOT_ALLOC_AMT_USD] ,
                            [TOT_UNALLOCATED_ORIG_CALC] = 0 ,
                            [TOT_UNALLOCATED_USD_CALC] = 0 ,
                            [DIRECT_TAX_USD] = 0 ,
                            [CEDING_FUNDS_WH] = 0 ,
                            [CEDING_FUNDS_WH_USD] = 0 ,
                            [CEDING_RNDNG_ERR] = 0 ,
                            [ACQUISITIONCOST] = 0 , -- comm
                            [ACQUISITION_COST_USD] = 0 ,
                            [AWAC_RI_OVERRIDE] = 0 ,
                            [AWAC_RI_OVERRIDE_USD] = 0 ,
                            [BROKERAGEUSD] = 0 ,
                            [CEDED_ACQUISITION_COST] = 0 ,
                            [CEDED_ACQUISITION_COST_US] = 0,
                            [CEDED_AWAC_RI_OVERRIDE] = 0 ,
                            [CEDED_AWAC_RI_OVERRRIDE_U] = 0 ,
                            [CEDED_BROKERAGE] = 0 ,
                            [CEDED_BROKERAGE_USD] = 0 ,
                            [CEDED_COMMISSION] = 0 ,
                            [CEDED_COMMISSION_USD] = 0 ,
                            [AUTH_CLM_PD] = 0 ,
                            [AUTH_CLM_PD_RI] = 0 ,
                            [AUTH_CLM_PD_RIUSD] = 0 ,
                            [AUTH_CLM_PD_USD] = 0 ,
                            [CEDING_COMMISSION] = 0,
                            [CEDING_COMMISSION_USD] = 0,
                            [CEDED_INSURANCE_TAX] = 0 ,
                            [CEDED_INSURANCE_TAX__USD_] = 0 ,
                            [PREMIUM_TAX] = 0 ,
                            [PREMIUM_TAX_USD] = 0 ,
                            [RNDNG_ERR] = 0 ,
                            [RNDNG_ERR_USD] = 0 ,
                            [CEDED_FEE_INCOME] = 0 ,
                            [CEDED_FEE_INCOME_USD] = 0 ,
                            [CEDED_FET_DED] = 0 ,
                            [CEDED_FET_DED_USD] = 0 ,
                            [CEDED_MISC_EXP] = 0 ,
                            [CEDED_MISC_EXP_USD] = 0 ,
                            [CEDED_PREM_TAX_AS_DED] = 0 ,
                            [CEDED_PREM_TAX_DED_USD] = 0 ,
                            [TOT_UNALLOCATED_ORIG] = 0 ,
                            [TOT_UNALLOCATED_USD] = 0 ,
                            [BROKERAGE] = 0 ,
                            [CEDING_RNDNG_ERR_USD] = 0 ,
                            [CEDEDPREMIUM] =  0,
                                            
                            [CEDEDPREMIUMUSD] = 0,
                            [COMMISION] = 0 ,
                            [COMMISSIONUSD] = 0 ,
                            CAST(1 / ISNULL(FINANCIALS_EXCHANGE_RATE,1.00) AS DECIMAL(18, 5)) AS FINANCIALS_EXCHANGE_RATE , --06/18 - use 1/procede FXR
	                        [INSURANCE_PREMIUM_TAX] = 0 ,
                            [INSURANCE_PREMIUM_TAX_USD] = 0 ,
                            [INSURANCE_TAX] = 0 ,
                            [INS_TX_ADD_ORIG] = 0 ,
                            [INS_TX_ADD_USD] = 0 ,
                            [INS_TX_DED_ORIG] = 0 ,
                            [INS_TX_DED_USD] = 0 ,
                            [INSURANCE_TAX_USD] = 0 ,
                            [LAE] = 0 ,
                            [LAE_USD] = 0 ,
                            [NETPREMIUM] = 0 ,
                            [NETPREMIUMUSD] = 0 ,
                            [PREMIUM] = 0 ,
                            [PREMIUMUSD] = 0 ,
                            [SHARE_OF_WHOLE_PCT] = SHARE_OF_WHOLE_PERCENT ,
                            [TRANSACTION_AMOUNT] = TRANSACTION_AMOUNT ,
                            [TRANSACTION_AMOUNT__USD_] = TRANSACTION_AMOUNT__USD_ ,
                            [CEDED_TAX] = 0,
                            [CEDED_TAX_USD] = 0,
                            [CEDED_INS_TAX_ADD_ORIG] = 0 ,
                            [CEDED_INS_TAX_ADD_USD] = 0 ,
                            [CEDED_INS_TAX_DEDUCT_ORIG] = 0 ,
                            [CEDED_INS_TAX_DEDUCT_USD] = 0 ,
                            [FEE_INCOME] = 0 ,
                            [FEE_INCOME_USD] = 0 ,
                            [FET_DEDUTION] = 0 ,
                          	[CEDEDNETPREMIUM] =  0,
                            [CEDEDNETPREMIUMUSD] = 0 ,
                            [FET_DEDUTION_USD] = 0 ,
                            [FUNDS_WH] = 0 ,
                            [FUNDS_WH_USD] = 0 ,
                            [CEDED_LAE] = 0 ,
                            [CEDED_LAE_USD] = 0 ,
                            [CEDED_PREMIUM_PERCENTAGE] = CEDED_PREMIUM_PERCENTAGE ,
                            [FINPRODGROUP] = FINPRODGROUP ,
                            [RESERVEGROUP] = ReserveGroup ,
                            [TXN_PROD_DEPT_CD] = CONVERT(VARCHAR(10), RTRIM(TXN_PROD_DEPT_CD)) ,
                            [TXN_PROD_DEPT_NM] = CONVERT(VARCHAR(50), AP.BE_NAME) ,
                            [DARWIN_TRX_ID] = DARWIN_TRX_ID ,
                            [COVERAGE] = COVERAGE ,
                            [DRW_SUBJECT_PREMIUM_USD] = 0  ,
                            [DRW_SUBJECT_PREMIUM_ORIG] = 0 ,
                            [REINSDESIGNATIONCODE1] = [REINSDESIGNATIONCODE1] ,
                            [REINSDESIGNATIONCODE2] = [REINSDESIGNATIONCODE2] ,
                        --    BUSINESSTYPECODE = BUSINESSTYPECODE ,
                            accounting_period_date = ri.accounting_period_date ,
                            source_key = 16 , --MINCEDPREM
                            is_procede = 1,
							MBU ,
							L01___Entity ,
							L02___Segment_AD ,
							L03___Department_LOB ,
							L04,
							L06___Branch   ,
							L07  ,
							L10___Local_Reporting_Year 
                  FROM      [EDW_Staging].[Procede].TDS_DIRECT_UNDERWRITING_PROCEDE_MinPrem_Detail ri
				          	JOIN [EDW_PREPROD].cognos.ATT_PLCY_PROD_DEPT AP ON AP.prod_dept_cd collate Latin1_General_CI_AI = TXN_PROD_DEPT_CD
							                        AND AP.END_DATE = '12/31/9999'
                 WHERE  ( TRANSACTION_Amount <> 0.00 OR   TRANSACTION_AMOUNT__USD_<>0.00)
				AND    ri.accounting_period_date =@AccountingPeriod_Date
                ) AS a


--Update RPTCURR1 and RPTCURR1_CD for MinPRM


UPDATE RSU
SET RPTCURR1_CD = ISNULL(DL1M.RPT_CURR_CODE_1, 'ZZZ'),
    RPTCURR1 = ISNULL(
                         CAST(IIF(ORGCUR.ORIG_CURR_CD = 'USD', 1, RTOCUSD.ExchangeRate)
                              * (1 / NULLIF(RT1.ExchangeRate, 0)) AS FLOAT),
                         0
                     )
FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RSU (NOLOCK)
    LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR
        ON ORGCUR.BE_ID = RSU.ORIG_ORIG_CURR_OID
    LEFT JOIN [EDW_PREPROD]..MAP_TRANSACTION_INSURER_EDW MTI
        ON RSU.TRANSACTION_INSURER_OID = MTI.BE_ID
           AND MTI.END_DATE = '9999-12-31'
    LEFT JOIN EDW_PREPROD..MAP_TRX_BRCH BR
        ON RSU.TXN_BRCH_OID = BR.BE_ID
           AND BR.END_DATE = '9999-12-31'
    LEFT JOIN EDW_PREPROD..MAP_POLICY_DIRECT MPD
        ON MPD.BE_ID = RSU.DIRECT_MSTR_PLCY_OID  
    OUTER APPLY
(
    SELECT TOP 1 *
    FROM DM_DataStandard.dbo.DirectL1Mapping DL1M
    WHERE 1 = 1
          AND ISNULL(NULLIF(CAST(DL1M.LegalEntityCode AS VARCHAR(100)), '%'), ISNULL(MTI.TRANSACTION_INSURER_CODE, '')) = ISNULL( MTI.TRANSACTION_INSURER_CODE,'')
		  AND DL1M.MBU = RSU.MBU 
    ORDER BY Priority_Key DESC
) DL1M
    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RTOCUSD
        ON RTOCUSD.ISOCode COLLATE DATABASE_DEFAULT = ORGCUR.ORIG_CURR_CD
           AND RTOCUSD.JoinMonth = FORMAT(RSU.accounting_period_date, 'yyyy/MM', 'en-US')
    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1
        ON RT1.ISOCode COLLATE DATABASE_DEFAULT = DL1M.RPT_CURR_CODE_1
           AND RT1.JoinMonth = FORMAT(RSU.accounting_period_date, 'yyyy/MM', 'en-US') 
WHERE RSU.is_procede = 1
      AND RSU.source_key = 16
      AND RSU.AUDIT_NBR LIKE 'PR-MINPRM%'
      AND accounting_period_date = @AccountingPeriod_Date 
      AND RSU.RPTCURR1 IS NULL;

					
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

        SET @vs_user_message = 'Error: Loading TDS_DIRECT_UNDERWRITING_PROCEDE_RI between '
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





