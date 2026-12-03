---- CLMCBAU-727 Hotfix Branch

CREATE   VIEW ebao.vw_all_pub_t_pub_user_role
AS
SELECT 
	[id],
	[user_id],
	[role_id],
	[insert_by],
	[update_by],
	[insert_time],
	[update_time],
	[role_temp],
	[active_status],
	[single_role],
	[record_usage],	
	[region_source]
FROM [AW_SRC].[ebao].[pub_t_pub_user_role]

