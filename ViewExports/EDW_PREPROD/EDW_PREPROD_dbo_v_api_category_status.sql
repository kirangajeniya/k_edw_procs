
CREATE  VIEW dbo.v_api_category_status AS 
SELECT 
	v.category_id cat_id,
	v.context_name, 
	category, 
	SUM(CASE v.status_valid WHEN '$VALID' THEN 1 ELSE 0 END) Status_Valid_Count,
	SUM(CASE v.status_valid WHEN '$INVALID' THEN 1 ELSE 0 END) Status_InValid_Count,
	SUM(CASE v.status_authorized WHEN '$AUTHORIZED' THEN 1 ELSE 0 END) Status_Authorized_Count,
	SUM(CASE v.status_authorized WHEN '$NOTAUTHORIZED' THEN 1 ELSE 0 END) Status_NotAuthorized_Count
FROM
	v_api_record v
WHERE 
	v.context_name <> 'System Context'
GROUP BY
	v.category_id,v.context_name,v.category

