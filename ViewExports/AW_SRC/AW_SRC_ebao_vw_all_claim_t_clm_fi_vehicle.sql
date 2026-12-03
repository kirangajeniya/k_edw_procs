--view
CREATE   VIEW ebao.vw_all_claim_t_clm_fi_vehicle
AS

SELECT 
     [fi_id]
     ,[plate_no]
     ,[maker]
     ,[model]
     ,[model_year]
     ,[make_year]
     ,[vehicle_type]
     ,[vehicle_color]
     ,[vin]
     ,[engine_no]
     ,[fi_arrived_time]
     ,[business_object_id]
     ,[dynamic_fields]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[is_dot]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([engine_no], 4000)) AS [engine_no_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_fi_vehicle]
union all
SELECT 
     [fi_id]
     ,[plate_no]
     ,[maker]
     ,[model]
     ,[model_year]
     ,[make_year]
     ,[vehicle_type]
     ,[vehicle_color]
     ,[vin]
     ,[engine_no]
     ,[fi_arrived_time]
     ,[business_object_id]
     ,[dynamic_fields]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[is_dot]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([engine_no], 4000)) AS [engine_no_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([dynamic_fields], 4000)) AS [dynamic_fields_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_fi_vehicle]



