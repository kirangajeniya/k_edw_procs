-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_underwriting_openbox


--exec dbo.usp_load_rs_direct_underwriting_openbox

CREATE PROCEDURE [dbo].[usp_load_rs_direct_underwriting_openbox]
AS /*****************************************************************************
	**		Name:	dbo.usp_load_rs_direct_underwriting_openbox
	**		Desc:	
	**		Tables:  
  **      EDW_PREPROD.WHSUSR.RS_Direct_Underwriting_IN 
	**
	**		Date:   		Author:		  	     Description:
	**		----------	------------	     ---------------------------------------
	**		??/??/????	?		               Initial version.
  **    02/26/2015  Robert Mc Gonigle  Fully qualified references to partition_manager table.
  **                                   AccuRev 1266.
  **    06/03/2015  Robert Mc Gonigle  Moved code that effects EDW_PREPROD.dbo.usp_load_rs_direct_underwriting
  **                                   from edw_preprod.dbo.usp_lloyds_post_build
  **                                   to this proc for easier maintenance.
  **                                   AccuRev 1454, INC0210119, CCB #5163.		
  **                                  
  **    07/10/2015  Kevin Broderick		Change currency lookup from ATT_ORIG_CUR to MAP_ORIGINAL_CURRENCY AR#1719
  **    09/23/2016  Kevin Broderick		RSDU Reconciliation record for P03535A13A
  **    12/14/2016  Kevin Broderick		Looking up branch rather than hardcoded LLY
  **	23/08/2017	Kevin Broderick		Adding reconciling record for P16574S17A
  **	10/06/2019	Satyamurthy N		Adding source_key filter to the update section of the PART_OID to only update OPENBOX data
  **	01/25/2021  Tom Pickrell		Delete openbox gross data from RS_DIRECT_UNDERWRITING_IN table in case of mp restart to avoid duplicate transactions
  **	04/15/2021  Robert Mc Gonigle     ICP code moved to new edw_preprod.dbo.usp_populate_DIRECT_UNDERWRITING_ICP created as part of EDW2 Genius integration.
	******************************************************************************/
	
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 
	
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

	/*
	If data is valid and there is something to do... 
	*/

    BEGIN TRY 

        BEGIN TRANSACTION;

        
        DECLARE @vdt_partition_date DATETIME;
        SELECT  @vdt_partition_date = current_partition_date
        FROM    EDW_PREPROD.dbo.partition_manager
        WHERE   table_name = 'ALL';

        DELETE EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING_IN  WHERE source_key=1 and isnull(is_procede,0)=0; -- Openbox

        WITH    RS
                  AS ( SELECT   DIRECT_MSTR_PLCY_OID = 'LSD'
                                + CAST(ISNULL(ps.external_original_section_key,
                                              ps.external_key) AS VARCHAR(10)) ,
                                CEDED_MSTR_PLCY_OID = '9033237' ,
                                ACCOUNTED_FROM_DAY__OID = mt_afrom.BE_ID ,
                                ACCOUNTED_TO_DAY__OID = mt_ato.BE_ID ,
                                ACCOUNTING_DAY__OID = apm.BE_ID ,
                                ACCOUNTING_PERIOD_MONTH__ = apm.MONTH_ , --mt_acct.month_ ,
                                ADJ_ACCT_PERIOD_MONTH__OI = apm.MONTH_ , --mt_acct.month_ ,
                                ACC_SEQ_OID = accseq.BE_ID ,
                                ENTRY_DATE_DAY__OID = mt_entry.BE_ID ,
                                GROSS_RI_OID = '486622' ,
                                JRNL_OID = jnl.BE_ID ,
                                ORIG_ORIG_CURR_OID = currency.BE_ID ,
                                PART_OID = '7061534' ,
                                PAYEE_OID = edw_p.BE_ID ,
                                PREM_FLG_OID = CASE WHEN tt.external_group = 'Premiums'
                                                    THEN '486793'
                                                    ELSE '7061474'
                                               END ,
                                REPORTING_DAY__OID = apm.BE_ID , --mt_rpt.BE_ID ,
                                REV_CD_OID = rev.BE_ID ,
                                TRANSACTION_DATE_DAY__OID = mt_txn.BE_ID ,
                                TXN_TYPE_OID = '7061412' ,
                                ORIGN_BRKR_OID = ISNULL(origbkr.BE_ID,
                                                        '7085269') ,
                                CLM_SECT_OID = '10783162' ,
                                TXN_BRCH_OID = tb.BE_ID ,
                                TRANSACTION_ASSURED_OID = ISNULL(tass.BE_ID,
                                                              '22963056') ,
                                TRANSACTION_BROKER_OID = tb2.BE_ID ,
                                TRANSACTION_INSURER_OID = ISNULL(tins.BE_ID,
                                                              '22918111') ,
                                NARRATIVE_OID = '24010831' ,
                                ALLOC_STATUS_OID = alloc.BE_ID ,
                                SETTLEMENT_ORIG_CURR_OID = '7064814' ,
                                TRANSACTION_LOB_OID = ISNULL(elob.BE_ID,
                                                             '30461636') ,
                                TRANSACTION_ASLOB_OID = '42668111' ,
                                PREALLOCATION_GROUP_OID = '27907336' ,
                                TRANSACTION_DATE = ETL.dbo.get_sql_date(transaction_day_key) ,
                                TRANSACTION_REFERENCE = t.raw_underwriting_transaction_key ,
                                AUDIT_NBR = 'LL'
                                + CAST(( t.raw_underwriting_transaction_key
                                         + 1000000 ) AS VARCHAR(12)) ,
                                TOTAL_EARNINGS_DAYS = DATEDIFF("d",
                                                              t.earnings_start_date,
                                                              t.earnings_end_date) ,
                                EARNINGS_START_DATE = t.earnings_start_date ,
                                EARNINGS_END_DATE = t.earnings_end_date ,
                                STATSHEADERSEQ = 'LT'
                                + CAST(( t.raw_underwriting_transaction_key
                                         + 1000000 ) AS VARCHAR(12)) ,
                                StatsSecSeq = 0 ,
                                StatsAmtSeq = 0 ,
                                StatsLedgerSeq = 0 ,
                                StatsPostingSeq = 0 ,
                                TRANS_DESC = 'Premium' ,
                                TRANS_REF1 = ps.policy_section_reference ,
                                TRANS_REF2 = '' ,
                                SETTL_DUE_DT = '1900-01-01' ,
                                TRANSACTIONICPFLAG = 'Gross' ,
                                TRANSACTIONICP = 0.00 ,
                                MISC_EXP = CASE WHEN tt.transaction_type_group = 'MISCELLANEOUS' and tt.external_key<>'42' -- 'PRM', 'LR35', 'LR10', 'LR14', 'LR19', 'LR26', 'LR37', 'LR7','LR8', 'LR12', 'LR15', 'LR28','LR31', 'LR41', 'LR16'
                                                     THEN t.transaction_amount
                                                ELSE 0.00
                                           END ,
                                MISC_EXP_USD = CAST(CASE WHEN tt.transaction_type_group = 'MISCELLANEOUS' and tt.external_key<>'42' -- 'PRM', 'LR35', 'LR10', 'LR14', 'LR19', 'LR26', 'LR37', 'LR7','LR8', 'LR12', 'LR15', 'LR28','LR31', 'LR41', 'LR16'
                                                              THEN t.transaction_amount
                                                              / t.exchange_rate
                                                         ELSE 0.00
                                                    END AS MONEY) ,
                                DIRECT_TAX = CASE WHEN tt.transaction_type_group = 'TAX' -- 'LR35'
                                                       THEN t.transaction_amount
                                                  ELSE 0.00
                                             END ,
                                CLSD_AMT_ORIG = 0.00 ,
                                WRITE_OFF_AMT_ORIG = 0.00 ,
                                WRITEOFFAMTSETT = 0.00 ,
                                WRITE_OFF_AMT_USD = 0.00 ,
                                CLSD_AMT_USD = 0.00 ,
                                SETTLE_EXC_DIFF_USD = 0.00 ,
                                TOT_ALLOC_AMT_ORIG = 0.00 ,
                                TOT_ALLOC_AMT_USD = 0.00 ,
                                TOT_UNALLOCATED_ORIG_CALC = 0.00 ,
                                TOT_UNALLOCATED_USD_CALC = 0.00 ,
                                DIRECT_TAX_USD = CAST(CASE WHEN tt.transaction_type_group = 'TAX' -- 'LR35'
                                                              THEN t.transaction_amount
                                                              / t.exchange_rate
                                                           ELSE 0.00
                                                      END AS MONEY) ,
                                CEDING_FUNDS_WH = 0.00 ,
                                CEDING_FUNDS_WH_USD = 0.00 ,
                                CEDING_RNDNG_ERR = 0.00 ,
                                ACQUISITIONCOST = CASE WHEN accseq.BE_ID = '264927'
                                                       THEN t.transaction_amount
                                                       ELSE 0.00
                                                  END ,
                                ACQUISITION_COST_USD = CAST(CASE
                                                              WHEN accseq.BE_ID = '264927'
                                                              THEN t.transaction_amount
                                                              / t.exchange_rate
                                                              ELSE 0.00
                                                            END AS MONEY) ,
                                AWAC_RI_OVERRIDE = 0.00 ,
                                AWAC_RI_OVERRIDE_USD = 0.00 ,
                                BROKERAGEUSD = CAST(CASE WHEN tt.transaction_type_group = 'BROKERAGE' OR tt.external_key='42'
                                                         THEN t.transaction_amount
                                                              / t.exchange_rate
                                                         ELSE 0.00
                                                    END AS MONEY) ,
                                CEDED_ACQUISITION_COST = 0.00 ,
                                CEDED_ACQUISITION_COST_US = 0.00 ,
                                CEDED_AWAC_RI_OVERRIDE = 0.00 ,
                                CEDED_AWAC_RI_OVERRRIDE_U = 0.00 ,
                                CEDED_BROKERAGE = 0.00 ,
                                CEDED_BROKERAGE_USD = 0.00 ,
                                CEDED_COMMISSION = 0.00 ,
                                CEDED_COMMISSION_USD = 0.00 ,
                                AUTH_CLM_PD = 0.00 ,
                                AUTH_CLM_PD_RI = 0.00 ,
                                AUTH_CLM_PD_RIUSD = 0.00 ,
                                AUTH_CLM_PD_USD = 0.00 ,
                                CEDING_COMMISSION = 0.00 ,
                                CEDING_COMMISSION_USD = 0.00 ,
                                CEDED_INSURANCE_TAX = 0.00 ,
                                CEDED_INSURANCE_TAX__USD_ = 0.00 ,
                                PREMIUM_TAX = 0.00 ,
                                PREMIUM_TAX_USD = 0.00 ,
                                RNDNG_ERR = 0.00 ,
                                RNDNG_ERR_USD = 0.00 ,
                                CEDED_FEE_INCOME = 0.00 ,
                                CEDED_FEE_INCOME_USD = 0.00 ,
                                CEDED_FET_DED = 0.00 ,
                                CEDED_FET_DED_USD = 0.00 ,
                                CEDED_MISC_EXP = 0.00 ,
                                CEDED_MISC_EXP_USD = 0.00 ,
                                CEDED_PREM_TAX_AS_DED = 0.00 ,
                                CEDED_PREM_TAX_DED_USD = 0.00 ,
                                TOT_UNALLOCATED_ORIG = 0.00 ,
                                TOT_UNALLOCATED_USD = 0.00 ,
                                BROKERAGE = CASE WHEN tt.transaction_type_group = 'BROKERAGE' OR tt.external_key='42'
                                                 THEN t.transaction_amount
                                                 ELSE 0.00
                                            END ,
                                CEDING_RNDNG_ERR_USD = 0.00 ,
                                CEDEDPREMIUM = 0.00 ,
                                CEDEDPREMIUMUSD = 0.00 ,
                                COMMISION = CASE WHEN tt.transaction_type_group = 'COMMISSION' -- 'LR12', 'LR15', 'LR16', 'LR28'
                                                      THEN t.transaction_amount
                                                 ELSE 0.00
                                            END ,
                                COMMISSIONUSD = CAST(CASE WHEN tt.transaction_type_group = 'COMMISSION'
                                                          THEN t.transaction_amount
                                                              / t.exchange_rate
                                                          ELSE 0.00
                                                     END AS MONEY) ,
                                FINANCIALS_EXCHANGE_RATE = t.exchange_rate ,
                                INSURANCE_PREMIUM_TAX = 0.00 ,
                                INSURANCE_PREMIUM_TAX_USD = 0.00 ,
                                INSURANCE_TAX = 0.00 ,
                                INS_TX_ADD_ORIG = 0.00 ,
                                INS_TX_ADD_USD = 0.00 ,
                                INS_TX_DED_ORIG = 0.00 ,
                                INS_TX_DED_USD = 0.00 ,
                                INSURANCE_TAX_USD = 0.00 ,
                                LAE = 0.00 ,
                                LAE_USD = 0.00 ,
                                NETPREMIUM = CASE WHEN jnl.BE_ID = '486656'
                                                  THEN t.transaction_amount
                                                  ELSE 0.00
                                             END ,
                                NETPREMIUMUSD = CAST(CASE WHEN jnl.BE_ID = '486656'
                                                          THEN t.transaction_amount
                                                              / t.exchange_rate
                                                          ELSE 0.00
                                                     END AS MONEY) ,
                                PREMIUM = CASE WHEN tt.transaction_type_group = 'PREMIUM' -- 'PRM'
                                                    THEN t.transaction_amount
                                               ELSE 0.00
                                          END ,
                                PREMIUMUSD = CAST(CASE WHEN tt.transaction_type_group = 'PREMIUM'
                                                       THEN t.transaction_amount
                                                            / t.exchange_rate
                                                       ELSE 0.00
                                                  END AS MONEY) ,
                                SHARE_OF_WHOLE_PCT = 0.00 ,
                                TRANSACTION_AMOUNT = CASE WHEN ss.section_status_name = 'VOID'
                                                              OR ss.section_status_name LIKE 'Submission%'
                                                              OR ss.section_status_name LIKE 'Quote%'
                                                              OR ss.section_status_name = 'Declined'
                                                          THEN 0.00
                                                          ELSE ISNULL(t.transaction_amount,
                                                              t.estimated_transaction_amount)
                                                     END ,
                                TRANSACTION_AMOUNT__USD_ = CAST(CASE
                                                              WHEN ss.section_status_name = 'VOID'
                                                              OR ss.section_status_name LIKE 'Submission%'
                                                              OR ss.section_status_name LIKE 'Quote%'
                                                              OR ss.section_status_name = 'Declined'
                                                              THEN 0.00
                                                              ELSE ISNULL(t.transaction_amount,
                                                              t.estimated_transaction_amount)
                                                              / t.exchange_rate
                                                              END AS MONEY) ,
                                CEDED_TAX_USD = 0.00 ,
                                CEDED_INS_TAX_ADD_ORIG = 0.00 ,
                                CEDED_INS_TAX_ADD_USD = 0.00 ,
                                CEDED_INS_TAX_DEDUCT_ORIG = 0.00 ,
                                CEDED_INS_TAX_DEDUCT_USD = 0.00 ,
                                CEDED_TAX = 0.00 ,
                                FEE_INCOME = CASE WHEN tt.transaction_type_group = 'FEE'
                                                  THEN t.transaction_amount
                                                  ELSE 0.00
                                             END ,
                                FEE_INCOME_USD = CAST(CASE WHEN tt.transaction_type_group = 'FEE'
                                                           THEN t.transaction_amount
                                                              / t.exchange_rate
                                                           ELSE 0.00
                                                      END AS MONEY) ,
                                FET_DEDUTION = 0.00 ,
                                CEDEDNETPREMIUM = 0.00 ,
                                CEDEDNETPREMIUMUSD = 0.00 ,
                                FET_DEDUTION_USD = 0.00 ,
                                FUNDS_WH = 0.00 ,
                                FUNDS_WH_USD = 0.00 ,
                                CEDED_LAE = 0.00 ,
                                CEDED_LAE_USD = 0.00 ,
                                CEDED_PREMIUM_PERCENTAGE = 0.00 ,
                                FINPRODGROUP = NULL ,
                                RESERVEGROUP = NULL ,
                                TXN_PROD_DEPT_CD = COALESCE(d.department_code,
															mpd.PROD_DEPT_CD COLLATE DATABASE_DEFAULT,
                                                            '-9999') ,
                                TXN_PROD_DEPT_NM = COALESCE(d.department_name,
															mpd.PROD_DEPT_NAME COLLATE DATABASE_DEFAULT,
                                                            'Uncoded') ,
                                DARWIN_TRX_ID = NULL ,
                                COVERAGE = NULL ,
                                SIGN_LN_PCT = ISNULL(signed_line_percentage,
                                                     psd.estimated_signed_line_percentage) ,
                                ACTL_SGN_LN_PCT = psd.actual_signed_line_percentage ,
                                ACTL_SGN_ORDER_PCT = psd.signed_order_percentage ,
                                SECTION_STATUS = ss.section_status_name ,
                                PREMIUM_TYPE = CASE WHEN psd.actual_signed_line_percentage IS NOT NULL
                                                    THEN 'S'
                                                    WHEN psd.actual_signed_line_percentage IS NULL
                                                    THEN 'E'
                                                    ELSE 'Unknown'
                                               END ,
                                Time_AccountedFromDate = RIGHT(CONVERT(VARCHAR, t.earnings_start_date, 101),
                                                              4) + 'M'
                                + LEFT(CONVERT(VARCHAR, t.earnings_start_date, 101),
                                       2) + 'D'
                                + SUBSTRING(CONVERT(VARCHAR, t.earnings_start_date, 101),
                                            4, 2) ,
                                t.insert_datetime ,
                                t.hash_value ,
                                t.insert_batch_key ,
                                t.modify_batch_key ,
                                t.is_original ,
                                t.is_reversal ,
                                BUSINESSTYPECODE = 'I' ,
                                accounting_period_date
                       FROM     Insight.mapping.openbox_underwriting_transactions t
                                LEFT JOIN Insight.dbo.accounting_periods ap ON t.accounting_period_key = ap.accounting_period_key
                                LEFT JOIN EDW_PREPROD.dbo.MAP_TIME apm ON RIGHT(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                                                              4) + 'M'
                                                              + LEFT(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                                                              2) + 'D'
                                                              + SUBSTRING(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                                                              4, 2) = apm.DAY_CODE
                                LEFT JOIN Insight.mapping.transaction_types tt ON t.transaction_type_mapping_key = tt.transaction_type_mapping_key
                                LEFT JOIN Insight.mapping.policies p ON t.policy_mapping_key = p.policy_mapping_key
								LEFT JOIN Insight.mapping.branches br ON p.branch_mapping_key = br.branch_mapping_key
                        --LEFT JOIN INSIGHT.mapping.policy_statuses polstat ON p.policy_status_mapping_key = polstat.policy_status_mapping_key
                                LEFT JOIN Insight.mapping.brokers b ON p.broker_mapping_key = b.broker_mapping_key
                                LEFT JOIN EDW_PREPROD.dbo.ATT_PAYEE edw_p ON edw_p.PAYEE_CD = 'LR'
                                                              + CAST(b.external_key AS VARCHAR(100))
                                                              AND edw_p.END_DATE = '9999-12-31'
                                LEFT JOIN Insight.mapping.policy_section_details psd ON t.policy_section_detail_mapping_key = psd.policy_section_detail_mapping_key
                                INNER JOIN Insight.mapping.policy_sections ps ON t.policy_section_mapping_key = ps.policy_section_mapping_key
                                LEFT JOIN Insight.mapping.assureds a ON p.assured_mapping_key = a.assured_mapping_key
                                LEFT JOIN Insight.mapping.section_statuses ss ON ps.section_status_mapping_key = ss.section_status_mapping_key
                                LEFT JOIN Insight.mapping.line_of_business lob ON psd.line_of_business_mapping_key = lob.line_of_business_mapping_key
                                LEFT JOIN EDW_PREPROD.dbo.MAP_TIME mt_afrom ON mt_afrom.DAY_CODE = RIGHT(CONVERT(VARCHAR, t.earnings_start_date, 101),
                                                              4) + 'M'
                                                              + LEFT(CONVERT(VARCHAR, t.earnings_start_date, 101),
                                                              2) + 'D'
                                                              + SUBSTRING(CONVERT(VARCHAR, t.earnings_start_date, 101),
                                                              4, 2)
                                LEFT JOIN EDW_PREPROD.dbo.MAP_TIME mt_ato ON RIGHT(CONVERT(VARCHAR, t.earnings_end_date, 101),
                                                              4) + 'M'
                                                              + LEFT(CONVERT(VARCHAR, t.earnings_end_date, 101),
                                                              2) + 'D'
                                                              + SUBSTRING(CONVERT(VARCHAR, t.earnings_end_date, 101),
                                                              4, 2) = mt_ato.DAY_CODE
                        --LEFT JOIN EDW_PREPROD.dbo.map_time mt_acct ON mt_acct.DAY_CODE = RIGHT(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                        --                                    4) + 'M'
                        --                              + LEFT(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                        --                                     2) + 'D01'
						--LEFT JOIN EDW_PREPROD.dbo.map_time mt_rpt ON RIGHT(CONVERT(VARCHAR, etl.dbo.get_sql_date(t.transaction_day_key), 101),
      --                                                        4) + 'M'
      --                                                        + LEFT(CONVERT(VARCHAR, etl.dbo.get_sql_date(t.transaction_day_key), 101),
      --                                                        2) + 'D'
      --                                                        + SUBSTRING(CONVERT(VARCHAR, etl.dbo.get_sql_date(t.transaction_day_key), 101),
      --                                                        4, 2) = mt_rpt.DAY_CODE
                                LEFT JOIN EDW_PREPROD.dbo.ATT_ACC_SEQ accseq ON CASE
                                                              WHEN tt.external_group = 'Premiums'
                                                              THEN '1'
                                                              ELSE '2'
                                                              END = accseq.ACC_SEQ_CD
                                                              AND accseq.END_DATE = '12/31/9999'
                                LEFT JOIN EDW_PREPROD.dbo.MAP_TIME mt_entry ON RIGHT(CONVERT(VARCHAR, t.insert_datetime, 101),
                                                              4) + 'M'
                                                              + LEFT(CONVERT(VARCHAR, t.insert_datetime, 101),
                                                              2) + 'D'
                                                              + SUBSTRING(CONVERT(VARCHAR, t.insert_datetime, 101),
                                                              4, 2) = mt_entry.DAY_CODE
                                LEFT JOIN EDW_PREPROD.dbo.ATT_JRNL jnl ON '3' = jnl.JRNL_CD
                                                              AND jnl.END_DATE = '12/31/9999'
                                LEFT JOIN Insight.mapping.currencies cur ON t.currency_mapping_key = cur.currency_mapping_key
                                LEFT JOIN EDW_PREPROD.dbo.vw_MAP_ORIGINAL_CURRENCY currency ON cur.currency_code = currency.ISO_CODE COLLATE DATABASE_DEFAULT
															  --AND currency.ORIG_CURR_CD = currency.OLD_ORIG_CURR_CD
                 --                                             AND currency.END_DATE = '12/31/9999'
                                LEFT JOIN EDW_PREPROD.dbo.ATT_REV_CD rev ON CASE
                                                              WHEN tt.external_group = 'Premiums'
                                                              THEN 'PRM'
                                                              ELSE 'LR'
                                                              + CAST(tt.external_key AS VARCHAR(3))
                                                              END = rev.REV_CD_CD
                                                              AND rev.END_DATE = '12/31/9999'
                                LEFT JOIN EDW_PREPROD.dbo.MAP_TIME mt_txn ON RIGHT(CONVERT(VARCHAR, ETL.dbo.get_sql_date(t.transaction_day_key), 101),
                                                              4) + 'M'
                                                              + LEFT(CONVERT(VARCHAR, ETL.dbo.get_sql_date(t.transaction_day_key), 101),
                                                              2) + 'D'
                                                              + SUBSTRING(CONVERT(VARCHAR, ETL.dbo.get_sql_date(t.transaction_day_key), 101),
                                                              4, 2) = mt_txn.DAY_CODE
                                LEFT JOIN EDW_PREPROD.dbo.ATT_ORIGN_BRKR origbkr ON 'LR'
                                                              + CAST(b.external_key AS VARCHAR(100)) = origbkr.ORIGN_BRKR_CD
                                                              AND origbkr.END_DATE = '12/31/9999'
                                LEFT JOIN EDW_PREPROD.dbo.ATT_TXN_BRCH tb ON tb.TXN_BRCH_CD = br.branch_code COLLATE DATABASE_DEFAULT
                                                              AND tb.END_DATE = '12/31/9999'
                                LEFT JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_BROKER tb2 ON 'LR'
                                                              + CAST(b.external_key AS VARCHAR(100)) = tb2.TRANSACTION_BROKER_CODE
                                                              AND tb2.END_DATE = '12/31/9999'
                                LEFT JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER tins ON 'AWAL' = tins.TRANSACTION_INSURER_CODE
                                                              AND tins.END_DATE = '12/31/9999'
                                LEFT JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASSURED tass ON 'LR'
                                                              + CAST(a.external_key AS VARCHAR(100)) = tass.TRANSACTION_ASSURED_CODE
                                                              AND tass.END_DATE = '12/31/9999'
                                LEFT JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS alloc ON '2' = alloc.ALLOC_CD
                                                              AND alloc.END_DATE = '12/31/9999'
                                LEFT JOIN Insight.mapping.departments d ON psd.department_mapping_key = d.department_mapping_key
                                LEFT JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB elob ON lob.line_of_business_code = elob.TRANSACTION_LINE_OF_BUSIN COLLATE DATABASE_DEFAULT
                                                              AND elob.END_DATE = '12/31/9999'
								LEFT JOIN  EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd 
									ON mpd.BE_ID = 'LSD' + CAST(ISNULL(ps.external_original_section_key, ps.external_key) AS VARCHAR(10)) COLLATE DATABASE_DEFAULT
                       WHERE    1 = 1
                                AND p.business_type_key = 2
                                AND t.section_status_mapping_key NOT IN ( 15,
                                                              2, 5, 11)
                                AND ps.section_status_mapping_key NOT IN ( 15,
                                                              2, 5, 11)
                                AND t.insert_batch_key > 5
                                AND ap.accounting_period_date >= @vdt_partition_date 
			   --AND polstat.status_name IN ('Booked','Cancelled','Expired','Renewed','Written')
                     )

            INSERT  INTO WHSUSR.RS_DIRECT_UNDERWRITING_IN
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
                      SIGN_LN_PCT ,
                      ACTL_SGN_LN_PCT ,
                      ACTL_SGN_ORDER_PCT ,
                      SECTION_STATUS ,
                      PREMIUM_TYPE ,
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
                            SIGN_LN_PCT ,
                            ACTL_SGN_LN_PCT ,
                            ACTL_SGN_ORDER_PCT ,
                            SECTION_STATUS ,
                            PREMIUM_TYPE ,
                            BUSINESSTYPECODE ,
                            accounting_period_date ,
                            1 ,
                            0
                    FROM    RS; 

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

				--Update part codes in rs direct underwriting for ceded premium that went to the wrong treaty and was reversed
		


