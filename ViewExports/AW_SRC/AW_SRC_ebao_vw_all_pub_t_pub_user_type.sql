----CLMCBAU-817
CREATE   VIEW ebao.vw_all_pub_t_pub_user_type
AS
SELECT 
	[user_type],
	[type_name],
	[party_role_code],
	[home_page],
	[record_usage],
	[insert_by],
	[update_by],
	[insert_time],
	[update_time],
	[region_source]
FROM [AW_SRC].[ebao].[pub_t_pub_user_type]

