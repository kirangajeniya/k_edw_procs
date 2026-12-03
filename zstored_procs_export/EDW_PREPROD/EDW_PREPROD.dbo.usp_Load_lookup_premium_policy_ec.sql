-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_Load_lookup_premium_policy_ec


CREATE   PROCEDURE [dbo].[usp_Load_lookup_premium_policy_ec]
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

		WITH xmm016 AS (
			SELECT x.*
			FROM AW_SRC.premium_hongkong.xmm016 x
			INNER JOIN DM_DataStandard.premium.map_sectiondetail_lob_hk l
			ON x.class = l.class
			WHERE ProductDepartmentName = 'Workers Compensation'
		)

        SELECT policy_Number,
		       Currency_Code,
               SUM(ec_annual_wage) AS ec_annual_wage,
               SUM(ec_contract_value) AS ec_contract_value,
               SUM(ec_sum_insured) AS ec_sum_insured,
               GETDATE() AS last_modified_datetime,
               7 AS source_key
        INTO #lookup_premium_policy_ec
        FROM (
            SELECT DISTINCT
                   u.policy AS policy_number,
				   uwm100.curbil AS Currency_Code,
                   CASE
                       WHEN u.uom1_c = 'AW' THEN u.uom1_v
                       WHEN u.uom2_c = 'AW' THEN u.uom2_v
                       WHEN u.uom3_c = 'AW' THEN u.uom3_v
                       WHEN u.uom4_c = 'AW' THEN u.uom4_v
                       WHEN u.uom5_c = 'AW' THEN u.uom5_v
                       WHEN u.uom6_c = 'AW' THEN u.uom6_v
                       WHEN u.uom7_c = 'AW' THEN u.uom7_v
                       WHEN u.uom8_c = 'AW' THEN u.uom8_v
                   END AS ec_annual_wage,
                   CASE
                       WHEN u.uom1_c = 'CV' THEN u.uom1_v
                       WHEN u.uom2_c = 'CV' THEN u.uom2_v
                       WHEN u.uom3_c = 'CV' THEN u.uom3_v
                       WHEN u.uom4_c = 'CV' THEN u.uom4_v
                       WHEN u.uom5_c = 'CV' THEN u.uom5_v
                       WHEN u.uom6_c = 'CV' THEN u.uom6_v
                       WHEN u.uom7_c = 'CV' THEN u.uom7_v
                       WHEN u.uom8_c = 'CV' THEN u.uom8_v
                   END AS ec_contract_value,
                   CASE
                       WHEN u.uom1_c = 'LL' THEN u.uom1_v
                       WHEN u.uom2_c = 'LL' THEN u.uom2_v
                       WHEN u.uom3_c = 'LL' THEN u.uom3_v
                       WHEN u.uom4_c = 'LL' THEN u.uom4_v
                       WHEN u.uom5_c = 'LL' THEN u.uom5_v
                       WHEN u.uom6_c = 'LL' THEN u.uom6_v
                       WHEN u.uom7_c = 'LL' THEN u.uom7_v
                       WHEN u.uom8_c = 'LL' THEN u.uom8_v
                   END AS ec_sum_insured
            FROM AW_SRC.premium_hongkong.uwm130_delta u
            INNER JOIN EDW_Staging.premium_hk.policy_postacquisition uc
                ON u.policy = uc.policy
				AND u.archived=0
                AND u.endcnt = uc.endcnt_latest
                AND u.rencnt = uc.rencnt
            INNER JOIN aw_src.premium_hongkong.uwm100_delta uwm100
                ON u.policy = uwm100.policy
                AND uwm100.archived = 0
                AND u.endcnt = uwm100.endcnt
                AND u.rencnt = uwm100.rencnt
			INNER JOIN AW_SRC.premium_hongkong.uwm120_delta u2 
				ON u2.policy = u.policy 
				AND u2.rencnt = u.rencnt 
				AND u2.endcnt = u.endcnt
			INNER JOIN xmm016 cl ON cl.class = u2.class
        ) AS x
        GROUP BY policy_number,Currency_Code;

        -- Perform incremental loading using MERGE
        MERGE INTO edw_preprod.dbo.lookup_premium_policy_ec AS Target
        USING (
            SELECT * FROM #lookup_premium_policy_ec
        ) AS Source
        ON Target.policy_number = Source.policy_number
        WHEN MATCHED AND (
            Target.policy_number = Source.policy_number OR
			Target.Currency_Code = Source.Currency_Code OR			
            Target.ec_annual_wage <> Source.ec_annual_wage OR
            Target.ec_contract_value <> Source.ec_contract_value OR
            Target.ec_sum_insured <> Source.ec_sum_insured
        )
        THEN UPDATE SET
            policy_number = Source.policy_number,
			Currency_Code = Source.Currency_Code,
            ec_annual_wage = Source.ec_annual_wage,
            ec_contract_value = Source.ec_contract_value,
            ec_sum_insured = Source.ec_sum_insured,
            last_modified_datetime = GETDATE(),
            source_key = 7
        WHEN NOT MATCHED THEN
        INSERT (
            policy_number, Currency_Code, ec_annual_wage, ec_contract_value, ec_sum_insured, last_modified_datetime, source_key
        )
        VALUES (
            Source.policy_number, Source.Currency_Code, Source.ec_annual_wage, Source.ec_contract_value, Source.ec_sum_insured,
            Source.last_modified_datetime, Source.source_key
        );

        SET @vn_rows_processed = ROWCOUNT_BIG();

        UPDATE STATISTICS EDW_PREPROD.dbo.lookup_premium_policy_ec;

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

    IF OBJECT_ID('tempdb..#lookup_premium_policy_ec') IS NOT NULL
        DROP TABLE #lookup_premium_policy_ec;

END;
