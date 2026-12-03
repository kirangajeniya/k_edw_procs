-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SSIS_Event_Package_OnError


CREATE procedure [dbo].[usp_SSIS_Event_Package_OnError]
	 @logID		int
	,@message	varchar(4000) = null	--optional, for custom failures
with execute as caller
as
/**********************************************************************************************************
* SP Name:
*		sp_SSIS_Event_Package_OnError
* Parameters:
*		 @logID		int
*		,@message	varchar(64) = null	--optional, for custom failures
*  
* Purpose:	This stored procedure logs an error entry in the custom event-log table.
*	Status = 0: Running (Incomplete)
*	Status = 1: Complete
*	Status = 2: Failed
*              
* Example:
		execsp_SSIS_Event_Package_OnError 1, ''''Failed''''
		select * from PackageExecutionLog where LogID = 1
*              
* Revision Date/Time:
*	May 25, 2005	(G Dickinson)	- Authored
* Revison Date/Time:
	July 07, 2009 Added reference to sysssislog
**********************************************************************************************************/
begin
	set nocount on

	declare
		 @failureTask		varchar(250)
		,@packageName		varchar(64)
		,@executionGuid		UNIQUEIDENTIFIER
		,@logmessage		varchar(4000)
		,@newexecutionGuid		UNIQUEIDENTIFIER

		SELECT @logID=ISNULL(@logID,0)

/***************************
If logid=0 means that the OnBegin was not triggered due to a validation error or so.
***************************/





	---if @message is null begin
		select 
			 @packageName = upper(PackageName)
			,@executionGuid = ExecutionGuid
		from audit.PackageExecutionLog
		where LogID = @logID

		/**************************
		When the package is restarted from checkpoint, the executionid is renewed
		find the new or latest executionid
		**************************/

		select top 1 @newexecutionGuid=executionid
		from etl.dbo.sysssislog
		where source=@packageName
		order by id DESC

		if @executionGuid <> @newexecutionGuid---the package has been restarted
		begin---update executionid

		set @executionGuid=@newexecutionGuid

		update audit.PackageExecutionLog 
		set ExecutionGuid=@newexecutionGuid
		where LogID = @logID

		end


		select top 1 @failureTask = source,---added by rmotiani 07/07/2009,
		@logmessage=message
		from dbo.sysssislog
		where executionid = @executionGuid
			and (upper(event) = 'ONERROR')
			and upper(source) <> @packageName
		order by id desc
	---end else begin
		---set @failureTask = @message---commented by rmotiani 07/07/2009
	--end --if

	update audit.PackageExecutionLog set
		 EndTime = getdate()
		,Status = 2	--Failed
		,FailureTask = @failureTask
		,Description=isnull(@message,@logmessage)
		,Duration=etl.dbo.fn_Get_Duration(starttime,GETDATE())
	where
		LogID = @logID

	set nocount off
end


