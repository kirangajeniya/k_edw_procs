

CREATE VIEW [insight].[rs_direct_underwriting]
AS
    WITH    RS
              AS ( SELECT   DIRECT_MSTR_PLCY_OID = 'LSD'
                            + CAST(ISNULL(PS.external_original_section_key,
                                          ps.external_key) AS VARCHAR(10)) ,
                            CEDED_MSTR_PLCY_OID = '9033237' ,
                            ACCOUNTED_FROM_DAY__OID = mt_afrom.BE_ID ,
                            ACCOUNTED_TO_DAY__OID = mt_ato.BE_ID ,
                            ACCOUNTING_DAY__OID = mt_acct.BE_ID ,
                            ACCOUNTING_PERIOD_MONTH__ = apm.month_ , --mt_acct.month_ ,
                            ADJ_ACCT_PERIOD_MONTH__OI = apm.month_ , --mt_acct.month_ ,
                            ACC_SEQ_OID = accseq.BE_ID ,
                            ENTRY_DATE_DAY__OID = mt_entry.BE_ID ,
                            GROSS_RI_OID = '486622' ,
                            JRNL_OID = jnl.be_id ,
                            ORIG_ORIG_CURR_OID = currency.BE_ID ,
                            PART_OID = '7061534' ,
                            PAYEE_OID = edw_p.be_id ,
                            PREM_FLG_OID = CASE WHEN tt.external_group = 'Premiums'
                                                THEN '486793'
                                                ELSE '7061474'
                                           END ,
                            REPORTING_DAY__OID = mt_rpt.BE_ID ,
                            REV_CD_OID = rev.be_id ,
                            TRANSACTION_DATE_DAY__OID = mt_txn.BE_ID ,
                            TXN_TYPE_OID = '7061412' ,
                            ORIGN_BRKR_OID = ISNULL(origbkr.BE_ID, '7085269') ,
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
                            TRANSACTION_LOB_OID = elob.BE_ID ,
                            TRANSACTION_ASLOB_OID = '42668111' ,
                            PREALLOCATION_GROUP_OID = '27907336' ,
                            TRANSACTION_DATE = etl.dbo.get_sql_date(transaction_day_key) ,
                            TRANSACTION_REFERENCE = t.raw_underwriting_transaction_key ,
                            AUDIT_NBR = 'LL'
                            + CAST(( t.raw_underwriting_transaction_key
                                     + 1000000 ) AS VARCHAR(12)) ,
                            TOTAL_EARNINGS_DAYS = DATEDIFF("d",
                                                           p.inception_date,
                                                           ISNULL(p.dtCancel,
                                                              p.expiry_date)) ,
                            EARNINGS_START_DATE = p.inception_date ,
                            EARNINGS_END_DATE = ISNULL(p.dtCancel,
                                                       p.expiry_date) ,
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
                            MISC_EXP = CASE WHEN tt.transaction_type_group = 'MISCELLANEOUS' -- 'PRM', 'LR35', 'LR10', 'LR14', 'LR19', 'LR26', 'LR37', 'LR7','LR8', 'LR12', 'LR15', 'LR28','LR31', 'LR41', 'LR16'
                                                 THEN t.transaction_amount
                                            ELSE 0.00
                                       END ,
                            MISC_EXP_USD = CAST(CASE WHEN tt.transaction_type_group = 'MISCELLANEOUS' -- 'PRM', 'LR35', 'LR10', 'LR14', 'LR19', 'LR26', 'LR37', 'LR7','LR8', 'LR12', 'LR15', 'LR28','LR31', 'LR41', 'LR16'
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
                            ACQUISITION_COST_USD = CAST(CASE WHEN accseq.BE_ID = '264927'
                                                             THEN t.transaction_amount
                                                              / t.exchange_rate
                                                             ELSE 0.00
                                                        END AS MONEY) ,
                            AWAC_RI_OVERRIDE = 0.00 ,
                            AWAC_RI_OVERRIDE_USD = 0.00 ,
                            BROKERAGEUSD = CAST(CASE WHEN tt.transaction_type_group = 'BROKERAGE'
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
                            BROKERAGE = CASE WHEN tt.transaction_type_group = 'BROKERAGE'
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
                                                        '-9999') ,
                            TXN_PROD_DEPT_NM = COALESCE(d.department_name,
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
                            Time_AccountedFromDate = RIGHT(CONVERT(VARCHAR, p.inception_date, 101),
                                                           4) + 'M'
                            + LEFT(CONVERT(VARCHAR, p.inception_date, 101), 2)
                            + 'D'
                            + SUBSTRING(CONVERT(VARCHAR, p.inception_date, 101),
                                        4, 2) ,
                            t.insert_datetime ,
                            t.hash_value ,
                            t.insert_batch_key ,
                            t.modify_batch_key ,
                            t.is_original ,
                            t.is_reversal ,
                            BUSINESSTYPECODE = 'I'
						--SELECT * 
                   FROM     INSIGHT.mapping.openbox_underwriting_transactions t
                            LEFT JOIN INSIGHT.mapping.transaction_types tt ON t.transaction_type_mapping_key = tt.transaction_type_mapping_key
                            LEFT JOIN INSIGHT.mapping.policies p ON t.policy_mapping_key = p.policy_mapping_key
                            LEFT JOIN INSIGHT.mapping.brokers b ON p.broker_mapping_key = b.broker_mapping_key
                            LEFT JOIN EDW_PREPROD.dbo.ATT_PAYEE edw_p ON edw_p.PAYEE_CD = 'LR'
                                                              + CAST(b.external_key AS VARCHAR(100))
                                                              AND edw_p.END_DATE = '9999-12-31'
                            LEFT JOIN INSIGHT.mapping.policy_section_details psd ON t.policy_section_detail_mapping_key = psd.policy_section_detail_mapping_key
                            INNER JOIN INSIGHT.mapping.policy_sections ps ON t.policy_section_mapping_key = ps.policy_section_mapping_key
                            LEFT JOIN INSIGHT.mapping.assureds a ON p.assured_mapping_key = a.assured_mapping_key
                            LEFT JOIN INSIGHT.mapping.section_statuses ss ON ps.section_status_mapping_key = ss.section_status_mapping_key
                            LEFT JOIN INSIGHT.mapping.line_of_business lob ON psd.line_of_business_mapping_key = lob.line_of_business_mapping_key
                            LEFT JOIN EDW_PREPROD.dbo.map_time mt_afrom ON mt_afrom.DAY_CODE = RIGHT(CONVERT(VARCHAR, t.earnings_start_date, 101),
                                                              4) + 'M'
                                                              + LEFT(CONVERT(VARCHAR, t.earnings_start_date, 101),
                                                              2) + 'D'
                                                              + SUBSTRING(CONVERT(VARCHAR, t.earnings_start_date, 101),
                                                              4, 2)
                            LEFT JOIN EDW_PREPROD.dbo.map_time mt_ato ON RIGHT(CONVERT(VARCHAR, t.earnings_end_date, 101),
                                                              4) + 'M'
                                                              + LEFT(CONVERT(VARCHAR, t.earnings_end_date, 101),
                                                              2) + 'D'
                                                              + SUBSTRING(CONVERT(VARCHAR, t.earnings_end_date, 101),
                                                              4, 2) = mt_ato.DAY_CODE
                            LEFT JOIN EDW_PREPROD.dbo.map_time mt_acct ON mt_acct.DAY_CODE = RIGHT(CONVERT(VARCHAR, ( ISNULL(t.earnings_start_date,
                                                              '1900-01-01') ), 101),
                                                              4) + 'M'
                                                              + LEFT(CONVERT(VARCHAR, ( ISNULL(t.earnings_start_date,
                                                              '1900-01-01') ), 101),
                                                              2) + 'D01'
                            LEFT JOIN EDW_PREPROD.dbo.ATT_ACC_SEQ accseq ON CASE
                                                              WHEN tt.external_group = 'Premiums'
                                                              THEN '1'
                                                              ELSE '2'
                                                              END = accseq.acc_seq_cd
                                                              AND accseq.end_date = '12/31/9999'
                            LEFT JOIN EDW_PREPROD.dbo.map_time mt_entry ON RIGHT(CONVERT(VARCHAR, etl.dbo.get_sql_date(t.transaction_day_key), 101),
                                                              4) + 'M'
                                                              + LEFT(CONVERT(VARCHAR, etl.dbo.get_sql_date(t.transaction_day_key), 101),
                                                              2) + 'D'
                                                              + SUBSTRING(CONVERT(VARCHAR, etl.dbo.get_sql_date(t.transaction_day_key), 101),
                                                              4, 2) = mt_entry.DAY_CODE
                            LEFT JOIN edw_prEPROD.dbo.ATT_JRNL jnl ON '3' = jnl.jrnl_cd
                                                              AND jnl.end_date = '12/31/9999'
                            LEFT JOIN INSIGHT.mapping.currencies cur ON t.currency_mapping_key = cur.currency_mapping_key
                            LEFT JOIN EDW_PREPROD.dbo.ATT_ORIG_CURR currency ON cur.currency_code = currency.ORIG_CURR_CD COLLATE database_default
                                                              AND currency.end_date = '12/31/9999'
                            LEFT JOIN EDW_PREPROD.dbo.map_time mt_rpt ON RIGHT(CONVERT(VARCHAR, etl.dbo.get_sql_date(t.transaction_day_key), 101),
                                                              4) + 'M'
                                                              + LEFT(CONVERT(VARCHAR, etl.dbo.get_sql_date(t.transaction_day_key), 101),
                                                              2) + 'D'
                                                              + SUBSTRING(CONVERT(VARCHAR, etl.dbo.get_sql_date(t.transaction_day_key), 101),
                                                              4, 2) = mt_rpt.DAY_CODE
                            LEFT JOIN EDW_PREPROD.dbo.ATT_REV_CD rev ON CASE
                                                              WHEN tt.external_group = 'Premiums'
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
                            LEFT JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASSURED tass ON 'LR'
                                                              + CAST(a.external_key AS VARCHAR(100)) = tass.transaction_assured_code
                                                              AND tass.end_date = '12/31/9999'
                            LEFT JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS alloc ON '2' = alloc.alloc_cd
                                                              AND alloc.end_date = '12/31/9999'
                            LEFT JOIN INSIGHT.mapping.departments d ON psd.department_mapping_key = d.department_mapping_key
                            LEFT JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_LOB elob ON lob.line_of_business_code = elob.transaction_line_of_busin COLLATE database_default
                                                              AND elob.end_date = '12/31/9999'
                            LEFT JOIN insight.dbo.accounting_periods ap ON t.accounting_period_key = ap.accounting_period_key
                            LEFT JOIN EDW_PREPROD.dbo.map_time apm ON RIGHT(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                                                              4) + 'M'
                                                              + LEFT(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                                                              2) + 'D'
                                                              + SUBSTRING(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                                                              4, 2) = apm.DAY_CODE
                   WHERE    1 = 1
                            AND p.business_type_key = 2
                            AND t.section_status_mapping_key NOT IN ( 15, 2, 5 )
                            AND ps.section_status_mapping_key NOT IN ( 15, 2,
                                                              5 ) 
			   --AND ps.policy_section_reference = 'P03324A13AA'
                            AND t.earnings_start_date <= ( SELECT
                                                              accounting_period_end_date
                                                           FROM
                                                              insight.dbo.accounting_periods
                                                           WHERE
                                                              is_current_openbox_period = 1
                                                         )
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
            TXN_PRO
