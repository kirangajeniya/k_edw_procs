---- CLMCBAU-727 Hotfix branch

CREATE   VIEW ebao.vw_all_pub_t_pub_role
AS
SELECT 
	[role_id], 
	[role_type],
	[description],
	[name],  
	[insert_by],
	[update_by],
	[org_id],
	[insert_time],
	[update_time],
	[temp_flag],
	[status],
	[role_group_type],
	[underwriting_type],
	[active_status],
	[system_id],
	[record_usage],
	[region_source]
FROM [AW_SRC].[ebao].[pub_t_pub_role]

