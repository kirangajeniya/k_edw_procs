

CREATE VIEW dbo.V_API_CDI_CALC AS
SELECT 
	cdi.default_name 	cdi_name,
	cdi.oid 		cdi_id,
	msr.default_name 	calc_name,
	msr.oid 		calc_id,
	calc_assoc.ass_typ,
	msr.dt_on_or_after start_date,
	msr.dt_before end_date
FROM
	     wos_all AS msr
	JOIN abos AS calc_assoc
	ON   calc_assoc.p_wo=msr.oid
	JOIN wos_all AS cdi
	ON   cdi.oid=calc_assoc.c_wo
WHERE
	    msr.obj_typ='$CDI'
	AND msr.dt_on_or_after <= getdate()
	AND msr.dt_before > getdate()
	AND calc_assoc.ass_typ IN ('$DER_DI','$CDI_FRM')
	AND EXISTS (SELECT 'x'
	  FROM   attributet att
	  WHERE  att.pty  ='$DERIV_FML'
	  AND    att.value_type = 'Y'
	  AND    att.start_date <= getdate()
	  AND    att.end_date  > getdate()	
	  AND    att.subject=msr.oid)

