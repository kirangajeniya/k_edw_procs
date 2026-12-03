CREATE VIEW [nreilly].[tds_direct_underwriting_genius_direct_delta] AS 
WITH a AS (
SELECT * FROM EDW_PREPROD..TDS_DIRECT_UNDERWRITING WHERE TRANSACTION_DATE > (SELECT data_datetime FROM nreilly.etl_controller WHERE process_name = 'nreilly.merge_rs_direct_underwriting_genius_direct')
 ) 
SELECT  s.DIRECT_MSTR_PLCY_OID AS DIRECT_MSTR_PLCY_OID ,
        s.CEDED_MSTR_PLCY_OID AS CEDED_MSTR_PLCY_OID ,
        s.ACCOUNTED_FROM_DAY__OID AS ACCOUNTED_FROM_DAY__OID ,
        s.ACCOUNTED_TO_DAY__OID AS ACCOUNTED_TO_DAY__OID ,
        s.ACCOUNTING_DAY__OID AS ACCOUNTING_DAY__OID ,
        s.ACCOUNTING_PERIOD_MONTH__ AS ACCOUNTING_PERIOD_MONTH__ ,
        s.ACC_SEQ_OID AS ACC_SEQ_OID ,
        s.ENTRY_DATE_DAY__OID AS ENTRY_DATE_DAY__OID ,
        s.GROSS_RI_OID AS GROSS_RI_OID ,
        s.JRNL_OID AS JRNL_OID ,
        s.ORIG_ORIG_CURR_OID AS ORIG_ORIG_CURR_OID ,
        s.PART_OID AS PART_OID ,
        s.PAYEE_OID AS PAYEE_OID ,
        s.PREM_FLG_OID AS PREM_FLG_OID ,
        s.REPORTING_DAY__OID AS REPORTING_DAY__OID ,
        s.REV_CD_OID AS REV_CD_OID ,
        s.TRANSACTION_DATE_DAY__OID AS TRANSACTION_DATE_DAY__OID ,
        s.TXN_TYPE_OID AS TXN_TYPE_OID ,
        s.ORIGN_BRKR_OID AS ORIGN_BRKR_OID ,
        s.CLM_SECT_OID AS CLM_SECT_OID ,
        s.TXN_BRCH_OID AS TXN_BRCH_OID ,
        s.TRANSACTION_ASSURED_OID AS TRANSACTION_ASSURED_OID ,
        s.TRANSACTION_BROKER_OID AS TRANSACTION_BROKER_OID ,
        s.TRANSACTION_INSURER_OID AS TRANSACTION_INSURER_OID ,
        s.NARRATIVE_OID AS NARRATIVE_OID ,
        s.ALLOC_STATUS_OID AS ALLOC_STATUS_OID ,
        s.SETTLEMENT_ORIG_CURR_OID AS SETTLEMENT_ORIG_CURR_OID ,
        s.TRANSACTION_LOB_OID AS TRANSACTION_LOB_OID ,
        s.TRANSACTION_ASLOB_OID AS TRANSACTION_ASLOB_OID ,
        s.PREALLOCATION_GROUP_OID AS PREALLOCATION_GROUP_OID ,
        s.ADJ_ACCT_PERIOD_MONTH__OI AS ADJ_ACCT_PERIOD_MONTH__OI ,
        s.TRANSACTION_DATE AS TRANSACTION_DATE ,
        s.TRANSACTION_REFERENCE AS TRANSACTION_REFERENCE ,
        s.AUDIT_NBR AS AUDIT_NBR ,
        s.TOTAL_EARNINGS_DAYS AS TOTAL_EARNINGS_DAYS ,
        s.EARNINGS_START_DATE AS EARNINGS_START_DATE ,
        s.EARNINGS_END_DATE AS EARNINGS_END_DATE ,
        s.STATSHEADERSEQ AS STATSHEADERSEQ ,
        s.StatsSecSeq AS StatsSecSeq ,
        s.StatsAmtSeq AS StatsAmtSeq ,
        s.StatsLedgerSeq AS StatsLedgerSeq ,
        s.StatsPostingSeq AS StatsPostingSeq ,
        s.TRANS_DESC AS TRANS_DESC ,
        s.TRANS_REF1 AS TRANS_REF1 ,
        s.TRANS_REF2 AS TRANS_REF2 ,
        s.SETTL_DUE_DT AS SETTL_DUE_DT ,
        s.TRANSACTIONICPFLAG AS TRANSACTIONICPFLAG ,
        s.TRANSACTIONICP AS TRANSACTIONICP ,
        SUM(s.MISC_EXP) AS MISC_EXP ,
        SUM(s.MISC_EXP_USD) AS MISC_EXP_USD ,
        SUM(s.DIRECT_TAX) AS DIRECT_TAX ,
        SUM(s.CLSD_AMT_ORIG) AS CLSD_AMT_ORIG ,
        SUM(s.WRITE_OFF_AMT_ORIG) AS WRITE_OFF_AMT_ORIG ,
        SUM(s.WRITEOFFAMTSETT) AS WRITEOFFAMTSETT ,
        SUM(s.WRITE_OFF_AMT_USD) AS WRITE_OFF_AMT_USD ,
        SUM(s.CLSD_AMT_USD) AS CLSD_AMT_USD ,
        SUM(s.SETTLE_EXC_DIFF_USD) AS SETTLE_EXC_DIFF_USD ,
        SUM(s.TOT_ALLOC_AMT_ORIG) AS TOT_ALLOC_AMT_ORIG ,
        SUM(s.TOT_ALLOC_AMT_USD) AS TOT_ALLOC_AMT_USD ,
        ISNULL(SUM(s.CLSD_AMT_ORIG), 0) - ISNULL(SUM(s.TOT_ALLOC_AMT_ORIG), 0)
        - ISNULL(SUM(s.WRITE_OFF_AMT_ORIG), 0) AS TOT_UNALLOCATED_ORIG_CALC ,
        ISNULL(SUM(s.CLSD_AMT_USD), 0) - ISNULL(SUM(s.TOT_ALLOC_AMT_USD), 0)
        - ISNULL(SUM(s.WRITE_OFF_AMT_USD), 0)
        - ISNULL(SUM(s.SETTLE_EXC_DIFF_USD), 0) AS TOT_UNALLOCATED_USD_CALC ,
        SUM(s.DIRECT_TAX_USD) AS DIRECT_TAX_USD ,
        SUM(s.CEDING_FUNDS_WH) AS CEDING_FUNDS_WH ,
        SUM(s.CEDING_FUNDS_WH_USD) AS CEDING_FUNDS_WH_USD ,
        SUM(s.CEDING_RNDNG_ERR) AS CEDING_RNDNG_ERR ,
        SUM(s.ACQUISITIONCOST) AS ACQUISITIONCOST ,
        SUM(s.ACQUISITION_COST_USD) AS ACQUISITION_COST_USD ,
        SUM(s.AWAC_RI_OVERRIDE) AS AWAC_RI_OVERRIDE ,
        SUM(s.AWAC_RI_OVERRIDE_USD) AS AWAC_RI_OVERRIDE_USD ,
        SUM(s.BROKERAGEUSD) AS BROKERAGEUSD ,
        SUM(s.CEDED_ACQUISITION_COST) AS CEDED_ACQUISITION_COST ,
        SUM(s.CEDED_ACQUISITION_COST_US) AS CEDED_ACQUISITION_COST_US ,
        SUM(s.CEDED_AWAC_RI_OVERRIDE) AS CEDED_AWAC_RI_OVERRIDE ,
        SUM(s.CEDED_AWAC_RI_OVERRRIDE_U) AS CEDED_AWAC_RI_OVERRRIDE_U ,
        SUM(s.CEDED_BROKERAGE) AS CEDED_BROKERAGE ,
        SUM(s.CEDED_BROKERAGE_USD) AS CEDED_BROKERAGE_USD ,
        SUM(s.CEDED_COMMISSION) AS CEDED_COMMISSION ,
        SUM(s.CEDED_COMMISSION_USD) AS CEDED_COMMISSION_USD ,
        SUM(s.AUTH_CLM_PD) AS AUTH_CLM_PD ,
        SUM(s.AUTH_CLM_PD_RI) AS AUTH_CLM_PD_RI ,
        SUM(s.AUTH_CLM_PD_RIUSD) AS AUTH_CLM_PD_RIUSD ,
        SUM(s.AUTH_CLM_PD_USD) AS AUTH_CLM_PD_USD ,
        SUM(s.CEDING_COMMISSION) AS CEDING_COMMISSION ,
        SUM(s.CEDING_COMMISSION_USD) AS CEDING_COMMISSION_USD ,
        SUM(s.CEDED_INSURANCE_TAX) AS CEDED_INSURANCE_TAX ,
        SUM(s.CEDED_INSURANCE_TAX__USD_) AS CEDED_INSURANCE_TAX__USD_ ,
        SUM(s.PREMIUM_TAX) AS PREMIUM_TAX ,
        SUM(s.PREMIUM_TAX_USD) AS PREMIUM_TAX_USD ,
        SUM(s.RNDNG_ERR) AS RNDNG_ERR ,
        SUM(s.RNDNG_ERR_USD) AS RNDNG_ERR_USD ,
        SUM(s.CEDED_FEE_INCOME) AS CEDED_FEE_INCOME ,
        SUM(s.CEDED_FEE_INCOME_USD) AS CEDED_FEE_INCOME_USD ,
        SUM(s.CEDED_FET_DED) AS CEDED_FET_DED ,
        SUM(s.CEDED_FET_DED_USD) AS CEDED_FET_DED_USD ,
        SUM(s.CEDED_MISC_EXP) AS CEDED_MISC_EXP ,
        SUM(s.CEDED_MISC_EXP_USD) AS CEDED_MISC_EXP_USD ,
        SUM(s.CEDED_PREM_TAX_AS_DED) AS CEDED_PREM_TAX_AS_DED ,
        SUM(s.CEDED_PREM_TAX_DED_USD) AS CEDED_PREM_TAX_DED_USD ,
        SUM(s.TOT_UNALLOCATED_ORIG) AS TOT_UNALLOCATED_ORIG ,
        SUM(s.TOT_UNALLOCATED_USD) AS TOT_UNALLOCATED_USD ,
        SUM(s.BROKERAGE) AS BROKERAGE ,
        SUM(s.CEDING_RNDNG_ERR_USD) AS CEDING_RNDNG_ERR_USD ,
        SUM(s.CEDEDPREMIUM) AS CEDEDPREMIUM ,
        SUM(s.CEDEDPREMIUMUSD) AS CEDEDPREMIUMUSD ,
        SUM(s.COMMISION) AS COMMISION ,
        SUM(s.COMMISSIONUSD) AS COMMISSIONUSD ,
        SUM(s.FINANCIALS_EXCHANGE_RATE) AS FINANCIALS_EXCHANGE_RATE ,
        SUM(s.INSURANCE_PREMIUM_TAX) AS INSURANCE_PREMIUM_TAX ,
        SUM(s.INSURANCE_PREMIUM_TAX_USD) AS INSURANCE_PREMIUM_TAX_USD ,
        SUM(s.INSURANCE_TAX) AS INSURANCE_TAX ,
        SUM(s.INS_TX_ADD_ORIG) AS INS_TX_ADD_ORIG ,
        SUM(s.INS_TX_ADD_USD) AS INS_TX_ADD_USD ,
        SUM(s.INS_TX_DED_ORIG) AS INS_TX_DED_ORIG ,
        SUM(s.INS_TX_DED_USD) AS INS_TX_DED_USD ,
        SUM(s.INSURANCE_TAX_USD) AS INSURANCE_TAX_USD ,
        SUM(s.LAE) AS LAE ,
        SUM(s.LAE_USD) AS LAE_USD ,
        SUM(s.NETPREMIUM) AS NETPREMIUM ,
        SUM(s.NETPREMIUMUSD) AS NETPREMIUMUSD ,
        SUM(s.PREMIUM) AS PREMIUM ,
        SUM(s.PREMIUMUSD) AS PREMIUMUSD ,
        SUM(s.SHARE_OF_WHOLE_PCT) AS SHARE_OF_WHOLE_PCT ,
        SUM(s.TRANSACTION_AMOUNT) AS TRANSACTION_AMOUNT ,
        SUM(s.TRANSACTION_AMOUNT__USD_) AS TRANSACTION_AMOUNT__USD_ ,
        SUM(s.CEDED_TAX_USD) AS CEDED_TAX_USD ,
        SUM(s.CEDED_INS_TAX_ADD_ORIG) AS CEDED_INS_TAX_ADD_ORIG ,
        SUM(s.CEDED_INS_TAX_ADD_USD) AS CEDED_INS_TAX_ADD_USD ,
        SUM(s.CEDED_INS_TAX_DEDUCT_ORIG) AS CEDED_INS_TAX_DEDUCT_ORIG ,
        SUM(s.CEDED_INS_TAX_DEDUCT_USD) AS CEDED_INS_TAX_DEDUCT_USD ,
        SUM(s.CEDED_TAX) AS CEDED_TAX ,
        SUM(s.FEE_INCOME) AS FEE_INCOME ,
        SUM(s.FEE_INCOME_USD) AS FEE_INCOME_USD ,
        SUM(s.FET_DEDUTION) AS FET_DEDUTION ,
        SUM(s.CEDEDNETPREMIUM) AS CEDEDNETPREMIUM ,
        SUM(s.CEDEDNETPREMIUMUSD) AS CEDEDNETPREMIUMUSD ,
        SUM(s.FET_DEDUTION_USD) AS FET_DEDUTION_USD ,
        SUM(s.FUNDS_WH) AS FUNDS_WH ,
        SUM(s.FUNDS_WH_USD) AS FUNDS_WH_USD ,
        SUM(s.CEDED_LAE) AS CEDED_LAE ,
        SUM(s.CEDED_LAE_USD) AS CEDED_LAE_USD ,
        SUM(s.CEDED_PREMIUM_PERCENTAGE) AS CEDED_PREMIUM_PERCENTAGE
