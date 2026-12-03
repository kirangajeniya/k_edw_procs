
/********************************************/
/*	v36. Dimensions and Roles           */
/********************************************/
/*

Description:

All dimensions

*/


CREATE VIEW dbo.V_API_DIMENSIONS_ALL
AS /* dimensions*/
SELECT
	dims.oid		oid,
	dims.default_name 	default_name,
	dbo.uf_identifier_value_as_at(dims.oid,
						'$SYS_LBL',
						CASE WHEN dims.dt_before > convert(datetime,'9999-12-30',20) 
							THEN convert(datetime,'9999-12-30',20)
			          		ELSE dims.dt_before
						END) sys_lbl,
	dbo.uf_descriptor_value_string_as_at(dims.oid,
							'$DEFN',
							CASE WHEN dims.dt_before > convert(datetime,'9999-12-30',20) 
								THEN convert(datetime,'9999-12-30',20)
			          			ELSE dims.dt_before
							END)  dim_defn,
	dbo.uf_getparent('$MAP_COMP',dims.oid)  map_table_id,
	dbo.uf_identifier_value_as_at(
		dbo.uf_getparent('$MAP_COMP',dims.oid),
					'$SYS_LBL',
					CASE WHEN dims.dt_before > convert(datetime,'9999-12-30',20) 
						 THEN convert(datetime,'9999-12-30',20)
			          	ELSE dims.dt_before
					END) map_table_name,
	dims.dt_on_or_after start_date,
	dims.dt_before end_date
FROM
	wos_all_history dims
WHERE
	dims.obj_typ='$DIMENSION'

