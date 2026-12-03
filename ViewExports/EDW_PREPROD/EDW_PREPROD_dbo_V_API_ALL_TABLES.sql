

CREATE VIEW dbo.V_API_ALL_TABLES
 AS
SELECT 
	table_id,
	table_desc,
	table_default_name,
	table_name table_name,
	'$MAPTBL' table_type,
	start_date,
	end_date
FROM 
	v_api_map_tables
UNION ALL
SELECT 
	table_id,
	table_desc,
	table_default_name,
	table_name table_name,
	'$ATT_TBL' table_type,
	start_date,
	end_date
FROM 
	v_api_att_tables
UNION ALL
SELECT 
	tds_id 			table_id,
	tds_name 		table_desc,
	tds_name		table_default_name,
	system_label 	table_name,
	ISNULL(psn_pty.pty,'$ADSET')	table_type,
	start_date,
	end_date
FROM 
	v_api_tran_datasets v 
	  LEFT OUTER JOIN
	 (SELECT att.object_id oid, att.start_date dt_on_or_after, att.end_date dt_before, att.subject obj, att.pty pty
	  FROM   attributet att
	  WHERE  att.pty = '$EXCH_RATE'
	  AND    att.value_type = 'Y'
	 ) psn_pty
	ON v.tds_id=psn_pty.obj
	AND   psn_pty.dt_on_or_after <= getdate()
	AND   psn_pty.dt_before > getdate()