FROM    ( SELECT    ISNULL(CASE K1.MSTR_PLCY_3
                             WHEN '$NOOID' THEN NULL
                             ELSE K1.MSTR_PLCY_3
                           END, ISNULL(CASE K1.MSTR_PLCY_2
                                         WHEN '$NOOID' THEN NULL
                                         ELSE K1.MSTR_PLCY_2
                                       END, ISNULL(CASE K1.MSTR_PLCY_1
                                                     WHEN '$NOOID' THEN NULL
                                                     ELSE K1.MSTR_PLCY_1
                                                   END, K1.MSTR_PLCY))) AS DIRECT_MSTR_PLCY_OID ,
                    ISNULL(CASE K2.MSTR_PLCY_3
                             WHEN '$NOOID' THEN NULL
                             ELSE K2.MSTR_PLCY_3
                           END, ISNULL(CASE K2.MSTR_PLCY_2
                                         WHEN '$NOOID' THEN NULL
                                         ELSE K2.MSTR_PLCY_2
                                       END, ISNULL(CASE K2.MSTR_PLCY_1
                                                     WHEN '$NOOID' THEN NULL
                                                     ELSE K2.MSTR_PLCY_1
                                                   END, K2.MSTR_PLCY))) AS CEDED_MSTR_PLCY_OID ,
                    K0.ACCOUNTED_FROM_DAY AS ACCOUNTED_FROM_DAY__OID ,
                    K0.ACCOUNTED_TO_DAY AS ACCOUNTED_TO_DAY__OID ,
                    K0.ACCOUNTING_DAY AS ACCOUNTING_DAY__OID ,
                    K0.ACCOUNTING_PERIOD_MONTH AS ACCOUNTING_PERIOD_MONTH__ ,
                    K0.ACCUMULATION_SEQUENCE AS ACC_SEQ_OID ,
                    K0.ENTRY_DATE_DAY AS ENTRY_DATE_DAY__OID ,
                    K0.GROSS_RI AS GROSS_RI_OID ,
                    K0.JOURNAL_TYPE AS JRNL_OID ,
                    K0.ORIG_ORIGINAL_CURRENCY AS ORIG_ORIG_CURR_OID ,
                    K0.PARTICIPANT AS PART_OID ,
                    K0.PAYEE AS PAYEE_OID ,
                    K0.PREMIUM_FLAG AS PREM_FLG_OID ,
                    K0.REPORTING_DAY AS REPORTING_DAY__OID ,
                    K0.REVENUE_CODE AS REV_CD_OID ,
                    K0.TRANSACTION_DATE_DAY AS TRANSACTION_DATE_DAY__OID ,
                    K0.TRANSACTION_TYPE AS TXN_TYPE_OID ,
                    K0.ORIGINAL_BROKER AS ORIGN_BRKR_OID ,
                    K0.CLAIM_SECTION AS CLM_SECT_OID ,
                    K0.TRANSACTION_BRANCH AS TXN_BRCH_OID ,
                    K0.TRANSACTION_ASSURED AS TRANSACTION_ASSURED_OID ,
                    K0.TRANSACTION_BROKER AS TRANSACTION_BROKER_OID ,
                    K0.TRANSACTION_INSURER AS TRANSACTION_INSURER_OID ,
                    K0.NARRATIVE AS NARRATIVE_OID ,
                    K0.ALLOCATION_STATUS AS ALLOC_STATUS_OID ,
                    K0.WOFF_SETTL_CURR AS SETTLEMENT_ORIG_CURR_OID ,
                    K0.TRANSACTION_LOB AS TRANSACTION_LOB_OID ,
                    K0.TRANSACTION_ASLOB AS TRANSACTION_ASLOB_OID ,
                    K0.PREALLOCATION_GROUP AS PREALLOCATION_GROUP_OID ,
                    K0.ADJ_ACCT_PERIOD_MONTH AS ADJ_ACCT_PERIOD_MONTH__OI ,
                    K0.TRANSACTION_DATE AS TRANSACTION_DATE ,
                    K0.TRANSACTION_REF AS TRANSACTION_REFERENCE ,
                    K0.AUDIT_NBR AS AUDIT_NBR ,
                    K0.TOTAL_EARNINGS_DAYS AS TOTAL_EARNINGS_DAYS ,
                    K0.EARNINGS_START_DATE AS EARNINGS_START_DATE ,
                    K0.EARNINGS_END_DATE AS EARNINGS_END_DATE ,
                    K0.STATSHEADERSEQ AS STATSHEADERSEQ ,
                    K0.StatsSecSeq AS StatsSecSeq ,
                    K0.StatsAmtSeq AS StatsAmtSeq ,
                    K0.StatsLedgerSeq AS StatsLedgerSeq ,
                    K0.StatsPostingSeq AS StatsPostingSeq ,
                    K0.TRANS_DESC AS TRANS_DESC ,
                    K0.TRANS_REF1 AS TRANS_REF1 ,
                    K0.TRANS_REF2 AS TRANS_REF2 ,
                    K0.SETTL_DUE_DT AS SETTL_DUE_DT ,
                    K0.TRANSACTIONICPFLAG AS TRANSACTIONICPFLAG ,
                    K0.TRANSACTIONICP AS TRANSACTIONICP ,
                    SUM(CASE WHEN CASE WHEN CASE WHEN K0.REVENUE_CODE = '7065134'
                                                 THEN 1
                                                 ELSE 0
                                            END = 1
                                       THEN CASE WHEN CASE WHEN K0.GROSS_RI = '486622'
                                                           THEN 1
                                                           ELSE 0
                                                      END = 1 THEN 1
                                            END
                                  END = 1 THEN K0.TRANSACTION_AMOUNT
                             ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
                                       THEN NULL
                                       ELSE 0
                                  END
                        END) AS MISC_EXP ,
                    SUM(CASE WHEN CASE WHEN CASE WHEN K0.REVENUE_CODE = '7065134'
                                                 THEN 1
                                                 ELSE 0
                                            END = 1
                                       THEN CASE WHEN CASE WHEN K0.GROSS_RI = '486622'
                                                           THEN 1
                                                           ELSE 0
                                                      END = 1 THEN 1
                                            END
                                  END = 1 THEN K0.TRANSACTION_AMOUNT__USD_
                             ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
                                       THEN NULL
                                       ELSE 0
                                  END
                        END) AS MISC_EXP_USD ,
                    SUM(CASE WHEN CASE WHEN CASE WHEN K0.REVENUE_CODE = '613606'
                                                 THEN 1
                                                 ELSE 0
                                            END = 1
                                       THEN CASE WHEN CASE WHEN K0.GROSS_RI = '486622'
                                                           THEN 1
                                                           ELSE 0
                                                      END = 1 THEN 1
                                            END
                                  END = 1 THEN K0.TRANSACTION_AMOUNT
                             ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
                                       THEN NULL
                                       ELSE 0
                                  END
                        END) AS DIRECT_TAX ,
                    SUM(K0.CLOSED_AMT_ORIG) AS CLSD_AMT_ORIG ,
                    SUM(K0.WRITEOFF_AMT_ORIG) AS WRITE_OFF_AMT_ORIG ,
                    SUM(K0.WRITEOFF_AMT_SETT) AS WRITEOFFAMTSETT ,
                    SUM(K0.WRITEOFF_AMT_USD) AS WRITE_OFF_AMT_USD ,
                    SUM(K0.CLOSED_AMT_USD) AS CLSD_AMT_USD ,
                    SUM(K0.SETTLE_EXC_DIFF_USD) AS SETTLE_EXC_DIFF_USD ,
                    SUM(K0.TOT_ALLOC_AMT_ORIG) AS TOT_ALLOC_AMT_ORIG ,
                    SUM(K0.TOT_ALLOC_AMT_USD) AS TOT_ALLOC_AMT_USD ,
                    SUM(CASE WHEN CASE WHEN CASE WHEN K0.REVENUE_CODE = '613606'
                                                 THEN 1
                                                 ELSE 0
                                            END = 1
                                       THEN CASE WHEN CASE WHEN K0.GROSS_RI = '486622'
                                                           THEN 1
                                                           ELSE 0
                                                      END = 1 THEN 1
                                            END
                                  END = 1 THEN K0.TRANSACTION_AMOUNT__USD_
                             ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
                                       THEN NULL
                                       ELSE 0
                                  END
                        END) AS DIRECT_TAX_USD ,
                    SUM(CASE WHEN CASE WHEN CASE WHEN K0.REVENUE_CODE = '7065129'
                                                 THEN 1
                                                 ELSE 0
                                            END = 1
                                       THEN CASE WHEN CASE WHEN K0.GROSS_RI = '486618'
                                                           THEN 1
                                                           ELSE 0
                                                      END = 1 THEN 1
                                            END
                                  END = 1 THEN K0.TRANSACTION_AMOUNT
                             ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
                                       THEN NULL
                                       ELSE 0
                                  END
                        END) AS CEDING_FUNDS_WH ,
                    SUM(CASE WHEN CASE WHEN CASE WHEN K0.REVENUE_CODE = '7065129'
                                                 THEN 1
                                                 ELSE 0
                                            END = 1
                                       THEN CASE WHEN CASE WHEN K0.GROSS_RI = '486618'
                                                           THEN 1
                                                           ELSE 0
                                                      END = 1 THEN 1
                                            END
                                  END = 1 THEN K0.TRANSACTION_AMOUNT__USD_
                             ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
                                       THEN NULL
                                       ELSE 0
                                  END
                        END) AS CEDING_FUNDS_WH_USD ,
                    SUM(CASE WHEN CASE WHEN CASE WHEN K0.REVENUE_CODE = '7065144'
                                                 THEN 1
                                                 ELSE 0
                                            END = 1
                                       THEN CASE WHEN CASE WHEN K0.GROSS_RI = '486618'
                                                           THEN 1
                                                           ELSE 0
                                                      END = 1 THEN 1
                                            END
                                  END = 1 THEN K0.TRANSACTION_AMOUNT
                             ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
                                       THEN NULL
                                       ELSE 0
                                  END
                        END) AS CEDING_RNDNG_ERR ,
                    SUM(CASE WHEN CASE WHEN CASE WHEN K0.ACCUMULATION_SEQUENCE = '264927'
                                                 THEN 1
                                                 ELSE 0
                                            END = 1
                                       THEN CASE WHEN CASE WHEN K0.GROSS_RI = '486622'
                                                           THEN 1
                                                           ELSE 0
                                                      END = 1
                                                 THEN CASE WHEN CASE
                                                              WHEN K0.REVENUE_CODE != '7065134'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                      END
                                            END
                                  END = 1 THEN K0.TRANSACTION_AMOUNT
                             ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
                                       THEN NULL
                                       ELSE 0
                                  END
                        END) AS ACQUISITIONCOST ,
                    SUM(CASE WHEN CASE WHEN CASE WHEN K0.ACCUMULATION_SEQUENCE = '264927'
                                                 THEN 1
                                                 ELSE 0
                                            END = 1
                                       THEN CASE WHEN CASE WHEN K0.GROSS_RI = '486622'
                                                           THEN 1
                                                           ELSE 0
                                                      END = 1
                                                 THEN CASE WHEN CASE
                                                              WHEN K0.REVENUE_CODE != '7065134'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                      END
                                            END
                                  END = 1 THEN K0.TRANSACTION_AMOUNT__USD_
                             ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
                                       THEN NULL
                                       ELSE 0
                                  END
                        END) AS ACQUISITION_COST_USD ,
                    SUM(CASE WHEN CASE WHEN CASE WHEN K0.REVENUE_CODE = '613551'
                                                 THEN 1
                                                 ELSE 0
                                            END = 1
                                       THEN CASE WHEN CASE WHEN K0.GROSS_RI = '486622'
                                                           THEN 1
                                                           ELSE 0
                                                      END = 1 THEN 1
                                            END
                                  END = 1 THEN K0.TRANSACTION_AMOUNT
                             ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
                                       THEN NULL
                                       ELSE 0
                                  END
                        END) AS AWAC_RI_OVERRIDE ,
                    SUM(CASE WHEN CASE WHEN CASE WHEN K0.REVENUE_CODE = '613551'
                                                 THEN 1
                                                 ELSE 0
                                            END = 1
                                       THEN CASE WHEN CASE WHEN K0.GROSS_RI = '486622'
                                                           THEN 1
                                                           ELSE 0
                                                      END = 1 THEN 1
                                            END
                                  END = 1 THEN K0.TRANSACTION_AMOUNT__USD_
                             ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
                                       THEN NULL
                                       ELSE 0
                                  END
                        END) AS AWAC_RI_OVERRIDE_USD ,
                    SUM(CASE WHEN CASE WHEN CASE WHEN K0.REVENUE_CODE = '613181'
                                                 THEN 1
                                                 ELSE 0
                                            END = 1
                                       THEN CASE WHEN CASE WHEN K0.GROSS_RI = '486622'
                                                           THEN 1
                                                           ELSE 0
                                                      END = 1 THEN 1
                                            END
                                  END = 1 THEN K0.TRANSACTION_AMOUNT__USD_
                             ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
                                       THEN NULL
                                       ELSE 0
                                  END
                        END) AS BROKERAGEUSD ,
                    SUM(CASE WHEN CASE WHEN CASE WHEN K0.ACCUMULATION_SEQUENCE = '264927'
                                                 THEN 1
                                                 ELSE 0
                                            END = 1
                                       THEN CASE WHEN CASE WHEN K0.GROSS_RI = '486618'
                                                           THEN 1
                                                           ELSE 0
                                                      END = 1
                                                 THEN CASE WHEN CASE
                                                              WHEN K0.REVENUE_CODE != '7065134'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                      END
                                            END
                                  END = 1 THEN K0.TRANSACTION_AMOUNT
                             ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
                                       THEN NULL
                                       ELSE 0
                                  END
                        END) AS CEDED_ACQUISITION_COST ,
                    SUM(CASE WHEN CASE WHEN CASE WHEN K0.ACCUMULATION_SEQUENCE = '264927'
                                                 THEN 1
                                                 ELSE 0
                                            END = 1
                                       THEN CASE WHEN CASE WHEN K0.GROSS_RI = '486618'
                                                           THEN 1
                                                           ELSE 0
                                                      END = 1
                                                 THEN CASE WHEN CASE
                                                              WHEN K0.REVENUE_CODE != '7065134'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                      END
                                            END
                                  END = 1 THEN K0.TRANSACTION_AMOUNT__USD_
                             ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
                                       THEN NULL
                                       ELSE 0
                                  END
                        END) AS CEDED_ACQUISITION_COST_US ,
                    SUM(CASE WHEN CASE WHEN CASE WHEN K0.REVENUE_CODE = '613551'
                                                 THEN 1
                                                 ELSE 0
                                            END = 1
                                       THEN CASE WHEN CASE WHEN K0.GROSS_RI = '486618'
                                                           THEN 1
                                                           ELSE 0
                                                      END = 1 THEN 1
                                            END
                                  END = 1 THEN K0.TRANSACTION_AMOUNT
                             ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
                                       THEN NULL
                                       ELSE 0
                                  END
                        END) AS CEDED_AWAC_RI_OVERRIDE ,
                    SUM(CASE WHEN CASE WHEN CASE WHEN K0.REVENUE_CODE = '613551'
                                                 THEN 1
                                                 ELSE 0
                                            END = 1
                                       THEN CASE WHEN CASE WHEN K0.GROSS_RI = '486618'
                                                           THEN 1
                                                           ELSE 0
                                                      END = 1 THEN 1
                                            END
                                  END = 1 THEN K0.TRANSACTION_AMOUNT__USD_
                             ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
                                       THEN NULL
                                       ELSE 0
                                  END
                        END) AS CEDED_AWAC_RI_OVERRRIDE_U ,
                    SUM(CASE WHEN CASE WHEN CASE WHEN K0.REVENUE_CODE = '613181'
                                                 THEN 1
                                                 ELSE 0
                                            END = 1
                                       THEN CASE WHEN CASE WHEN K0.GROSS_RI = '486618'
                                                           THEN 1
                                                           ELSE 0
                                                      END = 1 THEN 1
                                            END
                                  END = 1 THEN K0.TRANSACTION_AMOUNT
                             ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
                                       THEN NULL
                                       ELSE 0
                                  END
                        END) AS CEDED_BROKERAGE ,
                    SUM(CASE WHEN CASE WHEN CASE WHEN K0.REVENUE_CODE = '613181'
                                                 THEN 1
                                                 ELSE 0
                                            END = 1
                                       THEN CASE WHEN CASE WHEN K0.GROSS_RI = '486618'
                                                           THEN 1
                                                           ELSE 0
                                                      END = 1 THEN 1
                                            END
                                  END = 1 THEN K0.TRANSACTION_AMOUNT__USD_
                             ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
                                       THEN NULL
                                       ELSE 0
                                  END
                        END) AS CEDED_BROKERAGE_USD ,
                    SUM(CASE WHEN CASE WHEN CASE WHEN K0.REVENUE_CODE = '613366'
                                                 THEN 1
                                                 ELSE 0
                                            END = 1
                                       THEN CASE WHEN CASE WHEN K0.GROSS_RI = '486618'
                                                           THEN 1
                                                           ELSE 0
                                                      END = 1 THEN 1
                                            END
                                  END = 1 THEN K0.TRANSACTION_AMOUNT
                             ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
                                       THEN NULL
                                       ELSE 0
                                  END
                        END) AS CEDED_COMMISSION ,
                    SUM(CASE WHEN CASE WHEN CASE WHEN K0.REVENUE_CODE = '613366'
                                                 THEN 1
                                                 ELSE 0
                                            END = 1
                                       THEN CASE WHEN CASE WHEN K0.GROSS_RI = '486618'
                                                           THEN 1
                                                           ELSE 0
                                                      END = 1 THEN 1
         
