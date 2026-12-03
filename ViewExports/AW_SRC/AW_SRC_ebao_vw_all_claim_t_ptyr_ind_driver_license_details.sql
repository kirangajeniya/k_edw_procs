CREATE   VIEW ebao.vw_all_claim_t_ptyr_ind_driver_license_details
AS

SELECT 
     [id]
     ,[party_role_id]
     ,[license_type_cd]
     ,[date_of_driving_pass]
     ,[expiry_of_driving_license]
     ,[insert_by]
     ,[insert_time]
     ,[update_by]
     ,[update_time]
     ,[region_source]
from [AW_SRC].[ebao].[claim_t_ptyr_ind_driver_license_details]

