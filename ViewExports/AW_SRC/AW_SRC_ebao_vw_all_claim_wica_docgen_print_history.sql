CREATE   VIEW ebao.vw_all_claim_wica_docgen_print_history
AS

SELECT 
     [id]
     ,[user_id]
     ,[claim_handler_email]
     ,[claim_handler_name]
     ,[batch_id]
     ,[claim_no]
     ,[template_ids]
     ,[print_sucess_template_ids]
     ,[print_failed_template_ids]
     ,[template_id_count]
     ,[print_date]
     ,[printer_name]
     ,[generated_on]
     ,[ireport_routed_date]
     ,[assessment_type]
     ,[printed_with_current_date]
     ,[region_source]
from [AW_SRC].[ebao].[claim_wica_docgen_print_history]

