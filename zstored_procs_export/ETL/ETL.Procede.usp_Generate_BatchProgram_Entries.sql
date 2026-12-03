-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Generate_BatchProgram_Entries


CREATE Procedure Procede.usp_Generate_BatchProgram_Entries
	(
		@strBatchProgramType Varchar(10),
		@strBatchString Varchar(255),
		@strBatchRequester Varchar(25),
		@strEnvironment Varchar(25),
		@intRetValue Int OUTPUT
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: Procede.usp_Generate_BatchProgram_Entries
* Description: Generates Entries for Automation of Batch Programs
* Input Parameters:	@@strBatchProgramType,@@strBatchString,@@strBatchRequester,@strEnvironment
* Output Parameters: None.

Execution:
	Declare @intRetVal Int
	Exec Procede.usp_Generate_BatchProgram_Entries 'BATCHCALC','201206_LOREG,201206_PRREG','awacgbl\admin-vibade','TEST',@intRetVal OUTPUT
	Print @intRetVal
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 07/06/12	Vikram Bade			1.00			Initial Script Development
* 09/07/12	Vikram Bade			1.01			Added Batch Billing
* -----------------------------------------------------------------------------------------------------------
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

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

	--Declare Variables
	Declare @strInsertString Varchar(1000)
	Declare @intCnt as Int
	Declare @intStartCnt as Int
	Declare @intMaxCnt as Int
	Declare @strBatchRequest Varchar(25)
	Declare @strFinalSQL Varchar(1000)
	Declare @intRetCount Int
	Set @intRetCount = 1
	
BEGIN TRY
	BEGIN TRANSACTION
		--Set Initial Values
		Set @intStartCnt = 1

		--Drop the Temporary Table if it already exists.
		IF  EXISTS 
			(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Loop_Requests') AND Type = 'U') 
		BEGIN
			DROP TABLE #Loop_Requests
		END

		Create Table #Loop_Requests
			(
				RequestID [int] IDENTITY(1,1) NOT NULL,
				Request Varchar(25) NOT NULL
			)
		
		
		--Load Data into the Temporary table
		Insert Into #Loop_Requests(Request)
			(Select Items Collate Latin1_General_CI_AI From Procede.Split(@strBatchString,','))


		--Get the Total Count in the Temp Table
		Select @intCnt = COUNT(*) From #Loop_Requests
		
		Set @strInsertString = 'Insert Into [Procede].[BatchExecution_Log](EnvironmentName,ProgramType,BatchProgramName,BookingYear,BookingPeriod,CreationDateTime,CreationLogon) Values'

		--Loop Through the Table and generate the Insert Statement
		While @intStartCnt <= @intCnt
		Begin

			Select @strBatchRequest = Request from #Loop_Requests Where RequestID=@intStartCnt
			
			Set @strInsertString = @strInsertString + '(''' + @strEnvironment + ''',''' + @strBatchProgramType + ''',''' +
				CASE
						When SUBSTRING(@strBatchRequest,8,2) = 'LO' And SUBSTRING(@strBatchRequest,10,4) ='REG' Then 'LOSSCALC.BAT'
						When SUBSTRING(@strBatchRequest,8,2) = 'LO' And SUBSTRING(@strBatchRequest,10,4) ='ITD' Then 'LOSSITD.BAT'
						When SUBSTRING(@strBatchRequest,8,2) = 'PR' And SUBSTRING(@strBatchRequest,10,4) ='REG' Then 'PREMCALC.BAT'
						When SUBSTRING(@strBatchRequest,8,2) = 'PR' And SUBSTRING(@strBatchRequest,10,4) ='ITD' Then 'PREMITD.BAT'
						When @strBatchRequest = 'BILLC' Then 'CDJBILLC.BAT'
						When @strBatchRequest = 'BILLP' Then 'CDJBILLP.BAT'
				  End
				 + ''',' + 
				 CASE 
					WHEN SUBSTRING(@strBatchRequest,1,4) = 'BILL' THEN '0'
					ELSE SUBSTRING(@strBatchRequest,1,4) 
				 END
				 + ',' + 
				  CASE 
					WHEN SUBSTRING(@strBatchRequest,1,4) = 'BILL' THEN '0'
					ELSE SUBSTRING(@strBatchRequest,5,2)  
				 END
				 + ',''' + Convert(Varchar(50),GETDATE()) + ''',''' + @strBatchRequester + '''),'


			Set @intStartCnt = @intStartCnt + 1
		End

		Select @intRetCount = COUNT(*) from [Procede].[BatchExecution_Log] Where ProgramType=@strBatchProgramType and EnvironmentName=@strEnvironment And CompletionStatus is Null And CompletionTime is Null
		If @intRetCount > 0
			Begin
				Select @intRetValue = @intRetCount
			End
		Else
			Begin

				Set @strFinalSQL = Left(@strInsertString,Len(@strInsertString)-1)
				
				Execute(@strFinalSQL)
				Select @intRetValue = -9
			End
		

		SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id
		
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
