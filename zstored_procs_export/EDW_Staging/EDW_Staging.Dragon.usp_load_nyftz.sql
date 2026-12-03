-- Database: EDW_Staging
-- Schema: Dragon
-- Procedure: usp_load_nyftz

--	EDW-2128
CREATE PROCEDURE Dragon.usp_load_nyftz
AS

/**************************************************************************
**     Name:    Dragon.usp_load_nyftz
**     Desc:    Populate EDW2 Dragon Staging table for NYFTZ
**
**     Date (D/M/Y):   Author:        Change Log:
**     -------------   ------------   -------------------------------------
**     17/05/2018      Tom Pickrell   Initial Version
**
***************************************************************************/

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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION; 
		    
        TRUNCATE TABLE EDW_Staging.Dragon.nyftz

        INSERT  INTO EDW_Staging.Dragon.nyftz
                ( nyftzCode ,
                  nyftzDesc
                )
                SELECT DISTINCT
                        UPPER(LTRIM(RTRIM(SUBNYFTZCODE))) AS nyftzCode ,
                        UPPER(LTRIM(RTRIM(SUBNYFTZCODE))) AS nyftzDesc
                FROM    SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC
                WHERE   SUBNYFTZCODE IS NOT NULL

        update EDW_Staging.Dragon.nyftz
        set nyftzDesc = 'Commercial Excess/Umbrella'
        where nyftzCode = '13000'

        update EDW_Staging.Dragon.nyftz
        set nyftzDesc = 'Large Deductible'
        where nyftzCode = '14057'

        update EDW_Staging.Dragon.nyftz
        set nyftzDesc = 'XS and Surplus Lines Brokers'
        where nyftzCode = '14164'

        update EDW_Staging.Dragon.nyftz
        set nyftzDesc = 'D&O Lia Ins - Ins Co & Fin Ins'
        where nyftzCode = '14176'

        update EDW_Staging.Dragon.nyftz
        set nyftzDesc = 'D&O Lia Ins - Lge Comm Insured'
        where nyftzCode = '14177'

        update EDW_Staging.Dragon.nyftz
        set nyftzDesc = 'Large Firms'
        where nyftzCode = '14180'


	/* Gather info for etl_controller*/
        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);
        SELECT  @vdt_data_datetime = ( SELECT sql_date FROM ETL.dbo.day WHERE today = 1);    

	/* Update etl_controller: */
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

	/* Update etl_controller: */
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
	/* Log error in error_log table */
        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

	/* Raise error to SQL Agent */
        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;

