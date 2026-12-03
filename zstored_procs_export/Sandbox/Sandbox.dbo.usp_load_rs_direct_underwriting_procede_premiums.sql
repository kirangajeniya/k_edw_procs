-- Database: Sandbox
-- Schema: dbo
-- Procedure: usp_load_rs_direct_underwriting_procede_premiums



CREATE PROCEDURE [dbo].[usp_load_rs_direct_underwriting_procede_premiums]
AS 

	/*****************************************************************************
	**		Name:	schemaname.sproc_name
	**		Desc:	add description here
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		MM/DD/YYYY	First Last		Describe change or say initial verstion
	**		01/11/2016  MAS				Replaced ATT_PROD_DEPT with ATT_PLCY_PROD_DEPT 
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

	/*
	If data is valid and there is something to do... 
	*/

    BEGIN TRY 

        BEGIN TRANSACTION 
		

--DELETE  FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING_IN
--WHERE   is_procede = 1  AND AUDIT_NBR NOT LIKE 'TRIP-%';


INSERT  INTO WHSUSR.RS_DIRECT_UNDERWRITING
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
          SIGN_LN_PCT ,
          ACTL_SGN_LN_PCT ,
          ACTL_SGN_ORDER_PCT ,
          SECTION_STATUS ,
          PREMIUM_TYPE ,
          TREATY_CLAWBACK ,
          FAC_CLAWBACK ,
          TREATY_CLAWBACK_USD ,
          FAC_CLAWBACK_USD ,
          REINSDESIGNATIONCODE1 ,
          REINSDESIGNATIONCODE2 ,
          BUSINESSTYPECODE ,
          accounting_period_date ,
          source_key ,
          is_procede 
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
                SIGN_LN_PCT ,
                ACTL_SGN_LN_PCT ,
                ACTL_SGN_ORDER_PCT ,
                SECTION_STATUS ,
                PREMIUM_TYPE ,
                TREATY_CLAWBACK ,
                FAC_CLAWBACK ,
                TREATY_CLAWBACK_USD ,
                FAC_CLAWBACK_USD ,
                REINSDESIGNATIONCODE1 ,
                REINSDESIGNATIONCODE2 ,
                BUSINESSTYPECODE ,
                accounting_period_date ,
                source_key ,
                is_procede
        FROM    ( SELECT    [DIRECT_MSTR_PLCY_OID] = [DIRECT_MASTER_POLICY] ,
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
	--[PAYEE_OID]					= [PAYEE],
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
                            [TRANS_REF1] = CONVERT(VARCHAR(255), CASE IRSourceCode
                                                              WHEN 'OBOX'
                                                              THEN RTRIM(TRANS_REF1)
                                                              + 'A'
                                                              ELSE TRANS_REF1
                                                              END) ,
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
                            [CEDED_ACQUISITION_COST] = CASE WHEN ACCUMULATION_SEQUENCE = '264927'
                                                            THEN TRANSACTION_AMOUNT
                                                            ELSE 0
                                                       END ,
                            [CEDED_ACQUISITION_COST_US] = CASE
                                                              WHEN ACCUMULATION_SEQUENCE = '264927'
                                                              THEN TRANSACTION_AMOUNT__USD_
                                                              ELSE 0
                                                          END ,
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
                            [CEDING_COMMISSION] = CASE WHEN REVENUE_CODE = '613366'
                                                       THEN TRANSACTION_AMOUNT
                                                       ELSE 0
                                                  END ,
                            [CEDING_COMMISSION_USD] = CASE WHEN REVENUE_CODE = '613366'
                                                           THEN TRANSACTION_AMOUNT__USD_
                                                           ELSE 0
                                                      END ,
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
                            [TOT_UNALLOCATED_ORIG] = [TOT_UNALLOCATED_ORIG] ,
                            [TOT_UNALLOCATED_USD] = [TOT_UNALLOCATED_USD] ,
                            [BROKERAGE] = 0 ,
                            [CEDING_RNDNG_ERR_USD] = 0 ,
                            [CEDEDPREMIUM] = CASE WHEN PREMIUM_FLAG = '486793'
                                                  THEN TRANSACTION_AMOUNT
                                                  ELSE 0
                                             END ,
                            [CEDEDPREMIUMUSD] = CASE WHEN PREMIUM_FLAG = '486793'
                                                     THEN TRANSACTION_AMOUNT__USD_
                                                     ELSE 0
                                                END ,
                            [COMMISION] = 0 ,
                            [COMMISSIONUSD] = 0 ,
                            CAST(1 / FINANCIALS_EXCHANGE_RATE AS DECIMAL(18, 5)) AS FINANCIALS_EXCHANGE_RATE , --06/18 - use 1/procede FXR
	--[FINANCIALS_EXCHANGE_RATE]	= [FINANCIALS_EXCHANGE_RATE]		,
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
                            [CEDED_TAX] = CASE REVENUE_CODE
                                            WHEN '116831156'
                                            THEN TRANSACTION_AMOUNT
                                            WHEN '116831071'
                                            THEN TRANSACTION_AMOUNT
                                            ELSE 0
                                          END ,
                            [CEDED_TAX_USD] = CASE REVENUE_CODE
                                                WHEN '116831156'
                                                THEN TRANSACTION_AMOUNT__USD_
                                                WHEN '116831071'
                                                THEN TRANSACTION_AMOUNT__USD_
                                                ELSE 0
                                              END ,
                            [CEDED_INS_TAX_ADD_ORIG] = 0 ,
                            [CEDED_INS_TAX_ADD_USD] = 0 ,
                            [CEDED_INS_TAX_DEDUCT_ORIG] = 0 ,
                            [CEDED_INS_TAX_DEDUCT_USD] = 0 ,
                            [FEE_INCOME] = 0 ,
                            [FEE_INCOME_USD] = 0 ,
                            [FET_DEDUTION] = 0 ,
                            [CEDEDNETPREMIUM] = CASE IRSourceCode
                                                  WHEN 'DRAGON'
                                                  THEN TRANSACTION_AMOUNT * -1
                                                  WHEN 'GENIUS'
                                                  THEN TRANSACTION_AMOUNT
                                                  WHEN 'OBOX'
                                                  THEN TRANSACTION_AMOUNT
                                                END ,
                            [CEDEDNETPREMIUMUSD] = CASE IRSourceCode
                                                     WHEN 'DRAGON'
                                                     THEN TRANSACTION_AMOUNT__USD_
                                                          * -1
                                                     WHEN 'GENIUS'
                                                     THEN TRANSACTION_AMOUNT__USD_
                                                     WHEN 'OBOX'
                                                     THEN TRANSACTION_AMOUNT__USD_
                                                   END ,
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
                            [DRW_SUBJECT_PREMIUM_USD] = CONVERT([DECIMAL](20,
                                                              2), CASE
                                                              WHEN [CEDED_PREMIUM_PERCENTAGE] <> 0
                                                              THEN 100.00
                                                              / [CEDED_PREMIUM_PERCENTAGE]
                                                              * ( CASE
                                                              WHEN PREMIUM_FLAG = '486793'
                                                              THEN ( -1 )
                                                              * TRANSACTION_AMOUNT__USD_
                                                              ELSE 0
                                                              END )
                                                              ELSE 0
                                                              END) ,
                            [DRW_SUBJECT_PREMIUM_ORIG] = CONVERT([DECIMAL](20,
                                                              2), CASE
                                                              WHEN [CEDED_PREMIUM_PERCENTAGE] <> 0
                                                              THEN 100.00
                                                              / [CEDED_PREMIUM_PERCENTAGE]
                                                              * ( CASE
                                                              WHEN PREMIUM_FLAG = '486793'
                                                              THEN ( -1 )
                                                              * TRANSACTION_AMOUNT
                                                              ELSE 0
                                                              END )
                                                              ELSE 0
                                                              END) ,
--	[SING_LN_PCT] = 0,
                            [REINSDESIGNATIONCODE1] = [REINSDESIGNATIONCODE1] ,
                            [REINSDESIGNATIONCODE2] = [REINSDESIGNATIONCODE2] ,
                            BUSINESSTYPECODE = BUSINESSTYPECODE ,
                            [SECTION_STATUS] , --OpenBox only
                            [PREMIUM_TYPE] , --OpenBox only
                            [SIGN_LN_PCT] = [SIGN_LN_PCT] ,--OpenBox only
                            [ACTL_SGN_LN_PCT] = [ACTL_SGN_LN_PCT] , --OpenBox only
                            [ACTL_SGN_ORDER_PCT] = [ACTL_SGN_ORDER_PCT] ,--OpenBox only
                            [TREATY_CLAWBACK] = [TREATY_CLAWBACK] ,--OpenBox only
                            [FAC_CLAWBACK] = [FAC_CLAWBACK] ,--OpenBox only
                            [TREATY_CLAWBACK_USD] = [TREATY_CLAWBACK_USD] ,--OpenBox only
                            [FAC_CLAWBACK_USD] = [FAC_CLAWBACK_USD] ,--OpenBox only
                            accounting_period_date = mtap.K1PERIOD_OF_TIME ,
                            source_key = 0 ,
                            is_procede = 1
                  FROM      Sandbox.[Procede].[TDS_DIRECT_UNDERWRITING_PROCEDE_RI] ri
                            --JOIN [EDW_PREPROD].dbo.[ATT_PROD_DEPT] AP ON AP.PROD_DEPT_CD = TXN_PROD_DEPT_CD
							JOIN [EDW_PREPROD].dbo.ATT_PLCY_PROD_DEPT AP ON AP.PLCY_PROD_DEPT_CD = TXN_PROD_DEPT_CD collate SQL_Latin1_General_CP1_CI_AS
                                                              AND AP.END_DATE = '12/31/9999'
                            JOIN EDW_PREPROD.dbo.MAP_TIME mtap ON ri.ACCOUNTING_PERIOD_MONTH = mtap.BE_ID collate SQL_Latin1_General_CP1_CI_AS
                  WHERE     DIRECT_MASTER_POLICY IS NOT NULL
                        --    AND mtap.K1PERIOD_OF_TIME >= @vdt_partition_datetime
                ) AS a
