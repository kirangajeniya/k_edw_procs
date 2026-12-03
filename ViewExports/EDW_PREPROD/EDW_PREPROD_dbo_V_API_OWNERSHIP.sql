

CREATE VIEW dbo.V_API_OWNERSHIP
 AS
SELECT
	a.*
FROM
	dbo.v_api_ownership_all a
WHERE
	a.end_date > getdate()
AND   a.start_date <= getdate()

