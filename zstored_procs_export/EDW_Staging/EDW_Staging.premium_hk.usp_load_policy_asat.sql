-- Database: EDW_Staging
-- Schema: premium_hk
-- Procedure: usp_load_policy_asat


CREATE PROCEDURE premium_hk.usp_load_policy_asat (@accounting_period DATETIME)
AS
SET NOCOUNT ON;

DECLARE @vs_process_name            VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id            BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime   DATETIME,
        @vn_rows_processed          BIGINT,
        @vdt_data_datetime          DATETIME,
        @vs_user_message            VARCHAR(8000),
        @vn_error                   INT,
        @vn_error_severity          INT,
        @vn_error_state             INT,
        @vs_object_name             VARCHAR(50);

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY 

        BEGIN TRANSACTION; 
		
		DECLARE @accounting_period_close_date AS DATETIME
		SELECT TOP 1 @accounting_period_close_date = ap.accounting_period_close_date FROM EDW_PREPROD.dbo.accounting_periods AS ap WHERE ap.accounting_period_date = @accounting_period

		IF OBJECT_ID('tempdb.dbo.#policy_history') IS NOT NULL
		DROP TABLE #policy_history

		SELECT
           u.policy + '_' + CAST(u.rencnt AS varchar(3)) AS policy_code,
           u.endcnt,
           ps.PolicyStatusCode,
		   u.comdat,
		   u.expdat,
		   RANK() OVER (PARTITION BY policy,u.rencnt ORDER BY u.endcnt DESC) AS is_latest
	   INTO #policy_history
       FROM AW_SRC.premium_hongkong.uwm100_delta as u WITH(NOLOCK)
           --CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (u.trndat, '1900-01-01') AS ap
           --LEFT JOIN EDW_PREPROD.dbo.accounting_periods AS ap2 WITH(NOLOCK) ON ap.accounting_period_key = ap2.accounting_period_key
           LEFT JOIN DM_DataStandard.premium.PolicyStatusMap AS ps ON ps.PremiumPolicyStatusCode = u.polsta
		   INNER JOIN EDW_PREPROD.cognos.att_plcy ap ON ap.source_key = 7 AND ap.plcy_cd = (RTRIM(u.policy) + '_' + CAST(u.rencnt AS VARCHAR(3))) AND ap.end_date = '9999-12-31'
       WHERE u.releas = 1
			 AND u.archived = 0
			 AND u.trndat <= @accounting_period_close_date;


		DELETE FROM #policy_history WHERE is_latest > 1;

		TRUNCATE TABLE [premium_hk].[policy_asat] ;

		INSERT INTO [premium_hk].[policy_asat] 
		(policy_code,endcnt,policystatuscode,comdat,expdat)
		SELECT ph.policy_code,
			   ph.endcnt,
			   policystatuscode,
			   ph.comdat,
			   ph.expdat
		FROM #policy_history AS ph;

SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG();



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
