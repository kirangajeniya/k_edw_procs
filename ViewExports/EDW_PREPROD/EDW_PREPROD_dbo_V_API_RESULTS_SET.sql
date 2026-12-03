

CREATE VIEW dbo.V_API_RESULTS_SET
 AS
SELECT
	rset.oid		oid,
	rset.default_name 	default_name,
	dbo.uf_identifier_value(rset.oid,'$SYS_LBL') sys_lbl,
	qdef.p_wo 		qdef_oid,
        case rset.status                 --- added KP 15/6
         WHEN '503316484' THEN 'SHOP'
         WHEN '503316481' THEN 'TABLE'
         WHEN '503316487' THEN 'VIEW'
        END result_type,
	ot.output_name,
	rset.dt_on_or_after start_date,
	rset.dt_before end_date
FROM
	wos_all AS rset
	JOIN abos AS qdef
	ON   qdef.c_wo=rset.oid
	AND  qdef.ass_typ = '$DER_RST'
	AND  qdef.dt_on_or_after <= getdate()
	AND  qdef.dt_before  > getdate()
	JOIN 
	 (SELECT att.subject obj, 
		   att.class_id cls, 
		   att.start_date dt_on_or_after, 
		   att.end_date dt_before
	  FROM   attributet att
	  WHERE  att.class_id = '$RST_TYPE'
	 ) p
      ON   p.obj = rset.oid
	AND  p.dt_on_or_after <= getdate()
	AND  p.dt_before  > getdate()
	JOIN
	 (SELECT att.subject obj, 
		   att.class_id cls, 
		   att.text_value output_name,
		   att.start_date dt_on_or_after, 
		   att.end_date dt_before
	  FROM   attributet att
	  WHERE  att.class_id = '$FILE_NAME'
	 ) ot
      ON   ot.obj = rset.oid
	AND  ot.dt_on_or_after <= getdate()
	AND  ot.dt_before  > getdate()
WHERE
	    rset.obj_typ = '$RST'
	AND rset.dt_on_or_after <= getdate()
	AND rset.dt_before > getdate()

