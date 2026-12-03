-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_map_ledger


CREATE PROCEDURE [cognos].[usp_load_map_ledger]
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

        INSERT  INTO EDW_PREPROD.cognos.map_ledger
                ( ledger_level ,
                  be_id ,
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
                  ,old_be_id ,
                  insert_datetime ,
                  source_key ,
                  hash_value
                )
                SELECT  ledger_level ,
                        be_id ,
                        start_date ,
                        '9999-12-31' ,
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
                        ,old_be_id ,
                        insert_datetime ,
                        source_key ,
                        hash_value
                FROM    (
        MERGE cognos.map_ledger t
        USING
            ( SELECT    ledger_level ,
                        BE_ID ,
                        START_DATE ,
                        END_DATE ,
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
                        ,source_key ,
                        hash_value
              FROM      AW_STG.cognos.map_ledger
            ) AS s
        ON	
			--t.source_key = @source_key
			--AND t.ledger_level = @ledger_level
            t.be_id COLLATE DATABASE_DEFAULT = s.be_id
            AND t.end_date = '9999-12-31'

        WHEN NOT MATCHED THEN
            INSERT ( ledger_level ,
                     be_id ,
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
                     ,old_be_id ,
                     source_key ,
                     hash_value
                   )
            VALUES ( s.ledger_level ,
                     s.be_id ,
                     s.start_date ,
                     s.end_date ,
	                   s.RECON
	                   ,s.RECON_NAME
	                   ,s.RECON_CD
	                   ,s.LIRMA_REF_NBR
	                   ,s.UW_YR
	                   ,s.BOOK_ITEM
	                   ,s.AUTO_MTCH_INDIC
	                   ,s.TRTY_CERT_NBR
	                   ,s.BILL_COMP
	                   ,s.BILL_COMP_NAME
	                   ,s.BILL_COMP_CD
	                   ,s.TIRS_CASH_ASSM_CEDED
	                   ,s.TIRS_CASH_ASSM_CEDED_NAME
	                   ,s.TIRS_CASH_ASSM_CEDED_CD
	                   ,s.TIRS_CASH_BRNCH
	                   ,s.TIRS_CASH_BRNCH_NAME
	                   ,s.TIRS_CASH_BRNCH_CD
	                   ,s.ENTR_TYP
	                   ,s.ENTR_TYP_NAME
	                   ,s.ENTR_TYP_CD
	                   ,s.BUS_TYP
	                   ,s.BUS_TYP_NAME
	                   ,s.BUS_TYP_CD
	                   ,s.PYMNT_TYP
	                   ,s.PYMNT_TYP_NAME
	                   ,s.PYMNT_TYP_CD
	                   ,s.ALLOC_TYP
	                   ,s.ALLOC_TYP_NAME
	                   ,s.ALLOC_TYP_CD
	                   ,s.LEDGER
	                   ,s.LEDGER_NAME
	                   ,s.LEDGER_CD
	                   ,s.PYMNT_JRNL_DT
	                   ,s.CASH_PRD
	                   ,s.REM
	                   ,s.EXT_REF_NBR
	                   ,s.TIRS_CASH_TCH_ID
	                   ,s.AMT
	                   ,s.CTRD_ID
	                   ,s.BOOK_DEPT
	                   ,s.CRTD_DT
	                   ,s.PYMNT_NBR
	                   ,s.TIRS_CASH_TCH_DT
                     ,'P' + CAST(be_id AS varchar(10))  --  AS old_be_id,
                     ,s.source_key ,
                     s.hash_value
                   )
        WHEN MATCHED AND (t.hash_value != s.hash_value) THEN
            UPDATE SET
                    t.end_date = @vdt_process_start_datetime ,
                    t.modify_datetime = GETDATE() ,					
                    t.load_into_ml = 0
        OUTPUT
            $Action Action_Out ,
            @vdt_process_start_datetime AS start_date ,
            Deleted.old_be_id ,
            GETDATE() AS insert_datetime ,
            s.ledger_level ,
            s.be_id ,
	          s.RECON
	          ,s.RECON_NAME
	          ,s.RECON_CD
	          ,s.LIRMA_REF_NBR
	          ,s.UW_YR
	          ,s.BOOK_ITEM
	          ,s.AUTO_MTCH_INDIC
	          ,s.TRTY_CERT_NBR
	          ,s.BILL_COMP
	          ,s.BILL_COMP_NAME
	          ,s.BILL_COMP_CD
	          ,s.TIRS_CASH_ASSM_CEDED
	          ,s.TIRS_CASH_ASSM_CEDED_NAME
	          ,s.TIRS_CASH_ASSM_CEDED_CD
	          ,s.TIRS_CASH_BRNCH
	          ,s.TIRS_CASH_BRNCH_NAME
	          ,s.TIRS_CASH_BRNCH_CD
	          ,s.ENTR_TYP
	          ,s.ENTR_TYP_NAME
	          ,s.ENTR_TYP_CD
	          ,s.BUS_TYP
	          ,s.BUS_TYP_NAME
	          ,s.BUS_TYP_CD
	          ,s.PYMNT_TYP
	          ,s.PYMNT_TYP_NAME
	          ,s.PYMNT_TYP_CD
	          ,s.ALLOC_TYP
	          ,s.ALLOC_TYP_NAME
	          ,s.ALLOC_TYP_CD
	          ,s.LEDGER
	          ,s.LEDGER_NAME
	          ,s.LEDGER_CD
	          ,s.PYMNT_JRNL_DT
	          ,s.CASH_PRD
	          ,s.REM
	          ,s.EXT_REF_NBR
	          ,s.TIRS_CASH_TCH_ID
	          ,s.AMT
	          ,s.CTRD_ID
	          ,s.BOOK_DEPT
	          ,s.CRTD_DT
	          ,s.PYMNT_NBR
	          ,s.TIRS_CASH_TCH_DT
            ,s.source_key ,
            s.hash_value
			) AS MERGE_OUT
                WHERE   MERGE_OUT.Action_Out = 'UPDATE';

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

