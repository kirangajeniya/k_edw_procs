-- Database: SRC_GENIUS_DB
-- Schema: dbo
-- Procedure: updateStartDates_xxxxxxxx

CREATE PROCEDURE [dbo].[updateStartDates_xxxxxxxx]
	@policycode varchar(20),
	@startdate varchar(20)
AS BEGIN

SET NOCOUNT ON 

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'dbo.updateStartDates'
 
 
update edw_staging.dbo.stg_cbe_policy
set Kalido_TransactionDateTime = @startdate
where policycode = @policycode

update edw_staging.dbo.stg_cbe_section
set SectionStartDate = @startdate
where policycode = @policycode

update edw_staging.dbo.stg_cbe_sectiondetail_nocommas
set Kalido_TransactionDateTime = @startdate
where policycode = @policycode

update edw_staging.dbo.stg_cbe_coverage_nocommas
set Kalido_TransactionDateTime = @startdate
where policycode = @policycode

EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'dbo.updateStartDates' 


END
