

CREATE VIEW dbo.V_API_QDEF_MSR_COLS_ALL
AS /* Measure columns */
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
	q_fldrs.oid			flrd_oid,
	q_fldrs.default_name	flrd_default_name,
	q_msr.oid			msr_oid,
	q_msr.default_name	msr_default_name,
	q_rep.oid			rep_oid,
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
						 END) col_type,
	q_fldrs.dt_on_or_after start_date,
	q_fldrs.dt_before	 end_date
FROM
	wos_all_history AS q_fldrs
	JOIN abos AS a_msr
	ON   a_msr.p_wo = q_fldrs.oid
	JOIN wos_all AS q_msr
	ON   q_msr.oid = a_msr.c_wo
	JOIN abos AS a_rep
	ON   a_rep.p_wo  = q_fldrs.oid
	JOIN wos_all AS q_rep
	ON   q_rep.oid = a_rep.c_wo
WHERE
	    q_fldrs.obj_typ = '$QD_MSR'
	AND a_rep.ass_typ   = '$REP_OBJ'
	AND q_msr.obj_typ   = '$CDI'
	AND a_msr.ass_typ   = '$ASS_MSR'

