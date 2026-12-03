

CREATE VIEW dbo.V_API_ASS_ATT
 AS
SELECT
	att.oid 		oid,
	att.default_name 	default_name,
	a.p_wo		obj,
	p.pty			pty,
	att.dt_on_or_after start_date,
	att.dt_before	 end_date
FROM
	wos_all AS att
	JOIN abos AS a
	ON   a.c_wo = att.oid
	LEFT OUTER JOIN
	(SELECT atr.subject obj, atr.start_date dt_on_or_after, atr.end_date dt_before,
		  atr.pty pty
	  FROM  attributet atr
	  WHERE atr.value_type = 'Y'
	  AND   atr.pty = '$IFF_ROLE'
	) p 
	ON p.obj = a.p_wo
	AND p.dt_on_or_after <= getdate()
	AND p.dt_before > getdate()	
WHERE
	    a.ass_typ IN ('$ASS_NS','$ASS_CIC')
	AND a.dt_on_or_after <= getdate()
	AND a.dt_before > getdate()	
	AND att.dt_on_or_after <= getdate()
	AND att.dt_before > getdate()

