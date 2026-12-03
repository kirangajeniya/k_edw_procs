

CREATE VIEW dbo.V_API_QDEF_MSR_COLS
 AS
SELECT
	dbo.uf_GetParent('$CMP_QDF',q_fldrs.oid)  oid,
	dbo.uf_GetParentName('$CMP_QDF',q_fldrs.oid) default_name,
	dbo.uf_identifier_value(dbo.uf_GetParent('$CMP_QDF',q_fldrs.oid) ,'$SYS_LBL') table_name,
	q_fldrs.oid			flrd_oid,
	q_fldrs.default_name	flrd_default_name,
	q_msr.oid			msr_oid,
	q_msr.default_name	msr_default_name,
	q_rep.oid			rep_oid,
	q_rep.default_name	rep_default_name,
	dbo.uf_identifier_value(q_rep.oid,'$SYS_LBL') col_name,
	dbo.uf_property_of_class(q_rep.oid,'$IFF_ROLE') col_type,
	q_fldrs.dt_on_or_after start_date,
	q_fldrs.dt_before	 end_date
FROM
	wos_all AS q_fldrs
	JOIN abos AS a_msr
	ON   a_msr.p_wo = q_fldrs.oid
	AND  a_msr.dt_on_or_after <= getdate()
	AND  a_msr.dt_before  >  getdate()	
	JOIN wos_all AS q_msr
	ON   q_msr.oid = a_msr.c_wo
	AND  q_msr.dt_on_or_after <= getdate()
	AND  q_msr.dt_before  >  getdate()	
	JOIN abos AS a_rep
	ON   a_rep.p_wo  = q_fldrs.oid
	AND  a_rep.dt_on_or_after <= getdate()
	AND  a_rep.dt_before  >  getdate()	
	JOIN wos_all AS q_rep
	ON   q_rep.oid = a_rep.c_wo
	AND  q_rep.dt_on_or_after <= getdate()
	AND  q_rep.dt_before  >  getdate()	
WHERE
	    q_fldrs.obj_typ = '$QD_MSR'
	AND q_fldrs.dt_on_or_after <= getdate()
	AND q_fldrs.dt_before > getdate()
	AND a_rep.ass_typ   = '$REP_OBJ'
	AND q_msr.obj_typ   = '$CDI'
	AND a_msr.ass_typ   = '$ASS_MSR'

