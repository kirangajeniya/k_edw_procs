
/********************************************/
/*	v23. Information Warehouse	    */
/********************************************/
/*

Description:

Information Warehouse objects

*/


CREATE VIEW dbo.V_API_WAREHOUSE_ALL
 AS
SELECT
	iwh.default_name 	iwh_name,
	iwh.oid			iwh_id,
	iwh.dt_on_or_after	start_date,
	iwh.dt_before		end_date
FROM
	wos_all_history 			iwh
WHERE
	iwh.obj_typ='$IWH'

