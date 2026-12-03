
/********************************************/
/*       V17. properties                    */
/********************************************/
/*

Description:

All Properties

*/

CREATE VIEW dbo.V_API_PROPERTY_ALL AS
SELECT 
	p.oid pty_id,
	p.default_name pty_name,
	p_assoc.cls cls_pty_id,
	cls_p.default_name cls_pty_name,
	p.dt_on_or_after start_date,
	p.dt_before end_date
FROM
	cls_ptys AS cls_p
	JOIN clsn_ptys AS p_assoc
	ON   p_assoc.cls=cls_p.oid
	JOIN ptys AS p
	ON   p.oid=p_assoc.pty

