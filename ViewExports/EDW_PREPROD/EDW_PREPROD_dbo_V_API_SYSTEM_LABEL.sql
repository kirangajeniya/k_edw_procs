
CREATE VIEW DBO.V_API_SYSTEM_LABEL AS
SELECT
	ob.oid 	 	object_id,
	ob.default_name   object_name,
	att.text_value    system_label,
	att.start_date,
	att.end_date
FROM
	attributet att
	JOIN wos_all ob
      ON   ob.oid=att.subject
WHERE
	att.class_id='$SYS_LBL'
AND   att.start_date <= getdate()
AND   att.end_date > getdate()
AND   ob.dt_on_or_after <= getdate()
AND   ob.dt_before > getdate()

