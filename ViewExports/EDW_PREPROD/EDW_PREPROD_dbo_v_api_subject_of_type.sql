
CREATE VIEW dbo.v_api_subject_of_type AS
SELECT 	p.oid type_id, 
	p.default_name parent_name,
       	w.oid object_id,
       	w.dt_on_or_after,
       	w.dt_before,
	w.obj_typ,
	w.default_name_id,
	w.default_name,
	w.record_creation,
	w.display_order,
	w.wacl,
	w.racl,
	w.status,
	w.owner,
	w.edit_level,
	w.record_termination
FROM   	wos_all w
	JOIN abos a 
       	ON   a.c_wo = w.oid
	AND  a.ass_typ = '$OF_SBJTYP'
	JOIN wos_all p 
	ON   p.oid = a.p_wo

