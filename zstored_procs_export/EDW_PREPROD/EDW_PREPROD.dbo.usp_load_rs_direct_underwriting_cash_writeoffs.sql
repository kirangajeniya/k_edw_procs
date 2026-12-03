-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_underwriting_cash_writeoffs


CREATE PROCEDURE  [dbo].[usp_load_rs_direct_underwriting_cash_writeoffs]  
	@source_key SMALLINT,
	@load_all_periods_override BIT=0
AS 

    SET NOCOUNT ON
    --SET ANSI_WARNINGS OFF 
	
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
		    
			DECLARE @accounting_period_for_load DATETIME=( SELECT TOP 1 current_partition_date FROM EDW_PREPROD.dbo.partition_manager)

			IF @load_all_periods_override=1
			BEGIN
				SET @accounting_period_for_load='1980-01-01'
			END		

			/* Delete existing Writeoff transactions from RS_Direct_Underwriting for the accounting period to be loaded*/
			DELETE FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING 
			WHERE 
					REV_CD_OID = '7065134'  --MUE	Miscellaneous Underwriting Exp
					AND source_key IN ( @source_key)
					AND accounting_period_date >= @accounting_period_for_load


         
            /*Insert Gross Payment Transactions*/
			INSERT INTO EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING 
			(
            DIRECT_MSTR_PLCY_OID,
            CEDED_MSTR_PLCY_OID,
            ACCOUNTED_FROM_DAY__OID,
            ACCOUNTED_TO_DAY__OID,
            ACCOUNTING_DAY__OID,
            ACCOUNTING_PERIOD_MONTH__,
            ACC_SEQ_OID,
            ENTRY_DATE_DAY__OID,
            GROSS_RI_OID,
            JRNL_OID,
            ORIG_ORIG_CURR_OID,
            PART_OID,
            PAYEE_OID,
            PREM_FLG_OID,
            REPORTING_DAY__OID,
            REV_CD_OID,
            TRANSACTION_DATE_DAY__OID,
            TXN_TYPE_OID,
            ORIGN_BRKR_OID,
            CLM_SECT_OID,
            TXN_BRCH_OID,
            TRANSACTION_ASSURED_OID,
            TRANSACTION_BROKER_OID,
            TRANSACTION_INSURER_OID,
            NARRATIVE_OID,
            ALLOC_STATUS_OID,
            SETTLEMENT_ORIG_CURR_OID,
            TRANSACTION_LOB_OID,
            TRANSACTION_ASLOB_OID,
            PREALLOCATION_GROUP_OID,
            ADJ_ACCT_PERIOD_MONTH__OI,
            TRANSACTION_DATE,
            TRANSACTION_REFERENCE,
            AUDIT_NBR,
            TOTAL_EARNINGS_DAYS,
            EARNINGS_START_DATE,
            EARNINGS_END_DATE,
            STATSHEADERSEQ,
            StatsSecSeq,
            StatsAmtSeq,
            StatsLedgerSeq,
            StatsPostingSeq,
            TRANS_DESC,
            TRANS_REF1,
            TRANS_REF2,
            SETTL_DUE_DT,
            TRANSACTIONICPFLAG,
            TRANSACTIONICP,
            MISC_EXP,
            MISC_EXP_USD,
            DIRECT_TAX,
            CLSD_AMT_ORIG,
            WRITE_OFF_AMT_ORIG,
            WRITEOFFAMTSETT,
            WRITE_OFF_AMT_USD,
            CLSD_AMT_USD,
            SETTLE_EXC_DIFF_USD,
            TOT_ALLOC_AMT_ORIG,
            TOT_ALLOC_AMT_USD,
            TOT_UNALLOCATED_ORIG_CALC,
            TOT_UNALLOCATED_USD_CALC,
            DIRECT_TAX_USD,
            CEDING_FUNDS_WH,
            CEDING_FUNDS_WH_USD,
            CEDING_RNDNG_ERR,
            ACQUISITIONCOST,
            ACQUISITION_COST_USD,
            AWAC_RI_OVERRIDE,
            AWAC_RI_OVERRIDE_USD,
            BROKERAGEUSD,
            CEDED_ACQUISITION_COST,
            CEDED_ACQUISITION_COST_US,
            CEDED_AWAC_RI_OVERRIDE,
            CEDED_AWAC_RI_OVERRRIDE_U,
            CEDED_BROKERAGE,
            CEDED_BROKERAGE_USD,
            CEDED_COMMISSION,
            CEDED_COMMISSION_USD,
            AUTH_CLM_PD,
            AUTH_CLM_PD_RI,
            AUTH_CLM_PD_RIUSD,
            AUTH_CLM_PD_USD,
            CEDING_COMMISSION,
            CEDING_COMMISSION_USD,
            CEDED_INSURANCE_TAX,
            CEDED_INSURANCE_TAX__USD_,
            PREMIUM_TAX,
            PREMIUM_TAX_USD,
            RNDNG_ERR,
            RNDNG_ERR_USD,
            CEDED_FEE_INCOME,
            CEDED_FEE_INCOME_USD,
            CEDED_FET_DED,
            CEDED_FET_DED_USD,
            CEDED_MISC_EXP,
            CEDED_MISC_EXP_USD,
            CEDED_PREM_TAX_AS_DED,
            CEDED_PREM_TAX_DED_USD,
            TOT_UNALLOCATED_ORIG,
            TOT_UNALLOCATED_USD,
            BROKERAGE,
            CEDING_RNDNG_ERR_USD,
            CEDEDPREMIUM,
            CEDEDPREMIUMUSD,
            COMMISION,
            COMMISSIONUSD,
            FINANCIALS_EXCHANGE_RATE,
            INSURANCE_PREMIUM_TAX,
            INSURANCE_PREMIUM_TAX_USD,
            INSURANCE_TAX,
            INS_TX_ADD_ORIG,
            INS_TX_ADD_USD,
            INS_TX_DED_ORIG,
            INS_TX_DED_USD,
            INSURANCE_TAX_USD,
            LAE,
            LAE_USD,
            NETPREMIUM,
            NETPREMIUMUSD,
            PREMIUM,
            PREMIUMUSD,
            SHARE_OF_WHOLE_PCT,
            TRANSACTION_AMOUNT,
            TRANSACTION_AMOUNT__USD_,
            CEDED_TAX_USD,
            CEDED_INS_TAX_ADD_ORIG,
            CEDED_INS_TAX_ADD_USD,
            CEDED_INS_TAX_DEDUCT_ORIG,
            CEDED_INS_TAX_DEDUCT_USD,
            CEDED_TAX,
            FEE_INCOME,
            FEE_INCOME_USD,
            FET_DEDUTION,
            CEDEDNETPREMIUM,
            CEDEDNETPREMIUMUSD,
            FET_DEDUTION_USD,
            FUNDS_WH,
            FUNDS_WH_USD,
            CEDED_LAE,
            CEDED_LAE_USD,
            CEDED_PREMIUM_PERCENTAGE,
			txn_prod_dept_cd,
			txn_prod_dept_nm,
            SIGN_LN_PCT,
            ACTL_SGN_LN_PCT,
            ACTL_SGN_ORDER_PCT,
            TREATY_CLAWBACK,
            FAC_CLAWBACK,
            TREATY_CLAWBACK_USD,
            FAC_CLAWBACK_USD,
            GST_TX_ADD_ORIG,
            GST_TX_ADD_USD,
            GST_TX_DED_ORIG,
            GST_TX_DED_USD,
            CEDED_GST_TX_ADD_ORIG,
            CEDED_GST_TX_ADD_USD,
            CEDED_GST_TX_DEDUCT_ORIG,
            CEDED_GST_TX_DEDUCT_USD,
            accounting_period_date,
            source_key,
            is_procede,
            BUSINESSTYPECODE,
            RPTCURR1_CD,
            RPTCURR2_CD,
            RPTCURR1,
            RPTCURR2,
			L01,
            L02,
            L03,
            L04,
            L05,
            L06,
            L07,
            L08,
            L09,
            L10,
            solvency_II_regulatory_key,
            MBU,
			GD1
        )

			SELECT  [DIRECT_MSTR_PLCY_OID] = DIRECT_MSTR_PLCY_OID,
					[CEDED_M STR_PLCY_OID] = CEDED_MSTR_PLCY_OID ,
					[ACCOUNTED_FROM_DAY__OID] = ACCOUNTED_FROM_DAY__OID ,
					[ACCOUNTED_TO_DAY__OID] = ACCOUNTED_TO_DAY__OID ,
					[ACCOUNTING_DAY__OID] = ACCOUNTING_DAY__OID ,
					[ACCOUNTING_PERIOD_MONTH__] = ACCOUNTING_PERIOD_MONTH__,
					[ACC_SEQ_OID] = NULL ,
					[ENTRY_DATE_DAY__OID] = ENTRY_DATE_DAY__OID ,
					[GROSS_RI_OID] = '486622' , --Gross
					[JRNL_OID] , --Cash
					[ORIG_ORIG_CURR_OID] = ORIG_ORIG_CURR_OID ,
					[PART_OID] = PART_OID , --Uncoded
					[PAYEE_OID] = PAYEE_OID ,
					[PREM_FLG_OID] = '7061474' , --Uncoded
					[REPORTING_DAY__OID] = REPORTING_DAY__OID,
					[REV_CD_OID] = '7065134' , --MUE Miscellaneous Underwriting Exp
					[TRANSACTION_DATE_DAY__OID] = TRANSACTION_DATE_DAY__OID ,
					[TXN_TYPE_OID] = tx.old_be_id , --ADJ Adjustment
					[ORIGN_BRKR_OID] = TRANSACTION_BROKER_OID ,
					[CLM_SECT_OID] = NULL ,
					[TXN_BRCH_OID] = TXN_BRCH_OID ,
					[TRANSACTION_ASSURED_OID] = TRANSACTION_ASSURED_OID ,
					[TRANSACTION_BROKER_OID] = TRANSACTION_BROKER_OID ,
					[TRANSACTION_INSURER_OID] = TRANSACTION_INSURER_OID ,
					[NARRATIVE_OID] = NARRATIVE_OID ,
					[ALLOC_STATUS_OID] = ALLOC_STATUS_OID ,
					[SETTLEMENT_ORIG_CURR_OID] = SETTLEMENT_ORIG_CURR_OID ,
					[TRANSACTION_LOB_OID] = TRANSACTION_LOB_OID ,
					[TRANSACTION_ASLOB_OID] = TRANSACTION_ASLOB_OID ,
					[PREALLOCATION_GROUP_OID] = PREALLOCATION_GROUP_OID , 
					[ADJ_ACCT_PERIOD_MONTH__OI] = NULL , --Need to clarify
					[TRANSACTION_DATE] = TRANSACTION_DATE ,
					[TRANSACTION_REFERENCE] = TRANSACTION_REFERENCE ,
					[AUDIT_NBR] = AUDITNUMBER , 
					[TOTAL_EARNINGS_DAYS] = 0 , --need to clarify this
					[EARNINGS_START_DATE] = edays.sql_date ,
					[EARNINGS_END_DATE] = edays.sql_date ,
					[STATSHEADERSEQ] = StatsHeaderSeq ,
					[StatsSecSeq] = '0' ,
					[StatsAmtSeq] = '0' ,
					[StatsLedgerSeq] = '0' ,
					[StatsPostingSeq] = '0' ,
					[TRANS_DESC] = CAST('Write Off Misc Expenses' AS VARCHAR(255)) ,
					[TRANS_REF1] = TRANS_REF1 ,
					[TRANS_REF2] = TRANS_REF2 ,
					[SETTL_DUE_DT] = SETTLEMENTDUE_DT ,
					[TRANSACTIONICPFLAG] = TRANSACTIONICPFLAG ,
					[TRANSACTIONICP] = CAST(TRANSACTIONICP AS FLOAT) ,
					[MISC_EXP] = WRITE_OFF_AMT_ORIG , --Cash Write off misc expense WTF*
					[MISC_EXP_USD] = WRITE_OFF_AMT_USD , --Cash Write off misc expense WTF*
					[DIRECT_TAX] = 0 ,
					[CLSD_AMT_ORIG] = 0 ,
					[WRITE_OFF_AMT_ORIG] = 0 ,
					[WRITEOFFAMTSETT] = 0 ,   
					[WRITE_OFF_AMT_USD] = 0 ,
					[CLSD_AMT_USD] = 0 ,
					[SETTLE_EXC_DIFF_USD] = 0 ,
					[TOT_ALLOC_AMT_ORIG] = 0 ,
					[TOT_ALLOC_AMT_USD] = 0 ,
					[TOT_UNALLOCATED_ORIG_CALC] = 0 ,
					[TOT_UNALLOCATED_USD_CALC] = 0 ,
					[DIRECT_TAX_USD] = 0 ,
					[CEDING_FUNDS_WH] = 0 ,
					[CEDING_FUNDS_WH_USD] = 0 ,
					[CEDING_RNDNG_ERR] = 0 ,
					[ACQUISITIONCOST] = 0 , 
					[ACQUISITION_COST_USD] = 0 ,
					[AWAC_RI_OVERRIDE] = 0 ,
					[AWAC_RI_OVERRIDE_USD] = 0 ,
					[BROKERAGEUSD] = 0 ,
					[CEDED_ACQUISITION_COST] = 0 ,
					[CEDED_ACQUISITION_COST_US] = 0 ,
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
					[CEDING_COMMISSION] = 0 ,
					[CEDING_COMMISSION_USD] = 0 ,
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
					[CEDEDPREMIUM] = 0 ,
					[CEDEDPREMIUMUSD] = 0 ,
					[COMMISION] = 0 ,
					[COMMISSIONUSD] = 0 ,
					[FINANCIALS_EXCHANGE_RATE] = 1 ,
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
					[SHARE_OF_WHOLE_PCT] = 0 ,
					[TRANSACTION_AMOUNT] = WRITE_OFF_AMT_ORIG ,--Write off misc expense WTF* --need to clarify
					[TRANSACTION_AMOUNT__USD_] = WRITE_OFF_AMT_USD , --Write off misc expense WTF* need to clarify
					[CEDED_TAX_USD] = 0 ,
					[CEDED_INS_TAX_ADD_ORIG] = 0 ,
					[CEDED_INS_TAX_ADD_USD] = 0 ,
					[CEDED_INS_TAX_DEDUCT_ORIG] = 0 ,
					[CEDED_INS_TAX_DEDUCT_USD] = 0 ,
					[CEDED_TAX] = 0 ,
					[FEE_INCOME] = 0 ,
					[FEE_INCOME_USD] = 0 ,
					[FET_DEDUTION] = 0 ,
					[CEDEDNETPREMIUM] = 0 ,
					[CEDEDNETPREMIUMUSD] = 0 ,
					[FET_DEDUTION_USD] = 0 ,
					[FUNDS_WH] = 0 ,
					[FUNDS_WH_USD] = 0 ,
					[CEDED_LAE]     = CAST(0 AS MONEY) ,
					[CEDED_LAE_USD] = CAST(0 AS MONEY) ,
					[CEDED_PREMIUM_PERCENTAGE] = 0 ,
					TXN_PROD_DEPT_CD = mpd.PLCY_PROD_DEPT_CD ,
					TXN_PROD_DEPT_NM = mpd.PLCY_PROD_DEPT_NAME,
				    SIGN_LN_PCT   =     CAST(0 AS DECIMAL(18, 8)) ,
                    ACTL_SGN_LN_PCT  =  CAST(0 AS DECIMAL(18, 8)) ,
                    ACTL_SGN_ORDER_PCT= CAST(0 AS DECIMAL(18, 8)) ,
                    TREATY_CLAWBACK =  CAST(0 AS DECIMAL(20, 2)) ,
                    FAC_CLAWBACK  =    CAST(0 AS DECIMAL(20, 2)) ,
                    TREATY_CLAWBACK_USD = CAST(0 AS DECIMAL(20, 2)) ,
                    FAC_CLAWBACK_USD  =   CAST(0 AS DECIMAL(20, 2)) ,
                    GST_TX_ADD_ORIG  =    CAST(0 AS DECIMAL(20, 2)) ,
                    GST_TX_ADD_USD =      CAST(0 AS DECIMAL(20, 2))   ,
                    GST_TX_DED_ORIG =     CAST(0 AS DECIMAL(20, 2))  ,
                    GST_TX_DED_USD  =     CAST(0 AS DECIMAL(20, 2))  ,
                    CEDED_GST_TX_ADD_ORIG = CAST(0 AS DECIMAL(20, 2))  ,
                    CEDED_GST_TX_ADD_USD =  CAST(0 AS DECIMAL(20, 2))  ,
                    CEDED_GST_TX_DEDUCT_ORIG= CAST(0 AS DECIMAL(20, 2))  ,
                    CEDED_GST_TX_DEDUCT_USD =  CAST(0 AS DECIMAL(20, 2))  ,
		    accounting_period_date = trx.ACCOUNTING_PERIOD_DATE, 
                    source_key = trx.source_key ,
                    is_procede  = 0 ,
                    BUSINESSTYPECODE = 'I' ,
                    RPTCURR1_CD =  RPTCURR1_CD ,
                    RPTCURR2_CD =  RPTCURR2_CD ,
                    RPTCURR1 = RPTCURR1,
                    RPTCURR2 = RPTCURR2 ,
				    L01 = L01,
                    L02 = L02,
                    L03 = L03,
                    L04 = L04,
                    L05 = L05,
                    L06 = L06,
                    L07 = L07, 
                    L08 = L08,
                    L09 = L09,
                    L10 = L10,
                    trx.solvency_II_regulatory_key,
                    trx.MBU,
					trx.GD1    	
			FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT trx
					LEFT JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON trx.source_key = mpd.source_key AND trx.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
					LEFT JOIN EDW_PREPROD.cognos.att_txn_type tx ON tx.txn_type_cd = 'ADJ' and tx.end_date = '9999-12-31'
					LEFT JOIN etl.dbo.day edays
					ON trx.TRANSACTION_DATE_DAY__OID = edays.be_id

			WHERE   
					trx.source_key IN ( @source_key)
					AND trx.accounting_period_date>=@accounting_period_for_load
					AND LEFT(TransDesc,5) = 'WRITE'
					AND is_procede  = 0 --Exclude Procede
					;


						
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

        SET @vs_user_message = 'Error: Loading rs_direct_underwriting_premium_claim_transactions between '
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
