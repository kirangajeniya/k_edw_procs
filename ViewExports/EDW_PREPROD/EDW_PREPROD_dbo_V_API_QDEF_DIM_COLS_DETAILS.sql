


CREATE VIEW dbo.V_API_QDEF_DIM_COLS_DETAILS
 AS
SELECT 
	dbo.uf_GetParent('$CMP_QDF',q_fldrs.oid)  oid,
	dbo.uf_GetParentName('$CMP_QDF',q_fldrs.oid) default_name,
	dbo.uf_identifier_value(
					dbo.uf_GetParent('$CMP_QDF',q_fldrs.oid) ,
					'$SYS_LBL') table_name,
	q_fldrs.oid		flrd_oid,
	q_fldrs.default_name	flrd_default_name,
	q_objs.oid		obj_oid,
	q_objs.default_name	obj_default_name,
	q_dim.oid		dim_oid,
	q_dim.default_name	dim_default_name,
	q_cbe.oid		cbe_oid,
	q_cbe.default_name	cbe_default_name,
	q_rep.oid		rep_oid,
	q_rep.default_name	rep_default_name,
	dbo.uf_identifier_value(q_rep.oid,'$SYS_LBL') col_name,
	dbo.uf_property_of_class(q_rep.oid,'$IFF_ROLE') field_role,
	q_fldrs.dt_on_or_after start_date,
	q_fldrs.dt_before	 end_date
FROM
	wos_all AS q_fldrs
	JOIN abos AS a_objs
	ON   a_objs.p_wo  = q_fldrs.oid
	AND  a_objs.dt_on_or_after <= getdate()
	AND  a_objs.dt_before  > getdate()	
	JOIN abos AS a_dim
	ON   a_dim.p_wo   = q_fldrs.oid
	AND  a_dim.dt_on_or_after <= getdate()
	AND  a_dim.dt_before  > getdate()	
	JOIN wos_all AS q_dim
	ON   q_dim.oid 	= a_dim.c_wo
	AND  q_dim.dt_on_or_after <= getdate()
	AND  q_dim.dt_before  > getdate()	
	JOIN wos_all AS q_objs
	ON   q_objs.oid = a_objs.c_wo
      JOIN abos AS a_cbe
	ON   a_cbe.p_wo   = q_objs.oid
	AND  a_cbe.dt_on_or_after <= getdate()
	AND  a_cbe.dt_before  > getdate()	
	JOIN wos_all AS q_cbe
	ON   q_cbe.oid 	=  a_cbe.c_wo
	AND  q_cbe.dt_on_or_after <= getdate()
	AND  q_cbe.dt_before  > getdate()	
	JOIN abos AS a_rep
	ON   a_rep.p_wo   = q_objs.oid
	AND  a_rep.dt_on_or_after <= getdate()
	AND  a_rep.dt_before  > getdate()	
	JOIN wos_all AS q_rep
	ON   q_rep.oid = a_rep.c_wo
	AND  q_rep.dt_on_or_after <= getdate()
	AND  q_rep.dt_before  > getdate()	
WHERE
	    q_cbe.obj_typ   = '$CBE'
	AND q_fldrs.obj_typ = '$QD_DIM'
	AND q_fldrs.dt_on_or_after <= getdate()
	AND q_fldrs.dt_before > getdate()
	AND q_dim.obj_typ   = '$DIMENSION'
	AND q_objs.obj_typ  = '$QD_OBJ'
	AND q_rep.obj_typ   = '$QD_COL'
	AND a_dim.ass_typ   = '$DIM_CDIM'
	AND a_objs.ass_typ  = '$CMP_CDIM'
	AND a_rep.ass_typ   = '$REP_OBJ'
	AND a_cbe.ass_typ   = '$ASS_DIM'
UNION ALL
SELECT 
	dbo.uf_GetParent('$CMP_QDF',q_fldrs.oid)  oid,
	dbo.uf_GetParentName('$CMP_QDF',q_fldrs.oid) default_name,
	dbo.uf_identifier_value(
					dbo.uf_GetParent('$CMP_QDF',q_fldrs.oid) ,
					'$SYS_LBL') table_name,
	q_fldrs.oid		flrd_oid,
	q_fldrs.default_name	flrd_default_name,
	q_objs2.oid		obj_oid,
	q_objs2.default_name	obj_default_name,
	q_dim.oid		dim_oid,
	q_dim.default_name	dim_default_name,
	q_cbe.oid		cbe_oid,
	q_cbe.default_name	cbe_default_name,
	q_rep.oid		rep_oid,
	q_rep.default_name	rep_default_name,
	dbo.uf_identifier_value(q_rep.oid,'$SYS_LBL') col_name,
	dbo.uf_property_of_class(q_rep.oid,'$IFF_ROLE') field_role,
	q_fldrs.dt_on_or_after start_date,
	q_fldrs.dt_before	 end_date
FROM
	wos_all 	q_fldrs,
	abos		a_objs,
	abos		a_dim,
	abos		a_objs2,
	wos_all	q_objs2,
	wos_all 	q_dim,
	abos		a_cbe,
	wos_all 	q_cbe,
	abos		a_rep,
	wos_all	q_rep
WHERE
	    a_objs.p_wo  = q_fldrs.oid
	AND a_objs.dt_on_or_after <= getdate()
	AND a_objs.dt_before  > getdate()	
	AND a_dim.p_wo   = q_fldrs.oid
	AND a_dim.c_wo   = q_dim.oid
	AND a_dim.dt_on_or_after <= getdate()
	AND a_dim.dt_before  > getdate()	
	AND a_cbe.p_wo   = q_objs2.oid
	AND a_cbe.c_wo   = q_cbe.oid
	AND a_cbe.dt_on_or_after <= getdate()
	AND a_cbe.dt_before  > getdate()	
	AND a_rep.p_wo   = q_objs2.oid
	AND a_rep.c_wo   = q_rep.oid
	AND a_rep.dt_on_or_after <= getdate()
	AND a_rep.dt_before  > getdate()
	AND q_cbe.obj_typ   = '$CBE'
	AND q_fldrs.obj_typ = '$QD_DIM'
	AND q_fldrs.dt_on_or_after <= getdate()
	AND q_fldrs.dt_before > getdate()
	AND q_dim.obj_typ   = '$DIMENSION'
	AND q_rep.obj_typ   = '$QD_COL'
	AND a_dim.ass_typ   = '$DIM_CDIM'
	AND a_objs.ass_typ  = '$CMP_CDIM'
	AND a_rep.ass_typ   = '$REP_OBJ'
	AND a_cbe.ass_typ   = '$ASS_DIM'
	AND a_objs2.ass_typ = '$CMP_DOS'
	AND a_objs2.p_wo    =  a_objs.c_wo
	AND q_objs2.obj_typ = '$QD_OBJ'
	AND q_objs2.oid     = a_objs2.c_wo

