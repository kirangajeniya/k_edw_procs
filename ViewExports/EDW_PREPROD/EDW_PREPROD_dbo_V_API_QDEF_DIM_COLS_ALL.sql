
CREATE VIEW dbo.V_API_QDEF_DIM_COLS_ALL
 AS /* Dimensional columns */
SELECT 
	a.*,
	rl.oid			role_oid,
	rl.default_name		role_default_name,
	att.oid			att_oid,
	att.default_name	att_default_name,
	att.pty			att_role
FROM 
	v_api_ass_role_all AS rl
	JOIN v_api_qdef_dim_cols_details_all AS a
	ON   a.flrd_oid	= rl.obj
	JOIN v_api_ass_att_all AS att
	ON   att.obj = a.rep_oid
UNION ALL 
SELECT 
	a.*,
	''			role_oid,
	''			role_default_name,
	att.oid			att_oid,
	att.default_name	att_default_name,
	att.pty			att_role
FROM 
	v_api_qdef_dim_cols_details_all AS a
	JOIN v_api_ass_att_all AS att
	ON   att.obj = a.rep_oid
WHERE
	NOT EXISTS (SELECT 'x' FROM 	v_api_ass_role_all rl WHERE rl.obj=a.flrd_oid)
UNION ALL 
SELECT 
	a.*,
	rl.oid		role_oid,
	rl.default_name	role_default_name,
	''			att_oid,
	''			att_default_name,
	''			att_role
FROM 
	v_api_qdef_dim_cols_details_all AS a
	JOIN v_api_ass_role_all AS rl
	ON   rl.obj=a.flrd_oid
WHERE
      NOT EXISTS (SELECT 'x' FROM v_api_ass_att_all att WHERE a.rep_oid = att.obj)
UNION ALL 
SELECT 
	a.*,
	'' 			role_oid,
	'' 			role_default_name,
	''			att_oid,
	''			att_default_name,
	''			att_role
FROM 
	v_api_qdef_dim_cols_details_all  a
WHERE
	NOT EXISTS 	(SELECT 'x' FROM v_api_ass_role_all rl WHERE rl.obj=a.flrd_oid)
AND   NOT EXISTS 	(SELECT 'x' FROM v_api_ass_att_all att WHERE a.rep_oid = att.obj)

