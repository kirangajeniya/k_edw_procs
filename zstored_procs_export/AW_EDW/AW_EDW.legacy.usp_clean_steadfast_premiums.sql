-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_clean_steadfast_premiums


CREATE PROCEDURE [legacy].[usp_clean_steadfast_premiums]
AS 

	/*********************************************************************************************************************************
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		25Oct2017	Carlos Goncalves	initial version
	**
	*************************************************************************************************************************************/

    SET NOCOUNT ON
    --SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_checkpoint BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50), 
        @v_summary_data_found INT = 0

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
					      
        SELECT  PolicySectionDetailCode ,
                RIPolicySectionDetailCode ,
                PolicyNumber ,
                CededPolicyNumber ,
                TransactionBranchCode ,
                TransactionBranchName ,
                TransactionBranchGroup ,
                TransactionAssuredCode ,
                TransactionAssuredName ,
                TransactionInsurerCode ,
                TransactionInsurerName ,
                TransactionLOBCode ,
                TransactionLOBName ,
                TransactionProdDeptCode ,
                TransactionProdDeptName ,
                RIPolicySectionName ,
                AssumedDirectFlag ,
                RiskLocationState ,
                RiskLocationStateCode ,
                RiskLocationCountry ,
                ICP ,
                ICP_Flag ,
                ParticipantCode ,
                ParticipantName
        INTO    #update_steadfast
        FROM    aw_edw.legacy.steadfast_gross_premiums
        GROUP BY PolicySectionDetailCode ,
                RIPolicySectionDetailCode ,
                PolicyNumber ,
                CededPolicyNumber ,
                TransactionBranchCode ,
                TransactionBranchName ,
                TransactionBranchGroup ,
                TransactionAssuredCode ,
                TransactionAssuredName ,
                TransactionInsurerCode ,
                TransactionInsurerName ,
                TransactionLOBCode ,
                TransactionLOBName ,
                TransactionProdDeptCode ,
                TransactionProdDeptName ,
                RIPolicySectionName ,
                AssumedDirectFlag ,
                RiskLocationState ,
                RiskLocationStateCode ,
                RiskLocationCountry ,
                ICP ,
                ICP_Flag ,
                ParticipantCode ,
                ParticipantName

		CREATE clustered INDEX PIndex
		ON #update_steadfast (PolicySectionDetailCode,RIPolicySectionDetailCode,TransactionBranchCode,TransactionInsurerCode,TransactionAssuredCode,ParticipantCode,TransactionLOBCode,TransactionProdDeptCode)

        UPDATE  aw_edw.legacy.steadfast_premiums
        SET     [Policy Number] = SRC.PolicyNumber ,
                CededPolicyNumber = SRC.CededPolicyNumber ,
                TransactionAssuredName = SRC.TransactionAssuredName ,
                TransactionInsurerName = SRC.TransactionInsurerName ,
                TransactionLOBName = SRC.TransactionLOBName ,
                TransactionProdDeptName = SRC.TransactionProdDeptName ,
                RIPolicySectionName = SRC.RIPolicySectionName ,
                AssumedDirectFlag = SRC.AssumedDirectFlag ,
                RiskLocationState = SRC.RiskLocationState ,
                RiskLocationStateCode = SRC.RiskLocationStateCode ,
                RiskLocationCountry = SRC.RiskLocationCountry ,
                ICP = SRC.ICP ,
                ICP_Flag = SRC.ICP_Flag ,
                ParticipantName = SRC.ParticipantName
        FROM    aw_edw.legacy.steadfast_premiums EP_GP
                INNER JOIN #update_steadfast SRC ON EP_GP.PolicySectionDetailCode = SRC.PolicySectionDetailCode
                                          AND EP_GP.RIPolicySectionDetailCode = SRC.RIPolicySectionDetailCode
                                          AND EP_GP.TransactionBranchCode COLLATE database_default = SRC.TransactionBranchCode
                                          AND EP_GP.TransactionInsurerCode COLLATE database_default = SRC.TransactionInsurerCode
                                          AND EP_GP.TransactionAssuredCode COLLATE database_default = SRC.TransactionAssuredCode
                                          AND EP_GP.ParticipantCode COLLATE database_default = SRC.ParticipantCode
                                          AND EP_GP.TransactionLOBCode COLLATE database_default = SRC.TransactionLOBCode
                                          AND EP_GP.TransactionProdDeptCode COLLATE database_default = SRC.TransactionProdDeptCode
		WHERE	EP_GP.PolicySectionDetailCode <> '1'

        UPDATE  aw_edw.legacy.steadfast_premiums
        SET     CededPolicyNumber = SRC.CededPolicyNumber ,
                TransactionAssuredName = SRC.TransactionAssuredName ,
                TransactionInsurerName = SRC.TransactionInsurerName ,
                TransactionLOBName = SRC.TransactionLOBName ,
                TransactionProdDeptName = SRC.TransactionProdDeptName ,
                RIPolicySectionName = SRC.RIPolicySectionName ,
                AssumedDirectFlag = SRC.AssumedDirectFlag ,
                RiskLocationState = SRC.RiskLocationState ,
                RiskLocationStateCode = SRC.RiskLocationStateCode ,
                RiskLocationCountry = SRC.RiskLocationCountry ,
                ICP = SRC.ICP ,
                ICP_Flag = SRC.ICP_Flag ,
                ParticipantName = SRC.ParticipantName
        FROM    aw_edw.legacy.steadfast_premiums EP_GP
                INNER JOIN #update_steadfast SRC ON EP_GP.PolicySectionDetailCode = SRC.PolicySectionDetailCode
                                          AND EP_GP.RIPolicySectionDetailCode = SRC.RIPolicySectionDetailCode
                                          AND EP_GP.[Policy Number] = SRC.PolicyNumber
                                          AND EP_GP.TransactionBranchCode COLLATE database_default = SRC.TransactionBranchCode
                                          AND EP_GP.TransactionInsurerCode COLLATE database_default = SRC.TransactionInsurerCode
                                          AND EP_GP.TransactionAssuredCode COLLATE database_default = SRC.TransactionAssuredCode
                                          AND EP_GP.ParticipantCode COLLATE database_default = SRC.ParticipantCode
                                          AND EP_GP.TransactionLOBCode COLLATE database_default = SRC.TransactionLOBCode
                                          AND EP_GP.TransactionProdDeptCode COLLATE database_default = SRC.TransactionProdDeptCode
		WHERE	EP_GP.PolicySectionDetailCode = '1'

          			/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
            
        SELECT @v_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)

            /*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @v_max_event_id							
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading destination_table_name between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

			/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id

			/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

			/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH

