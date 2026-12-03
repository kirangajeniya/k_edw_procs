
/********************************************/
/*	v25. Query columns                 */
/********************************************/
/*

Description:

QDEF dimension, measure and additional columns
CR LON#20209 Nov 2007
*/


CREATE VIEW dbo.V_API_QDEF_DIM_COLS_DETAILS_ALL
AS
SELECT 
	dbo.uf_GetParent_as_at('$CMP_QDF',
				     q_fldrs.oid,
				     CASE WHEN q_fldrs.dt_before > convert(datetime,'9999-12-30',20) 
						THEN convert(datetime,'9999-12-30',20)
			           ELSE q_fldrs.dt_before
				     END)  oid,
	dbo.uf_GetParentName_as_at('$CMP_QDF',
					   q_fldrs.oid,
				     	   CASE WHEN q_fldrs.dt_before > convert(datetime,'9999-12-30',20) 
						   THEN convert(datetime,'9999-12-30',20)
			           	   ELSE q_fldrs.dt_before
				     	   END) default_name,
	dbo.uf_identifier_value_as_at(
		dbo.uf_GetParent_as_at('$CMP_QDF',
						q_fldrs.oid,
				     		CASE WHEN q_fldrs.dt_before > convert(datetime,'9999-12-30',20) 
							THEN convert(datetime,'9999-12-30',20)
			           		ELSE q_fldrs.dt_before
				     		END) ,
		'$SYS_LBL',
		CASE WHEN q_fldrs.dt_before > convert(datetime,'9999-12-30',20) 
			THEN convert(datetime,'9999-12-30',20)
		ELSE q_fldrs.dt_before
		END) table_name,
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
	dbo.uf_identifier_value_as_at(q_rep.oid,
					      '$SYS_LBL',
				     		CASE WHEN q_fldrs.dt_before > convert(datetime,'9999-12-30',20) 
							THEN convert(datetime,'9999-12-30',20)
			           		ELSE q_fldrs.dt_before
				     		END) col_name,
	dbo.uf_property_of_class_as_at(q_rep.oid,
						 '$IFF_ROLE',
				     		CASE WHEN q_fldrs.dt_before > convert(datetime,'9999-12-30',20) 
							THEN convert(datetime,'9999-12-30',20)
			           		ELSE q_fldrs.dt_before
				     		END) field_role,
	q_fldrs.dt_on_or_after start_date,
	q_fldrs.dt_before	 end_date
FROM
	wos_all_history AS q_fldrs
	JOIN abos AS a_objs
	ON   a_objs.p_wo  = q_fldrs.oid
	JOIN abos AS a_dim
	ON   a_dim.p_wo   = q_fldrs.oid
	JOIN wos_all AS q_dim
	ON   q_dim.oid 	= a_dim.c_wo
	JOIN wos_all AS q_objs
	ON   q_objs.oid = a_objs.c_wo
      JOIN abos AS a_cbe
	ON   a_cbe.p_wo   = q_objs.oid
	JOIN wos_all AS q_cbe
	ON   q_cbe.oid 	=  a_cbe.c_wo
	JOIN abos AS a_rep
	ON   a_rep.p_wo   = q_objs.oid
	JOIN wos_all AS q_rep
	ON   q_rep.oid = a_rep.c_wo
WHERE
	    q_cbe.obj_typ   = '$CBE'
	AND q_fldrs.obj_typ = '$QD_DIM'
	AND q_dim.obj_typ   = '$DIMENSION'
	AND q_objs.obj_typ  = '$QD_OBJ'
	AND q_rep.obj_typ   = '$QD_COL'
	AND a_dim.ass_typ   = '$DIM_CDIM'
	AND a_objs.ass_typ  = '$CMP_CDIM'
	AND a_rep.ass_typ   = '$REP_OBJ'
	AND a_cbe.ass_typ   = '$ASS_DIM'
UNION ALL
SELECT 
	dbo.uf_GetParent_as_at('$CMP_QDF',
				     q_fldrs.oid,
				     CASE WHEN q_fldrs.dt_before > convert(datetime,'9999-12-30',20) 
						THEN convert(datetime,'9999-12-30',20)
			           ELSE q_fldrs.dt_before
				     END)  oid,
	dbo.uf_GetParentName_as_at('$CMP_QDF',
					   q_fldrs.oid,
				     	   CASE WHEN q_fldrs.dt_before > convert(datetime,'9999-12-30',20) 
						   THEN convert(datetime,'9999-12-30',20)
			           	   ELSE q_fldrs.dt_before
				     	   END) default_name,
	dbo.uf_identifier_value_as_at(
		dbo.uf_GetParent_as_at('$CMP_QDF',
						q_fldrs.oid,
				     		CASE WHEN q_fldrs.dt_before > convert(datetime,'9999-12-30',20) 
							THEN convert(datetime,'9999-12-30',20)
			           		ELSE q_fldrs.dt_before
				     		END) ,
		'$SYS_LBL',
		CASE WHEN q_fldrs.dt_before > convert(datetime,'9999-12-30',20) 
			THEN convert(datetime,'9999-12-30',20)
		ELSE q_fldrs.dt_before
		END) table_name,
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
	dbo.uf_identifier_value_as_at(q_rep.oid,
					      '$SYS_LBL',
				     		CASE WHEN q_fldrs.dt_before > convert(datetime,'9999-12-30',20) 
							THEN convert(datetime,'9999-12-30',20)
			           		ELSE q_fldrs.dt_before
				     		END) col_name,
	dbo.uf_property_of_class_as_at(q_rep.oid,
						 '$IFF_ROLE',
				     		CASE WHEN q_fldrs.dt_before > convert(datetime,'9999-12-30',20) 
							THEN convert(datetime,'9999-12-30',20)
			           		ELSE q_fldrs.dt_before
				     		END) field_role,
	q_fldrs.dt_on_or_after start_date,
	q_fldrs.dt_before	 end_date
FROM
	wos_all_history 	q_fldrs,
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
	AND a_dim.p_wo   = q_fldrs.oid
	AND a_dim.c_wo   = q_dim.oid
	AND a_cbe.p_wo   = q_objs2.oid
	AND a_cbe.c_wo   = q_cbe.oid
	AND a_rep.p_wo   = q_objs2.oid
	AND a_rep.c_wo   = q_rep.oid
	AND q_cbe.obj_typ   = '$CBE'
	AND q_fldrs.obj_typ = '$QD_DIM'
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

