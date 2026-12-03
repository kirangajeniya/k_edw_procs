
CREATE VIEW tirs_insight.raw_underwriting_transaction
AS
    SELECT  source_key ,
            trty_key ,
            und_yr ,
            byline_key ,
            ROW_NUMBER() OVER ( ORDER BY byline_key ) AS transaction_key ,
            transaction_amount ,
            ISNULL(external_group, 'create transaction type mapping') AS external_group ,
            ISNULL(transaction_type_key, -2) AS transaction_type_key ,
            ISNULL(transaction_description, 'create transaction type mapping') AS transaction_description ,
            curr_cd ,
            settl_curr_cd ,
            rpt_ofc_curr_cd ,
            xch_rt ,
            create_dt ,
            reg_dt ,
            receive_dt ,
            estim_sign_ln_pct ,
            actual_sign_pct,
			acct_from_dt,
			acct_to_dt
    FROM    ( SELECT    t.trty_key ,
                        t.und_yr ,
                        byline_key ,
                        ab.doc_key ,
                        brokerage ,
                        comm ,
                        dac_assets ,
                        prem_wr ,
                        tax_on_prem ,
                        tax_refund ,
                        tax_nonrefund ,
                        curr_cd ,
                        settl_curr_cd ,
                        rpt_ofc_curr_cd ,
                        ad.xch_rt ,
                        ad.create_dt ,
                        reg_dt ,
                        receive_dt ,
                        estim_sign_ln_pct ,
                        actual_sign_pct,
						ad.acct_from_dt,
						ad.acct_to_dt
              FROM      AW_SRC.tirs_insight.acct_byline ab
                        INNER JOIN AW_SRC.tirs_insight.acct_doc ad ON ab.doc_key = ad.doc_key
                        INNER JOIN AW_SRC.tirs_insight.xrf_doc_type dt ON ad.doc_type_cd = dt.doc_type_cd
                        INNER JOIN AW_SRC.tirs_insight.trty_master t ON ad.trty_key = t.trty_key
                                                              AND ad.und_yr = t.und_yr
            ) raw_data UNPIVOT ( transaction_amount FOR transactions_of_type IN ( comm,
                                                              brokerage,
                                                              prem_wr ) ) Sub
            LEFT JOIN AW_STG.tirs_insight.tirs_transaction_types ON external_transaction_description = transactions_of_type
            CROSS JOIN ( SELECT TOP 1 source_key
                         FROM   insight.dbo.sources
                         WHERE  source_name = 'TIRS'
                       ) AS s


