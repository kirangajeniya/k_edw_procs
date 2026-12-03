-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_map_ledger


CREATE PROCEDURE [dbo].[usp_load_map_ledger]
AS
    SET NOCOUNT ON;
	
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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        
        BEGIN TRANSACTION;

        --create a tempory table containing all the ids we need to update
        --SELECT be_id FROM edw_preprod.cognos.map_ledger WHERE load_into_ml = 1 AND be_id IS NOT NULL

        DELETE mc
        FROM edw_preprod.dbo.map_ledger mc
        JOIN edw_preprod.cognos.map_ledger cmc
        ON mc.BE_ID = cmc.BE_ID
        AND cmc.load_into_ml = 1
        AND cmc.be_id IS NOT NULL

        --SELECT TOP 10 * FROM EDW_PREPROD.dbo.map_ledger

        INSERT  INTO EDW_PREPROD.dbo.map_ledger
                ( be_id ,
                  start_date ,
                  end_date ,
	                [RECON],
	                [RECON_NAME],
	                [RECON_CD],
	                [LIRMA_REF_NBR],
	                [UW_YR],
	                [BOOK_ITEM],
	                [AUTO_MTCH_INDIC],
	                [TRTY_CERT_NBR],
	                [BILL_COMP],
	                [BILL_COMP_NAME],
	                [BILL_COMP_CD],
	                [TIRS_CASH_ASSM_CEDED],
	                [TIRS_CASH_ASSM_CEDED_NAME],
	                [TIRS_CASH_ASSM_CEDED_CD],
	                [TIRS_CASH_BRNCH],
	                [TIRS_CASH_BRNCH_NAME],
	                [TIRS_CASH_BRNCH_CD],
	                [ENTR_TYP],
	                [ENTR_TYP_NAME],
	                [ENTR_TYP_CD],
	                [BUS_TYP],
	                [BUS_TYP_NAME],
	                [BUS_TYP_CD],
	                [PYMNT_TYP],
	                [PYMNT_TYP_NAME],
	                [PYMNT_TYP_CD],
	                [ALLOC_TYP],
	                [ALLOC_TYP_NAME],
	                [ALLOC_TYP_CD],
	                [LEDGER],
	                [LEDGER_NAME],
	                [LEDGER_CD],
	                [PYMNT_JRNL_DT],
	                [CASH_PRD],
	                [REM],
	                [EXT_REF_NBR],
	                [TIRS_CASH_TCH_ID],
	                [AMT],
	                [CTRD_ID],
	                [BOOK_DEPT],
	                [CRTD_DT],
	                [PYMNT_NBR],
	                [TIRS_CASH_TCH_DT]
--                  ,old_be_id ,
                 ,insert_datetime ,
                  source_key
                )
                SELECT  be_id ,
                  start_date ,
                  end_date ,
	                [RECON],
	                [RECON_NAME],
	                [RECON_CD],
	                [LIRMA_REF_NBR],
	                [UW_YR],
	                [BOOK_ITEM],
	                [AUTO_MTCH_INDIC],
	                [TRTY_CERT_NBR],
	                [BILL_COMP],
	                [BILL_COMP_NAME],
	                [BILL_COMP_CD],
	                [TIRS_CASH_ASSM_CEDED],
	                [TIRS_CASH_ASSM_CEDED_NAME],
	                [TIRS_CASH_ASSM_CEDED_CD],
	                [TIRS_CASH_BRNCH],
	                [TIRS_CASH_BRNCH_NAME],
	                [TIRS_CASH_BRNCH_CD],
	                [ENTR_TYP],
	                [ENTR_TYP_NAME],
	                [ENTR_TYP_CD],
	                [BUS_TYP],
	                [BUS_TYP_NAME],
	                [BUS_TYP_CD],
	                [PYMNT_TYP],
	                [PYMNT_TYP_NAME],
	                [PYMNT_TYP_CD],
	                [ALLOC_TYP],
	                [ALLOC_TYP_NAME],
	                [ALLOC_TYP_CD],
	                [LEDGER],
	                [LEDGER_NAME],
	                [LEDGER_CD],
	                [PYMNT_JRNL_DT],
	                [CASH_PRD],
	                [REM],
	                [EXT_REF_NBR],
	                [TIRS_CASH_TCH_ID],
	                [AMT],
	                [CTRD_ID],
	                [BOOK_DEPT],
	                [CRTD_DT],
	                [PYMNT_NBR],
	                [TIRS_CASH_TCH_DT]
--                  ,old_be_id ,
                 ,insert_datetime ,
                  source_key
                FROM cognos.map_ledger
                WHERE load_into_ml = 1;

        ---
        ---  update edw_preprod.cognos.map_ledger to say we loaded the changed records
        ---
        UPDATE edw_preprod.cognos.map_ledger
        SET load_into_ml = 0
        WHERE load_into_ml = 1

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 
		
    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	

