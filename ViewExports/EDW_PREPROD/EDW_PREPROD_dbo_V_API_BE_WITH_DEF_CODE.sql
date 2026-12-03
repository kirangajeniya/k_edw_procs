

CREATE VIEW dbo.V_API_BE_WITH_DEF_CODE AS
SELECT 
	be.*,
 att.object_id  attrib_class_name,
 att.Class_id    attrib_class_id,
 att.text_value  text_val
FROM
      v_api_be_all AS be
 JOIN attributet as att
 ON   att.subject = be.be_id
 AND  att.start_date <= getdate()
 AND  att.end_date > getdate()
 JOIN abos AS rcd_ns
 ON   rcd_ns.p_wo = be.cbe_id
 AND  rcd_ns.c_wo=att.class_id
 AND  rcd_ns.ass_typ='$RCD_NS'
 AND  rcd_ns.display_order=0
 AND  rcd_ns.dt_on_or_after <= getdate()
 AND  rcd_ns.dt_before  > getdate()

