
CREATE   VIEW ebao.vw_all_claim_t_pub_FXRate
AS

SELECT FXRate.rate_id,
           FXRate.src_currency_code,
           FXRate.effective_date,
           FXRate.insert_by,
           FXRate.update_by,
           FXRate.insert_time,
           FXRate.update_time,
           FXRate.exchange_rate_to_book_cur,
           FXRate.exchange_rate_to_local_cur, -- The one to use          
           LAG(FXRate.effective_date, 1, '3999-12-31 00:00:00.000000') OVER (PARTITION BY FXRate.region_source,FXRate.src_currency_code
                                                                             ORDER BY FXRate.effective_date DESC
                                                                            ) AS NextEffectiveDate,
		   region_source
    FROM AW_SRC.ebao.claim_t_pub_currency_exchange_rate FXRate

