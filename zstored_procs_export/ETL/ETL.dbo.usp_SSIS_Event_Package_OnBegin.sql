-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SSIS_Event_Package_OnBegin




CREATE procedure [dbo].[usp_SSIS_Event_Package_OnBegin]
	 @ParentLogID		int
	,@Description		varchar(4000) = null
	,@PackageName		varchar(50)
	,@PackageGuid		uniqueidentifier
	,@MachineName		varchar(50)
	,@ExecutionGuid		uniqueidentifier
	,@logicalDate		datetime
	,@operator			varchar(50)
	,@ETLLoadID			int
	,@logID				int = null output

with execute as caller
as
/**********************************************************************************************************
* SP Name:
*		usp_SSIS_Event_Package_OnBegin
* Parameters:
*		 @ParentLogID		int
*		,@Description		varchar(50) = null
*		,@PackageName		varchar(50)
*		,@PackageGuid		uniqueidentifier
*		,@MachineName		varchar(50)
*		,@ExecutionGuid		uniqueidentifier
*		,@logicalDate		datetime
*		,@operator			varchar(30)
*		,@logID				int = null output
*  
* Purpose:	This stored procedure logs a starting event to the custom event-log table
*              
* Example:
		declare @logID int
		exec usp_SSIS_Event_Package_OnBegin
			 0, ''''Description''''
			,''''PackageName'''' ,''''00000000-0000-0000-0000-000000000000''''
			,''''MachineName'''', ''''00000000-0000-0000-0000-000000000000''''
			,''''2004-01-01'''', null, @logID output
		select * from PackageExecutionLog where LogID = @logID
*              
*
**********************************************************************************************************/
begin
	set nocount on

	--Coalesce @logicalDate
	set @logicalDate = isnull(@logicalDate, getdate())
	---set @logicalDate = getdate()


	--Coalesce @operator
	set @operator = nullif(ltrim(rtrim(@operator)), '')
	set @operator = isnull(@operator, suser_sname())

	--Root-level nodes should have a null parent
	---if @ParentLogID <= 0 set @ParentLogID = null

	--Root-level nodes should not have a null Description
	set @Description = nullif(ltrim(rtrim(@Description)), '')
	if @Description is null and @ParentLogID is null set @Description = @PackageName

	--Insert the log record
	insert into audit.PackageExecutionLog(
		 ParentLogID
		,Description
		,PackageName
		,PackageGuid
		,MachineName
		,ExecutionGuid
		,LogicalDate
		,Operator
		,StartTime
		,EndTime
		,Status
		,FailureTask
		,ETLLoadID
	) values (
		 @ParentLogID
		,@Description
		,@PackageName
		,@PackageGuid
		,@MachineName
		,@ExecutionGuid
		,@logicalDate
		,@operator
		,getdate() --Note: This should NOT be @logicalDate
		,null
		,0	--InProcess
		,null
		,@ETLLoadID
	)
	set @logID = scope_identity()

	set nocount off
end 

IF @ParentLogID=0----Root Node ParentLogID and ETLLoadID=LogID
BEGIN
UPDATE audit.PackageExecutionLog
SET ParentLogID=@logID,ETLLoadID=@logID
WHERE LogID=@logid
END



--GRANT EXEC ON usp_SSIS_Event_Package_OnBegin TO PUBLIC


 



