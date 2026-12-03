
CREATE  VIEW dbo.v_api_link AS
SELECT  con.default_name context_name,
	l.default_name link_name,
	p.default_name parent_name, 
	c.default_name child_name,
	v.thing2 parent_oid, 
	v.thing3 child_oid,
	t.context context_id,
	v.object_id link_oid,
	l.oid link_type_oid
FROM 	thingt v
	JOIN wos_all l 
	ON   l.oid = v.thing1
	JOIN wos_all p 
	ON   p.oid  = v.thing2
	JOIN wos_all c 
	ON   c.oid = v.thing3
	JOIN mdm_contextt t 
	ON   t.recd_or_link = v.object_id
	JOIN wos_all cON 
	ON   con.oid = t.context
WHERE 	v.entity_type='$VABO' 
AND 	(v.start_date <= getdate() AND getdate() < v.END_date)

