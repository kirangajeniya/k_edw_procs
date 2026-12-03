

/***********************************************/
/*	v41. Joins between map and map tables  */
/***********************************************/
/*

Description:

Base data for joins

*/

/* 15/01/02 Friendly map table name */


CREATE VIEW dbo.V_API_CSI_MAP_JOINS_ALL 
AS
SELECT 
	c.csd_name,
	c.csd_id,
	c.csd_system_label,
	c.csd_definition,
	dbo.uf_identifier_value_as_at(c.table_id,
						'$SYS_LBL',
						CASE WHEN c.end_date > convert(datetime,'9999-12-30',20) 
								THEN convert(datetime,'9999-12-30',20)
			          		ELSE c.end_date
						END) csd_table_name,
  	'MAP_'+dbo.uf_identifier_value_as_at(c.dimension_oid,
							'$SYS_LBL',
							CASE WHEN c.end_date > convert(datetime,'9999-12-30',20) 
								THEN convert(datetime,'9999-12-30',20)
			          			ELSE c.end_date
							END) friendly_mt_name,
	i.csi_name,
	i.csi_id,
	dbo.uf_identifier_value_as_at(i.table_id,
						'$SYS_LBL',
						CASE WHEN c.end_date > convert(datetime,'9999-12-30',20) 
								THEN convert(datetime,'9999-12-30',20)
			          		ELSE c.end_date
						END) csi_table_name,
	c.start_date,
	c.end_date
FROM
	v_api_csd_all AS c
	JOIN v_api_csi_all AS i
	ON   i.csd_id=c.csd_id

