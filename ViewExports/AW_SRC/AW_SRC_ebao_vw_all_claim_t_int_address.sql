--view
CREATE   VIEW ebao.vw_all_claim_t_int_address
AS

SELECT 
     [id]
     ,[t_address_id]
     ,[source_id]
     ,[sub_source_id]
     ,[address_page_type]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_int_address]
union all
SELECT 
     [id]
     ,[t_address_id]
     ,[source_id]
     ,[sub_source_id]
     ,[address_page_type]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
from [AW_SRC].[ebao_na].[claim_t_int_address]



