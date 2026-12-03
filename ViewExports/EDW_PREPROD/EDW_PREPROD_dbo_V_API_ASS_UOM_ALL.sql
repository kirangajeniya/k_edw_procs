
/********************************************/
/*	v24. Query Defs                     */
/********************************************/
/*

Description:

Query definitions

*/
/* These views are components of the query def views */


CREATE VIEW dbo.V_API_ASS_UOM_ALL
 AS /* optional units of measure for measures */
SELECT
	uom.oid 		oid,
	uom.default_name default_name,
	a.p_wo		obj,
	dbo.uf_property_of_class_as_at(uom.oid,
						 '$IFF_ROLE',
					  	 CASE WHEN uom.dt_before > convert(datetime,'9999-12-30',20) 
						  	  THEN convert(datetime,'9999-12-30',20)
			          	  	 ELSE uom.dt_before
					  	 END) pty,
	uom.dt_on_or_after start_date,
	uom.dt_before	 end_date
FROM
	wos_all_history AS uom
	JOIN abos AS a
	ON   a.c_wo = uom.oid
	AND  a.ass_typ   = '$REP_OBJ'
WHERE
	uom.obj_typ = '$QD_COL'

