-- Database: AW_SRC
-- Schema: socotra
-- Procedure: usp_update_pricing_vehiclecoverage




CREATE PROCEDURE socotra.usp_update_pricing_vehiclecoverage
AS 
/**	******************************
Authors: Neil & Punna
************************************************/
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50); 

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN
	BEGIN TRY	
		
SET NOCOUNT ON;
SET ANSI_WARNINGS ON;



 IF OBJECT_ID('tempdb..#start_end')IS NOT NULL
 DROP TABLE #start_end;

SELECT p.policy_id,
       p.policy_id_ren_cnt,
       eff_start_date_csv,
       eff_end_date_csv,
       v.vehicle_id
INTO   #start_end
  FROM ss_replication..AUCA_policy p
  JOIN ss_replication..AUCA_vehicle v
    ON p.policy_id_ren_cnt = v.policy_id_ren_cnt
WHERE EXISTS (SELECT 1 FROM 
              AW_SRC.socotra.currentSASload_policies pl 
			  INNER JOIN AW_SRC.socotra.policies p_asrep
			  ON p_asrep.policyLocator = pl.policyLocator
              WHERE p_asrep.policyDisplayId = p.policy_id
			 )	;

 IF OBJECT_ID('tempdb..#update_coverage')IS NOT NULL
 DROP TABLE	#update_coverage;

--UPDATE ss SET 
SELECT
	DISTINCT 
    --ss.coverage_start_date	=		
    x.coverageStartTimestamp,
    --ss.coverage_end_date	=		
    x.coverageEndTimestamp,
    x.vehicleId,
    se.policy_id,
    se.policy_id_ren_cnt,
    se.eff_start_date_csv,
    se.eff_end_date_csv,
    se.vehicle_id,
	CASE 
	WHEN x.coverageStartTimestamp = x.coverageEndTimestamp THEN x.coverageStartTimestamp
	WHEN x.coverageStartTimestamp  >= se.eff_start_date_csv AND x.coverageStartTimestamp  < se.eff_end_date_csv THEN x.coverageStartTimestamp
	WHEN x.coverageStartTimestamp  > se.eff_start_date_csv AND x.coverageStartTimestamp  < se.eff_end_date_csv THEN x.coverageStartTimestamp 
	WHEN x.coverageStartTimestamp  < se.eff_start_date_csv  THEN se.eff_start_date_csv
	END AS update_coverageStartTimestamp,
	CASE 
	WHEN x.coverageStartTimestamp = x.coverageEndTimestamp THEN x.coverageStartTimestamp
	WHEN x.coverageEndTimestamp > se.eff_start_date_csv AND x.coverageEndTimestamp < se.eff_end_date_csv THEN x.coverageEndTimestamp 
	WHEN x.coverageEndTimestamp > se.eff_start_date_csv AND x.coverageEndTimestamp > se.eff_end_date_csv THEN se.eff_end_date_csv 
	WHEN x.coverageEndTimestamp > se.eff_start_date_csv AND x.coverageEndTimestamp = se.eff_end_date_csv THEN se.eff_end_date_csv 
	
	END AS update_coverageEndTimestamp
	 INTO #update_coverage
FROM ss_replication..AUCA_vehicle ss
    JOIN
    (
        SELECT ex.policyLocator,
               p.policyDisplayId,
               ex.exposureLocator,
               ex.vehicleId,
               --expC.steadfast_vehicle_locator,
               MIN(   CASE
                          WHEN DATEPART(HOUR, perC.startTimestamp) = 22 THEN
                              DATEADD(HOUR, 2, perC.startTimestamp)
                          WHEN DATEPART(HOUR, perC.startTimestamp) = 23 THEN
                              DATEADD(HOUR, 1, perC.startTimestamp)
                          ELSE
                              perC.startTimestamp
                      END
                  ) AS coverageStartTimestamp,
               MAX(   CASE
                          WHEN DATEPART(HOUR, perC.endTimestamp) = 22 THEN
                              DATEADD(HOUR, 2, perC.endTimestamp)
                          WHEN DATEPART(HOUR, perC.endTimestamp) = 23 THEN
                              DATEADD(HOUR, 1, perC.endTimestamp)
                          ELSE
                              perC.endTimestamp
                      END
                  ) AS coverageEndTimestamp,
               p.originalContractStartTimestamp
        FROM AW_SRC.socotra.perilModifications perM
            JOIN AW_SRC.socotra.perilCharacteristics perC
                ON perM.newPerilCharacteristicsLocator = perC.perilCharacteristicsLocator
            --JOIN AW_SRC.socotra.policyCharacteristics polC
            --    ON perC.policyCharacteristicsLocator = polC.policyCharacteristicsLocator
            JOIN AW_SRC.socotra.exposureCharacteristics expc
                ON perC.exposureCharacteristicsLocator = expc.exposureCharacteristicLocator
            JOIN AW_SRC.socotra.exposures ex
                ON ex.exposureLocator = expc.exposureLocator
            JOIN AW_SRC.socotra.policies p
                ON p.policyLocator = perM.policyLocator
        WHERE 1 = 1
              --AND perM.policyLocator = 'f701f96f-01f7-40e2-a38d-92562a96ac34'
              AND perC.replacedTimestamp = '1900-01-01'
              AND ex.replacedTimestamp = '1900-01-01'
              AND expc.replacedTimestamp = '1900-01-01'
        GROUP BY ex.policyLocator,
                 p.policyDisplayId,
                 ex.exposureLocator,
                 ex.vehicleId,
                 p.originalContractStartTimestamp
    ) AS x
        ON ss.vehicle_id = x.vehicleId
    JOIN #start_end se
        ON se.policy_id = ss.policy_id
           AND se.vehicle_id = ss.vehicle_id

BEGIN TRANSACTION;

UPDATE x
   SET x.coverage_start_date = uc.update_coverageStartTimestamp,
       x.coverage_end_date = uc.update_coverageEndTimestamp
  FROM ss_replication..AUCA_vehicle x
  JOIN #update_coverage uc
    ON uc.policy_id_ren_cnt = x.policy_id_ren_cnt
   AND uc.vehicle_id        = x.vehicle_id;

            SELECT  @v_rows_processed = ROWCOUNT_BIG();

            SET @v_last_processed_event_id = SCOPE_IDENTITY();
            SET @v_process_end_datetime = CURRENT_TIMESTAMP;
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id);                                                

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id;									
							

            COMMIT TRANSACTION; 

        END TRY

        BEGIN CATCH
        
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message = 'Error: Updating AUCA vehicle Coverade date'
                + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
                + CAST(@v_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id;
                        
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team';
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state );

        END CATCH;

    END;
	

