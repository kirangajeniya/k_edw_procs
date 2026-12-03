CREATE VIEW [tpc].[dim_t2_line_of_business]
AS
SELECT	t2.t2_line_of_business_key
		,t2.t2_line_of_business_code
		,t2.t2_line_of_business_name
FROM tpc.t2_line_of_business t2
WHERE EXISTS (SELECT sub.t2_line_of_business_key FROM tpc.department_year_of_account sub WHERE sub.t2_line_of_business_key = t2.t2_line_of_business_key)
OR	  EXISTS (SELECT sub.t2_line_of_business_key FROM tpc.trial_balance sub WHERE sub.t2_line_of_business_key = t2.t2_line_of_business_key)
OR	  EXISTS (SELECT sub.t2_line_of_business_key FROM tpc.bulk_ibnr_adjustment sub WHERE sub.t2_line_of_business_key = t2.t2_line_of_business_key)