-- KB 20141126
-- Moving records to correct department

        UPDATE  rsdu
        SET     TXN_PROD_DEPT_CD = 'C2' ,
                TXN_PROD_DEPT_NM = 'Professional Lines'
        FROM    "EDW_PREPROD"."dbo"."MAP_POLICY_DIRECT" p --EDW_PREPROD.dbo.MAP_POLICY_DIRECT p       
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rsdu ON p.BE_ID = rsdu.DIRECT_MSTR_PLCY_OID
        WHERE   p.PLCY_NBR = 'P02532V13A'
                AND TXN_PROD_DEPT_CD = 'C2E';



          	-- Tom Quinn 10-29-2013 Fix Aviation Issues

-- update
        UPDATE  mpd
        SET     PLCY_LOB = tlob.BE_ID ,
                PLCY_LOB_CD = tlob.TRANSACTION_LINE_OF_BUSIN ,
                PLCY_LOB_NAME = tlob.BE_NAME
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING_IN rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tlob ON tlob.BE_ID = rs.TRANSACTION_LOB_OID
                                                              AND tlob.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tl2 ON tl2.TRANSACTION_LINE_OF_BUSIN = mpd.PLCY_LOB_CD
                                                              AND tl2.END_DATE = '12/31/9999'
        WHERE   PLCY_PROD_DEPT_CD IN ( 'avas', 'avga', 'aval', 'a1' )
                AND PLCY_LOB_CD = '-9999';

        UPDATE  rs
        SET     TXN_PROD_DEPT_CD = mpd.PLCY_PROD_DEPT_CD ,
                TXN_PROD_DEPT_NM = EDW_Staging.dbo.udf_TitleCase(mpd.PLCY_PROD_DEPT_NAME) ,
                TRANSACTION_LOB_OID = tl2.BE_ID
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING_IN rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tl ON tl.BE_ID = rs.TRANSACTION_LOB_OID
                                                              AND tl.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tl2 ON tl2.TRANSACTION_LINE_OF_BUSIN = mpd.PLCY_LOB_CD
                                                              AND tl2.END_DATE = '12/31/9999'
        WHERE   TXN_PROD_DEPT_CD = 'A1';

        UPDATE  mpd
        SET     PLCY_PROD_DEPT_NAME = EDW_Staging.dbo.udf_TitleCase(PLCY_PROD_DEPT_NAME)
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING_IN rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tlob ON tlob.BE_ID = rs.TRANSACTION_LOB_OID
                                                              AND tlob.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tl2 ON tl2.TRANSACTION_LINE_OF_BUSIN = mpd.PLCY_LOB_CD
                                                              AND tl2.END_DATE = '12/31/9999'
        WHERE   PLCY_PROD_DEPT_CD IN ( 'avas', 'avga', 'aval', 'a1' );

        UPDATE  mpd
        SET     PLCY_LOB_NAME = EDW_Staging.dbo.udf_TitleCase(PLCY_LOB_NAME)
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING_IN rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tlob ON tlob.BE_ID = rs.TRANSACTION_LOB_OID
                                                              AND tlob.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tl2 ON tl2.TRANSACTION_LINE_OF_BUSIN = mpd.PLCY_LOB_CD
                                                              AND tl2.END_DATE = '12/31/9999'
        WHERE   PLCY_PROD_DEPT_CD IN ( 'avas', 'avga', 'aval', 'a1' )
                AND PLCY_LOB_CD <> 'AVN52';


        UPDATE  rs
        SET     TXN_PROD_DEPT_NM = EDW_Staging.dbo.udf_TitleCase(TXN_PROD_DEPT_NM)
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING_IN rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tlob ON tlob.BE_ID = rs.TRANSACTION_LOB_OID
                                                              AND tlob.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tl2 ON tl2.TRANSACTION_LINE_OF_BUSIN = mpd.PLCY_LOB_CD
                                                              AND tl2.END_DATE = '12/31/9999'
        WHERE   PLCY_PROD_DEPT_CD IN ( 'avas', 'avga', 'aval', 'a1' );

        UPDATE  rs
        SET     TRANSACTION_LOB_OID = CASE WHEN TRANSACTION_LOB_OID = '184241346'
                                           THEN '183103538' -- HULL
                                           WHEN TRANSACTION_LOB_OID = '184241350'
                                           THEN '183103547' -- Liability
                                           ELSE TRANSACTION_LOB_OID
                                      END
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING_IN rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tlob ON tlob.BE_ID = rs.TRANSACTION_LOB_OID
                                                              AND tlob.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB tl2 ON tl2.TRANSACTION_LINE_OF_BUSIN = mpd.PLCY_LOB_CD
                                                              AND tl2.END_DATE = '12/31/9999'
        WHERE   PLCY_PROD_DEPT_CD IN ( 'avas', 'avga', 'aval', 'a1' );

        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     PROD_GRP = '167141179' ,
                PROD_GRP_NAME = 'SPECIALTY' ,
                PROD_GRP_CD = 'SPY' ,
                PLCY_PROD_GRP = '167141179' ,
                PLCY_PROD_GRP_NAME = 'SPECIALTY' ,
                PLCY_PROD_GRP_CD = 'SPY'
        WHERE   PLCY_PROD_DEPT_CD IN ( 'avga', 'aval', 'avas', 'a1' );
