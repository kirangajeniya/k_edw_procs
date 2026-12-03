

CREATE    VIEW [eBao].[vw_all_claim_t_pub_currency_exchange_rate]
AS
SELECT [rate_id]
      ,[src_currency_code]
      ,[effective_date]
      ,[insert_by]
      ,[update_by]
      ,[insert_time]
      ,[update_time]
      ,[exchange_rate_to_book_cur]
      ,[exchange_rate_to_local_cur]
	  ,[region_source]
	FROM AW_SRC.[ebao].claim_t_pub_currency_exchange_rate


