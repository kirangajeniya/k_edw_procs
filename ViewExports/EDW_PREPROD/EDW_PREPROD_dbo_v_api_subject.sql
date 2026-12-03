
CREATE VIEW dbo.v_api_subject as 
SELECT 	p.default_name category,
	CASE (t.status & 4)
	 WHEN 0 THEN '$VALID'
	 ELSE '$INVALID'
	END  status_valid,
	CASE (t.status & 2)
	 WHEN 0 THEN '$NOTAUTHORIZED'
	 ELSE '$AUTHORIZED'
	END status_authorized,
	w.default_name subject_name,
	con.default_name context_name,
	c.subject subject_oid,
	t.object_id record_oid,
	subid.subject_id subject_id
FROM 
	mdm_contextt c
	JOIN thingt t 
	ON   t.object_id = c.recd_or_link
	JOIN wos_all w 
	ON   w.oid = c.subject
	JOIN wos_all cON 
	ON   con.oid = c.context
	JOIN abos a 
	ON   a.c_wo = c.subject
	AND  a.ass_typ = '$MGR_CAT'
	JOIN wos_all p 
	ON   p.oid = a.p_wo
	JOIN mdm_subjectt subid 
	ON   subid.object_id = c.subject
WHERE
	c.recd_or_link_IND = 'R'

