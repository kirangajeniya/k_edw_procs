-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_STG_Lookup_Clm_Counts


CREATE PROCEDURE [SSIS].[usp_STG_Lookup_Clm_Counts]
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_STG_Lookup_Clm_Counts
	
			07/24/2009	rmotiani	Conversion SP for d:\ETL_Staging_Scripts\LOOKUP_CLAIM_COUNTS.sql
			12/28/12	rmm			proc template
			1/14/13		rmm			changed to truncate table
			1/30/13		tap			performance tune
	**
	**
	******************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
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
		

				ALTER INDEX ALL ON EDW_PREPROD.DBO.LOOKUP_CLAIM_COUNTS DISABLE
				
				
				truncate table EDW_PREPROD.dbo.LOOKUP_CLAIM_COUNTS


				insert EDW_PREPROD.dbo.LOOKUP_CLAIM_COUNTS (CLM_MSTR_REF, CLM_STAT_NAME, CLM_STATUS_CD, CLAIM_CLOSED_DATE, [START_DATE], END_DATE, MAP_START_DATE, MAP_END_DATE, ACTN_NAME, ACTN_CD, ADVSD_DT)
				SELECT DISTINCT 
					ATT.CLM_MSTR_REF, 
					MAP.CLM_STAT_NAME, 
					MAP.CLM_STATUS_CD, 
					ATT.CLAIM_CLOSED_DATE, 
					ATT.START_DATE, 
					ATT.END_DATE, 
					MAP.START_DATE AS MAP_START_DATE, 
					MAP.END_DATE AS MAP_END_DATE, 
					MAP.ACTN_NAME, 
					right(MAP.ACTN_CD,1) as ACTN_CD,
					ATT.ADVSD_DT
				FROM         EDW_PREPROD.dbo.ATT_CLM ATT INNER JOIN
									  EDW_PREPROD.dbo.MAP_CLM MAP ON ATT.BE_ID = MAP.CLM
				GROUP BY MAP.CLM_STAT_NAME, MAP.CLM_STATUS_CD, ATT.START_DATE, ATT.END_DATE, ATT.CLAIM_CLOSED_DATE, ATT.CLM_MSTR_REF, 
									  MAP.START_DATE, MAP.END_DATE, MAP.ACTN_NAME, MAP.ACTN_CD, ATT.ADVSD_DT
				HAVING      (NOT (ATT.CLM_MSTR_REF IS NULL))



				ALTER INDEX ALL ON EDW_PREPROD.DBO.LOOKUP_CLAIM_COUNTS REBUILD WITH (FILLFACTOR = 99, SORT_IN_TEMPDB = ON, maxdop =8);


						
		/*Gather info for etl_controller*/
			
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

