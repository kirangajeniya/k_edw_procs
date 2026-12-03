
/* 05/06/03 - correct date check on p */

CREATE VIEW dbo.V_API_ASS_ATT_ALL
 AS /* if a attribute, oid or code is present */
SELECT
	att.oid 		oid,
	att.default_name 	default_name,
	a.p_wo		obj,
	p.pty			pty,
	att.dt_on_or_after start_date,
	att.dt_before	 end_date
FROM
	wos_all_history AS att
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
WHERE
	    a.ass_typ IN ('$ASS_NS','$ASS_CIC')

