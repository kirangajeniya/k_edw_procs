
CREATE VIEW dbo.V_API_RECORD
AS 
(
select  p.default_name category, 
	CASE (CASE WHEN t.status IS NULL THEN 0 ELSE t.status & 4 END)
	 WHEN 0 THEN '$VALID'
	 ELSE '$INVALID'
	END status_valid,
	CASE (CASE WHEN t.status IS NULL THEN 0 ELSE t.status & 2 END)
	 WHEN 0 THEN '$NOTAUTHORIZED'
	 ELSE '$AUTHORIZED'
	END status_authorized,
	w.default_name subject_name, 
	con.default_name context_name, 
	con.oid context_oid, 
	conid.subject_id context_id, 
	c.subject subject_oid, 
	subid.subject_id subject_id, 
	p.oid category_oid, 
	catid.subject_id category_id,
	c.recd_or_link,
	c.display_atts display_atts,
	t.edit_level
FROM 
	mdm_contextt c
	JOIN thingt t 
	ON   t.object_id = c.recd_or_link
	AND  t.start_date <= getdate() 
	AND  t.END_date > getdate()
	JOIN wos_all w 
	ON   w.oid = c.subject
	AND  w.dt_on_or_after <= getdate() 
	AND  w.dt_before > getdate()
	JOIN wos_all con 
	ON   con.oid = c.context
	JOIN abos a 
	ON   a.c_wo = c.subject
	AND  a.ass_typ='$MGR_CAT'
	AND  a.dt_on_or_after <= getdate() 
	AND  a.dt_before > getdate()
	JOIN wos_all p 
	ON   p.oid = a.p_wo
	AND  p.dt_on_or_after <= getdate() 
	AND  p.dt_before > getdate()
	JOIN mdm_subjectt conid 
	ON   conid.object_id  = con.oid
	JOIN mdm_subjectt subid 
	ON   subid.object_id  = c.subject
	JOIN mdm_subjectt catid 
	ON   catid.object_id = p.oid
WHERE
 	c.recd_or_link_IND='R'
AND	(t.status is null or t.status & 8 = 0 ))

