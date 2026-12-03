

CREATE VIEW dbo.V_API_ALL_DB_OBJECTS
 AS
SELECT * FROM v_api_tds_measures
UNION ALL
SELECT * FROM v_api_tds_dim_roles
UNION ALL
SELECT * FROM v_api_tds_dim

