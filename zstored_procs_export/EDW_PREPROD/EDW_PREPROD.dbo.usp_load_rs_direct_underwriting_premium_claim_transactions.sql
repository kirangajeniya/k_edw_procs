-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_underwriting_premium_claim_transactions


CREATE PROCEDURE  dbo.usp_load_rs_direct_underwriting_premium_claim_transactions
	@source_key SMALLINT,
	@load_all_periods_override BIT=0
AS 
/*************************************************
08/22 PR CDP-384  Revenue Code NULL for Salvage & Subrogations, hardcode eBao SAL&SUB [REV_CD_OID] to '613361'
12/04/2023 TAP Add coverage column using DRG_COVERAGE from map_clm_edw
09/30/2024 TAP Add Update to use MAP_TRANSACTION_ASLOB_EDW table
10/08/2025 SP Add Update to include ebao na (source_key 19) to logic for populating REV_CD_OID
*************************************************/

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
			/*
            DECLARE @vdt_partition_date DATETIME
            SELECT  @vdt_partition_date = current_partition_date
            FROM    partition_manager
            WHERE   table_name = 'ALL' */ -- optional 

		    
		DECLARE @accounting_period_for_load DATETIME=( SELECT TOP 1 current_partition_date FROM EDW_PREPROD.dbo.partition_manager)

		IF @load_all_periods_override=1
			BEGIN
				SET @accounting_period_for_load='1980-01-01'
			END		

			/* Delete existing Premium Claim Transactions from RS_Direct_Underwriting and the accounting period required*/
			DELETE FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING 
				WHERE 
					[JRNL_OID] = '486660'  
					AND source_key = @source_key
					AND accounting_period_date >= @accounting_period_for_load
					AND is_procede = 0 -- exclude procede claim payments


         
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
			COVERAGE,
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
            FINPRODGROUP ,
            RESERVEGROUP ,
            REINSDESIGNATIONCODE1 ,
            REINSDESIGNATIONCODE2 ,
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
			solvency_II_regulatory_key, MBU, GD1, GD8
        )


			SELECT  [DIRECT_MSTR_PLCY_OID] = DIRECT_MSTR_PLCY_OID ,
					[CEDED_MSTR_PLCY_OID] = CAST('9033237' AS VARCHAR(30)) ,
					[ACCOUNTED_FROM_DAY__OID] = CLM_PAID_FROM_DAY__OID ,
					[ACCOUNTED_TO_DAY__OID] = CLM_PAID_TO_DAY__OID ,
					[ACCOUNTING_DAY__OID] = REPORTING_DAY__OID ,
					[ACCOUNTING_PERIOD_MONTH__] = MTAP.MONTH_ ,
					[ACC_SEQ_OID] = '6829444' ,
					[ENTRY_DATE_DAY__OID] = ENTRY_DATE_DAY__OID ,
					[GROSS_RI_OID] = '486622' , --GROSS
					[JRNL_OID] = '486660' , --CLM
					[ORIG_ORIG_CURR_OID] = ORIG_ORIG_CURR_OID ,
					[PART_OID] = CAST('7061534' AS VARCHAR(50)) , --Uncoded
					[PAYEE_OID] = PAYEE_OID ,
					[PREM_FLG_OID] = '7061474' , --Uncoded
					[REPORTING_DAY__OID] = REPORTING_DAY__OID ,
					[REV_CD_OID] = CASE WHEN MVT2.CLM_MVMT_TYP2_CD IN ( 'LAE', 'DEF',
																		'LIT', 'LEG',
																		'EXP','ALA' )
										THEN '613361'
										WHEN MVT2.CLM_MVMT_TYP2_CD = 'IND' THEN '613361'
										WHEN TRX.source_key IN (17,19) AND MVT2.CLM_MVMT_TYP2_CD IN('SAL', 'SUB') THEN '613361'
								   END ,
					[TRANSACTION_DATE_DAY__OID] = TRANSACTION_DATE_DAY__OID ,
					[TXN_TYPE_OID] = CASE WHEN MVT2.CLM_MVMT_TYP2_CD IN ( 'LAE', 'DEF',
																		  'LIT', 'LEG',
																		  'EXP','ALA' )
										  THEN '7061404'
										  WHEN MVT2.CLM_MVMT_TYP2_CD = 'IND'
										  THEN '7061388'
									 END ,
					[ORIGN_BRKR_OID] = POL.ORIG_BRKR ,
					[CLM_SECT_OID] = CLM_SECT_OID ,
					[TXN_BRCH_OID] = TRXBRANCH.BE_ID ,
					[TRANSACTION_ASSURED_OID] = TRXASSRD.BE_ID ,
					[TRANSACTION_BROKER_OID] = TRXBRKR.BE_ID ,
					[TRANSACTION_INSURER_OID] = trxins.be_id ,
					[NARRATIVE_OID] = NULL ,
					[ALLOC_STATUS_OID] = '7203979' ,--Uncoded
					[SETTLEMENT_ORIG_CURR_OID] = ORIG_ORIG_CURR_OID ,
					[TRANSACTION_LOB_OID] = TRXLOB.BE_ID ,
					[TRANSACTION_ASLOB_OID] = ASL.BE_ID ,
					[PREALLOCATION_GROUP_OID] = '27907336' ,  --???
					[ADJ_ACCT_PERIOD_MONTH__OI] = MTAP.MONTH_ ,
					[TRANSACTION_DATE] = TRXDATE.K2PERIOD_OF_TIME ,
					[TRANSACTION_REFERENCE] = TRANSACTION_REFERENCE ,
					[AUDIT_NBR] = trx.audit_number, --- check this 
					[TOTAL_EARNINGS_DAYS] = 0 ,
					[EARNINGS_START_DATE] = TRXDATE.K2PERIOD_OF_TIME ,
					[EARNINGS_END_DATE] = TRXDATE.K2PERIOD_OF_TIME ,
					[STATSHEADERSEQ] = STATSHEADERSEQ ,
					[StatsSecSeq] = STATSSECTIONSEQ ,
					[StatsAmtSeq] = '1' ,
					[StatsLedgerSeq] = '0' ,
					[StatsPostingSeq] = '1' ,
					[TRANS_DESC] = case when trx.source_key IN (3,19) then CAST('Darwin Claim Transaction' AS VARCHAR(255))
					                    when trx.source_key = 1 then CAST('LLOYDS Claim Transaction' AS VARCHAR(255))
										else CAST('Premium Claim Transaction' AS VARCHAR(255)) end,
					[TRANS_REF1] = CAST(POL.PLCY_NBR AS VARCHAR(255)) ,
					[TRANS_REF2] = CAST(CLM.CLM_MSTR_REF AS VARCHAR(255)) ,
					[SETTL_DUE_DT] = TRXDATE.K2PERIOD_OF_TIME ,
					[TRANSACTIONICPFLAG] = TRANSACTIONICPFLAG ,
					[TRANSACTIONICP] = CAST(TRANSACTIONICP AS FLOAT) ,
					[MISC_EXP] = 0 ,
					[MISC_EXP_USD] = 0 ,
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
					[AUTH_CLM_PD] = ( CLM_IND_PD_ORIG * -1 ) + ( CLM_SUB_PD_ORIG * -1 )+ ( CLM_SAL_PD_ORIG * -1 ) ,--CLM_IND_PD_ORIG,
					[AUTH_CLM_PD_RI] = CAST(0 AS MONEY) ,--CLM_IND_PD_RI_ORIG,
					[AUTH_CLM_PD_RIUSD] = CAST(0 AS MONEY) ,--CLM_IND_PD_RI_USD,
					[AUTH_CLM_PD_USD] = ( CLM_IND_PD_USD * -1 ) + ( CLM_SUB_PD_USD * -1 )+ ( CLM_SAL_PD_USD * -1 ) ,--CLM_IND_PD_USD,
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
					[FINANCIALS_EXCHANGE_RATE] = TRX.CLAIMTRANSACTIONFXRATE ,
					[INSURANCE_PREMIUM_TAX] = 0 ,
					[INSURANCE_PREMIUM_TAX_USD] = 0 ,
					[INSURANCE_TAX] = 0 ,
					[INS_TX_ADD_ORIG] = 0 ,
					[INS_TX_ADD_USD] = 0 ,
					[INS_TX_DED_ORIG] = 0 ,
					[INS_TX_DED_USD] = 0 ,
					[INSURANCE_TAX_USD] = 0 ,
					[LAE] = ( CLM_DEF_PD_ORIG + CLM_LIT_PD_ORIG + CLM_LEG_PD_ORIG
							  + CLM_EXP_PD_ORIG + CLM_ALAE_PD_ORIG ) * -1 ,
					[LAE_USD] = ( CLM_DEF_PD_USD + CLM_LIT_PD_USD + CLM_LEG_PD_USD
								  + CLM_EXP_PD_USD + CLM_ALAE_PD_USD ) * -1 ,
					[NETPREMIUM] = 0 ,
					[NETPREMIUMUSD] = 0 ,
					[PREMIUM] = 0 ,
					[PREMIUMUSD] = 0 ,
					[SHARE_OF_WHOLE_PCT] = 0 ,
					[TRANSACTION_AMOUNT] = TRN_AMT ,
					[TRANSACTION_AMOUNT__USD_] = TRAN_AMT_USD ,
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
					txn_prod_dept_cd = plcy_prod_dept_cd ,
		        	txn_prod_dept_nm = plcy_prod_dept_name,
		        	COVERAGE = clm.DRG_COVERAGE,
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
                    accounting_period_date = MTAP.K1PERIOD_OF_TIME, 
                    source_key = trx.source_key ,
                    is_procede = 0 ,
                    FINPRODGROUP = TRX.FINPRODGROUP ,
                    RESERVEGROUP = TRX.RESERVEGROUP ,
                    REINSDESIGNATIONCODE1 = AT.REINSDESIGNATIONCODE1 ,
                    REINSDESIGNATIONCODE2 = AT.REINSDESIGNATIONCODE2 ,
                    BUSINESSTYPECODE = AT.US_BUSINESS_TYPE_FLAG,
                    RPTCURR1_CD = RPTCURR1_CD ,
                    RPTCURR2_CD = RPTCURR2_CD ,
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
					TRX.solvency_II_regulatory_key, 
					TRX.MBU	, TRX.GD1, TRX.GD8
			FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM TRX
					INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON TRX.CLM_SECT_OID = CLM.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_CLAIM_MVMT_TYPE2 MVT2 ON TRX.CLAIM_MVMT_TYPE_2_OID = MVT2.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_TIME TRXDATE ON TRX.TRANSACTION_DATE_DAY__OID = TRXDATE.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON TRX.DIRECT_MSTR_PLCY_OID = POL.BE_ID
					INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW AT ON AT.MSTR_PLCY_CD = POL.MSTR_PLCY_CD
					INNER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH TRXBRANCH ON POL.BRANCH_CD = TRXBRANCH.TXN_BRCH_CD
					INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED_EDW TRXASSRD ON POL.ASSRD_CD = TRXASSRD.TRANSACTION_ASSURED_CODE
					INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_BROKER_EDW TRXBRKR ON POL.BRKR_CD = TRXBRKR.TRANSACTION_BROKER_CODE
					INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TRXINS ON TRXINS.TRANSACTION_INSURER_CODE = POL.INSRD_CD
					INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW TRXLOB ON POL.PLCY_LOB_CD = TRXLOB.TRANSACTION_LINE_OF_BUSIN
					INNER JOIN EDW_PREPROD.dbo.MAP_TIME MTAP ON TRX.REPORTING_DAY__OID = MTAP.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW ASL ON TRX.CLM_TXN_ASLOB = ASL.TRANSACTION_ASLOB_CODE
			WHERE   
					trx.OS_STATUS_OID = '7203529' AND trx.RI_ATTACHMENT_SEQUENCE_OI = '508699' -- Gross Payments 
					and TRXINS.END_DATE = '9999-12-31' 
					AND trx.source_key = @source_key
					AND accounting_period_date >= @accounting_period_for_load
					AND TRX.TRN_AMT != 0.00

/*Insert Ceded Payment Transactions*/
			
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
			COVERAGE,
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
      MBU, GD1, GD8
        )
			select 
			[DIRECT_MSTR_PLCY_OID]		= DIRECT_MSTR_PLCY_OID,
			[CEDED_MSTR_PLCY_OID]		= CEDED_MSTR_PLCY_OID,
			[ACCOUNTED_FROM_DAY__OID]	= CLM_PAID_FROM_DAY__OID,
			[ACCOUNTED_TO_DAY__OID]		= CLM_PAID_TO_DAY__OID,
			[ACCOUNTING_DAY__OID]		= REPORTING_DAY__OID,
			[ACCOUNTING_PERIOD_MONTH__]	= MTAP.MONTH_,
			[ACC_SEQ_OID]				= '6829444',
			[ENTRY_DATE_DAY__OID]		= ENTRY_DATE_DAY__OID,
			[GROSS_RI_OID]				= '486618', --RI
			[JRNL_OID]					= '486660', --CLM
			[ORIG_ORIG_CURR_OID]		= ORIG_ORIG_CURR_OID,
			[PART_OID]					= CAST('7061534' AS VARCHAR(50)),
			[PAYEE_OID]					= PAYEE_OID,
			[PREM_FLG_OID]				= '7061474', --Uncoded
			[REPORTING_DAY__OID]		= REPORTING_DAY__OID,
			[REV_CD_OID]				= CASE WHEN MVT2.CLM_MVMT_TYP2_CD IN('LAE','DEF','LIT','LEG','EXP','ALA') THEN '613361' WHEN  MVT2.CLM_MVMT_TYP2_CD='IND' THEN '613361' END ,
			[TRANSACTION_DATE_DAY__OID]	= TRANSACTION_DATE_DAY__OID,
			[TXN_TYPE_OID]				= CASE WHEN MVT2.CLM_MVMT_TYP2_CD IN('LAE','DEF','LIT','LEG','EXP','ALA') THEN '7061404' WHEN  MVT2.CLM_MVMT_TYP2_CD='IND' THEN '7061388' END ,
			[ORIGN_BRKR_OID]			= POL.ORIG_BRKR,
			[CLM_SECT_OID]				= CLM_SECT_OID,
			[TXN_BRCH_OID]				= TRXBRANCH.BE_ID,
			[TRANSACTION_ASSURED_OID]	= TRXASSRD.BE_ID,
			[TRANSACTION_BROKER_OID]	= TRXBRKR.BE_ID,
			[TRANSACTION_INSURER_OID]	= TRXINS.BE_ID,
			[NARRATIVE_OID]				= NULL,
			[ALLOC_STATUS_OID]			= NULL,--Uncoded
			[SETTLEMENT_ORIG_CURR_OID]	= ORIG_ORIG_CURR_OID,
			[TRANSACTION_LOB_OID]		= TRXLOB.BE_ID,
			[TRANSACTION_ASLOB_OID]		= ASL.BE_ID,
			[PREALLOCATION_GROUP_OID]	= NULL,  --???
			[ADJ_ACCT_PERIOD_MONTH__OI]	= MTAP.MONTH_,
			[TRANSACTION_DATE]			= TRXDATE.K2PERIOD_OF_TIME,
			[TRANSACTION_REFERENCE]		= TRANSACTION_REFERENCE,
			[AUDIT_NBR]					= trx.audit_number ,-- 'DC-' + TRANSACTION_REFERENCE,
			[TOTAL_EARNINGS_DAYS]		= 0,
			[EARNINGS_START_DATE]		= TRXDATE.K2PERIOD_OF_TIME,
			[EARNINGS_END_DATE]			= TRXDATE.K2PERIOD_OF_TIME,
			[STATSHEADERSEQ]			= TRX.STATSHEADERSEQ,
			[StatsSecSeq]				= TRX.STATSSECTIONSEQ,
			[StatsAmtSeq]               = '0' ,
			[StatsLedgerSeq]            = NULL ,
			[StatsPostingSeq]           = '0' ,
			[TRANS_DESC]				= CAST('Premium Ceded Claim Transaction' AS VARCHAR(255)),
			[TRANS_REF1]				= CAST(POL.PLCY_NBR AS VARCHAR(255)),
			[TRANS_REF2]				= CAST(CLM.CLM_MSTR_REF AS VARCHAR(255)),
			[SETTL_DUE_DT]				= TRXDATE.K2PERIOD_OF_TIME,
			[TRANSACTIONICPFLAG]		= TRX.TRANSACTIONICPFLAG,
			[TRANSACTIONICP]			= CAST(TRX.TRANSACTIONICP as FLOAT),
			[MISC_EXP]					= 0,
			[MISC_EXP_USD]				= 0,
			[DIRECT_TAX]				= 0, 
			[CLSD_AMT_ORIG]				= 0,
			[WRITE_OFF_AMT_ORIG]		= 0,
			[WRITEOFFAMTSETT]			= 0,
			[WRITE_OFF_AMT_USD]			= 0,
			[CLSD_AMT_USD]				= 0,
			[SETTLE_EXC_DIFF_USD]		= 0,
			[TOT_ALLOC_AMT_ORIG]		= 0,
			[TOT_ALLOC_AMT_USD]			= 0,
			[TOT_UNALLOCATED_ORIG_CALC]	= 0,
			[TOT_UNALLOCATED_USD_CALC]	= 0,
			[DIRECT_TAX_USD]			= 0,
			[CEDING_FUNDS_WH]			= 0,
			[CEDING_FUNDS_WH_USD]		= 0,
			[CEDING_RNDNG_ERR]			= 0,
			[ACQUISITIONCOST]			= 0, 
			[ACQUISITION_COST_USD]		= 0,
			[AWAC_RI_OVERRIDE]			= 0,
			[AWAC_RI_OVERRIDE_USD]		= 0,
			[BROKERAGEUSD]				= 0,
			[CEDED_ACQUISITION_COST]	= 0,
			[CEDED_ACQUISITION_COST_US]	= 0,
			[CEDED_AWAC_RI_OVERRIDE]	= 0,
			[CEDED_AWAC_RI_OVERRRIDE_U]	= 0,
			[CEDED_BROKERAGE]			= 0,
			[CEDED_BROKERAGE_USD]		= 0,
			[CEDED_COMMISSION]			= 0,
			[CEDED_COMMISSION_USD]		= 0,
			[AUTH_CLM_PD]				= CAST(0 AS MONEY),--CLM_IND_PD_ORIG,
			[AUTH_CLM_PD_RI]			= (CLM_IND_PD_RI_ORIG * -1) + (-1 * (CLM_DEF_PD_RI_ORIG + CLM_LIT_PD_RI_ORIG + CLM_LEG_PD_RI_ORIG + CLM_EXP_PD_RI_ORIG + CLM_ALAE_PD_RI_ORIG) + CLM_SUB_PD_RI_ORIG * -1 )+ (CLM_SAL_PD_RI_ORIG * -1 ),--CLM_IND_PD_RI_ORIG,
			[AUTH_CLM_PD_RIUSD]			= (CLM_IND_PD_RI_USD * -1) + (-1 * (CLM_DEF_PD_RI_USD + CLM_LIT_PD_RI_USD + CLM_LEG_PD_RI_USD + CLM_EXP_PD_RI_USD + CLM_ALAE_PD_RI_USD) + CLM_SUB_PD_RI_USD * -1 )+(CLM_SAL_PD_RI_USD * -1 ) ,--CLM_IND_PD_RI_USD,
			[AUTH_CLM_PD_USD]			= CAST(0 AS MONEY),--CLM_IND_PD_USD,
			[CEDING_COMMISSION]			= 0,
			[CEDING_COMMISSION_USD]		= 0,
			[CEDED_INSURANCE_TAX]		= 0,
			[CEDED_INSURANCE_TAX__USD_]	= 0,
			[PREMIUM_TAX]				= 0,
			[PREMIUM_TAX_USD]			= 0,
			[RNDNG_ERR]					= 0,
			[RNDNG_ERR_USD]				= 0,
			[CEDED_FEE_INCOME]			= 0,
			[CEDED_FEE_INCOME_USD]		= 0,
			[CEDED_FET_DED]				= 0,
			[CEDED_FET_DED_USD]			= 0,
			[CEDED_MISC_EXP]			= 0,
			[CEDED_MISC_EXP_USD]		= 0,
			[CEDED_PREM_TAX_AS_DED]		= 0,
			[CEDED_PREM_TAX_DED_USD]	= 0,
			[TOT_UNALLOCATED_ORIG]		= 0,
			[TOT_UNALLOCATED_USD]		= 0,
			[BROKERAGE]					= 0,
			[CEDING_RNDNG_ERR_USD]		= 0,
			[CEDEDPREMIUM]				= 0,
			[CEDEDPREMIUMUSD]			= 0,
			[COMMISION]					= 0,
			[COMMISSIONUSD]				= 0,
			[FINANCIALS_EXCHANGE_RATE]	= TRX.CLAIMTRANSACTIONFXRATE,
			[INSURANCE_PREMIUM_TAX]		= 0,
			[INSURANCE_PREMIUM_TAX_USD]	= 0,
			[INSURANCE_TAX]				= 0,
			[INS_TX_ADD_ORIG]			= 0,
			[INS_TX_ADD_USD]			= 0,
			[INS_TX_DED_ORIG]			= 0,
			[INS_TX_DED_USD]			= 0,
			[INSURANCE_TAX_USD]			= 0,
			[LAE]						= CAST(0 AS MONEY) , 
			[LAE_USD]					= CAST(0 AS MONEY) ,
			[NETPREMIUM]				= 0,
			[NETPREMIUMUSD]				= 0,
			[PREMIUM]					= 0,
			[PREMIUMUSD]				= 0,
			[SHARE_OF_WHOLE_PCT]		= 0,
			[TRANSACTION_AMOUNT]		= TRX.TRN_AMT,
			[TRANSACTION_AMOUNT__USD_]	= TRX.TRAN_AMT_USD,
			[CEDED_TAX_USD]				= 0,
			[CEDED_INS_TAX_ADD_ORIG]	= 0,
			[CEDED_INS_TAX_ADD_USD]		= 0,
			[CEDED_INS_TAX_DEDUCT_ORIG]	= 0,
			[CEDED_INS_TAX_DEDUCT_USD]	= 0,
			[CEDED_TAX]					= 0,
			[FEE_INCOME]				= 0,
			[FEE_INCOME_USD]			= 0,
			[FET_DEDUTION]				= 0,
			[CEDEDNETPREMIUM]			= 0,
			[CEDEDNETPREMIUMUSD]		= 0,
			[FET_DEDUTION_USD]			= 0,
			[FUNDS_WH]					= 0,
			[FUNDS_WH_USD]				= 0,
			[CEDED_LAE]					= (CLM_DEF_PD_RI_ORIG + CLM_LIT_PD_RI_ORIG + CLM_LEG_PD_RI_ORIG + CLM_EXP_PD_RI_ORIG + CLM_ALAE_PD_RI_ORIG) * -1,
			[CEDED_LAE_USD]				= (CLM_DEF_PD_RI_USD + CLM_LIT_PD_RI_USD + CLM_LEG_PD_RI_USD + CLM_EXP_PD_RI_USD + CLM_ALAE_PD_RI_USD) * -1,
			[CEDED_PREMIUM_PERCENTAGE]	= 0,
			txn_prod_dept_cd = plcy_prod_dept_cd ,
		    txn_prod_dept_nm = plcy_prod_dept_name,
		    COVERAGE = clm.DRG_COVERAGE,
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
                    accounting_period_date = MTAP.K1PERIOD_OF_TIME, 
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
                    L10 = L10   ,
					TRX.solvency_II_regulatory_key, 
          TRX.MBU, TRX.GD1, TRX.GD8
			from 
				EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM TRX INNER JOIN
				EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON TRX.CLM_SECT_OID=CLM.BE_ID INNER JOIN
			---	EDW_STAGING.dbo.TDS_CLAIM_DRW CTDS ON TRX.STATSHEADERSEQ=CTDS.STATSHEADERSEQ collate database_default INNER JOIN
				EDW_PREPROD.dbo.MAP_CLAIM_MVMT_TYPE2 MVT2 ON TRX.CLAIM_MVMT_TYPE_2_OID=MVT2.BE_ID INNER JOIN
				EDW_PREPROD.dbo.MAP_TIME TRXDATE ON TRX.TRANSACTION_DATE_DAY__OID=TRXDATE.BE_ID INNER JOIN
				EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON TRX.DIRECT_MSTR_PLCY_OID=POL.BE_ID INNER JOIN
				EDW_PREPROD.dbo.MAP_TRX_BRCH TRXBRANCH ON POL.BRANCH_CD=TRXBRANCH.TXN_BRCH_CD INNER JOIN
				EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED_EDW TRXASSRD ON POL.ASSRD_CD=TRXASSRD.TRANSACTION_ASSURED_CODE INNER JOIN
				EDW_PREPROD.dbo.MAP_TRANSACTION_BROKER_EDW TRXBRKR ON POL.BRKR_CD=TRXBRKR.TRANSACTION_BROKER_CODE INNER JOIN
				EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TRXINS ON TRXINS.TRANSACTION_INSURER_CODE = POL.INSRD_CD INNER JOIN
				EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW TRXLOB ON POL.PLCY_LOB_CD=TRXLOB.TRANSACTION_LINE_OF_BUSIN INNER JOIN
				EDW_PREPROD.dbo.MAP_TIME MTAP ON TRX.REPORTING_DAY__OID=MTAP.BE_ID INNER JOIN
				EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW ASL ON TRX.CLM_TXN_ASLOB=ASL.TRANSACTION_ASLOB_CODE 
			WHERE
			    trx.OS_STATUS_OID = '7203529' AND trx.RI_ATTACHMENT_SEQUENCE_OI = '508692' -- Ceded Payments
				and TRXINS.END_DATE = '9999-12-31' 
				AND trx.source_key = @source_key
				AND accounting_period_date >= @accounting_period_for_load
				AND TRX.TRN_AMT != 0.00
				AND ISNULL(is_procede,0) = 0 -- exclude procede claim payments
						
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

