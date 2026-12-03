

/***********************************************/
/*	v43. Joins between qdefs and map tables*/
/***********************************************/
/*

Description:

Base data for joins

*/

CREATE VIEW dbo.V_API_QDEF_JOINS_ALL
AS
SELECT	
	q.*,
	CASE role_oid
		WHEN null THEN dbo.uf_identifier_value_as_at(a.p_wo,
									  '$SYS_LBL',
									  CASE WHEN q.end_date > convert(datetime,'9999-12-30',20) 
											THEN convert(datetime,'9999-12-30',20)
			          					  ELSE q.end_date
									  END)
		WHEN '' THEN dbo.uf_identifier_value_as_at(a.p_wo,
									  '$SYS_LBL',
									  CASE WHEN q.end_date > convert(datetime,'9999-12-30',20) 
											THEN convert(datetime,'9999-12-30',20)
			          					  ELSE q.end_date
									  END)
		ELSE  dbo.uf_identifier_value_as_at(q.role_oid,
								'$SYS_LBL',
								CASE WHEN q.end_date > convert(datetime,'9999-12-30',20) 
									THEN convert(datetime,'9999-12-30',20)
			          				ELSE q.end_date
								END) 
	END map_table,
	a.dt_on_or_after assoc_start_date,
	a.dt_before assoc_end_date
FROM
	v_api_qdef_dim_cols_all AS q
	JOIN abos AS a
	ON   a.c_wo=q.cbe_oid
WHERE
	q.field_role='$BE_OID'
	AND a.ass_typ='$MAP_COMP'

