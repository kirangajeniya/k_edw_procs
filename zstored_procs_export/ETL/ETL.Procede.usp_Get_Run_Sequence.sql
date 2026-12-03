-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Get_Run_Sequence



CREATE PROCEDURE [Procede].[usp_Get_Run_Sequence]
	(
		@PkgExecutionLogID int,
		@EnvironmentID Int
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Object Name: [Procede].[usp_Get_Run_Sequence]
* Description: SQL Procedure to generate or re-use the Run Sequence number of Inward Bridge data being generated

* Input Parameters:	None
* Output Parameters: @NewRunNumber  AS RunNumber

Execution:
	[Procede].[usp_Get_Run_Sequence]
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 01/25/10	Vikram Bade			1.00			Initial Script Development
* 02/02/10	Vikram Bade			1.01			Create Procedure from Initial Script
* 02/16/10	Vikram Bade			1.02			Changed the Procedure Name From usp_SQL_Get_Run_Sequence to usp_Get_Run_Sequence
* 08/03/10	Vikram Bade			1.03			Added the condition " Where BridgeType_ID In (1,2,3,4)" to differentiate with Posting Manager Load
* 08/11/10	Vikram Bade			1.04			Added the parameter @PkgExecutionLogID to the procedure to be used while inserting into control table
*												Removed "isNull(ProcedeExtractFlag,0) != 1 OR" as ultimately, we need to ensure Procede has been Loaded.
* 01/07/11	Vikram Bade			1.05			Added the condition " And InwardBridgeID In (1,2,3,4)" in the final Insert Statement
* 01/04/12	Vikram Bade			1.06			Added Environment ID to handle multiple environments from ETL
* 02/21/12	Vikram Bade			2.00			Formatted the Stored Procedure as per Procedure Coding Standards
* -----------------------------------------------------------------------------------------------------------
*************************************************************************************************
*/
	SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)
		--Declare Variables
		Declare @RecentRunSeq Int
		Declare @SeqCount Int
		Declare @PrevRunEndDate DateTime
		Declare @DayInterval Int
		Declare @DayTodayInterval Int
		Declare @NewStartDate DateTime
		Declare @NewEndDate DateTime
		Declare @NewRunNumber Int
		Declare @prevRunStatus Int

		SET @vn_error = 0
		SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
		SET @vn_rows_processed = 0
		SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY
	BEGIN TRANSACTION

		--Get the Most Recent Run Number for Procede
		Select @RecentRunSeq = MAX(RunNumber) From Procede.InwardBridge_Control Where BridgeType_ID In (1,2,3,4) And EnvironmentID = @EnvironmentID

		--Now that we have the Recent Run Number, check the status of previous run
		--We need to check the Extract Flag and Load Flag != 1 indicating one of the 
		--Inward Bridges did not generate extract or load succussfully into Procede
		Select @SeqCount = COUNT(ControlID)
			From Procede.InwardBridge_Control
			Where RunNumber = @RecentRunSeq
			And (isNull(ProcedeLoadFlag,0) != 1)
			And EnvironmentID = @EnvironmentID

		--If @SeqCount > 0, it means previous run is not completed succussfully
		--We need to re-use the previous sequence Number
		If @SeqCount > 0
			Begin
				--Previous Run was Not Succussful
				--We Dont need to do anything further.
				--When we call the individual Package, they need to decide if 
				--the Inward Bridge Ran fine and dependig on it, it should generate
				--Header,Data and Trailer OR just Header and Trailer
				
				--Pick up the Run Sequence Number to Pass to Child Package : @RecentRunSeq
				--Flag to indicate that this is going to be Previous Run: 1
				Set @NewRunNumber = @RecentRunSeq
				--Set @prevRunStatus = 0
			End
		Else
			--If @SeqCount = 0, it means previous run was succussful
			--and we can generate a New Run Sequence
			Begin
				--Previous Run was Succussful - Start a New Sequence Number for ALL Inward Bridges
				
				--For us to create a new Sequence, we also need to get the End Date of Previous Run.
				Select @PrevRunEndDate  = RunEndDate
					,@DayInterval = DATEDIFF(dd,RunBeginDate,RunEndDate) --Get the Days between Begin and End Dates
					,@DayTodayInterval  = DATEDIFF(DD,RunEndDate,GETDATE()) -- Get the Days between End Date and Today
					From Procede.InwardBridge_Control Where RunNumber = @RecentRunSeq
				
				/*
				--This logic is not yet decided.
				--We are going to check if the Days between Begin and End Dates of Previous Run is
				--greater or the number of days between
				If @DayTodayInterval = @DayInterval 
					--Days between Begin and End Dates of Previous Run is same
					Begin
						Set @NewStartDate = @PrevRunEndDate --- START Date will ALWAYS be same as Prevous Run END DATE
						Set @NewEndDate = DATEADD(DD,@DayInterval,@PrevRunEndDate) -- Derive the new End Date of the new Run Sequence Number we just generated
					End
				Else
					--Days between Begin and End Dates of Previous Run are different
					Begin
						Set @NewStartDate = @PrevRunEndDate --- START Date will ALWAYS be same as Prevous Run END DATE
						Set @NewEndDate = DATEADD(DD,@DayTodayInterval,@PrevRunEndDate) -- Derive the new End Date of the new Run Sequence Number we just generated
					End
				--Pick up the End Date as required. - START Date will ALWAYS be same as Prevous Run END DATE
				*/
				
				Set @NewStartDate = @PrevRunEndDate --- START Date will ALWAYS be same as Prevous Run END DATE
				Set @NewEndDate = DATEADD(DD,@DayInterval,@PrevRunEndDate)
						
				--Insert Data into Procede.InwardBridge_Control Wit New Run Sequence Number and Dates
				Insert Into Procede.InwardBridge_Control
					(BridgeType_ID,PkgExecutionLogID,RunNumber,RunBeginDate,RunEndDate)
				Select InwardBridgeID,@PkgExecutionLogID,@RecentRunSeq+1,@NewStartDate,@NewEndDate
					From Procede.InwardBridgeType 
				Where ActiveFlag = 1
				And InwardBridgeID In (1,2,3,4)
				
				--Get the New Run Sequence Number to be used.
				Set @NewRunNumber = @RecentRunSeq+1
				--Set @prevRunStatus = 1
			End
			
			--Sanity Check of the Run Sequence Numbers irrespective if its new sequence or OLD
			Select @NewRunNumber  AS RunNumber

	COMMIT TRANSACTION 
END TRY
BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH




