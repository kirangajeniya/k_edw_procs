

CREATE VIEW dbo.V_TDS_ERT AS 
SELECT 
	   tds.oid 			tds_oid,
	   tds.default_name 	tds_name,
	   ert.oid			ert_oid,
   	   ert.default_name 	ert_name,
	   ert_abo.dt_on_or_after	start_date,
	   ert_abo.dt_before		end_date
FROM 
	   wos_all AS ert
	   JOIN abos AS ert_abo
	   ON   ert_abo.c_wo=ert.oid
	   JOIN wos_all_history AS tds
	   ON   tds.oid=ert_abo.p_wo
WHERE
	       ert_abo.ass_typ='$ASS_XRT'
	   AND ert_abo.dt_on_or_after <= getdate()
	   AND ert_abo.dt_before  > 	getdate()	
	   AND tds.obj_typ='$ADSET'
	   AND tds.dt_on_or_after <= getdate()
	   AND tds.dt_before > getdate()

