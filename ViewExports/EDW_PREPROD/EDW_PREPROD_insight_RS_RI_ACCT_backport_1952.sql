

CREATE VIEW [insight].[RS_RI_ACCT_backport_1952]
AS
    SELECT  CONTRACT_OID = C.BE_ID ,
            CRTD_TIRS_ACCT_USR_OID = '11824109' , -- unknown 
            LSD_MOD_TIRS_ACCT_USR_OID = '11824109' , -- unknown 
            PERM_TIRS_ACCT_USR_OID = '11824109' ,  -- unknown
            TIRS_ACCT_DOC_TYP_OID = '11823054' , -- reported                                                       
            TIRS_ACCT_ACCT_FRM_DAY__O = mt_afrom.BE_ID ,
            mt_afrom.MONTH__NAME AS MONTH_ ,
            mt_afrom.QUARTER_CODE AS QUARTER ,
            mt_afrom.YEAR_CODE AS YEAR_ ,
            TIRS_ACCT_ACCT_TO_DAY__OI = mt_ato.BE_ID ,
            mt_ato.MONTH__NAME AS MONT_1 ,
            mt_ato.QUARTER_CODE AS QUART_1 ,
            mt_ato.YEAR_CODE AS YEA_1 ,
            TIRS_ACCT_CRTD_DAY__OID = apm.BE_ID ,
            TIRS_ACCT_DUE_DAY__OID = apm.BE_ID ,
            TIRS_ACCT_LAST_MOD_DAY__O = apm.BE_ID ,
            TIRS_ACCT_PMNT_DAY__OID = apm.BE_ID ,
            TIRS_ACCT_RCV_DAY__OID = apm.BE_ID ,
            TIRS_ACCT_RGTN_DAY__OID = apm.BE_ID ,							
						--ACCOUNTING_DAY__OID = mt_acct.BE_ID ,
						--ACCOUNTING_PERIOD_MONTH__ = mt_acct.month_ ,
            TIRS_ORIG_TIRS_ORIG_CURR_ = currency.BE_ID ,
            TIRS_SETT_TIRS_ORIG_ORIG_ = '13625622' ,
            TRANSACTION_REFERENCE = t.raw_underwriting_transaction_key ,
            TRANSACTION_DATE = etl.dbo.get_sql_date(t.transaction_day_key) ,
            DOCUMENT_NUMBER = ps.external_key ,
            INVOICE_NUMBER = t.deduction_external_key ,
            BYLINE_KEY = 'LT'
            + CAST(t.raw_underwriting_transaction_key AS VARCHAR(6)) ,
            ANUT_RESRV = 0.00 ,
            ANUT_RESRV_USD = 0.00 ,
            BEGIN_IBNR = 0.00 ,
            BEGIN_IBNR_USD = 0.00 ,
            CASH_LOSS_ADV_AMT = 0.00 ,
            CASH_LOSS_ADV_AMT_USD = 0.00 ,
            CASH_LOSS_REFUND = 0.00 ,
            CASH_LOSS_REFUND_USD = 0.00 ,
            COM_ACCT_LOSS_REFUND = 0.00 ,
            COM_ACCT_LOSS_REFUND_USD = 0.00 ,
            COM_TOT = 0.00 ,
            COM_TOT_USD = 0.00 ,
            DAC_ASST = 0.00 ,
            DAC_ASST_USD = 0.00 ,
            DEFRD_COMM = 0.00 ,
            DEFRD_COMM_USD = 0.00 ,
            DEFRD_RLSD = 0.00 ,
            DEFRD_RLSD_USD = 0.00 ,
            DEFRD_WTHLD = 0.00 ,
            DEFRD_WTHLD_USD = 0.00 ,
            EARNED_PREM = 0.00 ,
            EARNED_PREM_USD = 0.00 ,
            END_IBNR = 0.00 ,
            END_IBNR_USD = 0.00 ,
            EXCH_DIFF = 0.00 ,
            EXCH_DIFF_USD = 0.00 ,
            FND_HELD_LOSS = 0.00 ,
            FND_HELD_LOSS_USD = 0.00 ,
            FND_HELD_PREM = 0.00 ,
            FND_HELD_PREM_USD = 0.00 ,
            FND_RLSD_LOSS = 0.00 ,
            FND_RLSD_LOSS_USD = 0.00 ,
            FND_RLSD_PREM = 0.00 ,
            FND_RLSD_PREM_USD = 0.00 ,
            INTR_FND_GRSS = 0.00 ,
            INTR_FND_GRSS_USD = 0.00 ,
            INTR_FND_NET = 0.00 ,
            INTR_FND_NET_USD = 0.00 ,
            LOB_TOT = 0.00 ,
            LOB_TOT_USD = 0.00 ,
            LOSS_EXP_PAID = 0.00 ,
            LOSS_EXP_PAID_USD = 0.00 ,
            LOSS_PAID = 0.00 ,
            LOSS_PAID_USD = 0.00 ,
            LOSS_PORT_IN = 0.00 ,
            LOSS_PORT_IN_USD = 0.00 ,
            LOSS_PORT_OUT = 0.00 ,
            LOSS_PORT_OUT_USD = 0.00 ,
            MATH_RESRV = 0.00 ,
            MATH_RESRV_USD = 0.00 ,
            NET_BAL_AMT_ORIG = 0.00 ,
            NET_BAL_AMT_USD = 0.00 ,
            NO_CLM_RBT = 0.00 ,
            NO_CLM_RBT_USD = 0.00 ,
            OS_LOSS = 0.00 ,
            OS_LOSS_USD = 0.00 ,
            OS_LOSS_EXP = 0.00 ,
            OS_LOSS_EXP_USD = 0.00 ,
            OTHR_EXPNS = CASE WHEN tt.transaction_type_group = 'MISCELLANEOUS' -- 'PRM', 'LR35', 'LR10', 'LR14', 'LR19', 'LR26', 'LR37', 'LR7','LR8', 'LR12', 'LR15', 'LR28','LR31', 'LR41', 'LR16'
                                   THEN -t.transaction_amount
                              ELSE 0
                         END ,
            OTHR_EXPNS_USD = CASE WHEN tt.transaction_type_group = 'MISCELLANEOUS' -- 'PRM', 'LR35', 'LR10', 'LR14', 'LR19', 'LR26', 'LR37', 'LR7','LR8', 'LR12', 'LR15', 'LR28','LR31', 'LR41', 'LR16'
                                       THEN -t.transaction_amount / t.exchange_rate
                                  ELSE 0
                             END ,
            OVR_COMM = 0.00 ,
            OVR_COMM_USD = 0.00 ,
            PREM_PORT_IN = 0.00 ,
            PREM_PORT_IN_USD = 0.00 ,
            PREM_PORT_OUT = 0.00 ,
            PREM_PORT_OUT_USD = 0.00 ,
            PREM_TAX = 0.00 ,
            PREM_TAX_USD = 0.00 ,
            PROFIT_COMM_PAID = 0.00 ,
            PROFIT_COMM_PAID_USD = 0.00 ,
            PROV_COMM = 0.00 ,
            PROV_COMM_USD = 0.00 ,
            RPRT_IBNR = 0.00 ,
            RPRT_IBNR_USD = 0.00 ,
            STLMT_BAL = 0.00 ,
            STLMT_BAL_USD = 0.00 ,
            SLDNG_SCL_COMM = 0.00 ,
            SLDNG_SCL_COMM_USD = 0.00 ,
            TAX_NON_REFUND = -CASE WHEN tt.transaction_type_group = 'TAX'
                                   THEN t.transaction_amount
                                   ELSE 0
                              END , -- 'LR35'
            TAX_NON_REFUND_USD = -CASE WHEN tt.transaction_type_group = 'TAX'
                                       THEN t.transaction_amount / t.exchange_rate
                                       ELSE 0
                                  END , -- 'LR35'
            TAX_REFUND = 0.00 ,
            TAX_REFUND_USD = 0.00 ,
            TIRS_ACCT_BRKRG = -CASE WHEN tt.transaction_type_group = 'BROKERAGE'
                                    THEN t.transaction_amount
                                    ELSE 0
                               END ,
            TIRS_ACCT_BRKRG_USD = -CASE WHEN tt.transaction_type_group = 'BROKERAGE'
                                        THEN t.transaction_amount / t.exchange_rate
                                        ELSE 0
                                   END ,
            COMM = -CASE WHEN tt.transaction_type_group = 'COMMISSION' -- 'LR12', 'LR15', 'LR16', 'LR28'
                              THEN t.transaction_amount
                         ELSE 0
                    END , -- assumed 'LR12','LR15', 'LR16','LR17', 'LR22','LR23', 'LR28' 
            COMM_USD = -CASE WHEN tt.transaction_type_group = 'COMMISSION' -- 'LR12', 'LR15', 'LR16', 'LR28'
                                  THEN t.transaction_amount / t.exchange_rate
                             ELSE 0
                        END , -- assumed 'LR12','LR15', 'LR16','LR17', 'LR22','LR23', 'LR28'
            TIRS_LAE = 0.00 ,
            TIRS_LAE_USD = 0.00 ,
            ULTMT_PREM = 0.00 ,
            ULTMT_PREM_USD = 0.00 ,
            UNERND_PREM = 0.00 ,
            UNERND_PREM_USD = 0.00 ,
            UNPD_AMT_ORIG = 0.00 ,
            UNPD_AMT_USD = 0.00 ,
            WRTN_PREM = CASE WHEN tt.transaction_type_group = 'PREMIUM' -- 'PRM'
                                  THEN t.transaction_amount
                             ELSE 0
                        END ,
            WRTN_PREM_USD = CASE WHEN tt.transaction_type_group = 'PREMIUM' -- 'PRM'
                                      THEN t.transaction_amount / t.exchange_rate
                                 ELSE 0
                            END ,
            ZRCH_CONTG_FND = 0.00 ,
            ZRCH_CONTG_FND_USD = 0.00 ,
            ZRCH_IBNR = 0.00 ,
            ZRCH_IBNR_USD = 0.00 ,
            SIGN_LN_PCT = ISNULL(signed_line_percentage,
                                 psd.estimated_signed_line_percentage) ,
            ACTL_SGN_LN_PCT = ISNULL(psd.actual_signed_line_percentage, 0.00) ,
            ACTL_SGN_ORDER_PCT = ISNULL(psd.signed_order_percentage, 0.00) ,
            NET_WRTN_PREM = 0.00 ,
            NET_WRTN_PREM_USD = 0.00 ,
            SECTION_STATUS = ss.section_status_name ,
            PREMIUM_TYPE = CASE WHEN psd.actual_signed_line_percentage IS NOT NULL
                                THEN 'S'
                                WHEN psd.actual_signed_line_percentage IS NULL
                                THEN 'E'
                                ELSE 'Unknown'
                           END ,
            REV_CD = CASE WHEN tt.external_group = 'Premiums' THEN 'PRM'
                          ELSE 'LR' + CAST(tt.external_key AS VARCHAR(3))
                     END ,
            LOB_NAME = 'Uncoded' ,
            PremiumFlag = 1 ,
            ProRataFlag = 0 ,
            MainChildFlag = NULL ,
            BYLINE_KEY_ORIGINAL = NULL ,
            BLENDED_EXCH_RATE = NULL ,
            RISK_LOC_CNTRY = '' ,
            EARNED_PREM_BLENDED_USD = NULL ,
            UNERND_PREM_BLENDED_USD = NULL ,
            WRTN_PREM_BLENDED_USD = NULL ,
            OTHR_EXPNS_BLENDED_USD = NULL ,
            TAX_NON_REFUND_BLENDED_USD = NULL ,
            TIRS_ACCT_BRKRG_BLENDED_USD = NULL ,
            COMM_BLENDED_USD = NULL ,
            DAC_ASST_BLENDED_USD = NULL ,
            UEPR_ORIG_VIEW = NULL ,
            DAC_ASST_ORIG_VIEW = NULL ,
            ACCT_PERIOD = NULL ,
            ACCT_RGTN_DAY = NULL ,
            ACCT_RGTN_DAY_NEW = NULL ,
            solvency_II_regulatory_key = NULL ,
            adjusted_tirs_acct_rgtn_day_oid = NULL
    FROM    INSIGHT.mapping.openbox_underwriting_transactions t
            LEFT JOIN INSIGHT.mapping.transaction_types tt ON t.transaction_type_mapping_key = tt.transaction_type_mapping_key
            LEFT JOIN INSIGHT.mapping.policies p ON t.policy_mapping_key = p.policy_mapping_key
            LEFT JOIN EDW_PREPROD.dbo.ATT_CONTRACT c ON p.policy_reference = c.contract_reference COLLATE database_default
                                                        AND c.END_DATE = '9999-12-31'
            LEFT JOIN INSIGHT.mapping.brokers b ON p.broker_mapping_key = b.broker_mapping_key
            LEFT JOIN EDW_PREPROD.dbo.ATT_PAYEE edw_p ON edw_p.PAYEE_CD = 'LR'
                                                         + CAST(b.external_key AS VARCHAR(100))
                                                         AND edw_p.end_date = '12/31/9999'
            LEFT JOIN INSIGHT.mapping.policy_section_details psd ON t.policy_section_detail_mapping_key = psd.policy_section_detail_mapping_key
            LEFT JOIN INSIGHT.mapping.policy_sections ps ON t.policy_section_mapping_key = ps.policy_section_mapping_key
            LEFT JOIN INSIGHT.mapping.section_statuses ss ON ps.section_status_mapping_key = ss.section_status_mapping_key
            LEFT JOIN EDW_PREPROD.dbo.map_time mt_afrom ON mt_afrom.DAY_CODE = RIGHT(CONVERT(VARCHAR, t.earnings_start_date, 101),
                                                              4) + 'M'
                                                           + LEFT(CONVERT(VARCHAR,  t.earnings_start_date, 101),
                                                              2) + 'D'
                                                           + SUBSTRING(CONVERT(VARCHAR,  t.earnings_start_date, 101),
                                                              4, 2)
            LEFT JOIN EDW_PREPROD.dbo.map_time mt_ato ON RIGHT(CONVERT(VARCHAR,  t.earnings_end_date, 101),
                                                              4) + 'M'
                                                         + LEFT(CONVERT(VARCHAR,t.earnings_end_date, 101),
                                                              2) + 'D'
                                                         + SUBSTRING(CONVERT(VARCHAR, t.earnings_end_date, 101),
                                                              4, 2) = mt_ato.DAY_CODE
            LEFT JOIN EDW_PREPROD.dbo.map_time mt_acct ON mt_acct.DAY_CODE = RIGHT(CONVERT(VARCHAR, ( ISNULL(t.start_datetime,
                                                              '1900-01-01') ), 101),
                                                              4) + 'M'
                                                          + LEFT(CONVERT(VARCHAR, ( ISNULL(t.start_datetime,
                                                              '1900-01-01') ), 101),
                                                              2) + 'D01'
            LEFT JOIN EDW_PREPROD.dbo.ATT_ACC_SEQ accseq ON CASE
                                                              WHEN tt.external_group = 'Premiums'
                                                              THEN '1'
                                                              ELSE '2'
                                                            END = accseq.acc_seq_cd
                                                            AND accseq.end_date = '12/31/9999'
            LEFT JOIN EDW_PREPROD.dbo.map_time mt_entry ON RIGHT(CONVERT(VARCHAR, t.start_datetime, 101),
                                                              4) + 'M'
                                                           + LEFT(CONVERT(VARCHAR, t.start_datetime, 101),
                                                              2) + 'D'
                                                           + SUBSTRING(CONVERT(VARCHAR, t.start_datetime, 101),
                                                              4, 2) = mt_entry.DAY_CODE
            LEFT JOIN edw_prEPROD.dbo.ATT_JRNL jnl ON '3' = jnl.jrnl_cd
                                                      AND jnl.end_date = '12/31/9999'
            LEFT JOIN INSIGHT.mapping.currencies cur ON t.currency_mapping_key = cur.currency_mapping_key
            LEFT JOIN EDW_PREPROD.dbo.ATT_TIRS_ORIG_CURR currency ON cur.currency_code = currency.TIRS_ORIG_CURR_CD COLLATE database_default
                                                              AND currency.end_date = '12/31/9999'
            LEFT JOIN EDW_PREPROD.dbo.map_time mt_rpt ON RIGHT(CONVERT(VARCHAR, etl.dbo.get_sql_date(t.transaction_day_key), 101),
                                                              4) + 'M'
                                                              + LEFT(CONVERT(VARCHAR, etl.dbo.get_sql_date(t.transaction_day_key), 101),
                                                              2) + 'D'
                                                              + SUBSTRING(CONVERT(VARCHAR, etl.dbo.get_sql_date(t.transaction_day_key), 101),
                                                              4, 2) = mt_rpt.DAY_CODE
            LEFT JOIN EDW_PREPROD.dbo.ATT_REV_CD rev ON CASE WHEN tt.external_group = 'Premiums'
                                                             THEN 'PRM'
                                                             ELSE 'LR'
                                                              + CAST(tt.external_key AS VARCHAR(3))
                                                        END = rev.rev_cd_cd
                                                        AND rev.end_date = '12/31/9999'
            LEFT JOIN EDW_PREPROD.dbo.map_time mt_txn ON RIGHT(CONVERT(VARCHAR, etl.dbo.get_sql_date(t.transaction_day_key), 101),
                                                              4) + 'M'
                                                              + LEFT(CONVERT(VARCHAR, etl.dbo.get_sql_date(t.transaction_day_key), 101),
                                                              2) + 'D'
                                                              + SUBSTRING(CONVERT(VARCHAR, etl.dbo.get_sql_date(t.transaction_day_key), 101),
                                                              4, 2) = mt_txn.DAY_CODE
            LEFT JOIN EDW_PREPROD.dbo.ATT_ORIGN_BRKR origbkr ON 'LR'
                                                              + CAST(b.external_key AS VARCHAR(100)) = origbkr.ORIGN_BRKR_CD
                                                              AND origbkr.end_date = '12/31/9999'
            LEFT JOIN EDW_PREPROD.dbo.ATT_TXN_BRCH tb ON 'LLY' = tb.txn_brch_cd
                                                         AND tb.end_date = '12/31/9999'
            LEFT JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_BROKER tb2 ON 'LR'
                                                              + CAST(b.external_key AS VARCHAR(100)) = tb2.transaction_broker_code
                                                              AND tb2.end_date = '12/31/9999'
            LEFT JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER tins ON 'AWAL' = tins.transaction_insurer_code
                                                              AND tins.end_date = '12/31/9999'
            LEFT JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS alloc ON '2' = alloc.alloc_cd
                                                              AND alloc.end_date = '12/31/9999'
            LEFT JOIN INSIGHT.mapping.departments d ON psd.department_mapping_key = d.department_mapping_key
            LEFT JOIN insight.dbo.accounting_periods ap ON t.accounting_period_key = ap.accounting_period_key
            LEFT JOIN EDW_PREPROD.dbo.map_time apm ON RIGHT(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                                                            4) + 'M'
                                                      + LEFT(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                                                             2) + 'D'
                                                      + SUBSTRING(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                                                              4, 2) = apm.DAY_CODE
    WHERE   1 = 1 
			AND p.external_key = 2192
            AND p.business_type_key = 1
            AND t.section_status_mapping_key NOT IN ( 15, 2, 5 )
            AND ps.section_status_mapping_key NOT IN ( 15, 2, 5 )
            AND t.accounting_period_key > 155
			AND t.insert_batch_key > 5
			--AND t.earnings_start_date <= (DATEADD(DAY,-1,CAST ('2013-12-01' AS DATE) ))--(SELECT accounting_period_end_date FROM insight.dbo.accounting_periods WHERE is_current_openbox_period = 1)
			AND t.earnings_start_date <= (SELECT accounting_period_end_date FROM insight.dbo.accounting_periods WHERE is_current_openbox_period = 1)
			AND t.is_original = 1 
			AND t.end_day_key IS NULL 






