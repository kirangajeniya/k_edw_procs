-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_underwriting_procede_premiums


CREATE PROCEDURE dbo.usp_load_rs_direct_underwriting_procede_premiums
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
  **    08/21/2017	Robert Mc Gonigle Added source_key.
	**	                                AccuRev #3928, Jira #: SD-10884, CCB #: 9099	
	** 03/16/2018 MAS replaced dbo.ATT_PLCY_PROD_DEPT with cognos.ATT_PLCY_PROD_DEPT (for Websure)
	** 04/06/2018 MAS remove sign flip for CEDEDNETPREMIUM for DRAGON
	** 11/16/2020 MAS FFWW changes
	** 01/26/2022 MAS MINCEDE 
	** 03/24/2023 MAS Remove FET from Ceded Insurance Tax/ Ceded Insurance Tax Addition columns
	** 03/24/2023 MAS Add GST/WHT to Ceded Tax columns
	**      2024/11/06  V.Savchuk           Using of _IN tables removed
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

DECLARE @vdt_partition_datetime DATETIME
SELECT  @vdt_partition_datetime = current_partition_date
FROM    EDW_PREPROD..partition_manager
WHERE   table_name = 'ALL'

DROP TABLE IF EXISTS #missingAudit

;WITH CTE AS
(
	SELECT DISTINCT
		RDU.AUDIT_NBR
	FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
	WHERE
		RDU.accounting_period_date >= @vdt_partition_datetime
		AND RDU.is_procede = 1
		AND RDU.AUDIT_NBR NOT LIKE 'TRIP-%'
)
SELECT 
	AUDIT_NBR
	INTO #missingAudit
FROM [EDW_PREPROD].[Procede].[TDS_DIRECT_UNDERWRITING_PROCEDE_RI] ri
	JOIN EDW_PREPROD.dbo.MAP_TIME mtap ON ri.ACCOUNTING_PERIOD_MONTH = mtap.BE_ID
WHERE ri.DIRECT_MASTER_POLICY IS NOT NULL
	AND mtap.K1PERIOD_OF_TIME >= @vdt_partition_datetime
	AND ri.DIRECT_MASTER_POLICY IS NOT NULL
	AND NOT EXISTS ( SELECT TOP 1 * FROM CTE WHERE CTE.AUDIT_NBR = ri.AUDIT_NBR	)
