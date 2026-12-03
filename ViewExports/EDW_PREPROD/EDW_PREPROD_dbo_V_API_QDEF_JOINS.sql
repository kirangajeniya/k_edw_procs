

CREATE VIEW dbo.V_API_QDEF_JOINS
 AS
SELECT	
	q.*,
	CASE role_oid
		WHEN null THEN dbo.uf_identifier_value(a.p_wo,'$SYS_LBL')
		WHEN '' THEN dbo.uf_identifier_value(a.p_wo,'$SYS_LBL')
		ELSE  dbo.uf_identifier_value(q.role_oid,'$SYS_LBL') 
	END map_table,
	a.dt_on_or_after assoc_start_date,
	a.dt_before assoc_end_date
FROM
	v_api_qdef_dim_cols AS q
	JOIN abos AS a
	ON   a.c_wo=q.cbe_oid
	AND  a.dt_on_or_after <= getdate()
	AND  a.dt_before  > getdate()
WHERE
	q.field_role='$BE_OID'
	AND a.ass_typ='$MAP_COMP'

