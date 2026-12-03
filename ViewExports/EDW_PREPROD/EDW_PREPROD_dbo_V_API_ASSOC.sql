

CREATE VIEW dbo.V_API_ASSOC AS
SELECT
	a.*
FROM
	dbo.v_api_assoc_all a
WHERE
	a.end_date > getdate()
AND   a.start_date <= getdate()

