-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_websure


/*
SELECT * FROM etl.dbo.etl_controller
WHERE process_name LIKE '%audit_websure%'

SELECT * FROM EDW_Staging.dbo.audit_result
WHERE is_current = 1
AND measure_key IN (1, 26)

SELECT * FROM EDW_Staging.dbo.audit_measure
WHERE is_active = 1
AND is_premium = 1
ORDER BY measure_order

--audit results
SELECT ar.audit_key, am.measure_name, ar.edw_value, ar.src_value, ar.known_variance, ar.diff_between_edw_and_src
, ar.audit_datetime
FROM EDW_Staging.dbo.audit_result ar
JOIN EDW_Staging.dbo.audit_measure am
ON ar.measure_key = am.measure_key
WHERE is_current = 1
AND measure_name LIKE 'Websure%'
ORDER BY am.measure_order

*/
--exec edw_staging.dbo.audit_websure

CREATE PROCEDURE [dbo].[audit_websure]
AS
 /*****************************************************************************
	**		Name:	dbo.audit_websure
	**		Desc:	Writes the websure edw to edw_staging.dbo.audit_results.
	**          Called by edw_staging.dbo.spAuditReport.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  11/28/2017  Robert Mc Gonigle  Initial development.
	**                                   AccuRev #1377. INC0200984, CCB #5020.
	******************************************************************************/

    SET NOCOUNT ON;
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GETDATE() ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vs_user_message VARCHAR(8000) ,
        @vs_user_message2 VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50);
            
    --Audit values        
    DECLARE @Premium MONEY = 0;
    DECLARE @Brokerage MONEY = 0;
    DECLARE @Commission MONEY = 0;
    
    DECLARE @GrossPaidClaim MONEY = 0;
    DECLARE @GrossReserve MONEY = 0; 
		
    --Get the name of this proc
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
	  
    IF EXISTS ( SELECT  *
                FROM    tempdb.dbo.sysobjects
                WHERE   id = OBJECT_ID('tempdb.dbo.#MeasureResults') )
        DROP TABLE #MeasureResults;  
    
    CREATE TABLE #MeasureResults
        (
          audit_key INT NOT NULL ,
          measure_key INT NOT NULL ,
          measure_name NVARCHAR(100) NOT NULL ,
          known_variance MONEY NULL ,
          edw_value MONEY NULL ,
          src_value MONEY NULL ,
          diff_between_edw_and_src MONEY NULL
        );
  
    BEGIN TRY   
    
    -- Set the error message to describe the next step
        SET @vs_user_message = 'Error getting measure details.';

    -- Look up the measure key.
    -- try to ensure we only get one record even if there is more than one marked active (an error in the table)
    --test this for duplicate measures
        INSERT  INTO #MeasureResults
                SELECT DISTINCT
                        0 AS audit_key ,
                        am.measure_key AS measure_key ,
                        am.measure_name AS measure_name ,
                        ISNULL(akv.known_variance, 0) AS known_variance ,
                        0 AS edw_value ,
                        0 AS src_value ,
                        0 AS diff_between_edw_and_src
                FROM    dbo.audit_measure am
                        LEFT JOIN dbo.audit_known_variance akv ON am.measure_key = akv.measure_key
                                                              AND GETDATE() BETWEEN akv.start_datetime
                                                              AND
                                                              akv.end_datetime
                                                              AND akv.is_active = 1
                WHERE   GETDATE() BETWEEN am.start_datetime
                                  AND     am.end_datetime
                        AND am.is_active = 1
                        AND am.measure_name IN ( 'Websure Premium',
                                                 'Websure Brokerage',
                                                 'Websure Commission',
                                                 'Websure Gross Loss ALAE Paid',
                                                 'Websure Gross Loss ALAE Reserves');

             UPDATE mr 
             SET audit_key = ar.audit_key, src_value = ar.src_value
             FROM #MeasureResults mr
             JOIN (
             SELECT TOP 5 ar.audit_key, ar.measure_key, ar.src_value, ar.audit_datetime FROM EDW_Staging.dbo.audit_result ar
             LEFT JOIN EDW_Staging.dbo.audit_measure am ON ar.measure_key = am.measure_key
                             WHERE   GETDATE() BETWEEN am.start_datetime
                                  AND     am.end_datetime
                        AND am.is_active = 1
                        AND am.measure_name IN ( 'Websure Premium',
                                                 'Websure Brokerage',
                                                 'Websure Commission',
                                                 'Websure Gross Loss ALAE Paid',
                                                 'Websure Gross Loss ALAE Reserves')
                                                 
                                                   AND ar.is_current = 1 ORDER BY ar.audit_datetime DESC) ar
             ON mr.measure_key = ar.measure_key

