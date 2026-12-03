-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_att_ledger



--TRUNCATE TABLE EDW_PREPROD.cognos.att_ledger
--SELECT * FROM EDW_PREPROD.cognos.att_ledger ORDER BY start_date DESC
--SELECT * FROM EDW_PREPROD.dbo.att_ledger ORDER BY start_date DESC
--SELECT hash_value, COUNT(*) FROM EDW_PREPROD.cognos.att_ledger WHERE END_DATE = '9999-12-31 00:00:00.000' GROUP BY hash_value HAVING COUNT(*) > 1 ORDER BY hash_value
/*
SELECT TABLE_SCHEMA, TABLE_NAME, COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH, COLLATION_NAME FROM edw_staging.information_schema.columns
WHERE TABLE_NAME = 'ledger' ORDER BY COLUMN_NAME

SELECT TABLE_SCHEMA, TABLE_NAME, COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH, COLLATION_NAME FROM edw_preprod.information_schema.columns
WHERE TABLE_NAME = 'att_ledger'
AND TABLE_SCHEMA = 'cognos'
ORDER BY COLUMN_NAME
*/
--SELECT CNTRCT_SEC_NBR, CNTRCT_SEC_NAME, * FROM edw_staging.[dbo].TIRS_STG_CBE_ContractSection_LLYDS WHERE CNTRCT_SEC_NBR = 'P00025N201026'
/*

SELECT * FROM EDW_staging.dbo.TIRS_STG_CBE_Division
SELECT * FROM EDW_staging.dbo.TIRS_STG_CBE_Division_LLYDS  

--TEST
UPDATE edw_staging.[dbo].TIRS_STG_CBE_Division
--SET DIV_NAME = 'Traditional Route'  -- change name to test SCD2
SET ledger_CD = 'Traditional Casualty'
, DIV_NAME = 'Traditional Casualty'  -- revert
--WHERE DIV_NAME = 'Traditional Casualty'
WHERE DIV_NAME = 'Traditional Route'

UPDATE edw_staging.[dbo].TIRS_STG_CBE_Division_LLYDS
--SET DIV_NAME = 'MARINA'  -- change name to test SCD2
SET DIV_NAME = 'MARINE'  -- revert
--WHERE DIV_NAME = 'MARINE'
WHERE DIV_NAME = 'MARINA'

INSERT edw_staging.[dbo].TIRS_STG_CBE_Division (ledger_CD, DIV_NAME) VALUES ('TEST_CD', 'TEST_NAME')
DELETE edw_staging.[dbo].TIRS_STG_CBE_Division WHERE ledger_CD = 'TEST_CD'

*/

