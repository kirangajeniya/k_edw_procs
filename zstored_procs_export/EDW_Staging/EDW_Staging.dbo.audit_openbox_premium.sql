-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_openbox_premium


/*
SELECT * FROM EDW_Staging.dbo.audit_result
WHERE is_current = 1
AND measure_key IN (17, 27)

SELECT * FROM EDW_Staging.dbo.audit_measure
WHERE is_active = 1
AND is_premium = 1
ORDER BY measure_order

*/
--exec edw_staging.dbo.audit_openbox_premium

CREATE PROCEDURE dbo.audit_openbox_premium
AS 

	/*****************************************************************************
	**		Name:	dbo.audit_openbox_premium
	**		Desc:	generates daily audit report
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  04/29/2015  Robert Mc Gonigle  Making the daily audit process more
  **                                   conducive to change by breaking out
  **                                   the audit measure queries into
  **                                   individual stored procs.
	**                                   AccuRev #1377. INC0200984, CCB #5020.
  **	  06/24/2015  Robert Mc Gonigle  Adding in yesterdays premium measure.
	**                                   AccuRev #1513. INC0214985, CCB #5240.
  **	  07/13/2015  Robert Mc Gonigle  Changed order of today/yesterday values.
  **	  09/30/2015  Robert Mc Gonigle  Updated code to better handle NULLs, i.e.
  **                                   absence of data.
	**                                   AccuRev #1707. INC0236288, CCB #5670.
	******************************************************************************/

    SET NOCOUNT ON

    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GetDate() ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)
        	  
	  --Audit values        
		DECLARE @EDW_Openbox_Premium MONEY = 0
		DECLARE @SRC_Lloyds_DB_Openbox_Premium MONEY = 0

		DECLARE @EDW_OpenboxTodayPremium MONEY = 0
		DECLARE @EDW_OpenboxYesterdayPremium MONEY = 0

    --Get the name of this proc
	  SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
	  
    IF EXISTS (SELECT *  
           FROM   TEMPDB.DBO.SYSOBJECTS  
           WHERE  ID = OBJECT_ID('tempdb.dbo.#MeasureResults'))  
     DROP TABLE #MeasureResults  
    
    CREATE TABLE #MeasureResults (  
      measure_key int not null,
      measure_name nvarchar(100) not null,
      known_variance money null,
      edw_value money null,
      src_value money null,
      diff_between_edw_and_src money null
    )
  
    BEGIN TRY
    
    -- Set the error message to describe the next step
    SET @vs_user_message = 'Error getting measure details.'

    -- Look up the measure key.
    -- try to ensure we only get one record even if there is more than one marked active (an error in the table)
    INSERT INTO #MeasureResults
    SELECT DISTINCT am.measure_key AS measure_key, am.measure_name AS measure_name
    , ISNULL(akv.known_variance, 0) AS known_variance
    , 0 AS edw_value, 0 AS src_value, 0 AS diff_between_edw_and_src
    FROM dbo.audit_measure am
    LEFT JOIN dbo.audit_known_variance akv
    ON am.measure_key = akv.measure_key
    AND GetDate() BETWEEN akv.start_datetime AND akv.end_datetime
    AND akv.is_active = 1
    WHERE GetDate() BETWEEN am.start_datetime AND am.end_datetime
    AND am.is_active = 1
    AND am.measure_name IN ('OpenBox Premium', 'Openbox Premium EDW yesterday / EDW today')

	    -- Set the error message to describe the next step
    SET @vs_user_message = 'Error calculating audit values.'
    
	  --
	  --  Audit values
	  --

    --Openbox premium AR1323
    ;WITH    policy_list
          AS ( SELECT    DISTINCT
                        p.sPolicyReference COLLATE DATABASE_DEFAULT AS PLCY_NBR
               FROM     SRC_LLOYDS_DB.dbo.PolicySection ps
                        JOIN SRC_LLOYDS_DB.dbo.PolicyActivity pa ON ps.lPolicyActivityKey = pa.lPolicyActivityKey
                        JOIN SRC_LLOYDS_DB.dbo.Policy p ON p.lActivePolicyActivityKey = pa.lPolicyActivityKey
                        JOIN SRC_LLOYDS_DB.dbo.PolicyLiability pl ON pl.lPolicySectionKey = ps.lPolicySectionKey
                        JOIN Insight.mapping.policies ip ON p.lPolicyKey = ip.external_key
                                                            AND ip.end_day_key IS NULL
                                                            AND ip.source_key = 1
                        JOIN Insight.dbo.business_types bt ON bt.business_type_key = ip.business_type_key
                        LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS ON EIS.lInstanceKey = ps.lPolicySectionKey
                        LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON ESM.lEntityStateMemberKey = EIS.lEntityStateMemberKey
                        LEFT JOIN SRC_LLOYDS_DB.dbo.Currency c ON c.LCURRENCYKEY = pl.lLiabilityPremiumCcyKey
               WHERE    EIS.lEntityKey = 614
                        AND bt.business_type_name = 'direct'
                        AND ESM.sEntityStateMember NOT IN (
                        'Submission Data Entry',
                                                              --'Written',
                        'Declined', 'Quoted', 'NTU' )
               UNION
               SELECT    DISTINCT
                        mpd.PLCY_NBR COLLATE DATABASE_DEFAULT
               FROM     EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
                        JOIN EDW_PREPROD..MAP_POLICY_DIRECT mpd ON mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
               WHERE    mpd.BE_ID LIKE 'L%'
                        AND CEDED_MSTR_PLCY_OID = '9033237' -- means no ceded policy associated - direct only.
             )
    SELECT  @SRC_Lloyds_DB_Openbox_Premium = SUM(ISNULL(SRC_LLOYDS_DB_PREMIUM, 0)) ,
            @EDW_Openbox_Premium = SUM(ISNULL(EDW_PREMIUM, 0)) 
    FROM    policy_list plist
            LEFT JOIN ( SELECT  PLCY_NBR ,
                                SRC_LLOYDS_DB_PREMIUM ,
                                status_name
                        FROM    ( SELECT    p.sPolicyReference AS PLCY_NBR ,
                                            ESM.sEntityStateMember AS status_name ,
                                            SRC_LLOYDS_DB_PREMIUM = SUM(CASE
                                                              WHEN ESM.sEntityStateMember IN (
                                                              'Submission Data Entry',
                                                              --'Written',
                                                              'Declined',
                                                              'Quoted', 'Void', 'NTU' )
                                                              THEN 0
                                                              ELSE CAST(( ( ISNULL(ps.dActualSignedLinePC,
                                                              ps.dActualEstimatedLinePC)
                                                              / 100 )
                                                              * ( pl.dTotalRatedPremium100 ) ) AS DECIMAL(22,
                                                              2))
                                                              END) 
                                  FROM      SRC_LLOYDS_DB.dbo.PolicySection ps
                                            JOIN SRC_LLOYDS_DB.dbo.PolicyActivity pa ON ps.lPolicyActivityKey = pa.lPolicyActivityKey
                                            JOIN SRC_LLOYDS_DB.dbo.Policy p ON p.lActivePolicyActivityKey = pa.lPolicyActivityKey
                                            JOIN SRC_LLOYDS_DB.dbo.PolicyLiability pl ON pl.lPolicySectionKey = ps.lPolicySectionKey
                                            JOIN Insight.mapping.policies ip ON p.lPolicyKey = ip.external_key
                                                              AND ip.end_day_key IS NULL
                                                              AND ip.source_key = 1
                                            JOIN Insight.dbo.business_types bt ON bt.business_type_key = ip.business_type_key
                                            LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS ON EIS.lInstanceKey = ps.lPolicySectionKey
                                            LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON ESM.lEntityStateMemberKey = EIS.lEntityStateMemberKey
                                            LEFT JOIN SRC_LLOYDS_DB.dbo.Currency c ON c.LCURRENCYKEY = pl.lLiabilityPremiumCcyKey
                                  WHERE     EIS.lEntityKey = 614
                                            AND bt.business_type_name = 'direct'
                                            AND ESM.sEntityStateMember NOT IN (
                                            'Submission Data Entry',
                                                              --'Written',
                                            'Declined', 'Quoted', 'Void' )
                                  GROUP BY  p.sPolicyReference ,
                                            ESM.sEntityStateMember
                                ) l
                        WHERE   SRC_LLOYDS_DB_PREMIUM != 0
   --ORDER BY l.PLCY_NBR
                      ) AS a ON a.PLCY_NBR = plist.PLCY_NBR
            LEFT JOIN (
  
--edw_preprod direct premium
                        SELECT  PLCY_NBR ,
                                EDW_PREMIUM ,
                                EDW_COMMISION ,
                                status_name
                        FROM    ( SELECT    mpd.PLCY_NBR ,
											CASE
												WHEN pst.BE_NAME IN ('NTU') 
													THEN 0
													ELSE SUM(rs.PREMIUM) 
												END AS EDW_PREMIUM ,
                                            SUM(rs.COMMISION) AS EDW_COMMISION ,
                                            pst.BE_NAME AS status_name
                                  FROM      EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
                                            JOIN EDW_PREPROD..MAP_POLICY_DIRECT mpd ON mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
                                            LEFT JOIN EDW_PREPROD..ATT_PLCY_STAT pst ON pst.PLCY_STAT_CD = mpd.PLCY_STAT_CD
                                  WHERE     mpd.BE_ID LIKE 'L%'
                                            AND CEDED_MSTR_PLCY_OID = '9033237' -- means no ceded policy associated - direct only.											
                                  GROUP BY  mpd.PLCY_NBR ,
                                            pst.BE_NAME
                                ) l
                        WHERE   EDW_PREMIUM != 0
                      ) AS b ON b.PLCY_NBR = plist.PLCY_NBR COLLATE DATABASE_DEFAULT
				
	  --'Openbox Premium EDW yesterday / EDW today' -- EDW value will be today's EDW value, Source will be yesterday's EDW value
  	SET @EDW_OpenboxTodayPremium = @EDW_Openbox_Premium
  	
  	
    DECLARE @YesterdayMidnight DATETIME
          , @MostRecentAuditKey INT
          
    SELECT @YesterdayMidnight = DATEADD(ss, -1, (CAST(dbo.getFormattedDateNoTime(GETDATE()) AS DATETIME)))
    
    --Now get the audit result we want closest (earlier) to that time
    SELECT @MostRecentAuditKey = MAX(ar.audit_key)
    FROM dbo.audit_result ar
    JOIN #MeasureResults mr
    ON ar.measure_key = mr.measure_key
    WHERE mr.measure_name = 'Openbox Premium'
    AND ar.audit_datetime <= @YesterdayMidnight
       
  	SELECT @EDW_OpenboxYesterdayPremium = edw_value
    FROM dbo.audit_result
    WHERE audit_key = @MostRecentAuditKey

		-- Write the values stored in variables to our temporary table in preparation to write to the audit results table
    UPDATE #MeasureResults
    SET edw_value = @EDW_Openbox_Premium
      , src_value = @SRC_Lloyds_DB_Openbox_Premium
    WHERE measure_name = 'OpenBox Premium'
    
		-- Write the values stored in variables to our temporary table in preparation to write to the audit results table
    UPDATE #MeasureResults
    SET edw_value = @EDW_OpenboxTodayPremium
      , src_value = @EDW_OpenboxYesterdayPremium
    WHERE measure_name = 'Openbox Premium EDW yesterday / EDW today'
      
    -- Calculate the difference between the sources
    UPDATE #MeasureResults
    SET diff_between_edw_and_src = ((edw_value - src_value) - known_variance)
    
    -- Set the error message to describe the next step
    SET @vs_user_message = 'Error updating audit values in EDW_Staging.dbo.audit_result.'
    
		--Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
		-- and the new values inserted as part of the same task.
	  BEGIN TRANSACTION 

	    UPDATE ar
      SET ar.is_current = 0
      --SELECT ar.is_current
      FROM dbo.audit_result ar
      JOIN #MeasureResults mr
      ON ar.measure_key = mr.measure_key
      WHERE ar.is_current = 1

      INSERT INTO dbo.audit_result (measure_key, audit_datetime, edw_value, src_value
      , known_variance, diff_between_edw_and_src, is_current)
      SELECT DISTINCT measure_key, @vdt_process_start_datetime AS audit_datetime, edw_value, src_value
      , known_variance, diff_between_edw_and_src, 1 AS is_current
      FROM #MeasureResults

      /*Gather info for etl_controller*/

      SET @vn_rows_processed = ROWCOUNT_BIG()
      SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

      /*Update etl_controller:*/
                   
     EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_data_datetime = @vdt_process_start_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error, @ps_comment = NULL,
        @pn_max_processed_event_id = @vn_max_event_id

    COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	
                      