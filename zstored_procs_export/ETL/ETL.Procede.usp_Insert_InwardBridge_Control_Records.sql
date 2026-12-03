-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Insert_InwardBridge_Control_Records


CREATE Procedure [Procede].[usp_Insert_InwardBridge_Control_Records]
	(
		@strFrequency Varchar(10),
		@Today DateTime,
		@strSourceSystem Varchar(10), -- Presently not being used as we have both Dragon and Genius taken care.
		@strEnvironment Varchar(10)
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: Procede.usp_Insert_InwardBridge_Control_Records
* Description: Based on When (@strFrequency) we are running the Procede Inward Bridge, generates the control records into InwardBridge_Control table.
* Input Parameters:	@strFrequency
* Output Parameters: @intUseRunNum -- Returns the Run Number to use for this Inward Bridge

Execution:
	Exec Procede.usp_Insert_InwardBridge_Control_Records @strFrequency = 'Weekly'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 03/17/11	Vikram Bade			1.00			Initial Script Development
* 11/17/11	Vikram Bade			1.01			Added Source System to the Admin Table Insert Statement
* 01/04/12	Vikram Bade			1.02			Added Environment being passed to the Stored Procedure.
* 02/21/12	Vikram Bade			2.00			Formatted the Stored Procedure as per Procedure Coding Standards
* 03/06/12	Vikram Bade			2.01			Inward Risk Bridge will ALWAYS Load GENIUS and DRAON Data to Procede. The SourceSystem should be ALL.
* 03/22/12	Vikram Bade			2.02			Updated the Daily Logic for specific scenarios
* 06/01/12	Vikram Bade			3.00			Included GENIUS Inserts to do the Daily, Weekly and Monthly Loads
* 01/23/13	Vikram Bade			4.00			Major update to fix Genius Go Live to PROD
* 01/02/13	Vikram Bade			5.00			Added OPENBOX into the Insert Statements
* 02/18/15  Masha Shtaveman		6.00			Added EarlyClose and CatchUp Sections
* 03/03/17  Masha Shtaveman		7.00			Modified Claim inserts to use ALL 
* 03/15/18  MAS					7.01			Use All for FirstGen and Websure for Loss and Premium as well
* 11/11/25  Narayana-T          7.02            CHanges made to run Allocations weekly 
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
		Declare @intMaxRunNum Integer
		Declare @intUseRunNum Integer
		Declare @dtMaxRunBeginDate DateTime
		Declare @dtUseRunBeginDate DateTime
		Declare @dtMaxRunEndDate DateTime
		Declare @dtUseRunEndDate DateTime
		Declare @dtMaxEDWStartDate DateTime
		Declare @dtUseEDWStartDate DateTime
		Declare @dtMaxEDWEndDate DateTime
		Declare @dtUseEDWEndDate DateTime
		Declare @dtUseEDWDailyStartDate DateTime
		Declare @dtUseEDWDailyEndDate DateTime
		Declare @dtUseEDWWeeklyStartDate DateTime
		Declare @dtUseEDWWeeklyEndDate DateTime
		Declare @dtUseEDWMonthlyStartDate DateTime
		Declare @dtUseEDWMonthlyEndDate DateTime	
		Declare @dtMaxDragonMonthlyEDWStartDate DateTime	
		Declare @dtMaxDragonMonthlyEDWEndDate DateTime	
		Declare @dtMaxEDWWeeklStartDate DateTime
		Declare @dtMaxEDWWeeklEndDate DateTime
		Declare @intEnvironmentID Int
		Declare @SumLoadFlag Int
		Declare @ActualDailyRunDate DateTime
		Declare @dtCloseDate DateTime
		Declare @dtClosePeriod Varchar(10)
		
		SET @vn_error = 0
		SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
		SET @vn_rows_processed = 0
		SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY
	BEGIN TRANSACTION
	
	BEGIN
		Set @ActualDailyRunDate = DATEADD(DD,-1,@Today)
		
		--Get the Environment ID of the Environment Name
		Select @intEnvironmentID = EnvironmentID From Procede.Procede_Environments Where EnvironmentName = @strEnvironment

		If @strFrequency = 'Daily'
		Begin
				
				Select @intMaxRunNum = 0
				Select @SumLoadFlag = 0
				
				--Get the Maximum Run Number from Control Table which has atleast one bridge with ProcedeLoadFlag = 0
				Select @intMaxRunNum = Max(RunNumber) From [ETL].[Procede].[InwardBridge_Control] 
					Where EnvironmentID = @intEnvironmentID
					Group by [RunNumber] Having SUM(ProcedeLoadFlag) < 4

				--If we have a Inward Bridge record we can use, use it.
				If @intMaxRunNum = 0
				Begin

					--Get the Max Run Number from Control Table.
					Select @intMaxRunNum = Max(RunNumber) From [ETL].[Procede].[InwardBridge_Control] Where EnvironmentID = @intEnvironmentID
					
					--Get the Begin and End Dates for that Run Number. These dates are used by Procede.
					Select @dtMaxRunBeginDate = MAX(RunBeginDate),@dtMaxRunEndDate = MAX(RunEndDate)
					From [ETL].[Procede].[InwardBridge_Control]
					Where  RunNumber = @intMaxRunNum
					AND EnvironmentID = @intEnvironmentID

					--Get the EDW Begin and End Date for Inward Risks and Inward Claims ([BridgeType_ID] = 1 or 3)
					--For the MAX Run Number we already picked.
					Select @dtMaxEDWStartDate = Max(EDWDataBeginDate),@dtMaxEDWEndDate = MAx(EDWDataEndDate)
						,@SumLoadFlag = SUM(ProcedeLoadFlag)
					From [ETL].[Procede].[InwardBridge_Control]
					Where  [BridgeType_ID] = 1 And ProcedeExtractFlag = 1
					And EnvironmentID = @intEnvironmentID
					And RunNumber = @intMaxRunNum
					And [BridgeType_ID] IN (1,3)
					
					--As this Daily, we do not load the premiums. So, we need to create the entry with previous month's start end dates.
					--Get MAX EDW Start and End Dates for Weekly which is Losses and Genius Premiums
					Select @dtMaxDragonMonthlyEDWStartDate = Max(EDWDataBeginDate),@dtMaxDragonMonthlyEDWEndDate = MAx(EDWDataEndDate)
						From [ETL].[Procede].[InwardBridge_Control]
						Where  [BridgeType_ID] = 2 And (ProcedeExtractFlag = 1 Or ProcedeLoadFlag = 1) And SourceSystem ='DRAGON'
						And EnvironmentID = @intEnvironmentID
						And (Is_Monthly=0 OR Is_monthly IS NULL) --11/11/25 -Added filter as part of the change to make the Dragon process weekly
						
					--As this is Daily, we do not load Losses. So, we need to create the entry with previous weeks Start End Dates
					--Get MAX EDW Start and End Dates for Weekly which is Losses and Genius Premiums
					Select @dtMaxEDWWeeklStartDate = Max(EDWDataBeginDate),@dtMaxEDWWeeklEndDate = MAx(EDWDataEndDate)
						From [ETL].[Procede].[InwardBridge_Control]
						Where  [BridgeType_ID] = 4 And (ProcedeExtractFlag = 1 Or ProcedeLoadFlag = 1)
						And EnvironmentID = @intEnvironmentID					

					--Increment the Run Number
					Set @intUseRunNum = @intMaxRunNum + 1

					--Increment the End Date by One Day
					Set @dtUseRunEndDate = DATEADD(d,1,@dtMaxRunEndDate)
					--Use the Max Run Date as End Date
					Set @dtUseRunBeginDate = @dtMaxRunEndDate
					
					--Increment the Start and End EDW Dates.
					Set @dtUseEDWStartDate = DATEADD(DD,1,@dtMaxEDWEndDate)
					Set @dtUseEDWEndDate = DATEADD(DD,1,@dtMaxEDWEndDate)
					-- Check if the date is month end  catchup Daily and weekly show not run 
					 If exists( SELECT 1 FROM Insight.dbo.accounting_periods   WHERE ( CAST(GETDATE()  AS DATE)  > CAST(accounting_period_close_date  AS DATE) 
									AND   CAST(GETDATE()  AS DATE)  < CAST(Procede_start_date   AS DATE) )  )
					    Begin
						Print 'Do Not Run'
						Set @intUseRunNum = -111
						END   

					--At this point, we have the Max Date, The Load Count which says if we already ran this bridge or not
					ELSE IF @ActualDailyRunDate = @dtMaxEDWEndDate
					Begin
						--If the Date we are supposed to run the Daily bridge has already been run, we do not need to run again.
						--Just send out a Flag saying attempt has been to re-run the same bridge.
						Print 'Already Run for this Day. Do Not Run'
						Set @intEnvironmentID = -3
						Set @intUseRunNum = @intMaxRunNum
					End						
					--If the Date after increment is in the Future, return -1 so that an Alert email is sent out.
					Else If  Convert(DateTime,@ActualDailyRunDate) > Convert(DateTime,@dtUseEDWStartDate)
					--Convert(DateTime,@dtUseEDWStartDate) >= Convert(DateTime,@Today) OR Convert(DateTime,@dtUseEDWEndDate) >= Convert(DateTime,@Today)
					Begin
						Print 'Do Not Run'
						Set @intUseRunNum = -2
					End
						 
					Else	

					--Make Entries into the Control Table. This is per Environment. The Source System can be ALL, DRAGON or GENIUS. Dragon and GENIUS cannot have two different EDW dates for SAME Environment
					--If we need that, run the Inward Bridge Twice for each Source System within the same Environment.
					Begin
						INSERT [Procede].[InwardBridge_Control] (EnvironmentID,[SourceSystem],[BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], 	[GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount]) 
						 VALUES (@intEnvironmentID,'ALL', 1, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWStartDate, @dtUseEDWEndDate, 0, 0, 0, 0, 0, 0)
						
						INSERT [Procede].[InwardBridge_Control] (EnvironmentID,[SourceSystem],[BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], 	[GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount]) 
						 VALUES (@intEnvironmentID,'DRAGON', 2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtMaxDragonMonthlyEDWStartDate, @dtMaxDragonMonthlyEDWEndDate, 1, 1, 0, 0, 0, 0)
						INSERT [Procede].[InwardBridge_Control] (EnvironmentID,[SourceSystem],[BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], 	[GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount]) 
						 VALUES (@intEnvironmentID,'GENIUS', 2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtMaxEDWWeeklStartDate, @dtMaxEDWWeeklEndDate, 1, 1, 0, 0, 0, 0)						 
						INSERT [Procede].[InwardBridge_Control] (EnvironmentID,[SourceSystem],[BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], 	[GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount]) 
						 VALUES (@intEnvironmentID,'OPENBOX', 2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtMaxEDWWeeklStartDate, @dtMaxEDWWeeklEndDate, 1, 1, 0, 0, 0, 0)						 
						INSERT [Procede].[InwardBridge_Control] (EnvironmentID,[SourceSystem],[BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], 	[GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount]) 
						 VALUES (@intEnvironmentID,'ALL', 2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtMaxEDWWeeklStartDate, @dtMaxEDWWeeklEndDate, 1, 1, 0, 0, 0, 0)						 
						--INSERT [Procede].[InwardBridge_Control] (EnvironmentID,[SourceSystem],[BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], 	[GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount]) 
						-- VALUES (@intEnvironmentID,'DRAGON', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtMaxEDWWeeklStartDate, @dtMaxEDWWeeklEndDate, 1, 1, 0, 0, 0, 0)
						--INSERT [Procede].[InwardBridge_Control] (EnvironmentID,[SourceSystem],[BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], 	[GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount]) 
						-- VALUES (@intEnvironmentID,'GENIUS', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtMaxEDWWeeklStartDate, @dtMaxEDWWeeklEndDate, 1, 1, 0, 0, 0, 0)	
						--INSERT [Procede].[InwardBridge_Control] (EnvironmentID,[SourceSystem],[BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], 	[GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount]) 
						-- VALUES (@intEnvironmentID,'OPENBOX', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtMaxEDWWeeklStartDate, @dtMaxEDWWeeklEndDate, 1, 1, 0, 0, 0, 0)						 					 
						INSERT [Procede].[InwardBridge_Control] (EnvironmentID,[SourceSystem],[BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], 	[GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount]) 
						 VALUES (@intEnvironmentID,'ALL', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtMaxEDWWeeklStartDate, @dtMaxEDWWeeklEndDate, 1, 1, 0, 0, 0, 0)						 					 
						
						INSERT [Procede].[InwardBridge_Control] (EnvironmentID,[SourceSystem],[BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], 		[GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount]) 
						 VALUES (@intEnvironmentID,'DRAGON', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtMaxEDWWeeklStartDate, @dtMaxEDWWeeklEndDate, 1, 1, 0, 0, 0, 0)
						INSERT [Procede].[InwardBridge_Control] (EnvironmentID,[SourceSystem],[BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], 		[GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount]) 
						 VALUES (@intEnvironmentID,'GENIUS', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtMaxEDWWeeklStartDate, @dtMaxEDWWeeklEndDate, 1, 1, 0, 0, 0, 0)
						INSERT [Procede].[InwardBridge_Control] (EnvironmentID,[SourceSystem],[BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], 		[GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount]) 
						 VALUES (@intEnvironmentID,'OPENBOX', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtMaxEDWWeeklStartDate, @dtMaxEDWWeeklEndDate, 1, 1, 0, 0, 0, 0)						 
						INSERT [Procede].[InwardBridge_Control] (EnvironmentID,[SourceSystem],[BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], 		[GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount]) 
						 VALUES (@intEnvironmentID,'ALL', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtMaxEDWWeeklStartDate, @dtMaxEDWWeeklEndDate, 1, 1, 0, 0, 0, 0)						 

					End
				End
				Else
				Begin
					--Use the Max Run Number which is Not Used Yet
					Select @intUseRunNum = @intMaxRunNum						
				End

				Select @intUseRunNum RunNumber, @intEnvironmentID EnvironmentID

		End
		/* Monthly not used anymore
		Else If @strFrequency = 'Monthly' 
		Begin
				Select @intMaxRunNum = 0
				--Get the Maximum Run Number from Control Table which has atleast one bridge with ProcedeLoadFlag = 0
				Select @intMaxRunNum = Max(RunNumber) From [ETL].[Procede].[InwardBridge_Control] 
				Where EnvironmentID = @intEnvironmentID
				Group by [RunNumber] Having SUM(ProcedeLoadFlag) < 4

				--If we have a Inward Bridge record we can use, use it.
				If @intMaxRunNum = 0
				Begin
					--Get the Max Run Number from Control Table.
					Select @intMaxRunNum = Max(RunNumber) From [ETL].[Procede].[InwardBridge_Control] Where EnvironmentID = @intEnvironmentID
					
					--Get the Begin and End Dates for that Run Number. These dates are used by Procede.
					Select @dtMaxRunBeginDate = MAX(RunBeginDate),@dtMaxRunEndDate = MAX(RunEndDate)
					From [ETL].[Procede].[InwardBridge_Control]
					Where  RunNumber = @intMaxRunNum
					AND EnvironmentID = @intEnvironmentID

				
					--When we are running Monthly Process, we need to get the Begin/End Dates for all the four bridges
					
					--Daily Bridges:
					--Increment the Start and End EDW Dates by 1 Day
					--Get the EDW Begin and End Date for Inward Risks and Inward Claims ([BridgeType_ID] = 1 or 3)
					Select @dtMaxEDWStartDate = Max(EDWDataBeginDate),@dtMaxEDWEndDate = MAx(EDWDataEndDate)
					From [ETL].[Procede].[InwardBridge_Control]
					Where  [BridgeType_ID] = 1 And ProcedeExtractFlag = 1
					And EnvironmentID = @intEnvironmentID
					
					Set @dtUseEDWDailyStartDate = DATEADD(DD,1,@dtMaxEDWEndDate)
					Set @dtUseEDWDailyEndDate = DATEADD(DD,1,@dtMaxEDWEndDate)
					
					--Weekly Bridges	
					--Get the EDW Begin and End Date for Inward Losses and Inward Premiums for Genius ([BridgeType_ID] = 2 or 4)
					Select @dtMaxEDWStartDate = Max(EDWDataBeginDate),@dtMaxEDWEndDate = MAx(EDWDataEndDate)
					From [ETL].[Procede].[InwardBridge_Control]
					Where  [BridgeType_ID] = 4 And ProcedeExtractFlag = 1
					AND EnvironmentID = @intEnvironmentID
					
					--The Start Date is Max Date + 1
					Set @dtUseEDWWeeklyStartDate = DATEADD(DD,1,@dtMaxEDWEndDate)
					--The End Date will be Last Day of the Month
					SET @dtUseEDWWeeklyEndDate = DATEADD(DD, -1, DATEADD(M, 1, CAST(FLOOR(CAST(@dtUseEDWWeeklyStartDate AS DECIMAL(12, 5))) - (DAY(@dtUseEDWWeeklyStartDate) - 1) AS DATETIME)))
					
					
					--Monthly Bridges
					Select @dtMaxEDWStartDate = Max(EDWDataBeginDate),@dtMaxEDWEndDate = MAx(EDWDataEndDate)
					From [ETL].[Procede].[InwardBridge_Control]
					Where  [BridgeType_ID] = 2 And ProcedeExtractFlag = 1 And (SourceSystem = 'Dragon' OR SourceSystem = 'ALL')
					And EnvironmentID = @intEnvironmentID
					
					If isNull(@dtMaxEDWStartDate,'01-Jan-1900') = '01-Jan-1900'
					Begin
						--Increment the Start and End EDW Dates.
						Set @dtUseEDWMonthlyStartDate =  CAST(FLOOR(CAST(@dtUseEDWWeeklyEndDate AS DECIMAL(12, 5))) - (DAY(@dtUseEDWWeeklyEndDate) - 1) AS DATETIME)
						Set @dtUseEDWMonthlyEndDate = @dtUseEDWWeeklyEndDate
											
					End
					Else
					Begin
						--Increment the Start and End EDW Dates.
						Set @dtUseEDWMonthlyStartDate = DATEADD(DD,1,@dtMaxEDWEndDate)
						Set @dtUseEDWMonthlyEndDate = @dtUseEDWWeeklyEndDate
					End
							
					--Increment the Run Number
					Set @intUseRunNum = @intMaxRunNum + 1

					--Increment the End Date by One Day
					Set @dtUseRunEndDate = DATEADD(d,1,@dtMaxRunEndDate)
					--Use the Max Run Date as End Date
					Set @dtUseRunBeginDate = @dtMaxRunEndDate
					
					--If the Date after increment is in the Future, return -1 so that an Alert email is sent out.
					If @dtUseEDWDailyStartDate >=  @Today OR @dtUseEDWDailyEndDate >= @Today OR @dtUseEDWWeeklyStartDate >= @Today OR @dtUseEDWWeeklyEndDate >= @Today OR @dtUseEDWMonthlyStartDate >= @Today OR @dtUseEDWMonthlyEndDate >= @Today
					Begin
						--Print 'Do Not Run'
						Set @intUseRunNum = -1
					End
					Else
					--Make Entries into the Control Table.
					Begin
								--Inward Risks - use Daily EDW Start and End Dates
								INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
								 VALUES ('ALL', 1, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWMonthlyStartDate, @dtUseEDWMonthlyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
						 
								--Inward Premiums - GENIUS - use Weekly EDW Start and End Dates
								INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
									VALUES ('GENIUS', 2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
									
								--Inward Premiums - OPENBOX - use Weekly EDW Start and End Dates
								INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
									VALUES ('OPENBOX', 2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)									
													
								--Inward Premiums - Dragon - use Monthly EDW Start and End Dates
								INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
									VALUES ('DRAGON', 2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWMonthlyStartDate, @dtUseEDWMonthlyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
												
								 --Inward Claims - use Daily EDW Start and End Dates
								--INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
								-- VALUES ('DRAGON', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWMonthlyStartDate, @dtUseEDWMonthlyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
								--INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
								-- VALUES ('GENIUS', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWMonthlyStartDate, @dtUseEDWMonthlyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)								 
								--INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
								-- VALUES ('OPENBOX', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWMonthlyStartDate, @dtUseEDWMonthlyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)								 								 
								INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
								 VALUES ('ALL', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWMonthlyStartDate, @dtUseEDWMonthlyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)								 								 

								 --Inward Loss - Both - use Weekly EDW Start and End Dates
								INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
								 VALUES ('DRAGON', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
								 
								INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
								 VALUES ('GENIUS', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)		
								INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
								 VALUES ('OPENBOX', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)								 								 						 
					End
				End
				Else
				Begin
					--Use the Max Run Number which is Not Used.
					Select @intUseRunNum = @intMaxRunNum
				End
				
				Select @intUseRunNum RunNumber, @intEnvironmentID EnvironmentID
				--RETURN @intUseRunNum 
		End
*/
		--********************************************************
			ELSE IF @strFrequency = 'EarlyClose'

			Begin
				Select @intMaxRunNum = 0
				--Get the Maximum Run Number from Control Table which has atleast one bridge with ProcedeLoadFlag = 0
				Select @intMaxRunNum = Max(RunNumber) From [ETL].[Procede].[InwardBridge_Control] 
				Where EnvironmentID = @intEnvironmentID
				Group by [RunNumber] Having SUM(ProcedeLoadFlag) < 4

				--If we have a Inward Bridge record we can use, use it.
				If @intMaxRunNum = 0
				Begin
				
					--Get the Max Run Number from Control Table.
					Select @intMaxRunNum = Max(RunNumber) From [ETL].[Procede].[InwardBridge_Control] Where EnvironmentID = @intEnvironmentID
					
					--Get the Begin and End Dates for that Run Number. These dates are used by Procede.
					Select @dtMaxRunBeginDate = MAX(RunBeginDate),@dtMaxRunEndDate = MAX(RunEndDate)
					From [ETL].[Procede].[InwardBridge_Control]
					Where  RunNumber = @intMaxRunNum
					AND EnvironmentID = @intEnvironmentID

				
					--When we are running Monthly Process, we need to get the Begin/End Dates for all the four bridges
					--Daily Bridges:
					--Increment the Start and End EDW Dates by 1 Day
					--Get the EDW Begin and End Date for Inward Risks and Inward Claims ([BridgeType_ID] = 1 or 3)
					Select @dtMaxEDWStartDate = Max(EDWDataBeginDate),@dtMaxEDWEndDate = MAx(EDWDataEndDate)
					From [ETL].[Procede].[InwardBridge_Control]
					Where  [BridgeType_ID] = 1 And ProcedeExtractFlag = 1
					And EnvironmentID = @intEnvironmentID
					
					--If it is a Early Close, get the Month Period which we are closing:
					Set @dtClosePeriod = Convert(Varchar(4),YEAR(@dtMaxEDWEndDate)) + '/' + RIGHT('0' + Convert(Varchar(2),Month(@dtMaxEDWEndDate)),2)
					select @dtCloseDate = CloseDate from EDW_PREPROD.dbo.LOOKUP_MONTH_END where ReportingMonth=@dtClosePeriod
					
					--MS -Or if ME table is not available - Use today's date - only when run the day after the close
					--SELECT @dtCloseDate = DATEADD(DD, -1, @today)

					Set @dtUseEDWDailyStartDate = DATEADD(DD,1,@dtMaxEDWEndDate)
					--Set @dtUseEDWDailyEndDate = DATEADD(DD,1,@dtMaxEDWEndDate)
					--For Policy and Claims Bridge  - Pick up data until yesterday in case we're running close later
					Set @dtUseEDWDailyEndDate = DATEADD(DD,-1,@Today)
					
					--Weekly Bridges	
					--Get the EDW Begin and End Date for Inward Losses and Inward Premiums for Genius ([BridgeType_ID] = 2 or 4)
					Select @dtMaxEDWStartDate = Max(EDWDataBeginDate),@dtMaxEDWEndDate = MAx(EDWDataEndDate)
					From [ETL].[Procede].[InwardBridge_Control]
					Where  [BridgeType_ID] = 4 And ProcedeExtractFlag = 1
					AND EnvironmentID = @intEnvironmentID
					
					--The Start Date is Max Date + 1
					Set @dtUseEDWWeeklyStartDate = DATEADD(DD,1,@dtMaxEDWEndDate)
					--The End Date will be Last Day of the Month
					SET @dtUseEDWWeeklyEndDate = DATEADD(DD, -1, DATEADD(M, 1, CAST(FLOOR(CAST(@dtUseEDWWeeklyStartDate AS DECIMAL(12, 5))) - (DAY(@dtUseEDWWeeklyStartDate) - 1) AS DATETIME)))
					
					
					--Monthly Bridges
					Select @dtMaxEDWStartDate = Max(EDWDataBeginDate),@dtMaxEDWEndDate = MAx(EDWDataEndDate)
					From [ETL].[Procede].[InwardBridge_Control]
					Where  [BridgeType_ID] = 2 And ProcedeExtractFlag = 1 And SourceSystem = 'Dragon' 
					And EnvironmentID = @intEnvironmentID
					And (Is_Monthly=0 OR Is_monthly IS NULL) --11/11/25-Added filter as part of the change to make the Dragon process weekly
					
					If isNull(@dtMaxEDWStartDate,'01-Jan-1900') = '01-Jan-1900'
					Begin
						--Increment the Start and End EDW Dates.
						Set @dtUseEDWMonthlyStartDate =  CAST(FLOOR(CAST(@dtUseEDWWeeklyEndDate AS DECIMAL(12, 5))) - (DAY(@dtUseEDWWeeklyEndDate) - 1) AS DATETIME)
						Set @dtUseEDWMonthlyEndDate = @dtUseEDWWeeklyEndDate
											
					End
					Else
					Begin
						--Increment the Start and End EDW Dates.
						Set @dtUseEDWMonthlyStartDate = DATEADD(DD,1,@dtMaxEDWEndDate)
						Set @dtUseEDWMonthlyEndDate = @dtUseEDWWeeklyEndDate
					End
							
					--Increment the Run Number
					Set @intUseRunNum = @intMaxRunNum + 1

					--Increment the End Date by One Day
					Set @dtUseRunEndDate = DATEADD(d,1,@dtMaxRunEndDate)
					--Use the Max Run Date as End Date
					Set @dtUseRunBeginDate = @dtMaxRunEndDate
					
					--If the Date after increment is in the Future, return -1 so that an Alert email is sent out.
					If @dtUseEDWDailyStartDate >=  @Today OR @dtUseEDWDailyEndDate >= @Today OR @dtUseEDWWeeklyStartDate >= @Today OR @dtUseEDWMonthlyStartDate >= @Today
					Begin
						--Print 'Do Not Run'
						Set @intUseRunNum = -1
					End
					Else
					--Make Entries into the Control Table.
					Begin
					--***********
					--EarlyClose
					--***********
						----Inward Risks - use Daily EDW Start and End Dates
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
						VALUES ('ALL', 1, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWMonthlyStartDate, @dtUseEDWDailyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
						 
						----Inward Premiums - GENIUS - use Weekly EDW Start and End Dates
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID,Is_Monthly) 
						VALUES ('GENIUS', 2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtCloseDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID,1)
									
						----Inward Premiums - OPENBOX - use Weekly EDW Start and End Dates
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID,Is_Monthly) 
						VALUES ('OPENBOX', 2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtCloseDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID,1)									

						----Inward Premiums - FIRSTGEN - use Weekly EDW Start and End Dates
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID,Is_Monthly) 
						VALUES ('ALL', 2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtCloseDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID,1)

						/* 11/11/25- Commented as part of the change to make the Dragon process weekly
						----Inward Premiums - Dragon - use Monthly EDW Start and End Dates
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
						VALUES ('DRAGON', 2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWMonthlyStartDate, @dtUseEDWMonthlyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
						*/	
						
						----Inward Premiums - Dragon - use Weekly EDW Start and End Dates
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID,Is_Monthly) 
						VALUES ('DRAGON', 2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtCloseDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID,1)
						
						-- --Inward Claims - use Daily EDW Start and End Dates
						--INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
						--	VALUES ('DRAGON', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWMonthlyStartDate, @dtCloseDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
						--INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
						--	VALUES ('GENIUS', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWMonthlyStartDate, @dtCloseDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)								 
						--INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
						--	VALUES ('OPENBOX', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWMonthlyStartDate, @dtCloseDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)								 								 
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('ALL', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWMonthlyStartDate, @dtUseEDWDailyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)								 								 
		 
					 	-- --Inward Loss - Both - use Weekly EDW Start and End Dates
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('DRAGON', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtCloseDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('GENIUS', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtCloseDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)		
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('OPENBOX', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtCloseDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)								 								 						 
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('ALL', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtCloseDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)								 								 						 

					End
				End

				Else
				Begin
					--Use the Max Run Number which is Not Used.
					Select @intUseRunNum = @intMaxRunNum
				End
				
				Select @intUseRunNum RunNumber, @intEnvironmentID EnvironmentID
				--RETURN @intUseRunNum 
			End

			--********************************************************
			ELSE IF @strFrequency = 'CatchUp'
			Begin
				Select @intMaxRunNum = 0
				--Get the Maximum Run Number from Control Table which has atleast one bridge with ProcedeLoadFlag = 0
				Select @intMaxRunNum = Max(RunNumber) From [ETL].[Procede].[InwardBridge_Control] 
				Where EnvironmentID = @intEnvironmentID
				Group by [RunNumber] Having SUM(ProcedeLoadFlag) < 4

				--If we have a Inward Bridge record we can use, use it.
				If @intMaxRunNum = 0
				Begin
					--Get the Max Run Number from Control Table.
					Select @intMaxRunNum = Max(RunNumber) From [ETL].[Procede].[InwardBridge_Control] Where EnvironmentID = @intEnvironmentID
					
					--Get the Begin and End Dates for that Run Number. These dates are used by Procede.
					Select @dtMaxRunBeginDate = MAX(RunBeginDate),@dtMaxRunEndDate = MAX(RunEndDate)
					From [ETL].[Procede].[InwardBridge_Control]
					Where  RunNumber = @intMaxRunNum
					AND EnvironmentID = @intEnvironmentID

				
					--For CatchUp - Run all the bridges  from the Early MonthEnd to the End of the Month
					--Since Dragon was loaded for entire month - dkip Dragon loads
					
					--Weekly Bridges	
					--Get the EDW Begin and End Date for Inward Losses and Inward Premiums for Genius ([BridgeType_ID] = 2 or 4)
					Select @dtMaxEDWStartDate = Max(EDWDataBeginDate),@dtMaxEDWEndDate = MAx(EDWDataEndDate)
					From [ETL].[Procede].[InwardBridge_Control]
					Where  [BridgeType_ID] = 4 And ProcedeExtractFlag = 1
					AND EnvironmentID = @intEnvironmentID
					
					--The Start Date is Max Date + 1
					Set @dtUseEDWWeeklyStartDate = DATEADD(DD,1,@dtMaxEDWEndDate)
					--The End Date will be Last Day of the Month
					SET @dtUseEDWWeeklyEndDate = DATEADD(DD, -1, DATEADD(M, 1, CAST(FLOOR(CAST(@dtUseEDWWeeklyStartDate AS DECIMAL(12, 5))) - (DAY(@dtUseEDWWeeklyStartDate) - 1) AS DATETIME)))
					
					
					--For Policy and for Claims  - step back two days for the Start day to make sure late Claims on the day of the ME are picked up
					Set @dtUseEDWDailyStartDate  = DATEADD(DD,-2,@dtUseEDWWeeklyStartDate)
					--For Policy Bridge - Pick up data until yesterday
					Set @dtUseEDWDailyEndDate = DATEADD(DD,-1,@Today)

					/* 11/11/25-Commented as part of the change to make the Dragon process weekly

					--For Dragon CatchUp, we do not load the premiums. So, we need to create the entry with previous month's start end dates.
					--Get MAX EDW Start and End Dates for Weekly which is Losses and Genius Premiums
					Select @dtMaxDragonMonthlyEDWStartDate = Max(EDWDataBeginDate),@dtMaxDragonMonthlyEDWEndDate = MAx(EDWDataEndDate)
					From [ETL].[Procede].[InwardBridge_Control]
					Where  [BridgeType_ID] = 2 And (ProcedeExtractFlag = 1 Or ProcedeLoadFlag = 1) And SourceSystem ='DRAGON'
					And EnvironmentID = @intEnvironmentID
					*/
					-- we can use @dtMaxDragonMonthlyEDWEndDate as Month end date as well??
					-- SET @dtUseEDWWeeklyEndDate =  @dtMaxDragonMonthlyEDWEndDate
							
					--Increment the Run Number
					Set @intUseRunNum = @intMaxRunNum + 1

					--Increment the End Date by One Day
					Set @dtUseRunEndDate = DATEADD(d,1,@dtMaxRunEndDate)
					--Use the Max Run Date as End Date
					Set @dtUseRunBeginDate = @dtMaxRunEndDate
					
					--If the Date after increment is in the Future, return -1 so that an Alert email is sent out.
					If  @dtUseEDWWeeklyStartDate >= @Today OR @dtUseEDWWeeklyEndDate >= @Today OR @dtUseEDWMonthlyStartDate >= @Today OR @dtUseEDWMonthlyEndDate >= @Today
					Begin
						--Print 'Do Not Run'
						Set @intUseRunNum = -1
					End
					Else
					--Make Entries into the Control Table.
					Begin
					--**********
					--'CatchUp'
					--**********
						--Inward Risks - use Daily EDW Start and End Dates
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('ALL', 1, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWDailyStartDate, @dtUseEDWDailyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
						 
						--Inward Premiums - GENIUS - use Weekly EDW Start and End Dates
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('GENIUS', 2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
									
						--Inward Premiums - OPENBOX - use Weekly EDW Start and End Dates
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('OPENBOX', 2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)									
						
						--Inward Premiums - FIRSTGEN - use Weekly EDW Start and End Dates
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('ALL', 2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
						
						/*11/11/25-Commented as part of the change to make the Dragon process weekly	
						
						--Inward Premiums - Dragon - use Monthly EDW Start and End Dates - -do not run DRAGON
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('DRAGON', 2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtMaxDragonMonthlyEDWStartDate, @dtMaxDragonMonthlyEDWEndDate, 1, 1, 0, 0, 0, 0,@intEnvironmentID)
						*/	
						
						--Inward Premiums - Dragon - use Monthly EDW Start and End Dates - -do not run DRAGON
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('DRAGON', 2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
						--Inward Claims - use Daily EDW Start and End Dates
						--INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
						--	VALUES ('DRAGON', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWDailyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
						--INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
						--	VALUES ('GENIUS', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWDailyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)								 
						--INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
						--	VALUES ('OPENBOX', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWDailyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)								 								 
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('ALL', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWDailyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)								 								 
								 
						--Inward Loss - Both - use Weekly EDW Start and End Dates
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('DRAGON', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
								 
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('GENIUS', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)		
						
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('OPENBOX', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)								 								 						 
						
						INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							VALUES ('ALL', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)								 								 						 

					End
				End
				Else
				Begin
					--Use the Max Run Number which is Not Used.
					Select @intUseRunNum = @intMaxRunNum
				End
				
				Select @intUseRunNum RunNumber, @intEnvironmentID EnvironmentID
				--RETURN @intUseRunNum 
			
			End

		Else If @strFrequency = 'Weekly'
		Begin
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
					
					/* 11/11/25-Commented as part of the change to make the Dragon process weekly

					--If it is Dragon Weekly, we do not load the premiums. So, we need to create the entry with previous month's start end dates.
					--Get MAX EDW Start and End Dates for Weekly which is Losses and Genius Premiums
					Select @dtMaxDragonMonthlyEDWStartDate = Max(EDWDataBeginDate),@dtMaxDragonMonthlyEDWEndDate = MAx(EDWDataEndDate)
						From [ETL].[Procede].[InwardBridge_Control]
						Where  [BridgeType_ID] = 2 And (ProcedeExtractFlag = 1 Or ProcedeLoadFlag = 1) And SourceSystem ='DRAGON'
						And EnvironmentID = @intEnvironmentID
					*/	
						
					--Weekly Bridges
					--Get MAX EDW Start and End Dates for Weekly which is Losses and Genius Premiums
					Select @dtMaxEDWStartDate = Max(EDWDataBeginDate),@dtMaxEDWEndDate = MAx(EDWDataEndDate)
						From [ETL].[Procede].[InwardBridge_Control]
						Where  [BridgeType_ID] = 4 And (ProcedeExtractFlag = 1 Or ProcedeLoadFlag = 1)
						And EnvironmentID = @intEnvironmentID

				Set @dtUseEDWStartDate = DATEADD(DD,1,@dtMaxEDWEndDate)
				Set @dtUseEDWEndDate = DATEADD(DAY, (7-datepart (dw, @dtUseEDWStartDate)), @dtUseEDWStartDate) 
	
					--Increment the Start Date by 1
					Set @dtUseEDWWeeklyStartDate = DATEADD(DD,1,@dtMaxEDWEndDate)
					--Increment the End Date by 7 Days for weekly
					If datepart (dw, @dtUseEDWWeeklyStartDate) = 7
						Begin
							Set @dtUseEDWWeeklyEndDate =  DATEADD(DAY, 6, @dtUseEDWWeeklyStartDate) 
						End
					Else
						Begin
							Set @dtUseEDWWeeklyEndDate =  DATEADD(DAY, (6-datepart (dw, @dtUseEDWWeeklyStartDate)), @dtUseEDWWeeklyStartDate) 
						End
				
					--DAILY Bridges for Yesterday.
					--Get the EDW Begin and End Date for Inward Risks and Inward Claims ([BridgeType_ID] = 1 or 3)
					Select @dtMaxEDWStartDate = Max(EDWDataBeginDate),@dtMaxEDWEndDate = MAx(EDWDataEndDate)
					From [ETL].[Procede].[InwardBridge_Control]
					Where  [BridgeType_ID] = 1 And ProcedeExtractFlag = 1
					And EnvironmentID = @intEnvironmentID

					--Increment the Start and End EDW Dates.
					Set @dtUseEDWDailyStartDate = DATEADD(DD,1,@dtMaxEDWEndDate)
					Set @dtUseEDWDailyEndDate = DATEADD(DD,1,@dtMaxEDWEndDate)

					--Increment the Run Number
					Set @intUseRunNum = @intMaxRunNum + 1

					--Increment the Run Start and End Dates
					Set @dtUseRunEndDate = DATEADD(d,1,@dtMaxRunEndDate)
					Set @dtUseRunBeginDate = @dtMaxRunEndDate

					--For Policy Bridge - Pick up data until yesterday in case we're running Weekly on Monday
					Set @dtUseEDWDailyEndDate = DATEADD(DD,-1,@Today)
					--For Policy and for Claims  - step back 3 weeks from the Start day to pick up backed policies that might have been dated the first of the month
					Set @dtUseEDWDailyStartDate  = DATEADD(DD,-20 ,@dtUseEDWWeeklyStartDate)


					-- Check if the date is month end  catchup Daily and weekly show not run 
				If exists( SELECT 1 FROM Insight.dbo.accounting_periods   WHERE ( CAST(GETDATE()  AS DATE)  > CAST(accounting_period_close_date  AS DATE) 
									AND   CAST(GETDATE()  AS DATE)  < CAST(Procede_start_date   AS DATE) )  )
					    Begin
						--Print 'Do Not Run'
						Set @intUseRunNum = -111
						END   
				--Check if the Start and End Dates are > Today
				Else  IF @dtUseEDWWeeklyStartDate >= @Today OR @dtUseEDWWeeklyEndDate >= @Today Or @dtUseEDWDailyStartDate >= @Today Or @dtUseEDWDailyEndDate >= @Today 
					Begin
						--Print 'Do Not Run'
						Set @intUseRunNum = -1
					END
                                   
					 
					Else	       
					Begin
							--Risk
							INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
								VALUES ('ALL', 1, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWDailyStartDate, @dtUseEDWDailyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
							
							/* 11/11/25-Commented as part of the change to make the Dragon process weekly
							--Premium
							INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
								VALUES ('DRAGON',2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtMaxDragonMonthlyEDWStartDate, @dtMaxDragonMonthlyEDWEndDate, 1, 1, 0, 0, 0, 0,@intEnvironmentID)
							*/
							--Premium
							INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID,Is_Monthly) 
								VALUES ('DRAGON',2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID,0)
							INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID,Is_Monthly) 
								VALUES ('GENIUS',2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID,0)
							INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID,Is_Monthly) 
								VALUES ('OPENBOX',2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID,0)								
							INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID,Is_Monthly) 
								VALUES ('ALL',2, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID,0)								

							--Claims
							--INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							--	 VALUES ('DRAGON', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
							--INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							--	 VALUES ('GENIUS', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
							--INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
							--	 VALUES ('OPENBOX', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)								 
							INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
								 VALUES ('ALL', 3, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWDailyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)								 
						 								 
							INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
								 VALUES ('DRAGON', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
							INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
								VALUES ('GENIUS', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)
							INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
								VALUES ('OPENBOX', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)								
							INSERT [Procede].[InwardBridge_Control] ([SourceSystem], [BridgeType_ID], [PkgExecutionLogID], [RunNumber], [RunBeginDate], [RunEndDate], [EDWDataBeginDate], [EDWDataEndDate], [ProcedeExtractFlag], [ProcedeLoadFlag], [RecordCount], [GoodRecCount], [Type1ErrRecCount], [Type2ErrRecCount],EnvironmentID) 
								VALUES ('ALL', 4, 1, @intUseRunNum, @dtUseRunBeginDate, @dtUseRunEndDate, @dtUseEDWWeeklyStartDate, @dtUseEDWWeeklyEndDate, 0, 0, 0, 0, 0, 0,@intEnvironmentID)								
	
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


