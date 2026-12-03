-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_Load_TDS_DIRECT_UNDERWRITING_PROCEDE_RI_DRAGON




CREATE PROCEDURE [dbo].[usp_Load_TDS_DIRECT_UNDERWRITING_PROCEDE_RI_DRAGON]

AS 
	/*****************************************************************************
	**		Name:	dbo.usp_Update_STG_TDS_Financials_Procede_RI
	**		Desc:	Data Source to load Procede staging table [EDW_Preprod].[Procede].[TDS_DIRECT_UNDERWRITING_PROCEDE_RI]
	**              Code was moved from Procede_Outward_RI_Premium.dtsx
	**		Tables: Select from [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
	**
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		03/07/2013	Masha Shtaveman		initial verstion
	**		03/11/2013  Masha Shtaveman     Modified Currency join for Genius to pick up correct currency code.
	**		04/22/2013  Masha Shtaveman		Removed join for the Accounting End Date
	**		05/24/2013  Masha Shtaveman		Added BUSINESSTYPECODE updates for Dragon only
	**      09/27/2018  Masha Shtaveman     Use ID instead of Code from Direct record in RDU to polpulate
	**                                      TransactionBranchCode, TransactionAssuredCode, TransactionASLOB to remove additional joins
	**		10/11/2013	Masha Shtaveman		Split into separate procedures for Dragon and Genius, 
	**		10/11/2013	Masha Shtaveman		Applied Neil's performamce changes, 
	**		12/12/2013  Masha Shtaveman     Accounted dates are being updated from direct record for Dragon 
	**		07/07/2015  Masha Shtaveman		Added SIGN_LN_PCT and other columns to the load
  **    08/21/2017	Robert Mc Gonigle Added source_key.
	**	                                AccuRev #3928, Jira #: SD-10884, CCB #: 9099	
	**     11/16/2020 MAS FFWW changes
		**		12/03/2021  Tom Pickrell		Update proc to use _EDW tables instead of kaido att_ tables as dragon is EDW2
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

    BEGIN TRY 

        BEGIN TRANSACTION 
        
			DECLARE @stringdate varchar(25) = CONVERT(VARCHAR, GETDATE() - 1, 112) ;
			
			WITH map_time AS (SELECT BE_ID,DAY_CODE,month_ FROM EDW_PREPROD.dbo.map_time)

			SELECT  [AD_ID] = '19781661'
		  , [BATCH_ID] = 'RI' + @stringdate 
		  , [TRANSACTION_ID] = AuditNumber
		  , --case when len(AuditNumber) > 10 then left(AuditNumber,'10') else Auditnumber end,
			[TRANSACTION_DATE] = Time_TransactionDate
		  , [TRANSACTION_REF] = AuditNumber
		  , [TRANSACTION_NOTE] = NULL
		  , [SUB_BATCH_ID] = 'RI99999'
		  , [ORIGINAL_BROKER] = CAST ('7085269' as varchar(10))
		  --, [PAYEE] = ISNULL(py.BE_ID , '7065194')
		  , [PAYEE] = '7065194'
		  , [DIRECT_MASTER_POLICY] = trx.DIRECT_MASTER_POLICY
		  , [ACCOUNTING_DAY] = mt_acct.BE_ID
		  , [PARTICIPANT] = tp.BE_ID
		  , [GROSS_RI] = '486618' --RI
		--  , [ACCUMULATION_SEQUENCE] = accseq.BE_ID
		  ,ACCUMULATION_SEQUENCE	= CASE accumulationsequence WHEN '1' THEN '6829448' WHEN '2' THEN '264927' ELSE '6829444' END
		  , [PREMIUM_FLAG] = CASE WHEN premiumflag = 'Y' THEN '486793'
								  ELSE '7061474'
							 END
		  , [ORIG_ORIGINAL_CURRENCY] = CAST (ccy.BE_ID AS VARCHAR(10))
		  , [REVENUE_CODE] = rev.BE_ID
		  , [TRANSACTION_TYPE] = tt.BE_ID
		  , [JOURNAL_TYPE] = '486656'
		  --, [TRANSACTION_BRANCH] = b.BE_ID
		  , [TRANSACTION_BRANCH] = CAST(trx.TransactionBranchCode AS [varchar](10))
		  , [TRANSACTION_AMOUNT] = CAST(TransactionAmount AS MONEY)
		  , [TRANSACTION_AMOUNT_UOM] = '$M_100903'
		  , [TRANSACTION_AMOUNT__USD_] = CAST(TransactionAmountUSD AS MONEY)
		  , [TRANSACTION_AMOUNT__USD__UOM] = '508706'
		  , [FINANCIALS_EXCHANGE_RATE] = ExchangeRate
		  , [FINANCIALS_EXCHANGE_RATE_UOM] = '$M_100903'
		  , [CEDED_PREMIUM_PERCENTAGE] = CAST(CededPremiumPercentage AS DECIMAL(38 ,  15))
		  , [CEDED_PREMIUM_PERCENTAGE_UOM] = '$M_100903'
		  , [SHARE_OF_WHOLE_PERCENT] = CAST(Participant_SHAREOFWHOLE AS DECIMAL(38 ,  15))
		  , [SHARE_OF_WHOLE_PERCENT_UOM] = '$M_100903'
		  , [CLAIM_SECTION] = '10783162' --uncoded
		  , [ACCOUNTING_PERIOD_MONTH] = mt_acctperiod.month_ -- get month_ column so it returns the day = NOOID
		  --, [REPORTING_DAY] = mt_rpt.BE_ID --[Time_AccountingDate] and [Time_ReportingDate] derived from the same column
		  , [REPORTING_DAY] = mt_acct.BE_ID
		  , [TRANSACTION_DATE_DAY] = mt_txn.BE_ID
		  , [ACCOUNTED_FROM_DAY]			=cast(  time_AccountedFromDate as varchar(10)) --mt_afrom.BE_ID,
		  ,	[ACCOUNTED_TO_DAY]				=cast(  time_AccountedToDate as varchar(10))
		  , [ENTRY_DATE_DAY] = mt_entry.BE_ID
		  , [AUDIT_NBR] = auditnumber
		  , [TOTAL_EARNINGS_DAYS] = totalearningdays
		  , [EARNINGS_START_DATE] = earningsstart
		  , [EARNINGS_END_DATE] = earningsend
		  , [STATSHEADERSEQ] = statsheaderseq
		  , [StatsSecSeq] = statssecseq
		  , [StatsAmtSeq] = statsamtseq
		  , [StatsLedgerSeq] = statsledgerseq
		  , [StatsPostingSeq] = statspostingseq
		  , [CEDED_MASTER_POLICY] = CAST('RI_' + CededPolicyCode AS VARCHAR(30))
		  , [TRANSACTION_INSURER] = tins.BE_ID
		  , [TRANSACTION_BROKER] = CASE trx.transactionbrokercode
									 WHEN '-9999' THEN '22963066'
									 ELSE tb.BE_ID
								   END
		  , --06/04/2012
			--[TRANSACTION_ASSURED] = ISNULL(tass.BE_ID , '22963056')
			[TRANSACTION_ASSURED] =  CAST (ISNULL(trx.transactionassuredcode, '22963056') AS [varchar](10))
		  , [NARRATIVE] = '24010831'
		  , [ALLOCATION_STATUS] = alloc.old_be_id
		  , [CLOSED_AMT_ORIG] = CAST(TransactionAmount - UnallocatedTranAmount AS MONEY)
		  , [CLOSEDAMTORIG_UOM] = '$M_100903'
		  , [CLOSED_AMT_USD] = CAST(TransactionAmountUSD - UnallocatedTranAmountUSD AS MONEY)
		  , [CLOSEDAMTUSD_UOM] = '508706'
		  , [SETTLE_EXC_DIFF_USD] = 0
		  , [SETTLEEXCDIFFUSD_UOM] = '508706'
		  , [TOT_ALLOC_AMT_ORIG] = CAST(TransactionAmount - UnallocatedTranAmount AS MONEY)
		  , [TOTALLOCAMTORIG_UOM] = '$M_100903'
		  , [TOT_ALLOC_AMT_USD] = CAST(TransactionAmountUSD - UnallocatedTranAmountUSD AS MONEY)
		  , [TOTALLOCAMTUSD_UOM] = '508706'
		  , [WRITEOFF_AMT_ORIG] = 0
		  , [WRITEOFFAMTORIG_UOM] = '$M_100903'
		  , [WRITEOFF_AMT_SETT] = 0
		  , [WRITEOFFAMTSETT_UOM] = '$M_100903'
		  , [WRITEOFF_AMT_USD] = 0
		  , [WRITEOFFAMTUSD_UOM] = '508706'
		  , [TRANS_DESC] = TransDesc
		  , [TRANS_REF1] = TransactionRef1
		  , [TRANS_REF2] = TransactionRef2
		  , [SETTL_DUE_DT] = SettlementDueDate
		  , [WOFF_SETTL_CURR] = '7064814'-- Uncoded
		  , [TOT_UNALLOCATED_ORIG] = trx.[UnallocatedTranAmount]
		  , [TOT_UNALLOCATED_ORIG_UOM] = '$M_100903'
		  , [TOT_UNALLOCATED_USD] = trx.[UnallocatedTranAmountUSD]
		  , [TOT_UNALLOCATED_USD_UOM] = '508706'
		  , [TRANSACTION_LOB] = lob.BE_ID
		  --, [TRANSACTION_ASLOB] = aslob.BE_ID
		  , [TRANSACTION_ASLOB] =   trx.transactionASLOB
		  , [PREALLOCATION_GROUP] = '27907336' -- -9999
		  , [ADJ_ACCT_PERIOD_MONTH] = mt_acctperiod.month_
		  , [TRANSACTIONICPFLAG] = trx.ICP_Flag
		  , [TRANSACTIONICP] = trx.ICP
		  , [FINPRODGROUP] = trx.finprodgroup
		  , ReserveGroup = trx.reservegroup
		  , TXN_PROD_DEPT_CD = trx.TXN_PROD_DEPT_CD
		  , DARWIN_TRX_ID = trx.DARWIN_TRX_ID
		  , COVERAGE = trx.COVERAGE
		  , [UnallocatedTranAmount] = trx.[UnallocatedTranAmount]
		  , [UnallocatedTranAmountUSD] = trx.[UnallocatedTranAmountUSD]
		  , [CededContractLayerCode] = trx.ContractLayerCode
		  , [REINSDESIGNATIONCODE1] = trx.[REINSDESIGNATIONCODE1]
		  , [REINSDESIGNATIONCODE2] = trx.[REINSDESIGNATIONCODE2]
		  , IRSourceCode  =           trx.IRSourceCode 
		  , BUSINESSTYPECODE = trx.BUSINESSTYPECODE,
			[SIGN_LN_PCT]  = trx.[SIGN_LN_PCT],
			[ACTL_SGN_LN_PCT] = trx.[ACTL_SGN_LN_PCT],
			[ACTL_SGN_ORDER_PCT] = trx.[ACTL_SGN_ORDER_PCT],
			[TREATY_CLAWBACK] =trx.[TREATY_CLAWBACK],
			[FAC_CLAWBACK] =trx.[FAC_CLAWBACK],
			[TREATY_CLAWBACK_USD] =trx.[TREATY_CLAWBACK_USD],
			[FAC_CLAWBACK_USD]=trx.[FAC_CLAWBACK_USD],
			source_key=trx.source_key,
			FairFax_Worldwide = trx.FairFax_Worldwide
	FROM    [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] trx 
			INNER JOIN map_time mt_acct ON time_accountingdate COLLATE database_default = mt_acct.DAY_CODE
			INNER JOIN [EDW_PREPROD].[dbo].MAP_ORIGINAL_CURRENCY ccy ON trx.OrigCurrencyCode COLLATE database_default = ccy.Old_Orig_curr_cd
			INNER JOIN map_time mt_acctperiod ON time_accountingperiod + 'D01' COLLATE database_default = mt_acctperiod.DAY_CODE
			--[Time_AccountingDate] and [Time_ReportingDate] are the same
			--INNER JOIN map_time mt_rpt ON time_reportingdate COLLATE database_default = mt_rpt.DAY_CODE
			INNER JOIN map_time mt_txn ON time_GeniusTransactionDate COLLATE database_default = mt_txn.DAY_CODE
			--INNER JOIN map_time mt_afrom ON time_AccountedFromDate COLLATE database_default = mt_afrom.DAY_CODE
			--INNER JOIN map_time mt_ato ON time_AccountedToDate COLLATE database_default = mt_ato.DAY_CODE
			INNER JOIN map_time mt_entry ON time_EntryDate COLLATE database_default = mt_entry.DAY_CODE
		--	INNER JOIN [EDW_PREPROD].[dbo].ATT_ACC_SEQ accseq ON trx.accumulationsequence COLLATE database_default = accseq.acc_seq_cd 
			INNER JOIN [EDW_PREPROD].[dbo].ATT_REV_CD_EDW rev ON trx.revenuecode COLLATE database_default = rev.rev_cd_cd 
			INNER JOIN [EDW_PREPROD].[dbo].ATT_TXN_TYPE_EDW tt ON trx.transactiontypecode COLLATE database_default = tt.txn_type_cd 
			--inner join [EDW_PREPROD].[dbo].ATT_JRNL jnl on trx.journaltypecode collate database_default = jnl.jrnl_cd and jnl.end_date = '12/31/9999'
			--INNER JOIN [DM_DataStandard].[Procede].BranchMap MapBranch ON trx.TransactionBranchCode COLLATE database_default = MapBranch.ProcedeBranchCode
			--INNER JOIN [EDW_PREPROD].[dbo].ATT_TXN_BRCH b ON MapBranch.BranchCode COLLATE database_default = b.txn_brch_cd 
			INNER JOIN [EDW_PREPROD].[dbo].MAP_TRANSACTION_INSURER_EDW tins ON trx.transactioninsurercode COLLATE database_default = tins.transaction_insurer_code 
			INNER JOIN [EDW_PREPROD].[dbo].ATT_PART_EDW tp ON trx.Participant_MinorParticipantCode COLLATE database_default = tp.PART_CD 
			LEFT OUTER JOIN [EDW_PREPROD].[dbo].MAP_TRANSACTION_BROKER_EDW tb ON 'P' + trx.transactionbrokercode COLLATE database_default = tb.transaction_broker_code AND tb.end_date = '12/31/9999' 
			AND tb.BE_ID LIKE 'RI_%'
			--LEFT OUTER  JOIN [EDW_PREPROD].[dbo].ATT_TRANSACTION_ASSURED tass ON trx.transactionassuredcode COLLATE database_default = tass.transaction_assured_code 
			INNER JOIN [EDW_PREPROD].cognos.ATT_ALLOC_STATUS alloc ON trx.allocationstatus COLLATE database_default = alloc.alloc_cd 
			INNER JOIN [EDW_PREPROD].[dbo].MAP_TRANSACTION_LOB_EDW lob ON trx.LineOfBusiness COLLATE database_default = lob.transaction_line_of_busin 
			--INNER JOIN [EDW_PREPROD].[dbo].ATT_TRANSACTION_ASLOB aslob ON trx.transactionASLOB COLLATE database_default = aslob.transaction_aslob_code 
			--LEFT OUTER JOIN [EDW_PREPROD].[dbo].att_payee_EDW py ON py.payee_cd COLLATE database_default = trx.payeecode 
			WHERE   IRSourceCode = 'DRAGON' 
			AND rev.end_date = '12/31/9999'
			--AND accseq.end_date = '12/31/9999'
			AND tt.end_date = '12/31/9999'
			--AND b.end_date = '12/31/9999'
			AND tins.end_date = '12/31/9999'
			AND tp.END_DATE = '12/31/9999' 
			AND tp.BE_ID LIKE 'RI_%'
			--AND tass.end_date = '12/31/9999'
			AND alloc.end_date = '12/31/9999'
			AND lob.end_date = '12/31/9999'
			--AND aslob.end_date = '12/31/9999'
			--AND py.end_date = '12/31/9999'
			OPTION (MAXDOP 8);
			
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





