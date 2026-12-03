

CREATE VIEW dbo.V_API_WAREHOUSE_SECT AS
SELECT
	whs.default_name 	whs_name,
	whs.oid			whs_id,	
	dbo.uf_identifier_value(whs.oid,'$SYS_LBL') whs_system_label,
	dbo.uf_descriptor_value_string(whs.oid,'$DEFN') whs_definition,
	whs.dt_on_or_after	start_date,
	whs.dt_before		end_date
FROM
	wos_all 			whs
WHERE
	whs.obj_typ='$IWHSECT'
AND   whs.dt_on_or_after <= getdate()
AND   whs.dt_before > getdate()

