-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: check_audit_pass


--exec dbo.check_audit_pass @CanHaltETL = 1


/*
--testing queries

--these procs have to have start/end times after build starttime or the proc will wait
SELECT * FROM ETL.dbo.etl_controller
WHERE process_name IN ('dbo.spResultCheck', 'dbo.usp_load_LOOKUP_DRAGON_RI_TREATY')
                                
UPDATE ETL.dbo.etl_controller
SET process_start_datetime = GETDATE(), process_end_datetime = GETDATE()
WHERE process_name IN ('dbo.spResultCheck', 'dbo.usp_load_LOOKUP_DRAGON_RI_TREATY')

SELECT * FROM EDW_Staging.dbo._ETLControl

--audit results
SELECT ar.measure_key, am.measure_name, ar.edw_value, ar.src_value, ar.known_variance, ar.diff_between_edw_and_src, ar.audit_datetime
FROM EDW_Staging.dbo.audit_result ar
JOIN EDW_Staging.dbo.audit_measure am
ON ar.measure_key = am.measure_key
WHERE is_current = 1
ORDER BY am.measure_order

UPDATE EDW_Staging.dbo.audit_result
SET diff_between_edw_and_src = 0
WHERE measure_key IN (25, 26, 27, 28)--the yesterday values
AND is_current = 1

UPDATE EDW_Staging.dbo.audit_result
SET diff_between_edw_and_src = 10
WHERE measure_key IN (1)--genius
AND is_current = 1
*/

CREATE PROCEDURE dbo.check_audit_pass
    @FailETL INT = 0 OUTPUT ,
    @Audit_Difference_Threshold INT = 0 OUTPUT ,
    @CanHaltETL INT = 0
