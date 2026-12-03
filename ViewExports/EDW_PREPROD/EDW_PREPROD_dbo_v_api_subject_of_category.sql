
CREATE VIEW dbo.v_api_subject_of_category AS
SELECT
	c.default_name category_name,
	c.oid category_oid,
	pid.subject_id subject_id,
	p.default_name subject_name,
	p.oid subject_oid,
	cid.subject_id category_id
FROM  	abos a 
      	JOIN wos_all c 
	ON   c.oid = a.p_wo
	JOIN wos_all p 
	ON   p.oid = a.c_wo
	JOIN mdm_subjectt cid 
	ON   cid.object_id = c.oid
	JOIN mdm_subjectt pid 
	ON   pid.object_id = p.oid
WHERE  	a.ass_typ='$MGR_CAT'

