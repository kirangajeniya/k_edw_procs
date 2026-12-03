
CREATE VIEW dbo.VW_MDM_CREDIT_CONTROL_WRITE_OFFS
AS 

select  
[Section Reference] COLLATE Latin1_General_CI_AI as section_reference,
[Credit Control Write Off Reason_Name] as write_off_reason,
[Installment Key - Optional] as installment_key,
[Comments - Optional] as comments,
[Date Written Off] as date_written_off ,
[Write Off CCY Code] ccy_code,
[Write Off Amount (Original)] writeoff_amount_original,
[Write Off Amount (USD)] writeoff_amount_usd
from 
mds.mdm.credit_control_write_offs 

where 
ValidationStatus='Validation Succeeded'




