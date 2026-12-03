
/********************************************/
/*       V28. CBE invs                      */
/********************************************/
/*

Description:

The number of involutions for a cbe
*/

CREATE VIEW dbo.V_API_CBE_INVS_ALL
AS
SELECT 
		dsc.subject cbe_id,
		dsc.int_value no_inv,
		dsc.start_date,
		dsc.end_date
	FROM
		attributet dsc
	WHERE 
		dsc.class_id   = '$NR_INVS'