--go         


		/* Reconciliation Updates based on errors highlighted in check scripts */

		
;
WITH    cte_rsdu
          AS ( SELECT   rs.DIRECT_MSTR_PLCY_OID ,
                        rs.CEDED_MSTR_PLCY_OID ,
                        rs.ACCOUNTED_FROM_DAY__OID ,
                        rs.ACCOUNTED_TO_DAY__OID ,
                        mt.BE_ID AS ACCOUNTING_DAY__OID ,
                        mt.MONTH_ AS ACCOUNTING_PERIOD_MONTH__ ,
                        rs.ACC_SEQ_OID ,
                        mt.BE_ID AS ENTRY_DATE_DAY__OID ,
                        rs.GROSS_RI_OID ,
                        rs.JRNL_OID ,
                        rs.ORIG_ORIG_CURR_OID ,
                        rs.PART_OID ,
                        rs.PAYEE_OID ,
                        rs.PREM_FLG_OID ,
                        mt.BE_ID AS REPORTING_DAY__OID ,
                        rs.REV_CD_OID ,
                        mt.BE_ID AS TRANSACTION_DATE_DAY__OID ,
                        rs.TXN_TYPE_OID ,
                        rs.ORIGN_BRKR_OID ,
                        rs.CLM_SECT_OID ,
                        rs.TXN_BRCH_OID ,
                        rs.TRANSACTION_ASSURED_OID ,
                        rs.TRANSACTION_BROKER_OID ,
                        rs.TRANSACTION_INSURER_OID ,
                        rs.NARRATIVE_OID ,
                        rs.ALLOC_STATUS_OID ,
                        rs.SETTLEMENT_ORIG_CURR_OID ,
                        rs.TRANSACTION_LOB_OID ,
                        rs.TRANSACTION_ASLOB_OID ,
                        rs.PREALLOCATION_GROUP_OID ,
                        mt.MONTH_ AS ADJ_ACCT_PERIOD_MONTH__OI ,
                        mt.K2PERIOD_OF_TIME AS TRANSACTION_DATE ,
                        'P03535A13A20160923KB' AS TRANSACTION_REFERENCE ,
                        'KBLL1156990' AS AUDIT_NBR ,
                        0 AS TOTAL_EARNINGS_DAYS ,
                        rs.EARNINGS_START_DATE ,
                        rs.EARNINGS_END_DATE ,
                        'KBLT1156990' AS STATSHEADERSEQ ,
                        rs.StatsSecSeq ,
                        rs.StatsAmtSeq ,
                        rs.StatsLedgerSeq ,
                        rs.StatsPostingSeq ,
                        rs.TRANS_DESC ,
                        rs.TRANS_REF1 ,
                        rs.TRANS_REF2 ,
                        rs.SETTL_DUE_DT ,
                        rs.TRANSACTIONICPFLAG ,
                        0 AS TRANSACTIONICP ,
                        0 AS MISC_EXP ,
                        0 AS MISC_EXP_USD ,
                        0 AS DIRECT_TAX ,
                        0 AS CLSD_AMT_ORIG ,
                        0 AS WRITE_OFF_AMT_ORIG ,
                        0 AS WRITEOFFAMTSETT ,
                        0 AS WRITE_OFF_AMT_USD ,
                        0 AS CLSD_AMT_USD ,
                        0 AS SETTLE_EXC_DIFF_USD ,
                        0 AS TOT_ALLOC_AMT_ORIG ,
                        0 AS TOT_ALLOC_AMT_USD ,
                        0 AS TOT_UNALLOCATED_ORIG_CALC ,
                        0 AS TOT_UNALLOCATED_USD_CALC ,
                        0 AS DIRECT_TAX_USD ,
                        0 AS CEDING_FUNDS_WH ,
                        0 AS CEDING_FUNDS_WH_USD ,
                        0 AS CEDING_RNDNG_ERR ,
                        0 AS ACQUISITIONCOST ,
                        0 AS ACQUISITION_COST_USD ,
                        0 AS AWAC_RI_OVERRIDE ,
                        0 AS AWAC_RI_OVERRIDE_USD ,
                        0 AS BROKERAGEUSD ,
                        0 AS CEDED_ACQUISITION_COST ,
                        0 AS CEDED_ACQUISITION_COST_US ,
                        0 AS CEDED_AWAC_RI_OVERRIDE ,
                        0 AS CEDED_AWAC_RI_OVERRRIDE_U ,
                        0 AS CEDED_BROKERAGE ,
                        0 AS CEDED_BROKERAGE_USD ,
                        0 AS CEDED_COMMISSION ,
                        0 AS CEDED_COMMISSION_USD ,
                        0 AS AUTH_CLM_PD ,
                        0 AS AUTH_CLM_PD_RI ,
                        0 AS AUTH_CLM_PD_RIUSD ,
                        0 AS AUTH_CLM_PD_USD ,
                        0 AS CEDING_COMMISSION ,
                        0 AS CEDING_COMMISSION_USD ,
                        0 AS CEDED_INSURANCE_TAX ,
                        0 AS CEDED_INSURANCE_TAX__USD_ ,
                        0 AS PREMIUM_TAX ,
                        0 AS PREMIUM_TAX_USD ,
                        0 AS RNDNG_ERR ,
                        0 AS RNDNG_ERR_USD ,
                        0 AS CEDED_FEE_INCOME ,
                        0 AS CEDED_FEE_INCOME_USD ,
                        0 AS CEDED_FET_DED ,
                        0 AS CEDED_FET_DED_USD ,
                        0 AS CEDED_MISC_EXP ,
                        0 AS CEDED_MISC_EXP_USD ,
                        0 AS CEDED_PREM_TAX_AS_DED ,
                        0 AS CEDED_PREM_TAX_DED_USD ,
                        0 AS TOT_UNALLOCATED_ORIG ,
                        0 AS TOT_UNALLOCATED_USD ,
                        0 AS BROKERAGE ,
                        0 AS CEDING_RNDNG_ERR_USD ,
                        0 AS CEDEDPREMIUM ,
                        0 AS CEDEDPREMIUMUSD ,
                        0 AS COMMISION ,
                        0 AS COMMISSIONUSD ,
                        0 AS FINANCIALS_EXCHANGE_RATE ,
                        0 AS INSURANCE_PREMIUM_TAX ,
                        0 AS INSURANCE_PREMIUM_TAX_USD ,
                        0 AS INSURANCE_TAX ,
                        0 AS INS_TX_ADD_ORIG ,
                        0 AS INS_TX_ADD_USD ,
                        0 AS INS_TX_DED_ORIG ,
                        0 AS INS_TX_DED_USD ,
                        0 AS INSURANCE_TAX_USD ,
                        0 AS LAE ,
                        0 AS LAE_USD ,
                        -750 AS NETPREMIUM ,
                        -750 AS NETPREMIUMUSD ,
                        -1000 AS PREMIUM ,
                        -1000 AS PREMIUMUSD ,
                        0 AS SHARE_OF_WHOLE_PCT ,
                        0 AS TRANSACTION_AMOUNT ,
                        0 AS TRANSACTION_AMOUNT__USD_ ,
                        0 AS CEDED_TAX_USD ,
                        0 AS CEDED_INS_TAX_ADD_ORIG ,
                        0 AS CEDED_INS_TAX_ADD_USD ,
                        0 AS CEDED_INS_TAX_DEDUCT_ORIG ,
                        0 AS CEDED_INS_TAX_DEDUCT_USD ,
                        0 AS CEDED_TAX ,
                        0 AS FEE_INCOME ,
                        0 AS FEE_INCOME_USD ,
                        0 AS FET_DEDUTION ,
                        0 AS CEDEDNETPREMIUM ,
                        0 AS CEDEDNETPREMIUMUSD ,
                        0 AS FET_DEDUTION_USD ,
                        0 AS FUNDS_WH ,
                        0 AS FUNDS_WH_USD ,
                        0 AS CEDED_LAE ,
                        0 AS CEDED_LAE_USD ,
                        0 AS CEDED_PREMIUM_PERCENTAGE ,
                        rs.FINPRODGROUP ,
                        rs.RESERVEGROUP ,
                        rs.TXN_PROD_DEPT_CD ,
                        rs.TXN_PROD_DEPT_NM ,
                        rs.DARWIN_TRX_ID ,
                        rs.COVERAGE ,
                        rs.UND_COMM_RATE ,
                        rs.DRW_SUBJECT_PREMIUM_USD ,
                        rs.DRW_SUBJECT_PREMIUM_ORIG ,
                        0 AS SIGN_LN_PCT ,
                        0 AS ACTL_SGN_LN_PCT ,
                        0 AS ACTL_SGN_ORDER_PCT ,
                        rs.SECTION_STATUS ,
                        rs.PREMIUM_TYPE ,
                        0 AS TREATY_CLAWBACK ,
                        0 AS FAC_CLAWBACK ,
                        0 AS TREATY_CLAWBACK_USD ,
                        0 AS FAC_CLAWBACK_USD ,
                        0 AS GST_TX_ADD_ORIG ,
                        0 AS GST_TX_ADD_USD ,
                        0 AS GST_TX_DED_ORIG ,
                        0 AS GST_TX_DED_USD ,
                        0 AS CEDED_GST_TX_ADD_ORIG ,
                        0 AS CEDED_GST_TX_ADD_USD ,
                        0 AS CEDED_GST_TX_DEDUCT_ORIG ,
                        0 AS CEDED_GST_TX_DEDUCT_USD ,
                        rs.REINSDESIGNATIONCODE1 ,
                        rs.REINSDESIGNATIONCODE2 ,
                        rs.solvency_II_regulatory_key ,
                        rs.BUSINESSTYPECODE ,
                        rs.POLICY_TRX_REASON ,
                        rs.POLICY_TRX_COMMENTS ,
                        rs.POLICY_TRX_PROCESSOR ,
                        '2016-09-01' AS accounting_period_date ,
                        rs.source_key ,
                        rs.is_procede ,
                        rs.MBU ,
                        rs.L01 ,
                        rs.L02 ,
                        rs.L03 ,
                        rs.L04 ,
                        rs.L05 ,
                        rs.L06 ,
                        rs.L07 ,
                        rs.L08 ,
                        rs.L09 ,
                        rs.L10 ,
                        rs.GD1 ,
                        0 AS RPTCURR1 ,
                        rs.RPTCURR1_CD ,
                        0 AS RPTCURR2 ,
                        rs.RPTCURR2_CD ,
                        rs.POLICY_PRODUCT_ID
               FROM     EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
                        JOIN EDW_PREPROD..MAP_POLICY_DIRECT mpd ON mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
                        CROSS JOIN EDW_PREPROD.dbo.MAP_TIME mt
                        INNER JOIN EDW_PREPROD.dbo.partition_manager pm ON pm.current_partition_date = '2016-09-01 00:00:00.000'
               WHERE    mpd.BE_ID LIKE 'L%'
                        AND CEDED_MSTR_PLCY_OID = '9033237' -- means no ceded policy associated - direct only.
                        AND mpd.PLCY_NBR = 'P03535A13A'
                        AND rs.TRANSACTION_REFERENCE = '156990'
                        AND mt.K2PERIOD_OF_TIME = '2016-09-01 00:00:00.000'
             )

    INSERT  INTO EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING_IN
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
              UND_COMM_RATE ,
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
              GST_TX_ADD_ORIG ,
              GST_TX_ADD_USD ,
              GST_TX_DED_ORIG ,
              GST_TX_DED_USD ,
              CEDED_GST_TX_ADD_ORIG ,
              CEDED_GST_TX_ADD_USD ,
              CEDED_GST_TX_DEDUCT_ORIG ,
              CEDED_GST_TX_DEDUCT_USD ,
              REINSDESIGNATIONCODE1 ,
              REINSDESIGNATIONCODE2 ,
              solvency_II_regulatory_key ,
              BUSINESSTYPECODE ,
              POLICY_TRX_REASON ,
              POLICY_TRX_COMMENTS ,
              POLICY_TRX_PROCESSOR ,
              accounting_period_date ,
              source_key ,
              is_procede ,
              MBU ,
              L01 ,
              L02 ,
              L03 ,
              L04 ,
              L05 ,
              L06 ,
              L07 ,
              L08 ,
              L09 ,
              L10 ,
              GD1 ,
              RPTCURR1 ,
              RPTCURR1_CD ,
              RPTCURR2 ,
              RPTCURR2_CD ,
              POLICY_PRODUCT_ID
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
                    UND_COMM_RATE ,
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
                    GST_TX_ADD_ORIG ,
                    GST_TX_ADD_USD ,
                    GST_TX_DED_ORIG ,
                    GST_TX_DED_USD ,
                    CEDED_GST_TX_ADD_ORIG ,
                    CEDED_GST_TX_ADD_USD ,
                    CEDED_GST_TX_DEDUCT_ORIG ,
                    CEDED_GST_TX_DEDUCT_USD ,
                    REINSDESIGNATIONCODE1 ,
                    REINSDESIGNATIONCODE2 ,
                    solvency_II_regulatory_key ,
                    BUSINESSTYPECODE ,
                    POLICY_TRX_REASON ,
                    POLICY_TRX_COMMENTS ,
                    POLICY_TRX_PROCESSOR ,
                    accounting_period_date ,
                    source_key ,
                    is_procede ,
                    MBU ,
                    L01 ,
                    L02 ,
                    L03 ,
                    L04 ,
                    L05 ,
                    L06 ,
                    L07 ,
                    L08 ,
                    L09 ,
                    L10 ,
                    GD1 ,
                    RPTCURR1 ,
                    RPTCURR1_CD ,
                    RPTCURR2 ,
                    RPTCURR2_CD ,
                    POLICY_PRODUCT_ID
            FROM    cte_rsdu;


			INSERT INTO EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING_IN (DIRECT_MSTR_PLCY_OID ,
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
			   TRANSACTION_AMOUNT__USD_,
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
			   UND_COMM_RATE ,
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
			   GST_TX_ADD_ORIG ,
			   GST_TX_ADD_USD ,
			   GST_TX_DED_ORIG ,
			   GST_TX_DED_USD ,
			   CEDED_GST_TX_ADD_ORIG ,
			   CEDED_GST_TX_ADD_USD ,
			   CEDED_GST_TX_DEDUCT_ORIG ,
			   CEDED_GST_TX_DEDUCT_USD ,
			   REINSDESIGNATIONCODE1 ,
			   REINSDESIGNATIONCODE2 ,
			   solvency_II_regulatory_key ,
			   BUSINESSTYPECODE ,
			   POLICY_TRX_REASON ,
			   POLICY_TRX_COMMENTS ,
			   POLICY_TRX_PROCESSOR ,
			   accounting_period_date ,
			   source_key ,
			   is_procede ,
			   MBU ,
			   L01 ,
			   L02 ,
			   L03 ,
			   L04 ,
			   L05 ,
			   L06 ,
			   L07 ,
			   L08 ,
			   L09 ,
			   L10 ,
			   GD1 ,
			   RPTCURR1 ,
			   RPTCURR1_CD ,
			   RPTCURR2 ,
			   RPTCURR2_CD ,
			   POLICY_PRODUCT_ID ,
			   GD8 ,
			   RPT_Rate_Period ,
			   AORTA_TRX_ID ,
			   ActuarialLOB)

		SELECT rsdu.DIRECT_MSTR_PLCY_OID ,
			   rsdu.CEDED_MSTR_PLCY_OID ,
			   rsdu.ACCOUNTED_FROM_DAY__OID ,
			   rsdu.ACCOUNTED_TO_DAY__OID ,
			   mt_act_day.BE_ID AS ACCOUNTING_DAY__OID ,
			   mt_act_mth.BE_ID AS ACCOUNTING_PERIOD_MONTH__ ,
			   rsdu.ACC_SEQ_OID ,
			   mt_txn_day.BE_ID AS ENTRY_DATE_DAY__OID ,
			   rsdu.GROSS_RI_OID ,
			   rsdu.JRNL_OID ,
			   rsdu.ORIG_ORIG_CURR_OID ,
			   rsdu.PART_OID ,
			   rsdu.PAYEE_OID ,
			   rsdu.PREM_FLG_OID ,
			   mt_act_day.BE_ID AS REPORTING_DAY__OID ,
			   rsdu.REV_CD_OID ,
			   mt_txn_day.BE_ID AS TRANSACTION_DATE_DAY__OID ,
			   rsdu.TXN_TYPE_OID ,
			   rsdu.ORIGN_BRKR_OID ,
			   rsdu.CLM_SECT_OID ,
			   rsdu.TXN_BRCH_OID ,
			   rsdu.TRANSACTION_ASSURED_OID ,
			   rsdu.TRANSACTION_BROKER_OID ,
			   rsdu.TRANSACTION_INSURER_OID ,
			   rsdu.NARRATIVE_OID ,
			   rsdu.ALLOC_STATUS_OID ,
			   rsdu.SETTLEMENT_ORIG_CURR_OID ,
			   rsdu.TRANSACTION_LOB_OID ,
			   rsdu.TRANSACTION_ASLOB_OID ,
			   rsdu.PREALLOCATION_GROUP_OID ,
			   rsdu.ADJ_ACCT_PERIOD_MONTH__OI ,
			   '2017-08-23 00:00:00.000' AS TRANSACTION_DATE ,
			   '490278_KB_P16574S17A_20170818' AS TRANSACTION_REFERENCE ,
			   'LL1487964-REV' AS AUDIT_NBR ,
			   rsdu.TOTAL_EARNINGS_DAYS ,
			   rsdu.EARNINGS_START_DATE ,
			   rsdu.EARNINGS_END_DATE ,
			   'LT1487964-REV' as STATSHEADERSEQ ,
			   rsdu.StatsSecSeq ,
			   rsdu.StatsAmtSeq ,
			   rsdu.StatsLedgerSeq ,
			   rsdu.StatsPostingSeq ,
			   rsdu.TRANS_DESC ,
			   rsdu.TRANS_REF1 ,
			   rsdu.TRANS_REF2 ,
			   rsdu.SETTL_DUE_DT ,
			   rsdu.TRANSACTIONICPFLAG ,
			   rsdu.TRANSACTIONICP ,
			   rsdu.MISC_EXP ,
			   rsdu.MISC_EXP_USD ,
			   rsdu.DIRECT_TAX ,
			   rsdu.CLSD_AMT_ORIG ,
			   rsdu.WRITE_OFF_AMT_ORIG ,
			   rsdu.WRITEOFFAMTSETT ,
			   rsdu.WRITE_OFF_AMT_USD ,
			   rsdu.CLSD_AMT_USD ,
			   rsdu.SETTLE_EXC_DIFF_USD ,
			   rsdu.TOT_ALLOC_AMT_ORIG ,
			   rsdu.TOT_ALLOC_AMT_USD ,
			   rsdu.TOT_UNALLOCATED_ORIG_CALC ,
			   rsdu.TOT_UNALLOCATED_USD_CALC ,
			   rsdu.DIRECT_TAX_USD ,
			   rsdu.CEDING_FUNDS_WH ,
			   rsdu.CEDING_FUNDS_WH_USD ,
			   rsdu.CEDING_RNDNG_ERR ,
			   rsdu.ACQUISITIONCOST ,
			   rsdu.ACQUISITION_COST_USD ,
			   rsdu.AWAC_RI_OVERRIDE ,
			   rsdu.AWAC_RI_OVERRIDE_USD ,
			   rsdu.BROKERAGEUSD ,
			   rsdu.CEDED_ACQUISITION_COST ,
			   rsdu.CEDED_ACQUISITION_COST_US ,
			   rsdu.CEDED_AWAC_RI_OVERRIDE ,
			   rsdu.CEDED_AWAC_RI_OVERRRIDE_U ,
			   rsdu.CEDED_BROKERAGE ,
			   rsdu.CEDED_BROKERAGE_USD ,
			   rsdu.CEDED_COMMISSION ,
			   rsdu.CEDED_COMMISSION_USD ,
			   rsdu.AUTH_CLM_PD ,
			   rsdu.AUTH_CLM_PD_RI ,
			   rsdu.AUTH_CLM_PD_RIUSD ,
			   rsdu.AUTH_CLM_PD_USD ,
			   rsdu.CEDING_COMMISSION ,
			   rsdu.CEDING_COMMISSION_USD ,
			   rsdu.CEDED_INSURANCE_TAX ,
			   rsdu.CEDED_INSURANCE_TAX__USD_ ,
			   rsdu.PREMIUM_TAX ,
			   rsdu.PREMIUM_TAX_USD ,
			   rsdu.RNDNG_ERR ,
			   rsdu.RNDNG_ERR_USD ,
			   rsdu.CEDED_FEE_INCOME ,
			   rsdu.CEDED_FEE_INCOME_USD ,
			   rsdu.CEDED_FET_DED ,
			   rsdu.CEDED_FET_DED_USD ,
			   rsdu.CEDED_MISC_EXP ,
			   rsdu.CEDED_MISC_EXP_USD ,
			   rsdu.CEDED_PREM_TAX_AS_DED ,
			   rsdu.CEDED_PREM_TAX_DED_USD ,
			   rsdu.TOT_UNALLOCATED_ORIG ,
			   rsdu.TOT_UNALLOCATED_USD ,
			   rsdu.BROKERAGE ,
			   rsdu.CEDING_RNDNG_ERR_USD ,
			   rsdu.CEDEDPREMIUM ,
			   rsdu.CEDEDPREMIUMUSD ,
			   rsdu.COMMISION ,
			   rsdu.COMMISSIONUSD ,
			   rsdu.FINANCIALS_EXCHANGE_RATE ,
			   rsdu.INSURANCE_PREMIUM_TAX ,
			   rsdu.INSURANCE_PREMIUM_TAX_USD ,
			   rsdu.INSURANCE_TAX ,
			   rsdu.INS_TX_ADD_ORIG ,
			   rsdu.INS_TX_ADD_USD ,
			   rsdu.INS_TX_DED_ORIG ,
			   rsdu.INS_TX_DED_USD ,
			   rsdu.INSURANCE_TAX_USD ,
			   rsdu.LAE ,
			   rsdu.LAE_USD ,
			   rsdu.NETPREMIUM * -1 AS NETPREMIUM ,
			   rsdu.NETPREMIUMUSD * -1 AS NETPREMIUMUSD ,
			   rsdu.PREMIUM * -1 AS PREMIUM ,
			   rsdu.PREMIUMUSD * -1 AS PREMIUMUSD ,
			   rsdu.SHARE_OF_WHOLE_PCT ,
			   rsdu.TRANSACTION_AMOUNT * -1 AS TRANSACTION_AMOUNT ,
			   rsdu.TRANSACTION_AMOUNT__USD_  * -1 AS TRANSACTION_AMOUNT__USD_,
			   rsdu.CEDED_TAX_USD ,
			   rsdu.CEDED_INS_TAX_ADD_ORIG ,
			   rsdu.CEDED_INS_TAX_ADD_USD ,
			   rsdu.CEDED_INS_TAX_DEDUCT_ORIG ,
			   rsdu.CEDED_INS_TAX_DEDUCT_USD ,
			   rsdu.CEDED_TAX ,
			   rsdu.FEE_INCOME ,
			   rsdu.FEE_INCOME_USD ,
			   rsdu.FET_DEDUTION ,
			   rsdu.CEDEDNETPREMIUM ,
			   rsdu.CEDEDNETPREMIUMUSD ,
			   rsdu.FET_DEDUTION_USD ,
			   rsdu.FUNDS_WH ,
			   rsdu.FUNDS_WH_USD ,
			   rsdu.CEDED_LAE ,
			   rsdu.CEDED_LAE_USD ,
			   rsdu.CEDED_PREMIUM_PERCENTAGE ,
			   rsdu.FINPRODGROUP ,
			   rsdu.RESERVEGROUP ,
			   rsdu.TXN_PROD_DEPT_CD ,
			   rsdu.TXN_PROD_DEPT_NM ,
			   rsdu.DARWIN_TRX_ID ,
			   rsdu.COVERAGE ,
			   rsdu.UND_COMM_RATE ,
			   rsdu.DRW_SUBJECT_PREMIUM_USD ,
			   rsdu.DRW_SUBJECT_PREMIUM_ORIG ,
			   rsdu.SIGN_LN_PCT ,
			   rsdu.ACTL_SGN_LN_PCT ,
			   rsdu.ACTL_SGN_ORDER_PCT ,
			   rsdu.SECTION_STATUS ,
			   rsdu.PREMIUM_TYPE ,
			   rsdu.TREATY_CLAWBACK ,
			   rsdu.FAC_CLAWBACK ,
			   rsdu.TREATY_CLAWBACK_USD ,
			   rsdu.FAC_CLAWBACK_USD ,
			   rsdu.GST_TX_ADD_ORIG ,
			   rsdu.GST_TX_ADD_USD ,
			   rsdu.GST_TX_DED_ORIG ,
			   rsdu.GST_TX_DED_USD ,
			   rsdu.CEDED_GST_TX_ADD_ORIG ,
			   rsdu.CEDED_GST_TX_ADD_USD ,
			   rsdu.CEDED_GST_TX_DEDUCT_ORIG ,
			   rsdu.CEDED_GST_TX_DEDUCT_USD ,
			   rsdu.REINSDESIGNATIONCODE1 ,
			   rsdu.REINSDESIGNATIONCODE2 ,
			   rsdu.solvency_II_regulatory_key ,
			   rsdu.BUSINESSTYPECODE ,
			   rsdu.POLICY_TRX_REASON ,
			   rsdu.POLICY_TRX_COMMENTS ,
			   rsdu.POLICY_TRX_PROCESSOR ,
			   '2017-08-01 00:00:00.000' AS accounting_period_date ,
			   rsdu.source_key ,
			   rsdu.is_procede ,
			   rsdu.MBU ,
			   rsdu.L01 ,
			   rsdu.L02 ,
			   rsdu.L03 ,
			   rsdu.L04 ,
			   rsdu.L05 ,
			   rsdu.L06 ,
			   rsdu.L07 ,
			   rsdu.L08 ,
			   rsdu.L09 ,
			   rsdu.L10 ,
			   rsdu.GD1 ,
			   rsdu.RPTCURR1 ,
			   rsdu.RPTCURR1_CD ,
			   rsdu.RPTCURR2 ,
			   rsdu.RPTCURR2_CD ,
			   rsdu.POLICY_PRODUCT_ID ,
			   rsdu.GD8 ,
			   rsdu.RPT_Rate_Period ,
			   rsdu.AORTA_TRX_ID ,
			   rsdu.ActuarialLOB
		FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
		INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rsdu ON mpd.BE_ID = rsdu.DIRECT_MSTR_PLCY_OID
		CROSS JOIN EDW_PREPROD.dbo.MAP_TIME mt_txn_day
		CROSS JOIN EDW_PREPROD.dbo.MAP_TIME mt_act_day
		CROSS JOIN EDW_PREPROD.dbo.MAP_TIME mt_act_mth
		INNER JOIN EDW_PREPROD.dbo.partition_manager pm ON pm.current_partition_date = '2017-08-01 00:00:00.000'
		WHERE PLCY_NBR = 'P16574S17A'
		AND mt_txn_day.K2PERIOD_OF_TIME = '2017-08-23 00:00:00.000'
		AND mt_act_day.K2PERIOD_OF_TIME = '2017-08-01 00:00:00.000'
		AND mt_act_mth.K1PERIOD_OF_TIME = '2017-08-01 00:00:00.000'
		AND mt_act_mth.DAY_OF_MONTH = '$NOOID'
		AND rsdu.accounting_period_date = '2017-06-01 00:00:00.000'
		AND pm.current_partition_date < '2017-09-01 00:00:00.000'


/*
(start) code moved from EDW_PREPROD.dbo.usp_lloyds_post_build
*/				

 
		--Update part codes in rs direct underwriting for ceded premium that went to the wrong treaty and was reversed
				 UPDATE  rs2
                 SET     SHARE_OF_WHOLE_PCT = 0 ,
                         part_oid = '7061534'
                 FROM    EDW_PREPROD.WHSUSR.rs_direct_underwriting_IN rs2
				 WHERE 	 source_key=1;

/*
(end) code moved from EDW_PREPROD.dbo.usp_lloyds_post_build
*/				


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

        SET @vs_user_message = 'Error: Loading destination_table_name between '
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

