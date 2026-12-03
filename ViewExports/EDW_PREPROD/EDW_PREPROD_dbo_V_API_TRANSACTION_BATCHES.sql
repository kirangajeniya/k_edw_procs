

CREATE VIEW dbo.V_API_TRANSACTION_BATCHES AS
SELECT
	v.*,
	(select r.nr_recs
	     from v_api_nr_recs r
	     WHERE r.oid = v.batch_id) nr_recs,
	(select text_val 
	 from   descriptor_details
       where  obj = v.batch_id
	 and    cls = '$LOG_FILE'
	 and    dt_on_or_after <= getdate()
	 and    dt_before  >  getdate()	
	) log_file
FROM
	v_api_tb v

