-- Database: AW_STG
-- Schema: steadfast
-- Procedure: usp_load_premium_by_state


CREATE PROCEDURE [steadfast].[usp_load_premium_by_state]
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
        @vs_object_name VARCHAR(50);

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY

    BEGIN TRANSACTION;

    TRUNCATE TABLE AW_STG.steadfast.premium_by_state;

    INSERT INTO AW_STG.steadfast.premium_by_state
    SELECT p.policyDisplayId,
           p.policyDisplayId + '_SEC_' + a.state AS SectionDetailCode,
           a.grossPremiumCurrency,
           SUM(a.grossPremium) AS grossPremium,
           a.grossCommissionCurrency,
           SUM(a.grossCommission) AS grossCommission,
           a.gst_rate,
           SUM(a.gst_on_commission) AS gst_on_commission,
           SUM(a.fsl_amount) AS fsl_amount,
           a.fsl_currency,
           SUM(a.gst_amount) AS gst_amount,
           a.gst_currency,
           SUM(a.stamp_amount) AS stamp_amount,
           a.stamp_currency,
		   effectiveTimestamp,
		   a.modificationNumber
    FROM
    (
        SELECT ep.policyLocator,
               ec.state,
               grossPremiumCurrency,
               grossPremium,
               grossTechnicalPremiumCurrency,
               grossTechnicalPremium,
               grossCommissionCurrency,
               grossCommission,
               0.10 AS gst_rate,
               0.10 * grossCommission AS gst_on_commission,
               fsl_amount,
               fsl_currency,
               gst_amount,
               gst_currency,
               stamp_amount,
               stamp_currency,
			   m.effectiveTimestamp,
			   m.modificationNumber
        --SELECT DISTINCT ep.policyLocator
        FROM AW_SRC.socotra.exposurePrices ep
            JOIN AW_SRC.socotra.exposureCharacteristics ec
                ON ec.exposureLocator = ep.exposureLocator
            JOIN AW_STG.steadfast.current_modifications cm
                ON cm.policyLocator = ep.policyLocator
            JOIN AW_SRC.socotra.modifications m
                ON m.policyLocator = cm.policyLocator
                   AND m.modificationNumber = cm.modification_number
        WHERE ec.replacedTimestamp = '1900-01-01'
              --AND ec.startTimestamp < GETDATE()
              AND ec.endTimestamp > GETDATE()
    ) AS a
        JOIN AW_SRC.socotra.policies p
            ON a.policyLocator = p.policyLocator
    GROUP BY p.policyDisplayId,
             a.state,
             a.grossPremiumCurrency,
             a.grossCommissionCurrency,
             a.gst_rate,
             a.fsl_currency,
             a.gst_currency,
             a.stamp_currency,
			 a.effectiveTimestamp,
			 a.modificationNumber;

    SET @vn_rows_processed = ROWCOUNT_BIG();


    /*Gather info for etl_controller*/

    SET @vn_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

    SELECT @vdt_data_datetime =
    (
        SELECT sql_date FROM ETL.dbo.day WHERE today = 1
    );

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