-- 01/18 Update the Adjusted Accounting Period for special cases as determined by the table
-- EDW_Staging.dbo.STG_ADJUSTED_ACCOUNTING_PERIOD

UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
SET     ADJ_ACCT_PERIOD_MONTH__OI = MONTH_
FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS
        INNER JOIN ( SELECT ADJ.AuditNumber ,
                            MT.MONTH_
                     FROM   EDW_Staging.dbo.STG_ADJUSTED_ACCOUNTING_PERIOD ADJ
                            INNER JOIN ( SELECT DISTINCT
                                                MONTH_ ,
                                                MONTH_CODE
                                         FROM   EDW_PREPROD.dbo.MAP_TIME
                                         WHERE  END_DATE = '9999-12-31'
                                       ) MT ON CAST(YEAR(ADJ.AdjustedAccountingDate) AS CHAR(4))
                                               + 'M'
                                               + CASE WHEN MONTH(ADJ.AdjustedAccountingDate) < 10
                                                      THEN ( '0'
                                                             + CAST(MONTH(ADJ.AdjustedAccountingDate) AS CHAR(1)) )
                                                      ELSE CAST(MONTH(ADJ.AdjustedAccountingDate) AS CHAR(2))
                                                 END = MT.MONTH_CODE
                   ) ADJ_PERIOD ON RS.AUDIT_NBR = ADJ_PERIOD.AuditNumber COLLATE DATABASE_DEFAULT
				   WHERE is_procede = 1
						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

       
    END CATCH	


