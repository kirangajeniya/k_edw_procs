-- Database: EDW_PREPROD
-- Schema: rekey
-- Procedure: usp_load_MAP_PROCEDE_CLAIMS_REKEY


CREATE PROCEDURE rekey.usp_load_MAP_PROCEDE_CLAIMS_REKEY
AS
    SET NOCOUNT ON;

    DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY

        BEGIN TRANSACTION;

		
		--TRUNCATE TABLE EDW_PREPROD.REKEY.[MAP_PROCEDE_CLAIMS_REKEY]
		
		--INSERT
		INSERT INTO EDW_PREPROD.REKEY.[MAP_PROCEDE_CLAIMS_REKEY] (
			[DIRECT_MSTR_PLCY_OID_OLD],
			[DIRECT_MSTR_PLCY_OID_NEW],
			[CLM_SECT_OID_OLD],
			[CLM_SECT_OID_NEW],
			[CLM_CD],
			[CLM_SECT_CD],
			[CEDED_MSTR_PLCY_OID]
		)
		select distinct DIRECT_MSTR_PLCY_OID_OLD, DIRECT_MSTR_PLCY_OID_NEW,
		CLM_SECT_OID_OLD, CLM_SECT_OID_NEW, CLM_CD, CLM_SECT_CD, CEDED_MSTR_PLCY_OID
		from (
		SELECT DISTINCT 
		ROW_NUMBER() OVER (PARTITION BY  rsdc.CEDED_MSTR_PLCY_OID,rsdc.CLM_SECT_OID
											   ORDER BY (SELECT 0)) AS RN,
		rsdc.DIRECT_MSTR_PLCY_OID AS DIRECT_MSTR_PLCY_OID_OLD, cast(NULL as varchar) AS DIRECT_MSTR_PLCY_OID_NEW
		, rsdc.CLM_SECT_OID AS CLM_SECT_OID_OLD
		, cast(NULL as varchar) AS CLM_SECT_OID_NEW
		, mce.CLM_CD, mce.CLM_SECT_CD
		,CEDED_MSTR_PLCY_OID
		FROM 
		--EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rsdc
		EDW_PREPROD.[rekey].[WHSUSR_RS_DIRECT_CLAIM_Genius] rsdc
		--JOIN EDW_PREPROD.dbo.MAP_CLM_EDW mce
		JOIN EDW_PREPROD.[rekey].[dbo_map_clm_edw_Genius] mce
		ON rsdc.CLM_SECT_OID = mce.CLM_SECT
		WHERE rsdc.source_key = 2
		) X
		where 
		RN = 1
		
		--UPDATE
		UPDATE MPCR
		SET DIRECT_MSTR_PLCY_OID_NEW = rsdc.DIRECT_MSTR_PLCY_OID
		, CLM_SECT_OID_NEW = rsdc.CLM_SECT_OID
		FROM EDW_PREPROD.REKEY.[MAP_PROCEDE_CLAIMS_REKEY] MPCR
		JOIN EDW_PREPROD.dbo.MAP_CLM_EDW mce
		ON MPCR.CLM_CD = mce.CLM_CD
		AND MPCR.CLM_SECT_CD = mce.CLM_SECT_CD
		JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rsdc
		ON rsdc.CLM_SECT_OID = mce.CLM_SECT
		WHERE rsdc.source_key = 2		
        

        /*Gather info for etl_controller*/

        SELECT @vn_rows_processed = COUNT(*) FROM EDW_PREPROD.REKEY.[MAP_PROCEDE_CLAIMS_REKEY]
		SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                            @vn_max_event_id
                                        );

        SELECT @vdt_data_datetime =
        (
            SELECT sql_date FROM ETL.dbo.day WHERE today = 1
        );

		ENDPROC:
			SET @vdt_process_end_datetime  =  CURRENT_TIMESTAMP

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message
            = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
              + CAST(@vn_max_event_id AS VARCHAR) + '.';
		
		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;

        /*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name,
            @user_message = @vs_user_message,
            @status = 0,
            @remedy = 'Contact EDW team';

        /*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

    END CATCH;

