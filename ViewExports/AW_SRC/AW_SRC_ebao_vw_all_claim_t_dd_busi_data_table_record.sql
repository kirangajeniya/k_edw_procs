----CLMCBAU-878
CREATE   VIEW ebao.vw_all_claim_t_dd_busi_data_table_record
AS
SELECT 
	[record_id],
	[data_table_id],
	[dynamic_fields],
	[insert_by],
	[update_by],
	[insert_time],
	[update_time],
	[record_usage],
	[business_object_id],
	[region_source],
	CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]  
FROM [AW_SRC].[ebao].[claim_t_dd_busi_data_table_record]

