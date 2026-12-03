CREATE VIEW [nreilly].[tds_direct_underwriting_openbox_ceded_delta]
AS
    SELECT  DIRECT_MSTR_PLCY_OID = DIRECT_MASTER_POLICY ,
            CEDED_MSTR_PLCY_OID = CEDED_MASTER_POLICY ,
            ACCOUNTED_FROM_DAY__OID = ACCOUNTED_FROM_DAY ,
            ACCOUNTED_TO_DAY__OID = ACCOUNTED_TO_DAY ,
            ACCOUNTING_DAY__OID = ACCOUNTING_DAY ,
            ACCOUNTING_PERIOD_MONTH__ = ACCOUNTING_PERIOD_MONTH ,
            ACC_SEQ_OID = ACCUMULATION_SEQUENCE ,
            ENTRY_DATE_DAY__OID = ENTRY_DATE_DAY ,
            GROSS_RI_OID = GROSS_RI ,
            JRNL_OID = JOURNAL_TYPE ,
            ORIG_ORIG_CURR_OID = ORIG_ORIGINAL_CURRENCY ,
            PART_OID = PARTICIPANT ,
            PAYEE_OID = PAYEE ,
            PREM_FLG_OID = PREMIUM_FLAG ,
            REPORTING_DAY__OID = REPORTING_DAY ,
            REV_CD_OID = REVENUE_CODE ,
            TRANSACTION_DATE_DAY__OID = TRANSACTION_DATE_DAY ,
            TXN_TYPE_OID = TRANSACTION_TYPE ,
            ORIGN_BRKR_OID = ORIGINAL_BROKER ,
            CLM_SECT_OID = CLAIM_SECTION ,
            TXN_BRCH_OID = TRANSACTION_BRANCH ,
            TRANSACTION_ASSURED_OID = TRANSACTION_ASSURED ,
            TRANSACTION_BROKER_OID = TRANSACTION_BROKER ,
            TRANSACTION_INSURER_OID = TRANSACTION_INSURER ,
            NARRATIVE_OID = NARRATIVE ,
            ALLOC_STATUS_OID = ALLOCATION_STATUS ,
            SETTLEMENT_ORIG_CURR_OID = WOFF_SETTL_CURR ,
            TRANSACTION_LOB_OID = TRANSACTION_LOB ,
            TRANSACTION_ASLOB_OID = TRANSACTION_ASLOB ,
            PREALLOCATION_GROUP_OID = PREALLOCATION_GROUP ,
            ADJ_ACCT_PERIOD_MONTH__OI = ADJ_ACCT_PERIOD_MONTH ,
            TRANSACTION_DATE = TRANSACTION_DATE ,
            TRANSACTION_REFERENCE = TRANSACTION_REF ,
            AUDIT_NBR = AUDIT_NBR ,
            TOTAL_EARNINGS_DAYS = TOTAL_EARNINGS_DAYS ,
            EARNINGS_START_DATE = EARNINGS_START_DATE ,
            EARNINGS_END_DATE = EARNINGS_END_DATE ,
            STATSHEADERSEQ = STATSHEADERSEQ ,
            StatsSecSeq = StatsSecSeq ,
            StatsAmtSeq = StatsAmtSeq ,
            StatsLedgerSeq = StatsLedgerSeq ,
            StatsPostingSeq = StatsPostingSeq ,
            TRANS_DESC = TRANS_DESC ,
            TRANS_REF1 = TRANS_REF1 ,
            TRANS_REF2 = TRANS_REF2 ,
            SETTL_DUE_DT = SETTL_DUE_DT ,
            TRANSACTIONICPFLAG = TRANSACTIONICPFLAG ,
            TRANSACTIONICP = TRANSACTIONICP ,
            MISC_EXP = 0 ,
            MISC_EXP_USD = 0 ,
            DIRECT_TAX = 0 ,
            CLSD_AMT_ORIG = 0 ,
            WRITE_OFF_AMT_ORIG = 0 ,
            WRITEOFFAMTSETT = 0 ,
            WRITE_OFF_AMT_USD = 0 ,
            CLSD_AMT_USD = 0 ,
            SETTLE_EXC_DIFF_USD = 0 ,
            TOT_ALLOC_AMT_ORIG = 0 ,
            TOT_ALLOC_AMT_USD = 0 ,
            TOT_UNALLOCATED_ORIG_CALC = 0 ,
            TOT_UNALLOCATED_USD_CALC = 0 ,
            DIRECT_TAX_USD = 0 ,
            CEDING_FUNDS_WH = 0 ,
            CEDING_FUNDS_WH_USD = 0 ,
            CEDING_RNDNG_ERR = 0 ,
            ACQUISITIONCOST = 0 , -- comm  
            ACQUISITION_COST_USD = 0 ,
            AWAC_RI_OVERRIDE = 0 ,
            AWAC_RI_OVERRIDE_USD = 0 ,
            BROKERAGEUSD = 0 ,
            CEDED_ACQUISITION_COST = CASE WHEN ACCUMULATION_SEQUENCE = '264927'
                                          THEN ( -1 ) * TRANSACTION_AMOUNT
                                          ELSE 0
                                     END ,
            CEDED_ACQUISITION_COST_US = CASE WHEN ACCUMULATION_SEQUENCE = '264927'
                                             THEN ( -1 )
                                                  * TRANSACTION_AMOUNT__USD_
                                             ELSE 0
                                        END ,
            CEDED_AWAC_RI_OVERRIDE = 0 ,
            CEDED_AWAC_RI_OVERRRIDE_U = 0 ,
            CEDED_BROKERAGE = CASE WHEN REVENUE_CODE_CD IN ( 'LR7', 'LR8',
                                                             'LR10', 'LR14',
                                                             'LR19', 'LR26',
                                                             'LR37' )
                                   THEN ( -1 ) * TRANSACTION_AMOUNT
                                   ELSE 0
                              END ,--Brokerage,  
            CEDED_BROKERAGE_USD = CASE WHEN REVENUE_CODE_CD IN ( 'LR7', 'LR8',
                                                              'LR10', 'LR14',
                                                              'LR19', 'LR26',
                                                              'LR37' )
                                       THEN ( -1 ) * TRANSACTION_AMOUNT__USD_
                                       ELSE 0
                                  END ,--Brokerage,  
            CEDED_COMMISSION = CASE WHEN REVENUE_CODE_CD IN ( 'LR12', 'LR15',
                                                              'LR16', 'LR17',
                                                              'LR22', 'LR23',
                                                              'LR28' )
                                    THEN ( -1 ) * TRANSACTION_AMOUNT
                                    ELSE 0
                               END ,
            CEDED_COMMISSION_USD = CASE WHEN REVENUE_CODE_CD IN ( 'LR12',
                                                              'LR15', 'LR16',
                                                              'LR17', 'LR22',
                                                              'LR23', 'LR28' )
                                        THEN ( -1 ) * TRANSACTION_AMOUNT__USD_
                                        ELSE 0
                                   END ,
            AUTH_CLM_PD = 0 ,
            AUTH_CLM_PD_RI = 0 ,
            AUTH_CLM_PD_RIUSD = 0 ,
            AUTH_CLM_PD_USD = 0 ,
            CEDING_COMMISSION = CASE WHEN REVENUE_CODE_CD IN ( 'CED' )
                                     THEN ( -1 ) * TRANSACTION_AMOUNT
                                     ELSE 0
                                END ,
            CEDING_COMMISSION_USD = CASE WHEN REVENUE_CODE_CD IN ( 'CED' )
                                         THEN ( -1 )
                                              * TRANSACTION_AMOUNT__USD_
                                         ELSE 0
                                    END ,
            CEDED_INSURANCE_TAX = 0 ,
            CEDED_INSURANCE_TAX__USD_ = 0 ,
            PREMIUM_TAX = 0 ,
            PREMIUM_TAX_USD = 0 ,
            RNDNG_ERR = 0 ,
            RNDNG_ERR_USD = 0 ,
            CEDED_FEE_INCOME = 0 ,
            CEDED_FEE_INCOME_USD = 0 ,
            CEDED_FET_DED = 0 ,
            CEDED_FET_DED_USD = 0 ,
            CEDED_MISC_EXP = CASE WHEN REVENUE_CODE_CD NOT IN ( 'PRM', 'CED',
                                                              'LR1', 'LR11',
                                                              'LR21', 'LR35',
                                                              'LR7', 'LR8',
                                                              'LR10', 'LR14',
                                                              'LR19', 'LR26',
                                                              'LR37', 'LR12',
                                                              'LR15', 'LR16',
                                                              'LR17', 'LR22',
                                                              'LR23', 'LR28' )
                                  THEN ( -1 ) * TRANSACTION_AMOUNT
                                  ELSE 0
                             END ,---Miscellaneous, 
            CEDED_MISC_EXP_USD = CASE WHEN REVENUE_CODE_CD NOT IN ( 'PRM',
                                                              'CED', 'LR1',
                                                              'LR11', 'LR21',
                                                              'LR35', 'LR7',
                                                              'LR8', 'LR10',
                                                              'LR14', 'LR19',
                                                              'LR26', 'LR37',
                                                              'LR12', 'LR15',
                                                              'LR16', 'LR17',
                                                              'LR22', 'LR23',
                                                              'LR28' )
                                      THEN ( -1 ) * TRANSACTION_AMOUNT__USD_
                                      ELSE 0
                                 END ,---Miscellaneous ,
            CEDED_PREM_TAX_AS_DED = 0 ,
            CEDED_PREM_TAX_DED_USD = 0 ,
            TOT_UNALLOCATED_ORIG = 0 ,
            TOT_UNALLOCATED_USD = 0 ,
            BROKERAGE = 0 ,
            CEDING_RNDNG_ERR_USD = 0 ,
            CEDEDPREMIUM = CASE WHEN PREMIUM_FLAG = '486793'
                                THEN ( -1 ) * TRANSACTION_AMOUNT
                                ELSE 0
                           END ,
            CEDEDPREMIUMUSD = CASE WHEN PREMIUM_FLAG = '486793'
                                   THEN ( -1 ) * TRANSACTION_AMOUNT__USD_
                                   ELSE 0
                              END ,
            COMMISION = 0 ,
            COMMISSIONUSD = 0 ,
            FINANCIALS_EXCHANGE_RATE = FINANCIALS_EXCHANGE_RATE ,
            INSURANCE_PREMIUM_TAX = 0 ,
            INSURANCE_PREMIUM_TAX_USD = 0 ,
            INSURANCE_TAX = 0 ,
            INS_TX_ADD_ORIG = 0 ,
            INS_TX_ADD_USD = 0 ,
            INS_TX_DED_ORIG = 0 ,
            INS_TX_DED_USD = 0 ,
            INSURANCE_TAX_USD = 0 ,
            LAE = 0 ,
            LAE_USD = 0 ,
            NETPREMIUM = 0 ,
            NETPREMIUMUSD = 0 ,
            PREMIUM = 0 ,
            PREMIUMUSD = 0 ,
            SHARE_OF_WHOLE_PCT = SHARE_OF_WHOLE_PERCENT ,
            TRANSACTION_AMOUNT = TRANSACTION_AMOUNT ,
            TRANSACTION_AMOUNT__USD_ = TRANSACTION_AMOUNT__USD_ ,
            CEDED_TAX_USD = CASE WHEN REVENUE_CODE_CD IN ( 'LR1', 'LR11',
                                                           'LR21', 'LR35' )
                                 THEN ( -1 ) * TRANSACTION_AMOUNT__USD_
                                 ELSE 0
                            END ,
            CEDED_INS_TAX_ADD_ORIG = 0 ,
            CEDED_INS_TAX_ADD_USD = 0 ,
            CEDED_INS_TAX_DEDUCT_ORIG = 0 ,
            CEDED_INS_TAX_DEDUCT_USD = 0 ,
            CEDED_TAX = CASE WHEN REVENUE_CODE_CD IN ( 'LR1', 'LR11', 'LR21',
                                                       'LR35' )
                             THEN ( -1 ) * TRANSACTION_AMOUNT
                             ELSE 0
                        END , --Tax--case When REVENUE_CODE = '613606' then TRANSACTION_AMOUNT else 0 end,  
            FEE_INCOME = 0 ,
            FEE_INCOME_USD = 0 ,
            FET_DEDUTION = 0 ,
            CEDEDNETPREMIUM = CASE WHEN JOURNAL_TYPE = '486656'
                                   THEN ( -1 ) * TRANSACTION_AMOUNT
                                   ELSE 0
                              END ,
            CEDEDNETPREMIUMUSD = CASE WHEN JOURNAL_TYPE = '486656'
                                      THEN ( -1 ) * TRANSACTION_AMOUNT__USD_
                                      ELSE 0
                                 END ,
            FET_DEDUTION_USD = 0 ,
            FUNDS_WH = 0 ,
            FUNDS_WH_USD = 0 ,
            CEDED_LAE = 0 ,
            CEDED_LAE_USD = 0 ,
            CEDED_PREMIUM_PERCENTAGE = CEDED_PREMIUM_PERCENTAGE ,
            FINPRODGROUP = FINPRODGROUP ,
            RESERVEGROUP = NULL ,
            TXN_PROD_DEPT_CD = TXN_PROD_DEPT_CD ,
            TXN_PROD_DEPT_NM = TXN_PROD_DEPT_NM ,
            COVERAGE = COVERAGE ,
            SIGN_LN_PCT = SIGN_LN_PCT ,
            ACTL_SGN_LN_PCT = ACTL_SGN_LN_PCT ,
            ACTL_SGN_ORDER_PCT = ACTL_SGN_ORDER_PCT ,
            SECTION_STATUS = SECTION_STATUS ,
            PREMIUM_TYPE = PREMIUM_TYPE ,
            FAC_CLAWBACK = CASE WHEN IS_FAC = 1
                                     AND REVENUE_CODE_CD = 'CED'
                                THEN ( -1 ) * TRANSACTION_AMOUNT
                                ELSE 0
                           END ,
            FAC_CLAWBACK_USD = CASE WHEN IS_FAC = 1
                                         AND REVENUE_CODE_CD = 'CED'
                                    THEN ( -1 ) * TRANSACTION_AMOUNT__USD_
                                    ELSE 0
                               END ,
            TREATY_CLAWBACK = CASE WHEN IS_FAC = 0
                                        AND REVENUE_CODE_CD = 'CED'
                                   THEN ( -1 ) * TRANSACTION_AMOUNT
                                   ELSE 0
                              END ,
            TREATY_CLAWBACK_USD = CASE WHEN IS_FAC = 0
                                            AND REVENUE_CODE_CD = 'CED'
                                       THEN ( -1 ) * TRANSACTION_AMOUNT__USD_
                                       ELSE 0
                                  END
                                                              --SELECT * 
    FROM    EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING_LLYDS_RI
WHERE   TRANSACTION_DATE > (SELECT data_datetime FROM nreilly.etl_controller WHERE process_name = 'nreilly.merge_rs_direct_underwriting_openbox_ceded')

