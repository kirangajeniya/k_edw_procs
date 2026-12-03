
/********************************************/
/*       V5. IFD's                          */
/********************************************/
/*

Description:

Information on File definitions.
Includes the analysis dataset name if it is a transaction load.
*/

CREATE VIEW dbo.V_API_FILE_DEFS_DETAIL_ALL AS
SELECT
	ads.oid 	 	ads_id,
	ifd_assoc.c_wo 	ifd_id,
	ads.default_name 	ads_name,
	ifd_assoc.dt_on_or_after start_date,
	ifd_assoc.dt_before end_date
FROM
	wos_all_history ads
	JOIN abos AS ifd_assoc
	ON   ifd_assoc.p_wo=ads.oid
WHERE 
	ads.obj_typ='$ADSET'

