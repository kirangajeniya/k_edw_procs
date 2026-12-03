

CREATE VIEW dbo.V_API_DIMENSIONS
 AS
SELECT
	dims.oid		oid,
	dims.default_name 	default_name,
	dbo.uf_identifier_value(dims.oid,'$SYS_LBL') sys_lbl,
	dbo.uf_descriptor_value_string(dims.oid,'$DEFN')  dim_defn,
	dbo.uf_getparent('$MAP_COMP',dims.oid)  map_table_id,
	dbo.uf_identifier_value(dbo.uf_getparent('$MAP_COMP',dims.oid),'$SYS_LBL') map_table_name,
	dims.dt_on_or_after start_date,
	dims.dt_before end_date
FROM
	wos_all dims
WHERE
	dims.obj_typ='$DIMENSION'
AND   dims.dt_on_or_after <= getdate()
AND   dims.dt_before > getdate()

