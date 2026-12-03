

CREATE VIEW dbo.V_API_CDI_AGG AS
SELECT 
	agg_cdi.default_name 	agg_name,
	agg_cdi.oid 		agg_id,
	cdi.default_name	measure,
	cdi.oid			measure_id,
	agg_be.be_name		be_name,
	agg_be.be_id		be_id,
	agg_be.cbe_name		cbe_name,
	agg_be.cbe_id		cbe_id,
	agg_cdi.dt_on_or_after start_date,
	agg_cdi.dt_before end_date
FROM
	wos_all AS cdi
	JOIN abos AS agg_abo
	ON   agg_abo.p_wo=cdi.oid
	JOIN wos_all AS agg_cdi
	ON   agg_cdi.oid=agg_abo.c_wo
	LEFT OUTER JOIN
		(SELECT bes.oid be_id,
			cbe.oid cbe_id,
			app_con.p_wo cdi_id,
			bes.default_name be_name,
			cbe.default_name cbe_name,
			bes.dt_on_or_after,
			bes.dt_before
		FROM 	abos cbe_abo , 
			abos app_con,
			abos con_val,
			wos_all		bes,
			wos_all		cbe
		WHERE cbe_abo.ass_typ='$CLSN_BE' 
		AND   app_con.ass_typ='$CON_APL' 
		AND   con_val.ass_typ='$CON_VAL' 
		AND app_con.c_wo=con_val.p_wo
		AND con_val.c_wo=bes.oid
		AND cbe_abo.c_wo=bes.oid
		AND cbe_abo.p_wo=cbe.oid
	     ) agg_be
	  ON  agg_cdi.oid = agg_be.cdi_id
	 AND  agg_be.dt_on_or_after <= getdate()
	 AND  agg_be.dt_before  > getdate()	
WHERE
	    agg_cdi.obj_typ = '$CDI'
	AND agg_cdi.dt_on_or_after <= getdate()
	AND agg_cdi.dt_before > getdate()
	AND agg_abo.ass_typ = '$CLSN_DI'
	AND cdi.obj_typ	  = '$CDI'		/* Added check on obj_typ */
	AND dbo.uf_property_of_class(agg_cdi.oid,'$CDI_TYPE') = '$DERIV_AGG'

