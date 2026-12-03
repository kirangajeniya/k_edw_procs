-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_llyds_lookup_lloyds_signings_history


-- EXEC SRC_LLOYDS_DB.[SSIS].[usp_llyds_lookup_lloyds_signings_history]

CREATE   PROCEDURE [SSIS].[usp_llyds_lookup_lloyds_signings_history]
AS 

/**********************************************************************************
**     Name:    SSIS.usp_llyds_lookup_lloyds_signings_history.sql
**     Desc:    Build history table for LOOKUP_LLOYDS_SIGNINGS_HISTORY.
**     Tables:  
**	 	   
**		   EDW_PREPROD.dbo.LOOKUP_LLOYDS_SIGNINGS_HISTORY
**
**		Date:     	Author:         Description:
**		----------	------------    -------------------------------------
**		2025-11-05	Vl.Savchuk		Initial version
**********************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS ON 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = 'SSIS.usp_llyds_lookup_lloyds_signings_history'
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

		BEGIN TRANSACTION

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_LLOYDS_SIGNINGS_HISTORY
		(
			[transn_id],[SectionReference],[SettlementCcy],[ProcessMonth],[Confirmed],[RecordType],[CategoryCode],[CategoryQualifier],
			[LPSONumber],[LPSODate],[LPSOVersion],[SignedLinePCT],[OrderPCT],[Broker],[YearOfAccount],[TrustFund],[RCC],[FILCode2],[FILCode4],
			[OriginalCcy],[Amount100Percent],[ROE],[Discount],[AmountSyndNet],[CatCode],[SettlementDueDate],[ActualPaymentDate],[Delinked],[OriginalROE],
			[original_uw_ref],[umr],[policynumber],[assured],[dti_code],[method_sett],
			[sNarrative1],[sNarrative2],[sNarrative3],[sNarrative4],[sNarrative5],[sNarrative6],[sNarrative7],[sNarrative8],[sNarrative9],
			[Actuarial_LOB],[Lloyds_LOB_Name],[Lloyds_LOB_Code],[deleted],[HashValue],[StartDate],[EndDate]
		)
		SELECT
			[transn_id],[SectionReference],[SettlementCcy],[ProcessMonth],[Confirmed],[RecordType],[CategoryCode],[CategoryQualifier],
			[LPSONumber],[LPSODate],[LPSOVersion],[SignedLinePCT],[OrderPCT],[Broker],[YearOfAccount],[TrustFund],[RCC],[FILCode2],[FILCode4],
			[OriginalCcy],[Amount100Percent],[ROE],[Discount],[AmountSyndNet],[CatCode],[SettlementDueDate],[ActualPaymentDate],[Delinked],[OriginalROE],
			[original_uw_ref],[umr],[policynumber],[assured],[dti_code],[method_sett],
			[sNarrative1],[sNarrative2],[sNarrative3],[sNarrative4],[sNarrative5],[sNarrative6],[sNarrative7],[sNarrative8],[sNarrative9],
			[Actuarial_LOB],[Lloyds_LOB_Name],[Lloyds_LOB_Code],[deleted],[HashValue],CAST(GETDATE() AS DATE),'9999-12-31'
		FROM
		(
			MERGE EDW_PREPROD.dbo.LOOKUP_LLOYDS_SIGNINGS_HISTORY AS DST
			USING (	SELECT * FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_SIGNINGS ) AS SRC
				ON SRC.transn_id = DST.transn_id
			WHEN NOT MATCHED
				THEN
					INSERT
					(
						[transn_id],[SectionReference],[SettlementCcy],[ProcessMonth],[Confirmed],[RecordType],[CategoryCode],[CategoryQualifier],
						[LPSONumber],[LPSODate],[LPSOVersion],[SignedLinePCT],[OrderPCT],[Broker],[YearOfAccount],[TrustFund],[RCC],[FILCode2],[FILCode4],
						[OriginalCcy],[Amount100Percent],[ROE],[Discount],[AmountSyndNet],[CatCode],[SettlementDueDate],[ActualPaymentDate],[Delinked],[OriginalROE],
						[original_uw_ref],[umr],[policynumber],[assured],[dti_code],[method_sett],
						[sNarrative1],[sNarrative2],[sNarrative3],[sNarrative4],[sNarrative5],[sNarrative6],[sNarrative7],[sNarrative8],[sNarrative9],
						[Actuarial_LOB],[Lloyds_LOB_Name],[Lloyds_LOB_Code],[deleted],[HashValue],[StartDate],[EndDate]
					)
					VALUES
					(
						[transn_id],[SectionReference],[SettlementCcy],[ProcessMonth],[Confirmed],[RecordType],[CategoryCode],[CategoryQualifier],
						[LPSONumber],[LPSODate],[LPSOVersion],[SignedLinePCT],[OrderPCT],[Broker],[YearOfAccount],[TrustFund],[RCC],[FILCode2],[FILCode4],
						[OriginalCcy],[Amount100Percent],[ROE],[Discount],[AmountSyndNet],[CatCode],[SettlementDueDate],[ActualPaymentDate],[Delinked],[OriginalROE],
						[original_uw_ref],[umr],[policynumber],[assured],[dti_code],[method_sett],
						[sNarrative1],[sNarrative2],[sNarrative3],[sNarrative4],[sNarrative5],[sNarrative6],[sNarrative7],[sNarrative8],[sNarrative9],
						[Actuarial_LOB],[Lloyds_LOB_Name],[Lloyds_LOB_Code],[deleted],[HashValue],CAST(GETDATE() AS DATE),'9999-12-31'
					)
			WHEN MATCHED AND DST.EndDate = '9999-12-31' AND SRC.HashValue <> DST.HashValue
				THEN 
					UPDATE
						SET DST.EndDate = CAST(DATEADD(DAY,-1, GETDATE()) AS DATE)
			OUTPUT 
				$action [Action],
				SRC.*
		) MERGE_OUT
		WHERE MERGE_OUT.[Action] = 'UPDATE'

		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
            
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


