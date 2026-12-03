

/********************************************/
/*         v34 Definitions view	     	    */
/********************************************/
/* 1.8 */
/*
Definition views
*/


CREATE VIEW dbo.V_API_DEFINITIONS_ALL 
AS
SELECT
	d.subject object_id,
      dbo.uf_identifier_value_as_at(d.subject,
						'$NAME',
						CASE WHEN d.end_date > convert(datetime,'9999-12-30',20) 
							THEN convert(datetime,'9999-12-30',20)
			         		ELSE d.end_date
						END ) object_name,
	d.memo_value memo_val,
	d.start_date,
	d.end_date
FROM
	attributet d
WHERE
	d.class_id = '$DEFN'
AND   d.value_type = 'M'

