

CREATE VIEW dbo.V_API_ASS_UOM AS
SELECT
	uom.oid 		oid,
	uom.default_name default_name,
	a.p_wo		obj,
	dbo.uf_property_of_class(uom.oid,'$IFF_ROLE') pty,
	uom.dt_on_or_after start_date,
	uom.dt_before	 end_date
FROM
	wos_all AS uom
	JOIN abos AS a
	ON   a.c_wo = uom.oid
	AND  a.ass_typ   = '$REP_OBJ'
	AND  a.dt_on_or_after <= getdate()
	AND  a.dt_before  > getdate()	
WHERE
	uom.obj_typ = '$QD_COL'
AND 	uom.dt_on_or_after <= getdate()
AND 	uom.dt_before > getdate()

