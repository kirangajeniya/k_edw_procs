
CREATE VIEW dbo.v_api_link_type AS
SELECT 
	s.subject_id,
	l.oid object_id,
       	l.dt_on_or_after,
       	l.dt_before,
	l.obj_typ,
	l.default_name_id,
	l.default_name,
	l.record_creation,
	l.display_order,
	l.wacl,
	l.racl,
	l.status,
	l.owner,
	l.edit_level,
	l.record_termination
FROM 	abos a 
	JOIN wos_all l
	ON l.oid = a.c_wo
	JOIN mdm_subjectt s 
	ON s.object_id=l.oid
WHERE 	a.p_wo='$ST_LNKTYP'
AND	a.ass_typ='$OF_SBJTYP'

