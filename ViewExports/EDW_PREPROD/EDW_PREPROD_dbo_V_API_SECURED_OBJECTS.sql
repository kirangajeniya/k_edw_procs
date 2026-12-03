

CREATE VIEW dbo.V_API_SECURED_OBJECTS
AS
SELECT
	a.*
FROM
	dbo.v_api_secured_objects_all a
WHERE
	a.end_date > getdate()
AND   a.start_date <= getdate()

