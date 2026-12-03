

CREATE VIEW dbo.V_API_ALL_DB_OBJECTS_ALL
AS
SELECT * FROM v_api_tds_measures_all
UNION ALL
SELECT * FROM v_api_tds_dim_roles_all
UNION ALL
SELECT * FROM v_api_tds_dim_all

