--view
CREATE   VIEW ebao.vw_all_claim_t_clm_close_type
AS

SELECT 
     [type_code]
     ,[type_name]
     ,[type_desc]
     ,[manual_flag]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([type_name], 4000)) AS [type_name_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([type_desc], 4000)) AS [type_desc_trimmed]
from [AW_SRC].[ebao].[claim_t_clm_close_type]
union all
SELECT 
     [type_code]
     ,[type_name]
     ,[type_desc]
     ,[manual_flag]
     ,[region_source]
     ,CONVERT(NVARCHAR(4000), LEFT([type_name], 4000)) AS [type_name_trimmed]
     ,CONVERT(NVARCHAR(4000), LEFT([type_desc], 4000)) AS [type_desc_trimmed]
from [AW_SRC].[ebao_na].[claim_t_clm_close_type]



