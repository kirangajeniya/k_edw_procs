-- Database: Accounting
-- Schema: AT
-- Procedure: AT_Run_Log_Insert


CREATE PROC AT.AT_Run_Log_Insert 
@Period int 
AS

INSERT INTO AT.AT_Run_Current
SELECT DISTINCT a.Period, a.AccountingTreatmentID,a.SourceSystem,b.Treatment , 
case when c.Frequency in(2,3) then 'Monthly' 
when c.Frequency = 7 then 'Quarterly' 
end as Frequency ,getdate() AuditRunDate
--into AT.AT_Run_Current
from subledger_v6_sign a 
inner join admin.AccountingTreatment_V6 b on a.AccountingTreatmentID=b.AccountingTreatmentID
inner join admin.AccountingTreatmentCustomizations_V6 c on a.AccountingTreatmentID=c.AccountingTreatmentID
and a.LegalEntity=c.LegalEntity
and a.SourceSystem !='GENIUS'
where period = @Period
--order by 1 
union 
select DISTINCT a.Period, a.AccountingTreatmentID,a.SourceSystem,b.Treatment,
case when c.Frequency in(2,3,4,5) then 'Monthly' 
when c.Frequency = 7 then 'Quarterly' 
end as Frequency   ,getdate() AuditRunDate
from AT.subledger_sign a 
inner join AT.AccountingTreatment b on a.AccountingTreatmentID=b.AccountingTreatmentID
inner join AT.AccountingTreatmentCustomizations c on a.AccountingTreatmentID=c.AccountingTreatmentID
and a.LegalEntity=c.LegalEntity
where period  = @Period
order by 1 


	INSERT INTO AT.AT_Run_Log 
	SELECT @Period as Period ,a.AccountingTreatmentID,a.SourceSystem,a.Treatment,a.Frequency
	,getdate() AuditRunDate  
	--into AT.AT_Run_Log 
	FROM AT.AT_Run_Lookup a 
	left outer join AT.AT_Run_Current b 
	on a.AccountingTreatmentID =b.AccountingTreatmentID
	and a.SourceSystem = b.SourceSystem
	and b.period = @Period
	--and a.Frequency = b.Frequency
	WHERE b.AccountingTreatmentID is null 
	and active =1


