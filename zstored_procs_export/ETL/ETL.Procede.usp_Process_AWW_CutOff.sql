-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Process_AWW_CutOff


CREATE Procedure [Procede].[usp_Process_AWW_CutOff]
	(
		@strSourceSystem Varchar(25)
		,@intEnvironment int
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: Procede.usp_Process_AWW_CutOff
* Description: DO not send UDF 11 for Existing Claim's during AWW Go Live
* Input Parameters:	@strBridgeType, @strSourceSystem, @strEnvironment
* Output Parameters: None

Execution:
	Exec Procede.usp_Process_AWW_CutOff @strEnvironment = 'DEV'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 07/31/13	Vikram Bade			1.00			Initial Script Development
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
				AND IWB.EDWDataEndDate < '01-Sep-2013'
				AND IBT.InwardBridgeName = 'INWLOSS'
				And IWB.SourceSystem = @strSourceSystem
				And IWB.RecordCount <> 0
				order by RunNumber desc
					
				
				SELECT distinct Inward_Risk_ID,Claim_ID Into #ArchData from Procede.ARCH_InwardLossData ALOSS
								Inner Join Procede.InwardBridge_Control IWB
									on IWB.ControlID = ALOSS.ControlID
							Where ALOSS.ControlID <= @intMxControlID
							and IWB.SourceSystem  = @strSourceSystem
							
				Update Procede.STG_InwardLossData
					Set UDF_15_Master_Indicator = 'AWWCO'
				--Select IWL.*
				From Procede.STG_InwardLossData IWL
					Inner Join #ArchData SQ
					on SQ.Claim_ID = IWL.Claim_ID and SQ.Inward_Risk_ID = IWL.Inward_Risk_ID
				Where SQ.Inward_Risk_ID is Not Null
				And  IWL.UDF_15_Master_Indicator Not IN ('A','M')
				And IWL.Transaction_Source = CASE When @strSourceSystem ='DRAGON' Then 'IVOS' ELSE @strSourceSystem END

				Drop Table #ArchData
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


