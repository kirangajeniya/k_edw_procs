

CREATE VIEW dbo.V_API_CSI
 AS
SELECT
	csi.default_name	csi_name,
	csi.oid			csi_id,	
	csd_abo.p_wo		csd_id,
	dbo.uf_getparent('$MAP_COMP',csi.oid)  table_id,
	dbo.uf_identifier_value(
		dbo.uf_getparent('$MAP_COMP',csi.oid),
		'$SYS_LBL') table_name,
	csi.dt_on_or_after start_date,
	csi.dt_before	 end_date
FROM
	wos_all csi
	   LEFT OUTER JOIN
		(SELECT * FROM abos 
		 WHERE 
		       ass_typ='$DRVN_CSI') csd_abo
	   ON csi.oid=csd_abo.c_wo
	   AND   csd_abo.dt_on_or_after <= getdate()
	   AND   csd_abo.dt_before > getdate()
WHERE
	csi.obj_typ='$CSI'
AND   csi.dt_on_or_after <= getdate()
AND   csi.dt_before > getdate()

