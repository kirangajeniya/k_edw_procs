-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SSIS_Event_Package_OnEnd



CREATE procedure [dbo].[usp_SSIS_Event_Package_OnEnd]
	 @logID				int
with execute as caller
as
/**********************************************************************************************************
* SP Name:
*		sp_SSIS_Event_Package_OnEnd
* Parameters:
*		@logID			int
*  
* Purpose:	This stored procedure updates an existing entry in the custom event-log table. It flags the
*	execution run as complete.
*	Status = 0: Running (Incomplete)
*	Status = 1: Complete
*	Status = 2: Failed
*              
* Example:
		declare @logID int
		set @logID = 0
		exec sp_SSIS_Event_Package_OnEnd @logID
		select * from PackageExecutionLog where LogID = @logID
*              
* Revision Date/Time:
*	May 25, 2005	(G Dickinson)	- Authored

* Revision Date/Time:
*	July 17, 2009	rmotiani: Added Duration
*11/21/2009 rmotiani: MOdified code to update status=1 on completion of package
**********************************************************************************************************/
begin
	set nocount on

	update audit.PackageExecutionLog set
		 EndTime = getdate() --Note: This should NOT be @logicalDate
		--,Status = case
		--	when Status = 0 then 1	--Complete
		--	else Status
		--end --case
		,Status=1---completed
	,Duration=etl.dbo.fn_Get_Duration(starttime,GETDATE())
	where 
		LogID = @logID

	set nocount off
end




--GRANT EXEC ON usp_SSIS_Event_Package_OnEnd TO PUBLIC

