

CREATE VIEW dbo.V_API_FILE_DEFS_DETAIL AS
SELECT
	ads.oid 	 	ads_id,
	ifd_assoc.c_wo 	ifd_id,
	ads.default_name 	ads_name,
	ifd_assoc.dt_on_or_after start_date,
	ifd_assoc.dt_before end_date
FROM
	wos_all ads
	JOIN abos AS ifd_assoc
	ON   ifd_assoc.p_wo=ads.oid
	AND  ifd_assoc.dt_on_or_after <= getdate()
	AND  ifd_assoc.dt_before  >  getdate()	
WHERE 
	ads.obj_typ='$ADSET'
AND	ads.dt_on_or_after <= getdate()
AND   ads.dt_before > getdate()

