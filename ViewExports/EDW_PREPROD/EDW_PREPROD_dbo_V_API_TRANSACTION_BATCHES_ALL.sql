
/* the next statement avoids and outer join */


CREATE VIEW dbo.V_API_TRANSACTION_BATCHES_ALL AS
SELECT
	v.*,
	(select r.nr_recs
	     from v_api_nr_recs_all r
	     WHERE r.oid = v.batch_id) nr_recs,
	(select text_val 
	 from   descriptor_details
       where  obj = v.batch_id
	 and    cls = '$LOG_FILE'
	) log_file
FROM
	v_api_tb_all v

