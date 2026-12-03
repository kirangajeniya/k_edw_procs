


CREATE VIEW [support].[on_call_schedule_by_contact]
AS
SELECT 
	sch.month_name + ' ' + CONVERT(CHAR(2),DAY(sch.period_start_datetime)) AS [week_of],
	sch.period_start_datetime AS start_date,
	con.contact_name AS name,
	'[' + con.contact_email + '|'
	+ con.contact_email + ']' AS email,
	con.contact_number AS phone
FROM 
	support.on_call_schedule sch
INNER JOIN
	support.contact con
		ON sch.contact_key = con.contact_key
WHERE
	con.on_call_user = 1
	AND sch.period_end_datetime >= GETDATE()