CREATE PROCEDURE cognos.usp_load_att_ledger
AS
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF;

    DECLARE @v_process_name VARCHAR(100),
        @v_last_processed_event_id BIGINT,
        @v_max_event_id BIGINT,
        @v_process_start_datetime DATETIME,
        @v_process_end_datetime DATETIME,
        @v_data_datetime DATETIME,
        @v_rows_processed BIGINT,
        @v_user_message VARCHAR(8000),
        @v_error INT,
        @v_error_severity INT,
        @v_error_state INT,
        @v_object_name VARCHAR(50);

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN

        BEGIN TRY

            BEGIN TRANSACTION;

            DECLARE @vn_max_key INT,
                @v_batch_key INT = 0;

            SELECT @vn_max_key = ISNULL(MAX(be_id), 0)
            FROM cognos.att_ledger;

            INSERT INTO cognos.att_ledger
            (
                be_id,
                BE_NAME, 
                ledger_CD,
                --source_key, 
                start_date, 
                insert_batch_key, 
                update_ml, 
                hash_value, 
	              AMT,
	              BOOK_DEPT,
	              PYMNT_NBR,
	              EXT_REF_NBR,
	              PYMNT_JRNL_DT,
	              REM,
	              CASH_PRD,
	              CTRD_ID,
	              CRTD_DT,
	              TIRS_CASH_TCH_ID,
	              TIRS_CASH_TCH_DT,
                old_be_id
            )
            SELECT be_id,
                BE_NAME, 
                ledger_CD,
                --source_key, 
                end_date, 
                modify_batch_key,
                update_ml, 
                hash_value, 
	              AMT,
	              BOOK_DEPT,
	              PYMNT_NBR,
	              EXT_REF_NBR,
	              PYMNT_JRNL_DT,
	              REM,
	              CASH_PRD,
	              CRTD_ID,
	              CRTD_DT,
	              TIRS_CASH_TCH_ID,
	              TIRS_CASH_TCH_DT,
                old_be_id
            FROM(MERGE cognos.att_ledger CM
                USING
            (
                SELECT be_id,
                    be_cd AS ledger_CD,
                    BE_NAME, 
                    hash_value,
	                  AMT,
	                  BOOK_DEPT,
	                  PYMNT_NBR,
	                  EXT_REF_NBR,
	                  PYMNT_JRNL_DT,
	                  REM,
	                  CASH_PRD,
	                  CRTD_ID,
	                  CRTD_DT,
	                  TIRS_CASH_TCH_ID,
	                  TIRS_CASH_TCH_DT
                FROM AW_STG.cognos.stage_att_ledger
				WHERE be_cd IS NOT null
            ) CS
                ON
                (
                    CM.ledger_CD = CS.ledger_CD
                    --AND CM.source_key = CS.source_key
                )
                WHEN NOT MATCHED THEN
                    INSERT
                    (
                        be_id,
                        --be_cd,
                        be_name,
                        ledger_CD,

                        insert_batch_key,
                        hash_value,
	                      AMT,
	                      BOOK_DEPT,
	                      PYMNT_NBR,
	                      EXT_REF_NBR,
	                      PYMNT_JRNL_DT,
	                      REM,
	                      CASH_PRD,
	                      CTRD_ID,
	                      CRTD_DT,
	                      TIRS_CASH_TCH_ID,
	                      TIRS_CASH_TCH_DT,
                        old_be_id--,
                        --source_key
                    )
                    VALUES
                    (CS.be_id + @vn_max_key,
                        --CS.be_cd,
                        CS.BE_NAME,
                        CS.ledger_CD,

                        @v_batch_key,
                        CS.hash_value,
	                      CS.AMT,
	                      CS.BOOK_DEPT,
	                      CS.PYMNT_NBR,
	                      CS.EXT_REF_NBR,
	                      CS.PYMNT_JRNL_DT,
	                      CS.REM,
	                      CS.CASH_PRD,
	                      CS.CRTD_ID,
	                      CS.CRTD_DT,
	                      CS.TIRS_CASH_TCH_ID,
	                      CS.TIRS_CASH_TCH_DT,
                        --'P' + CAST(CS.be_id as varchar) -- old_be_id
                        'P' + CAST((CS.be_id + @vn_max_key) as varchar)--,
                        --CS.source_key
                    )
                WHEN MATCHED AND CM.end_date = '9999-12-31'
                                 AND (CM.hash_value <> CS.hash_value) THEN
                    UPDATE SET CM.modify_batch_key = @v_batch_key,
                        CM.end_date = GETDATE()
                OUTPUT $Action Action_Out,
                     INSERTED.ledger_CD,
                     CS.BE_NAME,
                     CS.hash_value,
                     INSERTED.be_id,
                     --INSERTED.old_be_id,
                     @v_batch_key AS modify_batch_key,
                     1 AS update_ml,
                     INSERTED.end_date,
                     --CS.source_key
	                   CS.AMT,
	                   CS.BOOK_DEPT,
	                   CS.PYMNT_NBR,
	                   CS.EXT_REF_NBR,
	                   CS.PYMNT_JRNL_DT,
	                   CS.REM,
	                   CS.CASH_PRD,
	                   CS.CRTD_ID,
	                   CS.CRTD_DT,
	                   CS.TIRS_CASH_TCH_ID,
	                   CS.TIRS_CASH_TCH_DT
                     ,INSERTED.old_be_id
                     ) AS MERGE_OUT
            WHERE MERGE_OUT.Action_Out = 'UPDATE'
        OPTION  ( MAXDOP 8 );

            /*Gather info for etl_controller*/

            SELECT @v_rows_processed = COUNT(*)
            FROM EDW_PREPROD.cognos.att_ledger (NOLOCK)
            WHERE start_date >= @v_process_start_datetime
                  OR end_date >= @v_process_start_datetime;

            SET @v_last_processed_event_id = SCOPE_IDENTITY();
            SET @v_process_end_datetime = CURRENT_TIMESTAMP;
            SELECT @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                               @v_max_event_id
                                           );

            /*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error,
                @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id;


            COMMIT TRANSACTION;

        END TRY
        BEGIN CATCH

            IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message
                = 'Error: Loading cognos.att_ledger between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
                  + CAST(@v_max_event_id AS VARCHAR) + '.';

            /*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error,
                @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id;

            /*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name,
                @user_message = @v_user_message,
                @status = 0,
                @remedy = 'Contact EDW team';

            /*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR(@v_user_message, @v_error_severity, @v_error_state);

        END CATCH;

    END;

