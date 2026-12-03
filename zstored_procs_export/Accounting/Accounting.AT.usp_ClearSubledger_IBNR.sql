-- Database: Accounting
-- Schema: AT
-- Procedure: usp_ClearSubledger_IBNR


	 
CREATE  procedure [AT].[usp_ClearSubledger_IBNR] 
				 @PERIOD varchar(50)
				,@FREQUENCY int
				--@BusinessType Varchar(50)
as				


declare @vsPrintMessage varchar(255)

----------------------------------------------------------------------------------------
--  Use this procedure to Get the Legal Entity from the 
--  dbo.SubLedger join to dbo.AccountTreatment tables. 
--  Pass in the SubjectArea 
--  It will pass back the list of Legal Entities with the file suffix appended
--Branch : feature/MEI-248-JF-Integrate-IBNR-AT	
----------------------------------------------------------------------------------------
 

begin

delete S from At.SubLedger_Details S inner join (

select distinct ACCOUNTINGTREATMENTID,
SOURCESYSTEM   from at.ACCOUNTINGTREATMENTCUSTOMIZATIONS
where FREQUENCY = @FREQUENCY ) C
on C.ACCOUNTINGTREATMENTID = S.ACCOUNTINGTREATMENTID and C.SOURCESYSTEM = S.SOURCESYSTEM and S.PERIOD = @PERIOD


delete S from At.SUBLEDGER S inner join (

select distinct ACCOUNTINGTREATMENTID,
SOURCESYSTEM   from at.ACCOUNTINGTREATMENTCUSTOMIZATIONS
where FREQUENCY = @FREQUENCY ) C
on C.ACCOUNTINGTREATMENTID = S.ACCOUNTINGTREATMENTID and C.SOURCESYSTEM = S.SOURCESYSTEM and S.PERIOD = @PERIOD



delete S from At.SUBLEDGER_sign S inner join (

select distinct ACCOUNTINGTREATMENTID,
SOURCESYSTEM   from at.ACCOUNTINGTREATMENTCUSTOMIZATIONS
where FREQUENCY = @FREQUENCY ) C
on C.ACCOUNTINGTREATMENTID = S.ACCOUNTINGTREATMENTID and C.SOURCESYSTEM = S.SOURCESYSTEM and S.PERIOD = @PERIOD

end 
     