/*
             --test
             UPDATE EDW_Staging.dbo.audit_result
             SET src_value = 999
             WHERE measure_key = 81
             AND audit_key = 48991

             SELECT * FROM #MeasureResults

             --we need to get the correct results to update
             SELECT TOP 150 * FROM EDW_Staging.dbo.audit_result WHERE measure_key BETWEEN 80 AND 84 ORDER BY audit_datetime DESC, measure_key
             SELECT TOP 150 * FROM EDW_Staging.dbo.audit_result WHERE is_current = 1
*/    
	  -- Set the error message to describe the next step
        SET @vs_user_message = 'Error calculating audit values.'
    
	  --
	  --  Audit values
	  --

		-- Direct Underwriting Amounts
    
        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#uwAmounts') )
        DROP TABLE #uwAmounts;

        SELECT  SUM(PREMIUM) AS PremiumOrig,
								SUM(BROKERAGE) AS BrokerageOrig
        INTO #uwAmounts
        FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RSU WITH ( NOLOCK )
        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON RSU.DIRECT_MSTR_PLCY_OID=POL.BE_ID
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RIPOL ON RSU.CEDED_MSTR_PLCY_OID=RIPOL.BE_ID
        WHERE   RSU.source_key = 11
		AND ISNULL(RSU.is_procede, 0) != 1
        
        SELECT  @Premium = PremiumOrig FROM #uwAmounts
        SELECT  @Brokerage = BrokerageOrig FROM #uwAmounts
        SELECT  @Commission = 0  -- N/A in websure

		-- End Underwriting section
		
    --claims
    		SELECT @GrossPaidClaim = ISNULL(SUM(RSC.CLM_PD_ORIG), 0)
             , @GrossReserve = ISNULL(SUM(RSC.MVMT_AMT), 0)
    		FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RSC
        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON RSC.DIRECT_MSTR_PLCY_OID=POL.BE_ID
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RIPOL ON RSC.CEDED_MSTR_PLCY_OID=RIPOL.BE_ID
				INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON RSC.CLM_SECT_OID=CLM.BE_ID
        where RSC.source_key = 11
		AND ISNULL(RSC.is_procede, 0) != 1
    --end claims

		-- Write the values stored in variables to our temporary table in preparation to write to the audit results table
        UPDATE  #MeasureResults
        SET     edw_value = @Premium
        WHERE   measure_name = 'Websure Premium';

        UPDATE  #MeasureResults
        SET     edw_value = @Brokerage
        WHERE   measure_name = 'Websure Brokerage';

        UPDATE  #MeasureResults
        SET     edw_value = @Commission
        WHERE   measure_name = 'Websure Commission';

        UPDATE  #MeasureResults
        SET     edw_value = @GrossPaidClaim
        WHERE   measure_name = 'Websure Gross Loss ALAE Paid';

        UPDATE  #MeasureResults
        SET     edw_value = @GrossReserve
        WHERE   measure_name = 'Websure Gross Loss ALAE Reserves';


    -- Calculate the difference between the sources
        UPDATE  #MeasureResults
        SET     diff_between_edw_and_src = ( ( edw_value - src_value )
                                             - known_variance );
    
    -- Set the error message to describe the next step
        SET @vs_user_message = 'Error updating audit values in EDW_Staging.dbo.audit_result.';
    
		--Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
		-- and the new values inserted as part of the same task.
        BEGIN TRANSACTION; 
	  
    	--SELECT * FROM #MeasureResults
      --SELECT TOP 150 * FROM EDW_Staging.dbo.audit_result WHERE is_current = 1
    	
        UPDATE  ar
        SET     ar.audit_datetime  = @vdt_process_start_datetime,
         ar.edw_value = mr.edw_value
        , ar.known_variance = mr.known_variance
        , ar.diff_between_edw_and_src = mr.diff_between_edw_and_src
      --SELECT ar.is_current
        FROM    dbo.audit_result ar
                JOIN #MeasureResults mr ON ar.audit_key = mr.audit_key
        WHERE   ar.is_current = 1;

      /*Gather info for etl_controller*/

        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

      /*Update etl_controller:*/
                   
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message2,
            @pn_max_processed_event_id = @vn_max_event_id;

        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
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

    END CATCH
