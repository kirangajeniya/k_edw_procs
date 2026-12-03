
CREATE  VIEW dbo.v_api_workflow_status AS 
SELECT 
	party_name, 
	email_addr, 
	context_name, 
	category_name, 
	SUM(CASE status_valid WHEN '$VALID' THEN 1 ELSE 0 END) Status_Valid_Count,
	SUM(CASE status_valid WHEN '$INVALID' THEN 1 ELSE 0 END) Status_InValid_Count,
	SUM(CASE status_authorized WHEN '$AUTHORIZED' THEN 1 ELSE 0 END) Status_Authorized_Count,
	SUM(CASE status_authorized WHEN '$NOTAUTHORIZED' THEN 1 ELSE 0 END) Status_NotAuthorized_Count
FROM
	v_api_workflow
WHERE 
	context_name <> 'System Context'
GROUP BY
	party_name, email_addr, context_name, category_name
HAVING
	SUM(CASE status_valid WHEN '$INVALID' THEN 1 ELSE 0 END) > 0 OR 
	SUM(CASE status_authorized WHEN '$NOTAUTHORIZED' THEN 1 ELSE 0 END) > 0

