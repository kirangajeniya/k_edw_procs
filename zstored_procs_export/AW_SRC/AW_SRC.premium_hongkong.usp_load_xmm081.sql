-- Database: AW_SRC
-- Schema: premium_hongkong
-- Procedure: usp_load_xmm081


CREATE PROCEDURE premium_hongkong.[usp_load_xmm081]
AS
BEGIN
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
            @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- Your CTE and MERGE statement

        SELECT DISTINCT
                u.bana_t
				,u.bankab
				,u.bankch
				,u.bankgl
				,u.bankna
				,u.bankno
				,u.bankpr
				,u.mpreda
				,u.perchq
				,u.pomcpv
				,u.fulbank
				,u.dwlbank
				,u.trecid
               ,GETDATE() AS last_modified_datetime
        INTO #xmm081
        FROM aw_stg.premium_hongkong.xmm081_latest u

        MERGE INTO AW_SRC.premium_hongkong.xmm081 AS Target
        USING (
            SELECT * FROM #xmm081
        ) AS Source
        ON Target.bankno = Source.bankno
        WHEN MATCHED AND (
            Target.bana_t <> Source.bana_t OR
            Target.bankab <> Source.bankab OR
            Target.bankch <> Source.bankch OR
            Target.bankgl <> Source.bankgl OR
            Target.bankna <> Source.bankna OR
            Target.bankpr <> Source.bankpr OR
            Target.mpreda <> Source.mpreda OR
            Target.perchq <> Source.perchq OR
            Target.pomcpv <> Source.pomcpv OR
            Target.fulbank <> Source.fulbank OR
            Target.dwlbank <> Source.dwlbank OR
            Target.trecid <> Source.trecid
        )
        THEN UPDATE SET
            bana_t = Source.bana_t,
            bankab = Source.bankab,
            bankch = Source.bankch,
            bankgl = Source.bankgl,
            bankna = Source.bankna,
            bankpr = Source.bankpr,
            mpreda = Source.mpreda,
            perchq = Source.perchq,
            pomcpv = Source.pomcpv,
            fulbank = Source.fulbank,
            dwlbank = Source.dwlbank,
            trecid = Source.trecid,
            last_modified_datetime = GETDATE()

        WHEN NOT MATCHED THEN
        INSERT (
            bana_t, bankab, bankch, bankgl, bankna, bankno, bankpr, mpreda, perchq, pomcpv, fulbank, dwlbank, trecid, last_modified_datetime,deleted_flag
        )
        VALUES (
            Source.bana_t, Source.bankab, Source.bankch, Source.bankgl, Source.bankna, Source.bankno, Source.bankpr, Source.mpreda, Source.perchq, Source.pomcpv, Source.fulbank, Source.dwlbank, Source.trecid, Source.last_modified_datetime,0
        );

        SET @vn_rows_processed = ROWCOUNT_BIG();

		update AW_SRC.premium_hongkong.xmm081
		set deleted_flag = 1
		where bankno NOT in (select distinct bankno from #xmm081)

        UPDATE STATISTICS AW_SRC.premium_hongkong.xmm081;

        -- Gather info for etl_controller
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);
        SELECT @vdt_data_datetime = (SELECT sql_date FROM ETL.dbo.day WHERE today = 1);

        -- Update etl_controller
        EXEC ETL.dbo.update_etl_controller
            @ps_process_name = @vs_process_name,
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
        SET @vs_user_message = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.';

        -- Update etl_controller
        EXEC ETL.dbo.update_etl_controller
            @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;

        -- Log error in error_log table
        EXEC ETL.dbo.insert_error_log
            @process_name = @vs_process_name,
            @object_name = @vs_object_name,
            @user_message = @vs_user_message,
            @status = 0,
            @remedy = 'Contact EDW team';

        -- Raise error to SQL Agent
        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR (@vs_user_message, @vn_error_severity, @vn_error_state);
    END CATCH;

    IF OBJECT_ID('tempdb..#xmm081') IS NOT NULL
        DROP TABLE #xmm081;

END;