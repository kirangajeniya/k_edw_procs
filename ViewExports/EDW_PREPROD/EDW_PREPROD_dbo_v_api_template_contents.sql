
CREATE VIEW dbo.v_api_template_contents AS
SELECT 	cate.default_name category_name,
	ctid.subject_id category_id, 
	t.default_name template_name,
	tid.subject_id template_id,
	s.string_value,
	s.record_ord,
	cid.subject_id context_id
FROM 	abos a
	JOIN wos_all t 
	ON   t.oid = a.c_wo
	JOIN mdm_contextt c 
	ON   c.subject = t.oid
	JOIN attributet r 
	ON   r.subject = c.recd_or_link
	JOIN stringobjectt s 
	ON   s.object_id = r.object_id
	JOIN mdm_subjectt cid 
	ON   cid.object_id = c.context
	JOIN mdm_subjectt tid 
	ON   tid.object_id = t.oid
	JOIN abos ct 
	ON   ct.p_wo = t.oid
	AND  ct.ass_typ = '$CAT_TMPLT'
	JOIN mdm_subjectt ctid 
	ON   ctid.object_id = ct.c_wo
	JOIN wos_all cate 
	ON   cate.oid = ct.c_wo
WHERE 
	a.ass_typ='$OF_SBJTYP' 
AND 	a.p_wo='$ST_TEMPL'

