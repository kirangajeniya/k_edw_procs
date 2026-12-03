
/********************************************/
/*	v38. Ownership of an object   */
/********************************************/
/*

Description:

Who owns what.

*/

CREATE VIEW dbo.V_API_OWNERSHIP_ALL
AS /* access rights*/
SELECT 
owner.default_name owner_name,
owner.oid owner_oid,
owned.default_name owned_name,
owned.oid owned_oid,
owned.obj_typ owned_object_type,
owned.dt_on_or_after start_date,
owned.dt_before end_date
FROM 
     wos_all AS owned
JOIN wos_all AS owner
ON   owner.oid = owned.owner
WHERE
     owned.owner IS NOT NULL

