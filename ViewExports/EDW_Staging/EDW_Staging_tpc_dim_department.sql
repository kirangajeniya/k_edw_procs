
CREATE VIEW [tpc].[dim_department]
AS
SELECT	dep.department_key
		,dep.department_name
FROM tpc.department dep 
WHERE EXISTS (SELECT department_key FROM tpc.dim_department_year_of_account sub WHERE sub.department_key = dep.department_key)

