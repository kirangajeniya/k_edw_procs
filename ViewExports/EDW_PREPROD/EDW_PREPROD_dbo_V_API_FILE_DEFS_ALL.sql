

CREATE VIEW dbo.V_API_FILE_DEFS_ALL AS
SELECT
	vifd.ads_name tds_name, 
	vifd.ads_id tds_id, 
	vbat.* 
FROM
	v_api_file_defs_detail2_all AS  vifd 
	JOIN v_api_transaction_batches_all AS vbat 
	ON   vbat.ifd_id=vifd.ifd_id

