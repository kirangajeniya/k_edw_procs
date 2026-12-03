
CREATE VIEW dbo.V_API_RECORD_WITH_DELETES_SUP AS 
 SELECT p.default_name category, 
 CASE (CASE WHEN t.status IS NULL THEN 0 ELSE t.status & 4 END)
  WHEN 0 THEN '$VALID'
  ELSE '$INVALID'
 END status_valid,
 CASE (CASE WHEN t.status IS NULL THEN 0 ELSE t.status & 2 END)
  WHEN 0 THEN '$NOTAUTHORIZED'
  ELSE '$AUTHORIZED'
 END status_authorized,
 CASE WHEN w.dt_before<getdate() THEN '$DESTROYED' 
 ELSE (CASE  (CASE WHEN t.status IS NULL THEN 0 ELSE t.status & 8 END)
  WHEN 0 THEN '$CURRENT'
  ELSE '$DELETED' END)
 END status_deleted,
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
 t.edit_level,
 w.dt_before
FROM 
 mdm_contextt c
 JOIN thingt t 
 ON   t.object_id = c.recd_or_link
 JOIN wos_all w 
 ON   w.oid = c.subject
 JOIN wos_all con 
 ON   con.oid = c.context
 JOIN abos a 
 ON   a.c_wo = c.subject
 AND  a.ass_typ IN ('$MGR_CAT','$MGR_XCAT')
 JOIN wos_all p 
 ON   p.oid = a.p_wo
 JOIN mdm_subjectt conid 
 ON   conid.object_id  = con.oid
 JOIN mdm_subjectt subid 
 ON   subid.object_id  = c.subject
 JOIN mdm_subjectt catid 
 ON   catid.object_id = p.oid
WHERE
  c.recd_or_link_IND='R'

