-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Process_Dragon_Genius_GoLive


CREATE Procedure Procede.usp_Process_Dragon_Genius_GoLive
	(
		@strBridgeType Varchar(10),
		@strSourceSystem Varchar(10),
		@intEnvironment int
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: Procede.usp_Process_Dragon_Genius_GoLive
* Description: DO not send the UDF which were added as part of Genius Go live
* Input Parameters:	@strBridgeType, @strSourceSystem, @strEnvironment
* Output Parameters: None

Execution:
	Exec Procede.usp_Process_Dragon_Genius_GoLive @strBridgeType = 'Premium', @strSourceSystem = 'Dragon', @strEnvironment = 'DEV'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 10/30/12	Vikram Bade			1.00			Initial Script Development
* 01/10/13	Vikram Bade			2.02			Added few other new stat code columns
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
        
	DEclare @intMxControlID int
	        
		SET @vn_error = 0
		SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
		SET @vn_rows_processed = 0
		SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY
	BEGIN TRANSACTION
	
			--GEt the cut off Control ID
			Select  Top 1 @intMxControlID = ControlID from Procede.InwardBridge_Control IWB
				Inner Join Procede.InwardBridgeType IBT
					on IBT.InwardBridgeID = IWB.BridgeType_ID
				Where IWB.EnvironmentiD = @intEnvironment
				AND IWB.EDWDataEndDate < '05-Jan-2013'
				AND IBT.InwardBridgeName = @strBridgeType
				And IWB.SourceSystem = @strSourceSystem
				And IWB.RecordCount <> 0
				order by RunNumber desc
					
		If @strBridgeType = 'INWLOSS'
		BEGIN
		
				Update Procede.STG_InwardLossData
					Set UDF_22_ClaimSection = ''
					,Profit_Center_Code = 'CutOff'
					,EDW_Profit_Center_Code = ''
					,ASLOB_Code = ''
					,Catastrophe_Code = ''
					,EDW_Catastrophe_Code = ''
				--SElect IWL.*
				From Procede.STG_InwardLossData IWL
					INner Join
						--GET DATA FROM STG AND MAP TO ARCH BASED ON ABOVE Control id
						(SELECT distinct Inward_Risk_ID,Claim_ID from Procede.ARCH_InwardLossData ALOSS
							WHere ControlID<=@intMxControlID
						) SQ
					on SQ.Claim_ID = IWL.Claim_ID and SQ.Inward_Risk_ID = IWL.Inward_Risk_ID
				Where SQ.Inward_Risk_ID is Not Null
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

