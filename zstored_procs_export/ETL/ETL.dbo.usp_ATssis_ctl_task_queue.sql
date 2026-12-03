-- Database: ETL
-- Schema: dbo
-- Procedure: usp_ATssis_ctl_task_queue

  
  
  
CREATE    PROCEDURE [dbo].[usp_ATssis_ctl_task_queue]
 (
  @ps_group_name VARCHAR(100) ,
  @TaskQueueID INT OUTPUT,
  @vs_execstr NVARCHAR(2000) OUTPUT)
AS

DECLARE @vs_destination_database VARCHAR(50),
		@vs_process_name VARCHAR(100),
		@vs_group_name VARCHAR(100),
		@vs_SQL AS nvarchar(4000),
		@vs_print_message NVARCHAR(2000)='',
		@Vs_Sourcesystem VARCHAR(50),
		@ParmDefinition nvarchar(500)

	BEGIN TRY 
	  
	SELECT @vs_group_name = @ps_group_name --'premium_staging_load'

	SET @vs_SQL=
		' BEGIN TRANSACTION
		IF EXISTS (select * from etl.dbo.sysobjects where name = ''pkg_etl_ctl_taskqueue_@vs_group_name'') 
			 

			 SELECT TOP 1  
				   @TaskQueueID_in = s.process_sequence_number,
				   @vs_destination_database_in = s.destination_database,
				   @vs_process_name_in = s.process_name,
				   @Vs_Sourcesystem_in = e.parameter
				FROM etl.dbo.pkg_etl_ctl_taskqueue_@vs_group_name s 
				inner join etl.dbo.etl_controller e  on s.process_name =e.process_name							 
			   WHERE s.is_running IS NULL and 	 e.group_name = + '''+ @vs_group_name +'''
			   ORDER BY s.process_sequence_number;

			   IF @TaskQueueID_in IS NULL 
				BEGIN
			   		SET @TaskQueueID_in = -1
				END ELSE
				BEGIN
				UPDATE a
			       SET a.is_running = 1,
					   a.process_start_datetime = getdate()
				FROM etl.dbo.pkg_etl_ctl_taskqueue_@vs_group_name	a
			   WHERE process_sequence_number = @TaskQueueID_in  ;
			   END 

			commit  TRANSACTION			
		' 

	SET @vs_SQL=REPLACE(@vs_SQL,'@vs_group_name',@vs_group_name)--append group name to table name

	SET @ParmDefinition = N' @TaskQueueID_in int OUTPUT, @vs_destination_database_in VARCHAR(50) OUTPUT, @vs_process_name_in VARCHAR(100) OUTPUT,@Vs_Sourcesystem_in VARCHAR(50) OUTPUT'; 	

	SET @vs_print_message='Fetching task for processing...'
	
	--SELECT @vs_SQL
	 
	EXEC sp_executesql @vs_SQL, @ParmDefinition,@TaskQueueID_in = @TaskQueueID OUTPUT,@vs_destination_database_in = @vs_destination_database OUTPUT, @vs_process_name_in = @vs_process_name OUTPUT,@Vs_Sourcesystem_in =@Vs_Sourcesystem OUTPUT
	 
IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_Genius_Day2') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_Genius_Day2 SET is_running = 0  WHERE process_sequence_number =0
END

IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_Dragon_Day2') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_Dragon_Day2 SET is_running = 0  WHERE process_sequence_number =0
END

IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_Genius_ICP') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_Genius_ICP SET is_running = 0  WHERE process_sequence_number =0
END
 
IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_Genius_Quarterly') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_Genius_Quarterly SET is_running = 0  WHERE process_sequence_number =0
END
IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_Steadfast_Day2') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_Steadfast_Day2 SET is_running = 0  WHERE process_sequence_number =0
END

IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_Steadfast_ICP') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_Steadfast_ICP SET is_running = 0  WHERE process_sequence_number =0
END
 
IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_Steadfast_Quarterly') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_Steadfast_Quarterly SET is_running = 0  WHERE process_sequence_number =0
END


IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_VAULT_Day2') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_VAULT_Day2 SET is_running = 0  WHERE process_sequence_number =0
END

IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_VAULT_ICP') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_VAULT_ICP SET is_running = 0  WHERE process_sequence_number =0
END
 
IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_VAULT_Quarterly') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_VAULT_Quarterly SET is_running = 0  WHERE process_sequence_number =0
END
 
 
IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_Fgen_Day2') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_Fgen_Day2 SET is_running = 0  WHERE process_sequence_number =0
END

IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_Fgen_ICP') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_Fgen_ICP SET is_running = 0  WHERE process_sequence_number =0
END


IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_WEBSURE_Day2') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_WEBSURE_Day2 SET is_running = 0  WHERE process_sequence_number =0
END

IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_WEBSURE_IBNRICP') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_WEBSURE_IBNRICP SET is_running = 0  WHERE process_sequence_number =0
END
 
 
IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_WEBSURE_ICP') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_WEBSURE_ICP SET is_running = 0  WHERE process_sequence_number =0
END
IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_WEBSURE_IBNR') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_WEBSURE_IBNR SET is_running = 0  WHERE process_sequence_number =0
END
  
IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_WEBSURE_Quarterly') IS NOT NULL

BEGIN

UPDATE  dbo.pkg_etl_ctl_taskqueue_WEBSURE_Quarterly SET is_running = 0  WHERE process_sequence_number =0

END
 

IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_Genius_IBNR') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_Genius_IBNR SET is_running = 0  WHERE process_sequence_number =0
END

IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_Genius_IBNRICP') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_Genius_IBNRICP SET is_running = 0  WHERE process_sequence_number =0
END


IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_Fgen_IBNR') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_Fgen_IBNR  SET is_running = 0  WHERE process_sequence_number =0
END

IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_Fgen_IBNRICP') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_Fgen_IBNRICP SET is_running = 0  WHERE process_sequence_number =0
END
	
IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_Premium_Day2') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_Premium_Day2 SET is_running = 0  WHERE process_sequence_number =0
END

IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_Premium_IBNR') IS NOT NULL 
BEGIN 
UPDATE  dbo.pkg_etl_ctl_taskqueue_Premium_IBNR SET is_running = 0  WHERE process_sequence_number =0
END	

IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_TIRS_CEDED_Day2') IS NOT NULL

BEGIN

UPDATE  dbo.pkg_etl_ctl_taskqueue_TIRS_CEDED_Day2 SET is_running = 0  WHERE process_sequence_number =0

END

IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_TIRS_Ceded_ICP_Day2') IS NOT NULL

BEGIN

UPDATE  dbo.pkg_etl_ctl_taskqueue_TIRS_Ceded_ICP_Day2 SET is_running = 0  WHERE process_sequence_number =0

END

IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_Premium_IBNR_Day3') IS NOT NULL
BEGIN
UPDATE  dbo.pkg_etl_ctl_taskqueue_Premium_IBNR_Day3 SET is_running = 0  WHERE process_sequence_number =0
END

/* Min Ceded Prem*/


IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_Minimum_Ceded_Premium_Day2') IS NOT NULL
BEGIN
UPDATE  dbo.pkg_etl_ctl_taskqueue_Minimum_Ceded_Premium_Day2 SET is_running = 0  WHERE process_sequence_number =0
END

IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_Minimum_Ceded_Premium_Day3') IS NOT NULL
BEGIN
UPDATE  dbo.pkg_etl_ctl_taskqueue_Minimum_Ceded_Premium_Day3 SET is_running = 0  WHERE process_sequence_number =0
END

/* End Min Ceded Prem*/

IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_IBNR_Monthly_AllSources') IS NOT NULL
BEGIN
UPDATE  dbo.pkg_etl_ctl_taskqueue_IBNR_Monthly_AllSources SET is_running = 0  WHERE process_sequence_number =0
END

IF   OBJECT_ID('dbo.pkg_etl_ctl_taskqueue_IBNR_Quarterly_AllSources') IS NOT NULL
BEGIN
UPDATE  dbo.pkg_etl_ctl_taskqueue_IBNR_Quarterly_AllSources SET is_running = 0  WHERE process_sequence_number =0
END
	IF   NOT EXISTS (SELECT   * FROM etl.dbo.etl_controller  WHERE  group_name =@ps_group_name AND is_parameterized =1 )
BEGIN
	SET @vs_execstr = @vs_destination_database + '.'+@vs_process_name 

	SELECT @vs_execstr,@TaskQueueID
	END 
	ELSE 
	BEGIN 
	SET @vs_execstr = @vs_destination_database + '.'+@vs_process_name + ' ''' + ISNULL(@Vs_Sourcesystem,'') + ''''

	SELECT @vs_execstr,@TaskQueueID
	end
	END TRY

	BEGIN CATCH
		EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vs_print_message;
	END CATCH



