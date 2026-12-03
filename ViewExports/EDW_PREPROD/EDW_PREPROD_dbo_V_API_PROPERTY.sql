

CREATE VIEW dbo.V_API_PROPERTY AS
SELECT
	a.*
FROM
	dbo.v_api_property_all a
WHERE
	a.end_date > getdate()
AND   a.start_date <= getdate()

