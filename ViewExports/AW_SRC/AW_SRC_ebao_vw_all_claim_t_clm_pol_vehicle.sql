--view
CREATE   VIEW ebao.vw_all_claim_t_clm_pol_vehicle
AS

SELECT 
     [pol_vehicle_id]
     ,[policy_id]
     ,[body]
     ,[cubic_capacity]
     ,[chassis_no]
     ,[type_of_cover]
     ,[engine_no]
     ,[hire_purchase_owner]
     ,[model]
     ,[registration_no]
     ,[make]
     ,[year_of_manufacture]
     ,[sum_insured]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([chassis_no], 4000)) AS [chassis_no_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([type_of_cover], 4000)) AS [type_of_cover_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_pol_vehicle]
union all
SELECT 
     [pol_vehicle_id]
     ,[policy_id]
     ,[body]
     ,[cubic_capacity]
     ,[chassis_no]
     ,[type_of_cover]
     ,[engine_no]
     ,[hire_purchase_owner]
     ,[model]
     ,[registration_no]
     ,[make]
     ,[year_of_manufacture]
     ,[sum_insured]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([chassis_no], 4000)) AS [chassis_no_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([type_of_cover], 4000)) AS [type_of_cover_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_pol_vehicle]



