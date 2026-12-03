-- Database: AW_STG
-- Schema: steadfast
-- Procedure: usp_load_policy


CREATE PROCEDURE steadfast.usp_load_policy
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

    DECLARE @source_key TINYINT;

    SELECT @source_key = source_key
    FROM Insight.dbo.sources
    WHERE source_name = 'STEADFAST';

	TRUNCATE TABLE steadfast.policy
	
    INSERT INTO steadfast.policy
    (
        PolicyCode,
        PolicyEndorsementNumber,
        MasterEndorsementStartDate,
        PolicyReferenceID,
        LastUpdatedDate,
        PolicyTermCode,
        PolicyInceptionDate,
        PolicyExpiryDate,
        PolicySource,
        Company_BrokerCode,
        BrokerContact_BrokerCode,
        Company_AssuredCode,
        UnderwritingYear,
        source_key
    )
    SELECT p.policyDisplayId AS PolicyCode,
           cm.modification_number AS PolicyEndorsementNumber,
           m.effectiveTimestamp AS MasterEndorsementStartDate,
           p.policyDisplayId AS PolicyReferenceID,
           CAST(m.updatedTimestamp AS DATE) AS LastUpdateddate,
           DATEDIFF(MONTH, pc.policyStartTimestamp, pc.policyEndTimestamp) AS PolicyTermCode,
           CAST(pc.policyStartTimestamp AS DATE) AS PolicyInceptionDate,
           CAST(pc.policyEndTimestamp AS DATE) AS PolicyExpiryDate,
           'STEADFAST' AS PolicySource,
           pc.broker_account AS Company_brokerCode,
           CONCAT(pc.broker_id, '_', p.policyDisplayId) AS BrokerContact_BrokerCode,
           p.policyHolderLocator AS Company_AssuredCode,
           DATEPART(YEAR, p.originalContractStartTimestamp) AS UnderwritingYear,
           @source_key AS source_key
    FROM steadfast.current_modifications cm
	INNER JOIN AW_STG.steadfast.policy_endorsements_latest pl
	    ON pl.policyLocator = cm.policyLocator
        JOIN AW_SRC.socotra.policies p
            ON p.policyLocator = cm.policyLocator
        JOIN AW_SRC.socotra.modifications m
            ON m.policyLocator = cm.policyLocator
               AND m.modificationNumber = pl.modificationNumber
        JOIN AW_SRC.socotra.policyCharacteristics pc
            ON pc.policyLocator = m.policyLocator
               AND m.newPolicyCharacteristicsLocator = pc.policyCharacteristicsLocator
     WHERE pl.latest_endorsement = 1 
		AND pl.renewal_count = 0 ;
	
	--policies where PC values are null in modifications
	INSERT INTO steadfast.policy
    (
        PolicyCode,
        PolicyEndorsementNumber,
        MasterEndorsementStartDate,
        PolicyReferenceID,
        LastUpdatedDate,
        PolicyTermCode,
        PolicyInceptionDate,
        PolicyExpiryDate,
        PolicySource,
        Company_BrokerCode,
        BrokerContact_BrokerCode,
        Company_AssuredCode,
        UnderwritingYear,
        source_key
    )
	SELECT x.PolicyCode,
		   x.PolicyEndorsementNumber,
		   x.MasterEndorsementStartDate,
		   x.PolicyReferenceID,
		   x.LastUpdateddate,
		   x.PolicyTermCode,
		   x.PolicyInceptionDate,
		   x.PolicyExpiryDate,
		   x.PolicySource,
		   x.Company_brokerCode,
		   x.BrokerContact_BrokerCode,
		   x.Company_AssuredCode,
		   x.UnderwritingYear,
		   x.source_key
	FROM
	(
    SELECT p.policyDisplayId AS PolicyCode,
           cm.modification_number AS PolicyEndorsementNumber,
           m.effectiveTimestamp AS MasterEndorsementStartDate,
           p.policyDisplayId AS PolicyReferenceID,
           CAST(m.updatedTimestamp AS DATE) AS LastUpdateddate,
           DATEDIFF(MONTH, pc.policyStartTimestamp, pc.policyEndTimestamp) AS PolicyTermCode,
           CAST(pc.policyStartTimestamp AS DATE) AS PolicyInceptionDate,
           CAST(pc.policyEndTimestamp AS DATE) AS PolicyExpiryDate,
           'STEADFAST' AS PolicySource,
           pc.broker_account AS Company_brokerCode,
           CONCAT(pc.broker_id, '_', p.policyDisplayId) AS BrokerContact_BrokerCode,
           p.policyHolderLocator AS Company_AssuredCode,
           DATEPART(YEAR, p.originalContractStartTimestamp) AS UnderwritingYear,
           13 AS source_key,
           RANK() OVER (PARTITION BY pc.policyLocator
                        ORDER BY m.startTimestamp,
                                 pc.endTimestamp DESC
                       ) AS is_latest,
			pc.policyCharacteristicsLocator
    FROM steadfast.current_modifications cm
	INNER JOIN AW_STG.steadfast.policy_endorsements_latest pl
	    ON pl.policyLocator = cm.policyLocator
        JOIN AW_SRC.socotra.policies p
            ON p.policyLocator = cm.policyLocator
        JOIN AW_SRC.socotra.modifications m
            ON m.policyLocator = cm.policyLocator
               AND m.modificationNumber = pl.modificationNumber
        LEFT JOIN AW_SRC.socotra.policyCharacteristics pc
            ON pc.policyLocator = m.policyLocator
               AND pc.replacedTimestamp = '1900-01-01'
    WHERE m.newPolicyCharacteristicsLocator IS NULL
	AND pl.latest_endorsement = 1 
	AND pl.renewal_count = 0 
          --AND p.policyDisplayId = '100041607'
	) x
	WHERE 
		x.is_latest = 1
		AND NOT EXISTS (SELECT 1 FROM AW_STG.steadfast.policy p2 WHERE p2.PolicyCode = x.PolicyCode)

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


