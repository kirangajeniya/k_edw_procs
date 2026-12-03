
/********************************************/
/*            V2. Properties                */
/********************************************/
/*

Description:

This query will select all objects in Kalido that have properties.

*/

CREATE VIEW dbo.V_API_POSESSION_PTY_ALL AS
SELECT 
	pty.default_name		property_name,
	att.text_value 		object_name,
	pty.oid			property_id,
	att.subject			object_id,
	att.object_id		posession_id,
	att.start_date,
	att.end_date
FROM
	ptys 	 	pty,
	attributet 	att
WHERE
	pty.oid = att.pty
AND	att.value_type = 'Y'

