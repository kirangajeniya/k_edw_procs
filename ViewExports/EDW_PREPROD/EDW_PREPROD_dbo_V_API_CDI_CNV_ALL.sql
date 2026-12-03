

/* converted CDI's */


CREATE VIEW dbo.V_API_CDI_CNV_ALL AS
SELECT 
	cdi.default_name 	cdi_name,
	cdi.oid 		cdi_id,
	msr.default_name 	cnv_name,
	msr.oid 		cnv_id,
	uom_assoc.c_wo	to_cur,
	cdi.dt_on_or_after start_date,
	cdi.dt_before end_date
FROM
	wos_all_history cdi
	JOIN abos AS cnv_assoc
	ON   cnv_assoc.p_wo=cdi.oid
	JOIN wos_all AS msr
	ON   msr.oid=cnv_assoc.c_wo
	JOIN abos AS uom_assoc			
	ON   uom_assoc.p_wo=msr.oid
WHERE
	    cdi.obj_typ='$CDI'
	AND uom_assoc.ass_typ='$INV_DI'
	AND cnv_assoc.ass_typ='$CLSN_DI'
	AND EXISTS 
	(SELECT 'x'
	  FROM   attributet att
	  WHERE  att.pty ='$DERIV_CNV'
	  AND    att.subject=msr.oid
	)

