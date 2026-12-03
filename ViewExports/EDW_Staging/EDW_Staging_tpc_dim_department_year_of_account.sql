
CREATE VIEW tpc.dim_department_year_of_account
AS
SELECT	dyoa.department_year_of_account_key
		,dyoa.department_key
		,dyoa.year_of_account_key
		,dyoa.class_of_business_key
		,dyoa.t2_line_of_business_key
FROM tpc.department_year_of_account dyoa 
WHERE EXISTS (SELECT department_year_of_account_key FROM tpc.finance_data_view sub WHERE sub.department_year_of_account_key = dyoa.department_year_of_account_key)
OR	EXISTS (SELECT department_year_of_account_key FROM tpc.committed_premium sub WHERE sub.department_year_of_account_key = dyoa.department_year_of_account_key)
OR	EXISTS (SELECT department_year_of_account_key FROM tpc.technical_provisions sub WHERE sub.department_year_of_account_key = dyoa.department_year_of_account_key)
OR	EXISTS (SELECT department_year_of_account_key FROM tpc.event_specific_ibnr_adjustment sub WHERE sub.department_year_of_account_key = dyoa.department_year_of_account_key)

