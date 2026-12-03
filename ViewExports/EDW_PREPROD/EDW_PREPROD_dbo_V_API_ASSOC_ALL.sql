

/********************************************/
/*       V20. Assocs                        */
/********************************************/
/*

Description:

Associations full info
*/


CREATE VIEW dbo.V_API_ASSOC_ALL
 AS
SELECT
	abos.ass_typ	assoc_type_id,
	abos.p_wo		parent_id,
	abos.c_wo 		child_id,
	abos.dt_on_or_after start_date,
	abos.dt_before	  end_date
FROM
	abos

