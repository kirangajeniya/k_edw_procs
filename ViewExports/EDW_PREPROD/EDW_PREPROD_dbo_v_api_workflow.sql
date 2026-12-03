
CREATE  VIEW dbo.v_api_workflow AS
select 
	CASE (t.status & 4)
	 WHEN 0 THEN '$VALID'
	 ELSE '$INVALID'
	END status_valid,
	CASE (t.status & 2)
	 WHEN 0 THEN '$NOTAUTHORIZED'
	 ELSE '$AUTHORIZED'
	END status_authorized,
	w.default_name subject_name,
	cate.default_name category_name,
	party.default_name party_name,
	em.memo_val email_addr,
	s.state_name,
	con.default_name context_name
FROM
	mdm_wstatet s 
	JOIN mdm_contextt c 
	ON   s.record = c.recd_or_link 
	JOIN thingt t 
	ON   c.recd_or_link = t.object_id 
	JOIN wos_all w 
	ON   c.subject = w.oid
	JOIN wos_all cate 
	ON   s.category = cate.oid 
	JOIN wos_all party 
	ON   s.party = party.oid 
	JOIN wos_all con 
	ON   c.context = con.oid 
	LEFT OUTER JOIN
	(SELECT d.obj,
		d.memo_val
	 FROM   descriptor_details d
	 WHERE  d.cls = '$EMAIL' 
	 AND    d.dt_on_or_after < getdate() 
	 AND 	d.dt_before > getdate()
	) em 
	ON em.obj = party.oid