AS /*****************************************************************************
	**		Name:	dbo.check_audit_pass
	**		Desc:	This procedure is used by spAuditReport (called by job dw.run_result_checker)
	**    and by the etl process itself.
	**    The function returns an integer representing the state of the audit - 0 for fail,
	**    1 for success, and the audit threshold value (which determines the pass/fail).
	**
	**		Date:		    Author:			       Description:
	**		----------	------------	     ---------------------------------------
	**    04/17/15    Robert Mc Gonigle  Initial creation.
	**                                   AccuRev #1377. INC0200984, CCB #5020.
	**		05/19/2015  Robert Mc Gonigle  Added is_premium flag.
	**                                   There is a change request to only halt
	**                                   the etl if the differences in premium
	**                                   values are greater than the threshold.
	**                                   AccuRev 1429, INC0207687, CCB 5133.
	**		06/04/2015  Robert Mc Gonigle  Added @CanHaltETL parameter.  
	**                                   This parameter indicates if this proc should raise
	**                                   an error annd cause the etl to fail if the audit has failed.
	**                                   This parameter is only set when the proc is called as part
	**                                   of the etl.
	**		06/25/2015  Robert Mc Gonigle  Check @CanHaltETL (i.e that proc is being called from etl)
	**                                   before executing any of the WAITFOR code.
	**                                   Switch cognos in prd to dw as soon as the audit has passed.
  **                                   AccuRev 1517, INC0215231, CCB 5253.
	**		07/02/2015  Robert Mc Gonigle  Switch cognos in prd to dw even if there is a 'warning' audit result.
  **                                   AccuRev 1534, INC0216620, CCB 5276.
  **	  07/07/2015  Robert Mc Gonigle  Updated to call spResultCheck.
  **                                   AccuRev #1536. INC0217358, CCB #5282.
  **	  08/19/2015  Robert Mc Gonigle  Reinstated warning status.
  **                                   cognos does not get switched on a warning.
  **                                   AccuRev 1620, INC0225882, CCB #5458.
	**    02/12/2016  Robert Mc Gonigle  Halt build at month end +1, +2 days on any
	**                                   premium discrepancy.
	**                                   AccuRev #3088. INC0331217, CCB #7873.
	**    01/30/2016  Robert Mc Gonigle  Ignore yesterday/today comparisons for month end
	**                                   if yesterday was a Saturday or Sunday.
	**                                   AccuRev #3246. INC0349286, CCB #8116.
	**    08/21/2019  Tom Pickrell  Add code for minibuild package
	******************************************************************************/

    SET NOCOUNT ON;
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GETDATE() ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50) ,
        @WarningMessage VARCHAR(200) ,
        @TotalAuditDiscrepancy MONEY ,
        @PremiumAuditDiscrepancy MONEY,
        @InMonthEndPlus BIT,
        @MonthEndPlusDay int = 0,
        @YesterdayValueZero INT = 0,
        @vdt_starttime_MPKG_EDW DATETIME ,
        @vdt_starttime_MPKG_EDW_MINI_BUILD DATETIME ,
        @vdt_build_starttime DATETIME 

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY   

      --Determine build start time
		SELECT @vdt_starttime_MPKG_EDW = isnull(max(StartTime),'2001-01-01 00:00:00.000')
		  FROM [ETL].[audit].[PackageExecutionLog]
		  where PackageName = 'MPKG_EDW'
  
		SELECT @vdt_starttime_MPKG_EDW_MINI_BUILD = isnull(max(StartTime),'2000-01-01 00:00:00.000')
		  FROM [ETL].[audit].[PackageExecutionLog]
		  where PackageName = 'MPKG_EDW_MINI_BUILD'
  
		if @vdt_starttime_MPKG_EDW_MINI_BUILD > @vdt_starttime_MPKG_EDW
			begin
				SET @vdt_build_starttime = @vdt_starttime_MPKG_EDW_MINI_BUILD
			end
		else
			begin
				SET @vdt_build_starttime = @vdt_starttime_MPKG_EDW
			end

      --find out if we're in the month end period
      EXEC EDW_PREPROD.dbo.Month_End_Plus_Day @MonthEndPlusDay = @MonthEndPlusDay OUTPUT

      SELECT @InMonthEndPlus = CASE WHEN @MonthEndPlusDay > 0 THEN 1 ELSE 0 END

        IF ( @CanHaltETL = 1 )  -- this parameter indicates if this proc has been called by the etl process
        BEGIN
        DECLARE @time_waiting INT = 0,
            @start_time DATETIME = GETDATE(); 
    
		-- ensure audit has run for today or wait for it to do so
	        WHILE ( SELECT  CASE WHEN GETDATE() > process_end_datetime AND process_end_datetime > @vdt_build_starttime THEN 1
                             ELSE 0
                        END AS audit_complete
                FROM    ETL.dbo.etl_controller
                WHERE   process_name = 'dbo.spResultCheck'
              ) = 0
            BEGIN
                IF @time_waiting > 120
                    BEGIN
	  	
                        SET @WarningMessage = 'Audit pass check waited too long for dbo.spResultCheck to complete.';
                        RAISERROR(@WarningMessage, 16, 1);
                        BREAK;
                    END;
                ELSE
                    BEGIN
                        WAITFOR DELAY '00:00:15';	
                    END;
                SET @time_waiting = DATEDIFF(MINUTE, @start_time, GETDATE());
            END;
        END
        
        SELECT  @Audit_Difference_Threshold = CAST(MAX(etlData) AS INT)
        FROM    EDW_Staging.dbo._ETLControl
        WHERE   etlKey = 'Audit_Difference_Threshold';

        IF EXISTS (SELECT *  
               FROM   TEMPDB.DBO.SYSOBJECTS  
               WHERE  ID = OBJECT_ID('tempdb.dbo.#MeasureResults'))  
         DROP TABLE #MeasureResults  
        
        CREATE TABLE #MeasureResults (  
          measure_name nvarchar(100) not null,
          is_premium bit null,
          diff_between_edw_and_src money null
        )
    
        -- get the audit discrepancy for each measure, allowing for 1 dollar leeway per measure
        INSERT INTO #MeasureResults
        SELECT am.measure_name, am.is_premium, SUM(ABS(CASE WHEN ISNULL(ar.diff_between_edw_and_src,
                                                              0) BETWEEN -1
                                                              AND
                                                              1 THEN 0
                                                  ELSE ISNULL(ar.diff_between_edw_and_src,
                                                              0)
                                             END)) AS diff_between_edw_and_src
        FROM dbo.audit_measure am
        LEFT JOIN dbo.audit_result ar
        ON am.measure_key = ar.measure_key
        AND ar.is_current = 1
        WHERE am.is_active = 1
        AND am.excluded_from_audit_result_calc = 0
        AND GETDATE() BETWEEN am.start_datetime AND am.end_datetime  -- check the measure is currently in use
        GROUP BY am.measure_name, am.is_premium
        
        -- get the total audit discrepancy
        SELECT @TotalAuditDiscrepancy = SUM(diff_between_edw_and_src) FROM #MeasureResults
        
        -- get the premium audit discrepancy
        SELECT @PremiumAuditDiscrepancy = SUM(diff_between_edw_and_src) FROM #MeasureResults
        WHERE is_premium = 1;
        
        --Check if any of the values for the difference between todays and yesterdays premium is zero
        -- this would indicate a problem. @YesterdayValueZero has a non-zero value = problem  
        -- EXCEPT if yesterday was a weekend day - i.e a Saturday or Sunday.                    
        SELECT @YesterdayValueZero = (SELECT ISNULL(SUM(ValueZero), 0) FROM (
        SELECT am.measure_name, am.is_premium,
          CASE WHEN SUM(ISNULL(ar.diff_between_edw_and_src, 0)) = 0 THEN 1 ELSE 0 END AS ValueZero   
        FROM dbo.audit_measure am
        LEFT JOIN dbo.audit_result ar
        ON am.measure_key = ar.measure_key
        AND ar.is_current = 1
        WHERE am.is_active = 1
        AND am.measure_name LIKE '%yesterday%'
        AND GETDATE() BETWEEN am.start_datetime AND am.end_datetime  -- check the measure is currently in use
        AND DATENAME(dw, ar.audit_datetime) NOT IN ('Saturday', 'Sunday')--if the last audit was on the weekend, we wouldn't expect non-zero value.
        GROUP BY am.measure_name, am.is_premium)l)
        
        IF(@TotalAuditDiscrepancy != 0)  -- there is a discrepancy
        BEGIN
          IF(@PremiumAuditDiscrepancy > @Audit_Difference_Threshold) -- premium discrepancy > 50K
          BEGIN
            SET @FailETL = 1  -- failure
          END
          ELSE  -- the premium discrepancy is <= 50K, or there is no premium discrepancy
          BEGIN
            -- if we're in the 2 day month end period, we want to halt the build on an audit warning.
            IF(@PremiumAuditDiscrepancy  != 0 AND @InMonthEndPlus = 1)
            BEGIN
              SET @FailETL = 1  -- failure
            END
            ELSE
            BEGIN
              SET @FailETL = 2  -- warning
            END
          END
        END
        ELSE IF (@YesterdayValueZero != 0)
        BEGIN
          -- if we're in the 2 day month end period, we want to halt the build on a yesterday problem.
          IF(@InMonthEndPlus = 1)
          BEGIN
            SET @FailETL = 1  -- failure
          END
        END
        ELSE  -- no discrepancy at all
        BEGIN
        	SET @FailETL = 0  -- success
        END
        
        IF ( @CanHaltETL = 0 )  -- if the proc was called by audit_calculate_measures rather than the etl
            BEGIN
              IF (@FailETL = 0)  -- the audit has passed, switch cognos to point to dw
              BEGIN
                DECLARE @vs_server_domain AS VARCHAR(50)
                    
                SET @vs_server_domain = ( SELECT domain FROM etl.support.server_domain )

                IF (@vs_server_domain = 'PRD')
                BEGIN
                  EXEC msdb.dbo.sp_start_job @job_name = 'etl.switch_Cognos_to_DW', @output_flag = 0
                END;
              END;
              
              -- Update the _ETLControl table (used to determine the cognos light and date
              DECLARE @Status VARCHAR(20)
                    , @AsAtDate VARCHAR(50)
              
              IF (@FailETL = 0)
                SET @Status = 'Success'
              IF (@FailETL = 1)
                SET @Status = 'Failure'
              IF (@FailETL = 2)
                SET @Status = 'Warning'

              EXEC edw_staging.dbo.spResultCheck @Status = @Status, @AsAtDate = @AsAtDate output

            END;
            
        IF ( @CanHaltETL = 1 )  -- this parameter indicates if this proc should raise an error annd cause the etl to fail if the audit has failed
            BEGIN
                IF ( @FailETL = 1 )  -- the audit has failed, raise an error to halt the etl, cognos will remain pointed at dr
                    BEGIN
                      IF(@InMonthEndPlus = 1)
                      BEGIN
                        IF (@YesterdayValueZero != 0)
                        BEGIN
                          SET @WarningMessage = 'AUDIT MONTH END FAILURE! One of the source system premium values have not moved since yesterday.';
                        END
                        ELSE
                        BEGIN
                          SET @WarningMessage = 'AUDIT MONTH END FAILURE! Any premium difference necessitates halting the build.';
                        END
                        RAISERROR(@WarningMessage, 16, 1);                      
                      END
                      ELSE
                      BEGIN
                        SET @WarningMessage = 'AUDIT FAILURE! Audit difference threshold of '
                            + CAST(@Audit_Difference_Threshold AS VARCHAR)
                            + ' reached.';
                        RAISERROR(@WarningMessage, 16, 1);
                      END
                    END;
            END;

        IF ( @CanHaltETL = 1 )  -- this parameter indicates if this proc has been called by the etl process
        BEGIN
        SET @start_time = GETDATE(); 
        SET @time_waiting = 0;

        WHILE ( SELECT  CASE WHEN GETDATE() > process_end_datetime AND process_end_datetime > @vdt_build_starttime THEN 1
                             ELSE 0
                        END AS earnings_all_clear
                FROM    ETL.dbo.etl_controller
                WHERE   process_name = 'dbo.usp_load_LOOKUP_DRAGON_RI_TREATY'
              ) = 0
            BEGIN
                IF @time_waiting > 75
                    BEGIN
	  	
                        SET @WarningMessage = 'Earnings build waited too long for usp_load_LOOKUP_DRAGON_RI_TREATY to complete.';
                        RAISERROR(@WarningMessage, 16, 1);
                        BREAK;
                    END;
                ELSE
                    BEGIN
                        WAITFOR DELAY '00:00:15';	
                        --PRINT 'Waiting for earnings all clear';
                    END;
                SET @time_waiting = DATEDIFF(MINUTE, @start_time, GETDATE());
            END;
        END;
        
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

    /*Update etl_controller:*/
                   
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_process_end_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = 0;
       
    END TRY

    BEGIN CATCH

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = 0;
            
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

