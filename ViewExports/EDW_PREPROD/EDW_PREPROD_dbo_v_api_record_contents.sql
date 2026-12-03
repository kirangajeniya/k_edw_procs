
CREATE VIEW dbo.v_api_record_contents AS
SELECT 
	con.default_name context_name,
	con.oid context_oid,	
	conid.subject_id context_id,
	subid.subject_id subject_id,
	catid.subject_id category_id	,
	s.string_value,
	s.record_ord,
	a.value_id descr,
	c.subject subject_oid,
	p.oid category_oid,
	a.subject record_oid,
	a.start_date start_date,
	a.END_date END_date
FROM 	mdm_contextt c
	JOIN thingt t 
	ON   t.object_id = c.recd_or_link
	JOIN wos_all w 
	ON   w.oid = c.subject
	JOIN wos_all cON 
	ON   con.oid = c.context
	JOIN abos x 
	ON   x.c_wo = c.subject
	AND  x.ass_typ = '$MGR_CAT'
	JOIN wos_all p 
	ON   p.oid = x.p_wo
	JOIN mdm_subjectt conid 
	ON   conid.object_id = con.oid
	JOIN mdm_subjectt subid 
	ON   subid.object_id = c.subject
	JOIN mdm_subjectt catid 
	ON   catid.object_id = p.oid
	JOIN attributet a 
	ON   a.subject = c.RECD_OR_LINK
	AND  a.class_id='$REC_CNTNT'
	JOIN stringobjectt s 
	ON   s.object_id = a.value_id
WHERE
 	c.recd_or_link_IND='R'

