-- Database: AW_STG
-- Schema: steadfast
-- Procedure: usp_load_policy_endorsements


CREATE PROCEDURE steadfast.usp_load_policy_endorsements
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


BEGIN TRANSACTION

DELETE l FROM AW_STG.steadfast.policy_endorsements_latest l
WHERE EXISTS (SELECT 1  FROM steadfast.current_modifications cm WHERE cm.policyLocator = l.policyLocator );

DELETE r FROM AW_STG.steadfast.renewals r
WHERE EXISTS (SELECT 1  FROM steadfast.current_modifications cm WHERE cm.policyLocator = r.policyLocator );

    INSERT INTO AW_STG.steadfast.renewals (policyLocator,
                          renewal_count,
                          renewal_date,
                          renewal_effective_date,
                          renewal_modificationNumber,
                          renewal_quote_date)
    SELECT m.policyLocator,
           COUNT(DISTINCT modificationNumber) AS renewal_count,
           MAX(createdTimestamp) AS renewal_date,
           MAX(effectiveTimestamp) AS renewal_effective_date,
           MAX(modificationNumber) AS renewal_modificationNumber,
           MIN(m.createdTimestamp) AS renewal_quote_date
    FROM AW_SRC.socotra.modifications m
    WHERE 1 = 1
          AND modificationName = 'modification.policy.renew'
		  AND EXISTS (SELECT 1  FROM steadfast.current_modifications cm WHERE cm.policyLocator = m.policyLocator )
    GROUP BY policyLocator;



    UPDATE AW_STG.steadfast.renewals
	SET renewal_modificationNumber =  250
	WHERE renewal_modificationNumber IS NULL;




INSERT INTO steadfast.policy_endorsements_latest
(
    policyLocator,
    renewal_count,
    renewal_effective_date,
    renewal_modificationNumber,
	modificationNumber,
    modificationName,
	modificationLocator,
    policyCharacteristicsLocator,
    policy_quote_date,    
    effectiveTimestamp,
	updatedTimestamp,
	latest_endorsement
)
SELECT  policyLocator,
    renewal_count,
    renewal_effective_date,
    renewal_modificationNumber,
	modificationNumber,
    modificationName,
	modificationLocator,
    policyCharacteristicsLocator,
    policy_quote_date,    
    effectiveTimestamp,
	updatedTimestamp,
	latest_endorsement  FROM (
	----non renewals
    SELECT m.policyLocator,
	       0 AS renewal_count,
		   CAST(NULL AS DATETIME) AS renewal_effective_date,
		   CAST(NULL AS int ) AS renewal_modificationNumber,
		   m.modificationNumber,
		   m.modificationName,
           m.modificationLocator,
		   m.newPolicyCharacteristicsLocator AS policyCharacteristicsLocator,
		   p.createdTimestamp AS policy_quote_date,
		   m.effectiveTimestamp,
		   m.updatedTimestamp,
		   RANK() OVER (PARTITION BY m.policyLocator ORDER BY m.modificationNumber DESC) AS latest_endorsement
    FROM AW_SRC.socotra.modifications m
        INNER JOIN AW_SRC.socotra.policies p
            ON p.policyLocator = m.policyLocator
		INNER JOIN AW_STG.steadfast.current_modifications cm
						ON cm.policyLocator = m.policyLocator
						--AND m.modificationNumber = cm.modification_number						
    WHERE 1 = 1
    AND NOT EXISTS (SELECT 1 FROM AW_STG.steadfast.renewals  r WHERE r.policyLocator = m.policyLocator)
	AND m.modificationName != 'change.policy.issue'

		  

	UNION ALL 
		
     ---renewed policy's original endorsement
		   SELECT 	   m.policyLocator,
           0 AS renewal_count,    
		   CAST(NULL AS DATETIME) AS renewal_effective_date,
		   CAST(NULL AS int ) AS renewal_modificationNumber,
		   m.modificationNumber,
		   m.modificationName,
           m.modificationLocator,
		   m.newPolicyCharacteristicsLocator AS policyCharacteristicsLocator,
		   p.createdTimestamp AS policy_quote_date,
		   m.effectiveTimestamp,
		   m.updatedTimestamp,
		   RANK() OVER (PARTITION BY m.policyLocator ORDER BY m.modificationNumber DESC) AS latest_endorsement	   
    FROM AW_SRC.socotra.modifications m
        INNER JOIN AW_SRC.socotra.policies p
            ON p.policyLocator = m.policyLocator
		INNER JOIN AW_STG.steadfast.current_modifications cm
						ON cm.policyLocator = m.policyLocator
						--AND m.modificationNumber = cm.modification_number						
		 INNER JOIN AW_STG.steadfast.renewals  r
            ON r.policyLocator = m.policyLocator
               AND m.modificationNumber < r.renewal_modificationNumber
    WHERE 1 = 1
	AND m.modificationName != 'change.policy.issue'


    UNION ALL
	---renewed endorsements
    SELECT m.policyLocator,
	       r.renewal_count,
		   r.renewal_effective_date,
		   r.renewal_modificationNumber,
           m.modificationNumber,
		   m.modificationName,
		   m.modificationLocator,	
		   m.newPolicyCharacteristicsLocator AS policyCharacteristicsLocator,  
		   r.renewal_quote_date, 
           m.effectiveTimestamp,
		   m.updatedTimestamp,
		   RANK() OVER (PARTITION BY m.policyLocator ORDER BY m.modificationNumber DESC) AS latest_endorsement           
    FROM AW_SRC.socotra.modifications m
	   INNER JOIN AW_STG.steadfast.current_modifications cm
						ON cm.policyLocator = m.policyLocator
						--AND m.modificationNumber = cm.modification_number
        JOIN AW_STG.steadfast.renewals  r
            ON r.policyLocator = m.policyLocator
               AND m.modificationNumber >= r.renewal_modificationNumber
    WHERE 1 = 1
	AND m.modificationName != 'change.policy.issue'
       )a ;

  UPDATE r
  SET r.latest_modificationNumber = o.modificationNumber
  FROM AW_STG.steadfast.renewals r
  INNER JOIN  AW_STG.steadfast.policy_endorsements_latest AS O
  ON r.policyLocator = o.policyLocator
  AND r.renewal_count = o.renewal_count
  WHERE o.latest_endorsement = 1;

  /**********case when newPolicyCharacteristicsLocator IS NULL for latest[PR20191014]*****/
UPDATE e1 
SET e1.policyCharacteristicsLocator = e2.policyCharacteristicsLocator
FROM AW_STG.steadfast.policy_endorsements_latest e1  
LEFT JOIN AW_STG.steadfast.policy_endorsements_latest e2
ON e1.policyLocator = e2.policyLocator
AND e1.renewal_count = e2.renewal_count
AND e1.latest_endorsement = e2.latest_endorsement -1
WHERE 1=1
AND e1.policyCharacteristicsLocator IS NULL
AND e2.policyCharacteristicsLocator IS NOT NULL
AND e1.latest_endorsement = 1;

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
        = 'Error: Loading policy_endorsements_latest between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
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


