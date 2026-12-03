-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Get_OutBr_ProcessingDate


CREATE Procedure Procede.usp_Get_OutBr_ProcessingDate
	(
		@OutBridgeName Varchar(25) 
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Description: Gets latest processing date of the outward bridge procede load.
* Input Parameters:	@OutBridgeName
* Output Parameters: Last Processing Date of the Procede Load

Execution:
	Exec Procede.usp_Get_OutBr_ProcessingDate 3,'OUTPREM'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 01/05/11	Masha Shtaveman		1.00			Initial Script Development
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
	Declare @LastLoadDate DateTime

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY
	BEGIN TRANSACTION

	SET @LastLoadDate = '12/31/2000 12:59:59'

		--Get the Previous Procede Load Flag:
		SELECT @LastLoadDate = OBC.LoadStartDate	
		FROM 
			Procede.OutwardBridge_Control OBC
				Inner Join Procede.InwardBridgeType IBT
					ON OBC.BridgeType_ID = IBT.InwardBridgeID
		WHERE IBT.InwardBridgeName = @OutBridgeName
			AND OBC.ControlID = 
			( 
				SELECT MAX(OBC1.ControlID) 
					FROM Procede.OutwardBridge_Control OBC1
						Inner Join Procede.InwardBridgeType IBT1
							ON OBC1.BridgeType_ID = IBT1.InwardBridgeID
					WHERE IBT1.InwardBridgeName = @OutBridgeName
						AND OBC1.LoadEndDate IS NOT NULL
			)
		
			
		--Send the latest Load Date back to Package to process
		Select @LastLoadDate as LoadDate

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