OPTION(RECOMPILE)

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
          is_procede ,
		  FairFax_Worldwide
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
                is_procede,
				FairFax_Worldwide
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
                            [ACQUISITIONCOST] = 0 , 
                            [ACQUISITION_COST_USD] = 0 ,
                            [AWAC_RI_OVERRIDE] = 0 ,
                            [AWAC_RI_OVERRIDE_USD] = 0 ,
                            [BROKERAGEUSD] = 0 ,
							[CEDED_ACQUISITION_COST] = CASE WHEN ACCUMULATION_SEQUENCE = '264927'
                                                          THEN 
															CASE 
															WHEN REVENUE_CODE = '613376' --FET
																THEN 0 
															WHEN REVENUE_CODE = '364182472' --FFE
																THEN 0
															WHEN REVENUE_CODE = '613181' --BRK
																THEN TRANSACTION_AMOUNT * (-1)
															WHEN REVENUE_CODE = '613521' --IPD
																THEN TRANSACTION_AMOUNT * (-1)
															WHEN REVENUE_CODE = '613606' --TAX
																THEN TRANSACTION_AMOUNT * (-1)
															ELSE TRANSACTION_AMOUNT
															END
														ELSE 0
                                                  END
														 ,
                            [CEDED_ACQUISITION_COST_US] = CASE
                                                              WHEN ACCUMULATION_SEQUENCE = '264927'
															  THEN
															  CASE 
															  WHEN REVENUE_CODE = '613376' --FET
																THEN 0 
															 WHEN REVENUE_CODE = '364182472' --FFE
																THEN 0
															  WHEN REVENUE_CODE = '613181' --BRK
																THEN TRANSACTION_AMOUNT__USD_ * (-1)
															  WHEN REVENUE_CODE = '613521' --IPD
																THEN TRANSACTION_AMOUNT__USD_ * (-1)
															  WHEN REVENUE_CODE = '613606' --TAX
																THEN TRANSACTION_AMOUNT__USD_ * (-1)
															  ELSE TRANSACTION_AMOUNT__USD_
															  END
                                                              ELSE 0
                                                          END ,
							
                            [CEDED_AWAC_RI_OVERRIDE] = 0 ,
                            [CEDED_AWAC_RI_OVERRRIDE_U] = 0 ,
							---BRK------
							[CEDED_BROKERAGE] = CASE WHEN REVENUE_CODE = '613181'
                                                       THEN TRANSACTION_AMOUNT * (-1)
                                                       ELSE 0
                                                  END ,
                            [CEDED_BROKERAGE_USD] = CASE WHEN REVENUE_CODE = '613181'
                                                           THEN TRANSACTION_AMOUNT__USD_ * (-1)
                                                           ELSE 0
                                                      END ,
                           -- [CEDED_BROKERAGE] = 0 ,
                           -- [CEDED_BROKERAGE_USD] = 0 ,
						    [CEDED_COMMISSION] = 0 ,
                            [CEDED_COMMISSION_USD] = 0 ,
                            [AUTH_CLM_PD] = 0 ,
                            [AUTH_CLM_PD_RI] = 0 ,
                            [AUTH_CLM_PD_RIUSD] = 0 ,
                            [AUTH_CLM_PD_USD] = 0 ,
							---------CED
                            [CEDING_COMMISSION] = CASE WHEN REVENUE_CODE = '613366'
                                                       THEN TRANSACTION_AMOUNT
                                                       ELSE 0
                                                  END ,
                            [CEDING_COMMISSION_USD] = CASE WHEN REVENUE_CODE = '613366'
                                                           THEN TRANSACTION_AMOUNT__USD_
                                                           ELSE 0
                                                      END ,
							-----------
							--IPD, FET
                           -- [CEDED_INSURANCE_TAX] = 0 ,
                           -- [CEDED_INSURANCE_TAX__USD_] = 0 ,
						   [CEDED_INSURANCE_TAX] = CASE REVENUE_CODE 
													WHEN '613521' THEN TRANSACTION_AMOUNT * (-1)--IPD
													WHEN '613606' THEN TRANSACTION_AMOUNT * (-1)--TAX
                                               --     WHEN '613376' THEN TRANSACTION_AMOUNT --FET   
													ELSE 0
                                                  END ,
                           [CEDED_INSURANCE_TAX__USD_] = CASE REVENUE_CODE 
														WHEN  '613521'THEN TRANSACTION_AMOUNT__USD_ * (-1)--IPD
														WHEN  '613606'THEN TRANSACTION_AMOUNT__USD_ * (-1)--TAX
                                                --        WHEN  '613376'THEN TRANSACTION_AMOUNT__USD_--FET   
                                                        ELSE 0
                                                      END ,
							---------
                            [PREMIUM_TAX] = 0 ,
                            [PREMIUM_TAX_USD] = 0 ,
                            [RNDNG_ERR] = 0 ,
                            [RNDNG_ERR_USD] = 0 ,
                            [CEDED_FEE_INCOME] = 0 ,
                            [CEDED_FEE_INCOME_USD] = 0 ,
							---FET-----
                           -- [CEDED_FET_DED] = 0 , 
                           -- [CEDED_FET_DED_USD] = 0 ,
						   [CEDED_FET_DED] = CASE WHEN REVENUE_CODE = '613376'
                                                       THEN TRANSACTION_AMOUNT
                                                       ELSE 0
                                                  END ,
                           [CEDED_FET_DED_USD] = CASE WHEN REVENUE_CODE = '613376'
                                                           THEN TRANSACTION_AMOUNT__USD_
                                                           ELSE 0
                                                      END ,
							---------
                            [CEDED_MISC_EXP] = 0 ,
                            [CEDED_MISC_EXP_USD] = 0 ,
                            [CEDED_PREM_TAX_AS_DED] = 0 ,
                            [CEDED_PREM_TAX_DED_USD] = 0 ,
                            [TOT_UNALLOCATED_ORIG] = [TOT_UNALLOCATED_ORIG] ,
                            [TOT_UNALLOCATED_USD] = [TOT_UNALLOCATED_USD] ,
                            [BROKERAGE] = 0 ,
                            [CEDING_RNDNG_ERR_USD] = 0 ,
							-------
                            [CEDEDPREMIUM] = CASE WHEN PREMIUM_FLAG = '486793'
                                                  THEN TRANSACTION_AMOUNT
                                                  ELSE 0
                                             END ,
                            [CEDEDPREMIUMUSD] = CASE WHEN PREMIUM_FLAG = '486793'
                                                     THEN TRANSACTION_AMOUNT__USD_
                                                     ELSE 0
                                                END ,
							--------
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
							--------- IPD, FET
                            [CEDED_TAX] = CASE REVENUE_CODE
                                            WHEN '116831156'
                                            THEN TRANSACTION_AMOUNT
                                            WHEN '116831071'
                                            THEN TRANSACTION_AMOUNT 
											WHEN '613521' --IPD
                                            THEN TRANSACTION_AMOUNT*(-1)
                                            WHEN '613376' --FET
                                            THEN TRANSACTION_AMOUNT
											WHEN '613606'--TAX
											THEN TRANSACTION_AMOUNT*(-1)
											WHEN 'P200' --WHT
                                            THEN TRANSACTION_AMOUNT
											WHEN 'P198' --GSTCED
                                            THEN TRANSACTION_AMOUNT
											WHEN 'P199' --GSTCOM
                                            THEN TRANSACTION_AMOUNT
											ELSE 0
                                          END ,
                            [CEDED_TAX_USD] = CASE REVENUE_CODE
                                                WHEN '116831156'
                                                THEN TRANSACTION_AMOUNT__USD_
                                                WHEN '116831071'
                                                THEN TRANSACTION_AMOUNT__USD_
												WHEN '613521'--IPD
												THEN TRANSACTION_AMOUNT__USD_ *(-1)
												WHEN '613376' --FET
												THEN TRANSACTION_AMOUNT__USD_
												WHEN '613606'--TAX
												THEN TRANSACTION_AMOUNT__USD_*(-1)
												WHEN 'P200' --WHT
												THEN TRANSACTION_AMOUNT__USD_
												WHEN 'P198' --GSTCED
												THEN TRANSACTION_AMOUNT__USD_
												WHEN 'P199' --GSTCOM
                                            	THEN TRANSACTION_AMOUNT__USD_
												ELSE 0
                                              END ,
							---FFE
							[CEDED_INS_TAX_ADD_ORIG] = CASE WHEN REVENUE_CODE = '364182472'
                                                       THEN TRANSACTION_AMOUNT
                                                       ELSE 0
                                                  END ,
                           [CEDED_INS_TAX_ADD_USD] = CASE WHEN REVENUE_CODE = '364182472'
                                                           THEN TRANSACTION_AMOUNT__USD_
                                                           ELSE 0
                                                      END ,
                           -- [CEDED_INS_TAX_ADD_ORIG] = 0 ,
                           -- [CEDED_INS_TAX_ADD_USD] = 0 ,
							
							--FET, IPD
							[CEDED_INS_TAX_DEDUCT_ORIG] = 
								CASE  REVENUE_CODE 
							--	WHEN '613376'  THEN TRANSACTION_AMOUNT --FET
								WHEN '613521'  THEN TRANSACTION_AMOUNT *(-1)--IPD
								WHEN '613606'  THEN TRANSACTION_AMOUNT *(-1)--TAX
								ELSE 0                              
								END ,
                           [CEDED_INS_TAX_DEDUCT_USD] = 
								CASE  REVENUE_CODE 
							--	WHEN '613376'  THEN TRANSACTION_AMOUNT__USD_ --FET
								WHEN '613521'  THEN TRANSACTION_AMOUNT__USD_ *(-1)--IPD
								WHEN '613606'  THEN TRANSACTION_AMOUNT__USD_ *(-1)--TAX
                                ELSE 0                                    
								END ,
                           -- [CEDED_INS_TAX_DEDUCT_ORIG] = 0 ,
                           -- [CEDED_INS_TAX_DEDUCT_USD] = 0 ,
							
                            [FEE_INCOME] = 0 ,
                            [FEE_INCOME_USD] = 0 ,
                            [FET_DEDUTION] = 0 ,
                            --[CEDEDNETPREMIUM] = CASE IRSourceCode
                            --                      WHEN 'DRAGON'
                            --                      THEN TRANSACTION_AMOUNT * -1
                            --                      ELSE TRANSACTION_AMOUNT
                            --                    END ,
                            --[CEDEDNETPREMIUMUSD] = CASE IRSourceCode
                            --                         WHEN 'DRAGON'
                            --                         THEN TRANSACTION_AMOUNT__USD_
                            --                              * -1
                            --                         ELSE TRANSACTION_AMOUNT__USD_
                            --                       END ,
							[CEDEDNETPREMIUM] =  TRANSACTION_AMOUNT,
                            [CEDEDNETPREMIUMUSD] = TRANSACTION_AMOUNT__USD_ ,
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
                            source_key = ri.source_key ,
                            is_procede = 1,
							FairFax_Worldwide = ri.FairFax_Worldwide
                  FROM      [EDW_PREPROD].[Procede].[TDS_DIRECT_UNDERWRITING_PROCEDE_RI] ri
                            --JOIN [EDW_PREPROD].dbo.[ATT_PROD_DEPT] AP ON AP.PROD_DEPT_CD = TXN_PROD_DEPT_CD
							JOIN [EDW_PREPROD].cognos.ATT_PLCY_PROD_DEPT AP ON AP.prod_dept_cd collate Latin1_General_CI_AI = TXN_PROD_DEPT_CD
							                        AND AP.END_DATE = '12/31/9999'
                            JOIN EDW_PREPROD.dbo.MAP_TIME mtap ON ri.ACCOUNTING_PERIOD_MONTH = mtap.BE_ID
                  WHERE     mtap.K1PERIOD_OF_TIME >= @vdt_partition_datetime
                            AND DIRECT_MASTER_POLICY IS NOT NULL
							AND AUDIT_NBR IN (SELECT AUDIT_NBR FROM #missingAudit)
                            /*and TRANSACTION_DATE not in ('05/22/2021 00:00:00','05/23/2021 00:00:00','05/24/2021 00:00:00')*/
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
WHERE 
	accounting_period_date >= @vdt_partition_datetime
	AND is_procede = 1
	AND AUDIT_NBR IN (SELECT AUDIT_NBR FROM #missingAudit)
						
		
		
		/*09/15/2021 Another Insert for the Minimum Ceded Net Premium*/
		--delete is at the beginning is_procede =1
		--DELETE FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING_IN
		--WHERE [AUDIT_NBR] like 'PR-MINPRM%' 

DROP TABLE IF EXISTS #missingAudit
DROP TABLE IF EXISTS #missingAudit2

SELECT 
	AUDIT_NBR
	INTO #missingAudit2
FROM [EDW_Staging].[Procede].TDS_DIRECT_UNDERWRITING_PROCEDE_MinPrem_Detail ri
WHERE
	(TRANSACTION_Amount <> 0.00 OR TRANSACTION_AMOUNT__USD_ <> 0.00)
	AND ri.accounting_period_date = @vdt_partition_datetime
	AND AUDIT_NBR NOT IN
	(
		SELECT 
			AUDIT_NBR
		FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
		WHERE
			accounting_period_date >= @vdt_partition_datetime
			AND is_procede = 1
			AND AUDIT_NBR LIKE 'PR-MINPRM%'
	)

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
                            CAST(1 / FINANCIALS_EXCHANGE_RATE AS DECIMAL(18, 5)) AS FINANCIALS_EXCHANGE_RATE , --06/18 - use 1/procede FXR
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
                            source_key = 16 , --MINCEDPREM -to check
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
                 WHERE ri.accounting_period_date = @vdt_partition_datetime
					AND ( TRANSACTION_Amount <> 0.00 OR   TRANSACTION_AMOUNT__USD_<>0.00)
					AND AUDIT_NBR IN ( SELECT AUDIT_NBR FROM #missingAudit2 )
                ) AS a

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

        SET @vs_user_message = 'Error: Loading rs_direct_underwriting_in between '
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

