
/********************************************/
/*       V15. CSD's                         */
/********************************************/
/*

Description:

Information on CSD's.

05/06/03 - Correct date check on map_abo

*/

CREATE VIEW dbo.V_API_CSD_ALL AS
SELECT
	csd.default_name	csd_name,
	csd.oid			csd_id,	
	dbo.uf_identifier_value_as_at(csd.oid,
						'$SYS_LBL',
						CASE WHEN csd.dt_before > convert(datetime,'9999-12-30',20) 
							THEN convert(datetime,'9999-12-30',20)
			          		ELSE csd.dt_before
						END) csd_system_label,
	map_abo.p_wo		table_id,
	dbo.uf_descriptor_value_string_as_at(csd.oid,
							'$DEFN',
							CASE WHEN csd.dt_before > convert(datetime,'9999-12-30',20) 
								THEN convert(datetime,'9999-12-30',20)
			          			ELSE csd.dt_before
							END) csd_definition,
	dbo.uf_getparentname_as_at('$CMP_DIM',
					   csd.oid,
					   CASE WHEN csd.dt_before > convert(datetime,'9999-12-30',20) 
							THEN convert(datetime,'9999-12-30',20)
			          	   ELSE csd.dt_before
					   END) dimension_name,
	dbo.uf_getparent_as_at('$CMP_DIM',
				     csd.oid,
				     CASE WHEN csd.dt_before > convert(datetime,'9999-12-30',20) 
						THEN convert(datetime,'9999-12-30',20)
			           ELSE csd.dt_before
				     END) dimension_oid,
	csd.dt_on_or_after start_date,
	csd.dt_before	 end_date
FROM
	wos_all_history csd 
	  LEFT OUTER JOIN
		(SELECT * FROM abos WHERE ass_typ='$MAP_COMP')  map_abo
   	  ON csd.oid = map_abo.c_wo
WHERE
	    csd.obj_typ='$CSD'

