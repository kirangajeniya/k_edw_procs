

CREATE VIEW dbo.V_API_FILE_DEFS AS
SELECT
	vifd.ads_name tds_name, 
	vifd.ads_id tds_id, 
	vbat.* 
FROM
	v_api_file_defs_detail2 AS  vifd 
	JOIN v_api_transaction_batches AS vbat 
	ON   vbat.ifd_id=vifd.ifd_id
WHERE	vbat.end_date > getdate()
AND   vbat.start_date <= getdate()

