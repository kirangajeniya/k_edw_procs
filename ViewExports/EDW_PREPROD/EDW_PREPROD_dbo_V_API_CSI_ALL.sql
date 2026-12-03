
/********************************************/
/*       V29. CSI's                         */
/********************************************/
/*

Description:
Information on CSI's.

05/06/03 Correct date check on cds_abo
*/

CREATE VIEW dbo.V_API_CSI_ALL
AS
SELECT
	csi.default_name	csi_name,
	csi.oid			csi_id,	
	csd_abo.p_wo		csd_id,
	dbo.uf_getparent('$MAP_COMP',csi.oid)  table_id,
	dbo.uf_identifier_value_as_at(
		dbo.uf_getparent('$MAP_COMP',csi.oid),
		'$SYS_LBL',
		CASE WHEN csi.dt_before > convert(datetime,'9999-12-30',20) 
			THEN convert(datetime,'9999-12-30',20)
		ELSE csi.dt_before
		END) table_name,
	csi.dt_on_or_after start_date,
	csi.dt_before	 end_date
FROM
	wos_all_history csi
	   LEFT OUTER JOIN
		(SELECT * FROM abos 
		 WHERE 
		       ass_typ='$DRVN_CSI') csd_abo
	   ON  csi.oid=csd_abo.c_wo
WHERE
	csi.obj_typ='$CSI'

