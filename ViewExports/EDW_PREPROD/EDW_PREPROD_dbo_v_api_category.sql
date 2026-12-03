
CREATE VIEW dbo.v_api_category AS 
SELECT 	s.oid object_id,
       	s.dt_on_or_after,
       	s.dt_before,
	s.obj_typ,
	s.default_name_id,
	s.default_name,
	s.record_creation,
	s.display_order,
	s.wacl,
	s.racl,
	s.status,
	s.owner,
	s.edit_level,
	s.record_termination
FROM   wos_all s
       JOIN abos a
       ON a.c_wo = s.oid
WHERE  a.ass_typ = '$OF_SBJTYP'
AND    a.p_wo = '$ST_CATEG'

