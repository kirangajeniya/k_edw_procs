-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Get_InwBr_RunSeqInfo


CREATE Procedure Procede.usp_Get_InwBr_RunSeqInfo
	(
		@NewRunNumber int,
		@InwBridgeName Varchar(25),
		@vnEnvironmentID Int
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Description: Checks if all paramters of this Run Sequence Number are OK
* Input Parameters:	@NewRunNumber
* Output Parameters: PassCheck as YES (Good) OR NO (Not Good)

Execution:
	Exec Procede.usp_Get_InwBr_RunSeqInfo 3,'INWRISK'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 01/25/10	Vikram Bade			1.00			Initial Script Development
* 02/02/10	Vikram Bade			1.01			Stored Procedure dev from Initial Script
* 02/16/10	Vikram Bade			1.02			Changed the Procedure Name From usp_SQL_Get_InwBr_RunSeqInfo to usp_Get_InwBr_RunSeqInfo
* 03/18/11	Vikram Bade			1.03			Added Source System to the result being returned.
* 01/04/12	Vikram Bade			1.04			Added Environment ID to inward Parameters.
* 02/21/12	Vikram Bade			2.00			Formatted the Stored Procedure as per Procedure Coding Standards
* 01/24/13	Vikram Bade			2.01			Added And ProcedeLoadFlag=0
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
	Declare @LoadFlag Int
	Declare @ControlID Int
	Declare @EDWStDate DateTime
	Declare @EDWEndDate DateTime
	Declare @RunStartDate DateTime
	Declare @RunEndDate DateTime
	Declare @SourceSystem Varchar(10)
	Declare @LoadCount INT
	
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY
	BEGIN TRANSACTION

	Select @LoadCount = COUNT(*)
		From Procede.InwardBridge_Control RD
					Inner Join Procede.InwardBridgeType IBT
						On RD.BridgeType_ID = IBT.InwardBridgeID
				Where RunNumber = @NewRunNumber
				And IBT.InwardBridgeName = @InwBridgeName
				And EnvironmentID = @vnEnvironmentID
				And ProcedeLoadFlag=0
	
	If @LoadCount > 0
	Begin
		--Get the Previous Procede Load Flag:
		Select @LoadFlag = ProcedeLoadFlag,@ControlID = ControlID,@EDWStDate = EDWDataBeginDate
			,@EDWEndDate = EDWDataEndDate,@RunStartDate = RunBeginDate,@RunEndDate = RunEndDate
			,@SourceSystem = SourceSystem
			From Procede.InwardBridge_Control RD
				Inner Join Procede.InwardBridgeType IBT
					On RD.BridgeType_ID = IBT.InwardBridgeID
			Where RunNumber = @NewRunNumber
			And IBT.InwardBridgeName = @InwBridgeName
			And EnvironmentID = @vnEnvironmentID
			And ProcedeLoadFlag=0
	End
	Else
	Begin
		Select Top 1 @LoadFlag = ProcedeLoadFlag,@ControlID = ControlID,@EDWStDate = EDWDataBeginDate
			,@EDWEndDate = EDWDataEndDate,@RunStartDate = RunBeginDate,@RunEndDate = RunEndDate
			,@SourceSystem = SourceSystem
			From Procede.InwardBridge_Control RD
				Inner Join Procede.InwardBridgeType IBT
					On RD.BridgeType_ID = IBT.InwardBridgeID
			Where RunNumber = @NewRunNumber
			And IBT.InwardBridgeName = @InwBridgeName
			And EnvironmentID = @vnEnvironmentID
	End
		
	--Send the Load Flag back to Package to make a decision
	Select @NewRunNumber as RunSeqNumber,@LoadFlag as LoadFlag,@ControlID as ControlID
		,@EDWStDate as EDWStartDate,@EDWEndDate as EDWEndDate
		,@RunStartDate as RunStartdate,@RunEndDate as RunEndDate,@SourceSystem as SourceSystem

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


