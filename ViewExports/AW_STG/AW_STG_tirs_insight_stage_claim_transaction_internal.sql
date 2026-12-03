
CREATE VIEW [tirs_insight].[stage_claim_transaction_internal] AS

/**********************************************************************************
**		Name:	tirs.stage_claim_transaction_internal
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
               SELECT   trans_key AS claim_transaction_key ,
                        cl.claim_key ,
                        cl.claim_mapping_key ,
                        dy.day_key AS transaction_day_key ,
                        dy.tirs_accounting_period_key AS accounting_period_key ,
                        ct.acct_yr AS account_year ,
                        CAST(entry_dt AS DATE) AS entry_date ,
                        m.transaction_type_mapping_key ,
                        cast (0 AS bit)  AS is_external ,
					    ct.settl_amt AS paid_in_settlement_currency,
                        NULL --csrt.xch_rt 
						AS settlement_exchange_rate ,
                        scr.currency_mapping_key AS settlement_currency_mapping_key ,
                        --crrt.xch_rt 
						ct.curnt_xch_us_rt AS original_exchange_rate ,
                        cr.currency_mapping_key AS original_currency_mapping_key ,
                        br.branch_mapping_key ,
        --a.line_of_business_key,
                        indmnty_amt AS indemnity_in_original_currency ,
                        indmnty_amt_fgu AS indemnity_fgu_in_original_currency ,
                        xpns_amt AS expense_in_original_currency ,
                        xpns_amt_fgu AS expense_fgu_in_original_currency ,
                        trc_xpns AS awac_expense_in_original_currency ,
                        CASE WHEN trans_cd IN ( 5, 6, 7 ) THEN indmnty_amt
                             ELSE 0
                        END AS recovery_amount_in_original_currency ,
                        reinstmt_amt AS reinstatement_premium_in_original_currency ,
                        brokerage AS brokerage_in_original_currency ,
                        tax_on_prem AS tax_in_original_currency ,
                        delta_rsrvs AS reserve_in_original_currency ,
						delta_rsrvs * ct.curnt_xch_us_rt AS reserve_in_USD ,
                        delta_ac_rsrvs AS reserve_ac_in_original_currency ,
                        delta_lae_rsrvs AS reserve_lae_in_original_currency ,
                        delta_lae_rsrv_fgu AS reserve_lae_fgu_in_original_currency ,
                        indmnty_amt + xpns_amt + trc_xpns + delta_rsrvs + delta_ac_rsrvs + delta_lae_rsrvs AS incurred_in_original_currency ,
                        CAST(delta_rsrvs + delta_ac_rsrvs AS MONEY) AS outstanding_losses_in_original_currency ,
                        CAST(( ( delta_rsrvs + delta_ac_rsrvs ) * ct.curnt_xch_us_rt ) AS MONEY) AS outstanding_losses_in_USD ,
                        CAST(xpns_amt + trc_xpns + indmnty_amt AS MONEY) AS paid_in_original_currency ,
                        CAST(( xpns_amt + trc_xpns + indmnty_amt ) * ct.curnt_xch_us_rt AS MONEY) AS paid_in_USD ,
                        ct.source_key
               FROM     AW_STG.tirs_insight.raw_claim_transaction_internal ct
                        LEFT JOIN INSIGHT.mapping.claims cl ON cl.external_key = ct.clm_key
                                                              AND cl.end_day_key IS NULL -- Join to the latest version of th is record
                                                              AND cl.source_key = ct.source_key
															   AND cl.is_claims_placeholder = 0
      --                  LEFT JOIN INSIGHT.mapping.policies p ON cl.policy_mapping_key = cl.policy_mapping_key 
						--LEFT JOIN AW_SRC.tirs.trty_master t ON p.external_key = t.trty_key

  --  LEFT JOIN
		--INSIGHT.dbo.claims_assumed a
  --          ON cl.claim_key = a.claim_key
  --          AND a.modify_datetime IS NULL -- Join to the latest version of th is record
  --          AND ct.source_key = a.source_key
                        LEFT JOIN INSIGHT.mapping.transaction_types m ON ct.trans_cd = m.external_key
                                                              AND ct.source_key = m.source_key
                        LEFT JOIN INSIGHT.dbo.day dy ON dy.sql_date = CAST(ct.entry_dt AS DATE)
                        LEFT JOIN INSIGHT.dbo.accounting_periods ap ON dy.tirs_accounting_period_key = ap.accounting_period_key
                        LEFT JOIN INSIGHT.mapping.currencies cr -- Load original currency
                        ON ct.curr_cd = cr.currency_code
                           AND ct.source_key = cr.source_key
                        LEFT JOIN INSIGHT.mapping.currencies scr -- Load settlement currency
                        ON ct.settl_curr_cd = scr.currency_code
                           AND ct.source_key = scr.source_key
                        LEFT JOIN AW_SRC.tirs_insight.xrf_curr_cds crrt -- Load Exchange Rates for orignal currency
                        ON crrt.curr_cd = ct.curr_cd
                           AND crrt.xch_rt_dt = ap.accounting_period_start_date
                        --LEFT JOIN AW_SRC.tirs.xrf_curr_cds  -- Load Exchange Rates for settlement currency
                        --ON csrt.curr_cd = ct.settl_curr_cd
                        --   AND csrt.xch_rt_dt = ap.accounting_period_start_date
                        LEFT JOIN INSIGHT.mapping.branches br ON ct.rpt_ofc_cd = br.branch_code
                                                              AND ct.source_key = br.source_key
               WHERE    ct.trans_key IS NOT NULL -- Only return entires based on a transaction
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
			paid_in_settlement_currency,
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
                                                              + ISNULL(CAST(indemnity_in_original_currency AS VARCHAR(15)),
                                                              '')
                                                              + ISNULL(CAST(expense_in_original_currency AS VARCHAR(15)),
                                                              '')
                                                              + ISNULL(CAST(expense_fgu_in_original_currency AS VARCHAR(15)),
                                                              '')
                                                              + ISNULL(CAST(awac_expense_in_original_currency AS VARCHAR(15)),
                                                              '')
                                                              + ISNULL(CAST(recovery_amount_in_original_currency AS VARCHAR(15)),
                                                              '')
                                                              + ISNULL(CAST(reinstatement_premium_in_original_currency AS VARCHAR(15)),
                                                              '')
                                                              + ISNULL(CAST(brokerage_in_original_currency AS VARCHAR(15)),
                                                              '')
                                                              + ISNULL(CAST(tax_in_original_currency AS VARCHAR(15)),
                                                              '')
                                                              + ISNULL(CAST(reserve_in_original_currency AS VARCHAR(15)),
                                                              '')
                                                              + ISNULL(CAST(reserve_ac_in_original_currency AS VARCHAR(15)),
                                                              '')
                                                              + ISNULL(CAST(reserve_lae_in_original_currency AS VARCHAR(15)),
                                                              '')
                                                              + ISNULL(CAST(reserve_lae_fgu_in_original_currency AS VARCHAR(15)),
                                                              '')
                                                              + ISNULL(CAST(incurred_in_original_currency AS VARCHAR(15)),
                                                              '')
                                                              + ISNULL(CAST(outstanding_losses_in_original_currency AS VARCHAR(15)),
                                                              '')
                                                              + ISNULL(CAST(outstanding_losses_in_USD AS VARCHAR(15)),
                                                              '')
                                                              + ISNULL(CAST(paid_in_original_currency AS VARCHAR(15)),
                                                              '')
                                                              + ISNULL(CAST(paid_in_USD AS VARCHAR(15)),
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
						cs.paid_in_settlement_currency,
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
                        cs.paid_in_USD
              FROM      tirs_keyed_transactions cs
                        LEFT JOIN INSIGHT.mapping.claim_transactions ct ON ct.external_key = cs.claim_transaction_key
                                                              AND ct.is_external = cs.is_external
                                                              AND ct.source_key = cs.source_key
                                                              AND ct.modify_datetime IS NULL
            ) source_data






