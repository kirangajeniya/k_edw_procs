-- Database: AW_STG
-- Schema: steadfast
-- Procedure: usp_load_policy_renewal


CREATE PROCEDURE steadfast.usp_load_policy_renewal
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

    DECLARE @source_key TINYINT;

    SELECT @source_key = source_key
    FROM Insight.dbo.sources
    WHERE source_name = 'STEADFAST';

SET NOCOUNT ON;
SET ANSI_WARNINGS ON;
    
	BEGIN TRANSACTION;
           
       INSERT INTO AW_STG.steadfast.policy (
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
        source_key,
		PolicyRenewalOf,
		PLCY_RENEW_BUS_CD,
		NewRenewalCode

    ) SELECT 
	 PolicyCode,
	 PolicyEndorsementNumber,
	 MasterEndorsementStartDate,
	 PolicyReferenceID,
	 LastUpdateddate,
	 PolicyTermCode,
	 PolicyInceptionDate,
	 PolicyExpiryDate,
	 PolicySource,
	 Company_brokerCode,
	 BrokerContact_BrokerCode,
	 Company_AssuredCode,
	 UnderwritingYear,
	 source_key,
	 PolicyRenewalOf,
	 PLCY_RENEW_BUS_CD,
	 NewRenewalCode
	 FROM (
	 SELECT 
	  CONCAT(LEFT(p.policyDisplayId, 47), '/', '0', CAST(o.renewal_count AS CHAR(1))) AS PolicyCode,
           o.modificationNumber AS PolicyEndorsementNumber,
           o.effectiveTimestamp AS MasterEndorsementStartDate,
           CONCAT(LEFT(p.policyDisplayId, 47), '/', '0', CAST(o.renewal_count AS CHAR(1))) AS PolicyReferenceID,
           CAST(o.updatedTimestamp AS DATE) AS LastUpdateddate,
           DATEDIFF(MONTH, o.renewal_effective_date, pc.endTimestamp) AS PolicyTermCode,
           CAST(o.renewal_effective_date AS DATE) AS PolicyInceptionDate,
           CAST(pc.endTimestamp AS DATE) AS PolicyExpiryDate,
           'STEADFAST' AS PolicySource,
           pc.broker_account AS Company_brokerCode,
           CONCAT(pc.broker_id, '_', p.policyDisplayId) AS BrokerContact_BrokerCode,
           p.policyHolderLocator AS Company_AssuredCode,
           DATEPART(YEAR, o.renewal_effective_date) AS UnderwritingYear,
           @source_key AS source_key,
		   p.policyDisplayId AS PolicyRenewalOf,
		   'Y' AS PLCY_RENEW_BUS_CD,
		   '2' AS NewRenewalCode,
		   ROW_NUMBER() OVER(PARTITION BY p.policyDisplayId,o.renewal_count  ORDER BY o.latest_endorsement desc) AS rn
     FROM AW_STG.steadfast.policy_endorsements_latest o
        JOIN AW_SRC.socotra.policies p
            ON p.policyLocator = o.policyLocator
        JOIN AW_SRC.socotra.policyCharacteristics pc
            ON pc.policyLocator = o.policyLocator
               AND o.policyCharacteristicsLocator = pc.policyCharacteristicsLocator
    WHERE 1=1---o.latest_endorsement = 1
	AND o.renewal_count > 0
	AND  CAST(o.renewal_effective_date AS DATE) <= CAST(pc.endTimestamp AS DATE)
	)AS a WHERE a.rn =1 ;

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
        = 'Error: Loading renewedpolicy between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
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


