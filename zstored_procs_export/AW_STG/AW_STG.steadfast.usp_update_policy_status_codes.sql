-- Database: AW_STG
-- Schema: steadfast
-- Procedure: usp_update_policy_status_codes


CREATE PROCEDURE steadfast.usp_update_policy_status_codes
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
	--Non - renewals
    UPDATE sp
    SET PolicyStatusCode = CASE
                               WHEN p.originalContractStartTimestamp = p.effectiveContractEndTimestamp THEN
                                   'CA'
                               ELSE
                                   'UN'
                           END,
        PolicyInternalStatusCode = CASE
                                       WHEN p.originalContractStartTimestamp = p.effectiveContractEndTimestamp THEN
                                           '3'
                                       ELSE
                                           '1'
                                   END
    FROM AW_STG.steadfast.policy sp
        JOIN AW_SRC.socotra.policies p
            ON p.policyDisplayId = sp.PolicyCode
        JOIN steadfast.current_modifications cm
            ON p.policyLocator = cm.policyLocator
        JOIN AW_SRC.socotra.modifications m
            ON m.policyLocator = cm.policyLocator
               AND m.modificationNumber = cm.modification_number
        JOIN AW_SRC.socotra.policyCharacteristics pc
            ON pc.policyLocator = m.policyLocator
               AND m.newPolicyCharacteristicsLocator = pc.policyCharacteristicsLocator
	WHERE NOT EXISTS (SELECT 1 FROM AW_STG.steadfast.renewals AS R WHERE r.policyLocator = p.policyLocator)
	 AND ISNULL(sp.PLCY_RENEW_BUS_CD,'N') = 'N'
	;
	--renewed
	 UPDATE sp
    SET PolicyStatusCode = 'RD',
        PolicyInternalStatusCode = '2'
     FROM AW_STG.steadfast.policy sp
        JOIN AW_SRC.socotra.policies p
            ON p.policyDisplayId = sp.PolicyCode
	    WHERE EXISTS (SELECT 1 FROM AW_STG.steadfast.renewals AS R WHERE r.policyLocator = p.policyLocator)
		AND ISNULL(sp.PLCY_RENEW_BUS_CD,'N') = 'N'
		AND sp.PolicyRenewalOf IS NULL
		;
		--renewal
		UPDATE sp
    SET PolicyStatusCode = CASE
                               WHEN modificationName IN ('modification.policy.withdraw','modification.policy.cancel') THEN
                                   'CA'
                               ELSE
                                   'UN'
                           END,
        PolicyInternalStatusCode = CASE
                                       WHEN modificationName IN ('modification.policy.withdraw','modification.policy.cancel') THEN
                                           '3'
                                       ELSE
                                           '1'
                                   END

    FROM AW_STG.steadfast.policy sp
        JOIN AW_SRC.socotra.policies p
            ON RTRIM(LEFT(sp.PolicyCode,CHARINDEX('/',sp.PolicyCode)-1)) = p.policyDisplayId
		INNER JOIN AW_STG.steadfast.renewals AS R 
	       ON r.policyLocator = p.policyLocator
		   AND r.renewal_count = CAST(SUBSTRING(sP.PolicyCode, CHARINDEX('/', sP.PolicyCode) + 1, LEN(sP.PolicyCode)) AS INT)
        JOIN steadfast.current_modifications cm
            ON p.policyLocator = cm.policyLocator
        JOIN AW_SRC.socotra.modifications m
            ON m.policyLocator = cm.policyLocator
               AND m.modificationNumber = cm.modification_number   
		AND sp.PolicyCode  LIKE '%/0%'
		AND sp.PLCY_RENEW_BUS_CD = 'Y'
		AND sp.PolicyRenewalOf IS NOT NULL;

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


