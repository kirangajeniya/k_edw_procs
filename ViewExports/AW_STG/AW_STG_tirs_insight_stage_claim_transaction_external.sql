
CREATE VIEW [tirs_insight].[stage_claim_transaction_external] AS

/**********************************************************************************
**		Name:	tirs.stage_claim_transaction_external
**		Desc:	Used as the source for the tirs claim transactions
**
**		Date:			Author:			Description:
**		----------		-----------		--------------------------------------
**		07/02/2012		Jeff Devine		Initial Version
**
**		
**********************************************************************************/

WITH    tirs_keyed_transactions
          AS (
               SELECT   --trty_key , 
						byline_key
						--, und_yr 
						AS claim_transaction_key ,
                        cl.claim_key ,
                        cl.claim_mapping_key ,
                        dy.day_key AS transaction_day_key ,
                        dy.tirs_accounting_period_key AS accounting_period_key ,
                        ct.und_yr AS account_year ,
                        cast(ct.reg_dt AS date) AS entry_date ,
                        NULL as transaction_type_mapping_key ,
                        CAST(1 AS bit) AS is_external ,
                        --csrt.xch_rt
						--ex.exchange_rate AS settlement_exchange_rate ,
						ct.settl_xch_rt AS settlement_exchange_rate,
                        scr.currency_mapping_key AS settlement_currency_mapping_key ,
                        crrt.xch_rt AS original_exchange_rate ,
                        cr.currency_mapping_key AS original_currency_mapping_key ,
                        br.branch_mapping_key ,
        --a.line_of_business_key,
                        0.00 AS indemnity_in_original_currency ,
                        0.00 AS indemnity_fgu_in_original_currency ,
                        0.00 AS expense_in_original_currency ,
                        0.00 AS expense_fgu_in_original_currency ,
                        0.00 AS awac_expense_in_original_currency ,
                        --CASE WHEN trans_cd IN ( 5, 6, 7 ) THEN indmnty_amt
                        --     ELSE 0
                        --END 
						0.00 AS recovery_amount_in_original_currency ,
                        0.00 AS reinstatement_premium_in_original_currency ,
                        0.00 AS brokerage_in_original_currency ,
                        0.00 AS tax_in_original_currency ,
                        os_losses AS reserve_in_original_currency ,
						os_losses * crrt.xch_rt AS reserve_in_USD ,
                        0.00 AS reserve_ac_in_original_currency ,
                        0.00 AS reserve_lae_in_original_currency ,
                        0.00 AS reserve_lae_fgu_in_original_currency ,
                        loss_pd + os_losses AS incurred_in_original_currency ,
                        os_losses AS outstanding_losses_in_original_currency ,
                        os_losses * crrt.xch_rt AS outstanding_losses_in_USD ,
                        loss_pd AS paid_in_original_currency ,
                        loss_pd * crrt.xch_rt AS paid_in_USD ,
						(loss_pd * crrt.xch_rt) * settl_xch_rt as paid_in_settlement_currency,
                        ct.source_key
						--SELECT trty_key, byline_key, und_yr, count(*)
						--SELECT *
               FROM     AW_STG.tirs_insight.raw_claim_transaction_external ct
                        LEFT JOIN INSIGHT.mapping.claims cl ON cl.external_key = ct.trty_key
                                                              AND cl.end_day_key IS NULL -- Join to the latest version of th is record
                                                              AND cl.source_key = ct.source_key
															  AND cl.is_claims_placeholder = 1
      --                  LEFT JOIN INSIGHT.mapping.policies p ON cl.policy_mapping_key = cl.policy_mapping_key 
						--LEFT JOIN AW_SRC.tirs.trty_master t ON p.external_key = t.trty_key

  --  LEFT JOIN
		--INSIGHT.dbo.claims_assumed a
  --          ON cl.claim_key = a.claim_key
  --          AND a.modify_datetime IS NULL -- Join to the latest version of th is record
  --          AND ct.source_key = a.source_key
                        --LEFT JOIN INSIGHT.mapping.transaction_types m ON ct.trans_cd = m.external_key
                        --                                      AND ct.source_key = m.source_key
                        LEFT JOIN INSIGHT.dbo.day dy ON dy.sql_date = cast(ct.reg_dt AS date)
                        LEFT JOIN INSIGHT.dbo.accounting_periods ap ON dy.tirs_accounting_period_key = ap.accounting_period_key
                        LEFT JOIN INSIGHT.mapping.currencies cr -- Load original currency
                        ON ct.orig_curr_cd = cr.currency_code
                           AND ct.source_key = cr.source_key
                        LEFT JOIN INSIGHT.mapping.currencies scr -- Load settlement currency
                        ON ct.settl_curr_cd = scr.currency_code
                           AND ct.source_key = scr.source_key
                        LEFT JOIN AW_SRC.tirs_insight.xrf_curr_cds crrt -- Load Exchange Rates for orignal currency
                        ON crrt.curr_cd = ct.orig_curr_cd
                           AND crrt.xch_rt_dt = ap.accounting_period_start_date
                        --LEFT JOIN AW_SRC.tirs.xrf_curr_cds csrt -- Load Exchange Rates for settlement currency
                        --ON csrt.curr_cd = ct.settl_curr_cd
                        --   AND csrt.xch_rt_dt = ap.accounting_period_start_date
						LEFT JOIN INSIGHT.dbo.exchange_rates ex -- Load Exchange Rates for settlement currency
                        ON ex.from_iso_currency_key = scr.iso_currency_key
                           AND ex.accounting_period_key = ap.accounting_period_key
                        LEFT JOIN INSIGHT.mapping.branches br ON ct.rpt_ofc_cd = br.branch_code
                                                              AND ct.source_key = br.source_key
               --WHERE    ct.trans_key IS NOT NULL -- Only return entires based on a transaction
                      --  AND t.clm_rpt_flg = 'Y' -- Only include internal claim record                
       
             )
  
    SELECT  ISNULL(claim_transaction_key,
                   ROW_NUMBER() OVER ( ORDER BY row_key )) AS claim_transaction_key ,
			source_key ,
            external_key ,
            claim_key ,
            claim_mapping_key ,
            accounting_period_key ,
            account_year ,
            entry_date ,
            transaction_type_mapping_key ,
            is_external ,
            branch_mapping_key ,
            original_exchange_rate ,
            original_currency_mapping_key ,
            settlement_exchange_rate ,
            settlement_currency_mapping_key ,
            indemnity_in_original_currency ,
            indemnity_fgu_in_original_currency ,
            expense_in_original_currency ,
            expense_fgu_in_original_currency ,
            awac_expense_in_original_currency ,
            recovery_amount_in_original_currency ,
            reinstatement_premium_in_original_currency ,
            brokerage_in_original_currency ,
            tax_in_original_currency ,
            reserve_in_original_currency ,
            reserve_ac_in_original_currency ,
            reserve_lae_in_original_currency ,
            reserve_lae_fgu_in_original_currency ,
            incurred_in_original_currency ,
            outstanding_losses_in_original_currency ,
            outstanding_losses_in_USD ,
            paid_in_original_currency ,
            paid_in_USD ,
			paid_in_settlement_currency,
            SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                                                             ( ISNULL(CAST(claim_key AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(external_key AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(source_key AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(accounting_period_key AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(entry_date AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(transaction_type_mapping_key AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(branch_mapping_key AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(original_currency_mapping_key AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(settlement_currency_mapping_key AS VARCHAR(10)),
                                                              '')
                                                              + ISNULL(CAST(indemnity_in_original_currency AS VARCHAR(25)),
                                                              '')
                                                              + ISNULL(CAST(expense_in_original_currency AS VARCHAR(25)),
                                                              '')
                                                              + ISNULL(CAST(expense_fgu_in_original_currency AS VARCHAR(25)),
                                                              '')
                                                              + ISNULL(CAST(awac_expense_in_original_currency AS VARCHAR(25)),
                                                              '')
                                                              + ISNULL(CAST(recovery_amount_in_original_currency AS VARCHAR(25)),
                                                              '')
                                                              + ISNULL(CAST(reinstatement_premium_in_original_currency AS VARCHAR(25)),
                                                              '')
                                                              + ISNULL(CAST(brokerage_in_original_currency AS VARCHAR(25)),
                                                              '')
                                                              + ISNULL(CAST(tax_in_original_currency AS VARCHAR(25)),
                                                              '')
                                                              + ISNULL(CAST(reserve_in_original_currency AS VARCHAR(25)),
                                                              '')
                                                              + ISNULL(CAST(reserve_ac_in_original_currency AS VARCHAR(25)),
                                                              '')
                                                              + ISNULL(CAST(reserve_lae_in_original_currency AS VARCHAR(25)),
                                                              '')
                                                              + ISNULL(CAST(reserve_lae_fgu_in_original_currency AS VARCHAR(25)),
                                                              '')
                                                              + ISNULL(CAST(incurred_in_original_currency AS VARCHAR(25)),
                                                              '')
                                                              + ISNULL(CAST(outstanding_losses_in_original_currency AS VARCHAR(25)),
                                                              '')
                                                              + ISNULL(CAST(outstanding_losses_in_USD AS VARCHAR(25)),
                                                              '')
                                                              + ISNULL(CAST(paid_in_original_currency AS VARCHAR(25)),
                                                              '')
                                                              + ISNULL(CAST(paid_in_USD AS VARCHAR(25)),
                                                              '') ))), 3, 32) AS hash_value
    FROM    ( SELECT    ct.claim_transaction_key ,
                        cs.claim_transaction_key AS external_key ,
                        cs.claim_transaction_key AS row_key ,
                        cs.source_key ,
                        cs.claim_key ,
                        cs.claim_mapping_key ,
                        cs.accounting_period_key ,
                        cs.account_year ,
                        cs.entry_date ,
                        cs.transaction_day_key ,
                        cs.transaction_type_mapping_key ,
                        cs.is_external ,
                        cs.branch_mapping_key ,
                        cs.original_exchange_rate ,
                        cs.original_currency_mapping_key ,
                        cs.settlement_exchange_rate ,
                        cs.settlement_currency_mapping_key ,
                        cs.indemnity_in_original_currency ,
                        cs.indemnity_fgu_in_original_currency ,
                        cs.expense_in_original_currency ,
                        cs.expense_fgu_in_original_currency ,
                        cs.awac_expense_in_original_currency ,
                        cs.recovery_amount_in_original_currency ,
                        cs.reinstatement_premium_in_original_currency ,
                        cs.brokerage_in_original_currency ,
                        cs.tax_in_original_currency ,
                        cs.reserve_in_original_currency ,
                        cs.reserve_ac_in_original_currency ,
                        cs.reserve_lae_in_original_currency ,
                        cs.reserve_lae_fgu_in_original_currency ,
                        cs.incurred_in_original_currency ,
                        cs.outstanding_losses_in_original_currency ,
                        cs.outstanding_losses_in_USD ,
                        cs.paid_in_original_currency ,
                        cs.paid_in_USD,
						cs.paid_in_settlement_currency

              FROM      tirs_keyed_transactions cs
                        LEFT JOIN INSIGHT.mapping.claim_transactions ct ON ct.external_key = cs.claim_transaction_key
                                                              AND ct.is_external = cs.is_external
                                                              AND ct.source_key = cs.source_key
                                                              AND ct.modify_datetime IS NULL
            ) source_data


