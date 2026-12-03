-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Insert_InwardBridge_Control_Records_AdHoc


CREATE Procedure Procede.usp_Insert_InwardBridge_Control_Records_AdHoc
	(
		@strEnvironment Varchar(10),
		@dtInwardRiskEndDate DateTime,
		@dtPremLossEndDate DateTime
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: Procede.usp_Insert_InwardBridge_Control_Records
* Description: Generates the control records into InwardBridge_Control table to use with Ad-Hoc Job.
* Input Parameters:	@strEnvironment  - Procede Environment
					@dtInwardRiskEndDate - End date of the Inward Risk ad-hoc loads.
					@dtPremLossEndDate - End date of the OB and Genius Premium and Loss ad-hoc loads.
* Output Parameters: @intUseRunNum -- Returns the Run Number to use for this Inward Bridge

Execution:
	Exec Procede.usp_Insert_InwardBridge_Control_Records 
		@strEnvironment = 'PROD',
		@dtInwardRiskEndDate = '10/29/2014',
		@dtPremLossEndDate = '10/28/2014'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 11/17/14	Masha Shtaveman			1.00			Initial Script Development
* -----------------------------------------------------------------------------------------------------------
*************************************************************************************************
*/


	SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
   	--Declare Variables
		Declare @intMaxRunNum Integer
		Declare @intUseRunNum Integer
		Declare @dtMaxRunBeginDate DateTime
		Declare @dtUseRunBeginDate DateTime
		Declare @dtMaxRunEndDate DateTime
		Declare @dtUseRunEndDate DateTime
		Declare @dtMaxEDWStartDate DateTime
		Declare @dtUseEDWStartDate DateTime
		Declare @dtMaxEDWEndDate DateTime
		Declare @dtUseEDWDailyEndDate DateTime
		Declare @dtUseEDWWeeklyEndDate DateTime
		Declare @dtMaxDragonMonthlyEDWStartDate DateTime	
		Declare @dtMaxDragonMonthlyEDWEndDate DateTime	
		Declare @intEnvironmentID Int
		Declare @Today DateTime

		--Standard vaviables 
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

		SET @vn_error = 0
		SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
		SET @vn_rows_processed = 0
		SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
	
BEGIN TRY
	BEGIN TRANSACTION
	
	BEGIN
		--Get the
		Set @Today = GetDate()
		
		--Get the Environment ID of the Environment Name
		Select @intEnvironmentID = EnvironmentID From Procede.Procede_Environments Where EnvironmentName = @strEnvironment

		Select @intMaxRunNum = 0
		--Get the Maximum Run Number from Control Table which has atleast one bridge with ProcedeLoadFlag = 0
		Select @intMaxRunNum = Max(RunNumber) From [ETL].[Procede].[InwardBridge_Control] 
		Where EnvironmentID = @intEnvironmentID
		Group by [RunNumber] Having SUM(ProcedeLoadFlag) < 4

		--If we have a Inward Bridge record we can use, use it.
		If @intMaxRunNum = 0
			Begin
				--Get the Max Run Number from Control Table.
				Select @intMaxRunNum = Max(RunNumber) From [ETL].[Procede].[InwardBridge_Control] 
				Where EnvironmentID = @intEnvironmentID
					
				--Get the Begin and End Dates for that Run Number. These dates are used by Procede.
				Select @dtMaxRunBeginDate = MAX(RunBeginDate),@dtMaxRunEndDate = MAX(RunEndDate)
				From [ETL].[Procede].[InwardBridge_Control]
				Where  RunNumber = @intMaxRunNum		
				And EnvironmentID = @intEnvironmentID
					
				--For Dragon  we do not load the premiums. So, we need to create the entry with previous month's start end dates.
				--Get MAX EDW Start and End Dates for Weekly which is Losses and Genius Premiums
				Select @dtMaxDragonMonthlyEDWStartDate = Max(EDWDataBeginDate),@dtMaxDragonMonthlyEDWEndDate = MAx(EDWDataEndDate)
				From [ETL].[Procede].[InwardBridge_Control]
				Where  [BridgeType_ID] = 2 And (ProcedeExtractFlag = 1 Or ProcedeLoadFlag = 1) And SourceSystem ='DRAGON'
				And EnvironmentID = @intEnvironmentID
										
				--Weekly Bridges
				--Get MAX EDW Start and End Dates for Weekly which is Losses and Genius Premiums
				Select @dtMaxEDWStartDate = Max(EDWDataBeginDate),@dtMaxEDWEndDate = MAx(EDWDataEndDate)
				From [ETL].[Procede].[InwardBridge_Control]
				Where  [BridgeType_ID] = 4 And (ProcedeExtractFlag = 1 Or ProcedeLoadFlag = 1)
				And EnvironmentID = @intEnvironmentID

				--We will use the same Start date for weekly and for daily bridges
				Set @dtUseEDWStartDate = DATEADD(DD,1,@dtMaxEDWEndDate)

				SET @dtUseEDWDailyEndDate = @dtInwardRiskEndDate
				Set @dtUseEDWWeeklyEndDate = @dtPremLossEndDate
				
				--Increment the Run Number
				Set @intUseRunNum = @intMaxRunNum + 1

				--Increment the Run Start and End Dates
				Set @dtUseRunEndDate = DATEADD(d,1,@dtMaxRunEndDate)
				Set @dtUseRunBeginDate = @dtMaxRunEndDate
				
				--Check if the Start and End Dates are > Today
				If @dtUseEDWStartDate >= @Today OR @dtUseEDWWeeklyEndDate >= @Today Or @dtUseEDWStartDate >= @Today Or @dtUseEDWDailyEndDate >= @Today 
					Begin
						--Print 'Do Not Run'
						Set @intUseRunNum = -1
					End
				Else
					Begin
					
						--Risk
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
						VALUES ('ALL', 1, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWStartDate, @dtUseEDWDailyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
								
						--Premium
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('DRAGON',2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtMaxDragonMonthlyEDWStartDate, @dtMaxDragonMonthlyEDWEndDate, 1, 1, 0, 0, 0, 0,@intEnvironmentID)
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('GENIUS',2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('OPENBOX',2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)								
							
						--Claims
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('DRAGON', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('GENIUS', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('OPENBOX', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)								 
								 								 
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('DRAGON', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('GENIUS', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('OPENBOX', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)								
								
					End
			End
			Else
			Begin
				Select @intUseRunNum = @intMaxRunNum
			End		
			
		--Return the Run Number to Use.
		--RETURN @intUseRunNum 
		Select @intUseRunNum RunNumber, @intEnvironmentID EnvironmentID
	
	END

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




