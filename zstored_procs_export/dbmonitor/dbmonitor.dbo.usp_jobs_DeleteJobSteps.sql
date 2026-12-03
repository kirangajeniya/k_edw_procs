-- Database: dbmonitor
-- Schema: dbo
-- Procedure: usp_jobs_DeleteJobSteps



CREATE PROCEDURE [dbo].[usp_jobs_DeleteJobSteps] 
@Job_Name sysname ,
@Job_ID  BINARY(16) OUTPUT
AS
SET NOCOUNT ON

-- Job step level variables:
DECLARE @JobStep_step_id INT
DECLARE @JobStep_step_name sysname

SELECT @Job_ID = job_id
  FROM msdb.dbo.sysjobs jobs  
  WHERE name = @Job_Name

-- Starting transactional deployment
SET XACT_ABORT ON
BEGIN TRAN T1

  -- Step 1.1: Delete job steps:  
DECLARE ct_JobSteps CURSOR FOR
  SELECT [step_name]
  ,    [step_id]
  FROM msdb.dbo.sysjobsteps steps
  INNER JOIN msdb.dbo.sysjobs jobs ON steps.job_id = jobs.job_id  
  WHERE jobs.name = @Job_Name
  ORDER BY [step_id]
  OPEN ct_JobSteps
  FETCH NEXT FROM ct_JobSteps INTO 
    @JobStep_step_name
  ,  @JobStep_step_id
  
  WHILE @@FETCH_STATUS = 0
  BEGIN
  
    PRINT CONCAT('[',@Job_Name,']: Deleting job step "',@JobStep_step_name, '"') 
  
    EXEC    msdb.dbo.sp_delete_jobstep 
        @job_name=@Job_Name,
        @step_id=@JobStep_step_id
    FETCH NEXT FROM ct_JobSteps INTO 
      @JobStep_step_name
    ,  @JobStep_step_id

  END
  CLOSE ct_JobSteps
  DEALLOCATE ct_JobSteps

  EXEC    msdb.dbo.sp_delete_jobstep 
        @job_name=@Job_Name,
        @step_id=@JobStep_step_id

  EXEC		msdb.dbo.sp_delete_jobserver @job_id = @Job_ID, @server_name = N'(local)'

COMMIT TRAN T1;
