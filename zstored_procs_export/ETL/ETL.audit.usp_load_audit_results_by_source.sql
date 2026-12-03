-- Database: ETL
-- Schema: audit
-- Procedure: usp_load_audit_results_by_source


CREATE PROCEDURE [audit].[usp_load_audit_results_by_source]
    (
      @ps_source_name VARCHAR(10)
    )
AS
 /*****************************************************************************
	**		Name:	audit.usp_load_audit_results_by_source
	**		Desc:	This procedure determines the latest audit results and writes them
	**          to a table.
	**
	**		Tables:  
	**			audit.AuditResults
  **
	**
	**		Date:		Author:			   Description:
	**		----------	-----------------  ---------------------------------------
	**		05/14/2014	Robert Mc Gonigle  Initial version.
  **		05/19/2014	Robert Mc Gonigle  Added 'end_day_key IS NULL' filter to 
  **                                   Insight current claim transaction counts and amounts.
  **		05/28/2014	Robert Mc Gonigle  Uncommented check_dependencies call.
	**
	******************************************************************************/
  BEGIN  
  SET NOCOUNT ON
  SET ANSI_WARNINGS OFF 
  	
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
    @v_object_name VARCHAR(50) ,
    @v_work_to_do BIT = 0 ,
    @v_batch_key INT ,
	  @v_source_key INT ,
	  @insertCount int , 
	  @updateCount int , 
	  @diffTolerance float ,
	  @Runtime datetime = GETDATE(),
	  @deleteCount int;

  SET @diffTolerance = .5  -- this is the leeway we allow for differences between values before reporting a problem
  SET @v_error = 0
  SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
      + OBJECT_NAME(@@PROCID)
  SET @v_rows_processed = 0
  SET @v_process_start_datetime = CURRENT_TIMESTAMP

  -- This section of code calls a function (in the etl database)
  -- which will tell us if there is work to do for this stored proc and source (passed in as a parameter).
  -- What this function is checking for is that
  -- any code on which THIS proc is dependent on has executed more recently than this proc.
  -- To force an execution of this proc, we can set the data_datetime to be a date
  -- before that stored for the code on which this proc is dependent.
  -- Note that leaving the data_datetime value NULL for this proc will not work.
  
  SET @v_work_to_do = 1
  
  SELECT  @v_work_to_do = work_to_do ,
          @v_data_datetime = data_datetime
  FROM    etl.dbo.check_dependencies(@v_process_name, @ps_source_name)

  EXEC etl.dbo.get_batch_key @v_process_name, @ps_source_name,
      @ps_batch_key = @v_batch_key OUTPUT

  IF ( @v_work_to_do = 1 ) 
  BEGIN

    BEGIN TRY 

      BEGIN TRANSACTION 		
  		
        --DECLARE @vn_source_key INT 

		  --SELECT  @vn_source_key = source_key
          --FROM    INSIGHT..sources
          --WHERE   source_name = @ps_source_name;



      -- Create a temporary table for the raw audit results
      IF EXISTS ( SELECT * 
                  FROM tempdb.dbo.sysobjects 
                  WHERE id = object_id('tempdb.dbo.#audit_results') )
        DROP TABLE #audit_results

      CREATE TABLE #audit_results(
	      [source_type_key] [int] NULL,
	      [measure_group_key] [int] NULL,
	      [measure_type_key] [int] NULL,
	      [item_value] [money] NULL
      )

      -- Create a temporary table whihc will hold identifiers for the set of CURRENT Insight underwriting records
      -- We will use these details later in the procedure to get the matching set of source records, this will enable
      -- us to compare current Insight records with current source records.
      IF EXISTS ( SELECT * 
                  FROM tempdb.dbo.sysobjects 
                  WHERE id = object_id('tempdb.dbo.#InsightCurrent') )
        DROP TABLE #InsightCurrent

      CREATE TABLE #InsightCurrent(
	      raw_underwriting_transaction_key BIGINT NULL,
	      source_key TINYINT NULL,
	      external_key [int] NULL,
	      deduction_external_key [int] NULL,
	      policy_mapping_key [int] NULL
      )

      INSERT INTO #InsightCurrent
              ( raw_underwriting_transaction_key,
                source_key,
                external_key,
                deduction_external_key,
                policy_mapping_key
              )
      --First, get all the current Insight policies. We will compare this set with what is in the source.
      SELECT t.raw_underwriting_transaction_key, t.source_key, t.external_key, t.deduction_external_key, t.policy_mapping_key
      FROM    insight.mapping.openbox_underwriting_transactions t
              INNER JOIN insight.mapping.policies p ON p.policy_mapping_key = t.policy_mapping_key
      WHERE   1 = 1
              AND t.start_datetime < GETDATE()  -- startdate is in the past
              AND ISNULL(t.end_datetime, '9999-12-31') > GETDATE()  -- enddate is in the future
              AND p.policy_status_mapping_key IN ( 8, 9, 10, 11, 12 )  -- do we need to watch out for these in the source query?
              AND is_original = 1
      ORDER BY t.external_key, p.external_key

      --
      -- Step 1.
      -- Claim transaction counts
      --

      INSERT INTO #audit_results
              ( source_type_key,
                measure_group_key,
                measure_type_key,
                item_value
              )
      --Insight claim transaction counts (current)
      SELECT  st.source_type_key,
              mt.measure_group_key,
              mt.measure_type_key,
              COUNT(*) AS item_value
      FROM insight.mapping.claim_transactions ct
      JOIN insight.dbo.sources src
      ON ct.source_key = src.source_key
      JOIN etl.audit.measure_group mg
      ON mg.measure_group_name = 'Claim'
      JOIN etl.audit.measure_type mt
      ON mg.measure_group_key = mt.measure_group_key
      JOIN etl.audit.source_type st
      ON st.source_type_name = 'Insight Current'
      AND st.source_system_name = src.source_name
      WHERE 1 = 1
      AND mt.measure_type_name = 'Count - Transaction'
      AND ct.modify_datetime IS NULL  -- records that are current - i.e. have not expired
      AND ct.end_day_key IS NULL
      GROUP BY st.source_type_key, mt.measure_group_key, mt.measure_type_key

      UNION

      --AW_SRC claim transaction counts (current)
      SELECT  st.source_type_key,
              mt.measure_group_key,
              mt.measure_type_key,
              COUNT(*) AS item_value
      FROM AW_SRC.openbox_insight.ClaimMovement ct
      JOIN etl.audit.measure_group mg
      ON mg.measure_group_name = 'Claim'
      JOIN etl.audit.measure_type mt
      ON mg.measure_group_key = mt.measure_group_key
      JOIN etl.audit.source_type st
      ON st.source_type_name = 'Src Current'
      AND st.source_system_name = 'OPENBOX'
      WHERE 1 = 1
      AND mt.measure_type_name = 'Count - Transaction'
      GROUP BY st.source_type_key, mt.measure_group_key, mt.measure_type_key


      --
      -- Step 2.
      -- Claim transaction amounts
      --

      UNION

      --Insight claim transaction amounts (current)
      SELECT st.source_type_key, mg.measure_group_key,
       mt.measure_type_key
      , SUM(reserve_in_original_currency) AS item_value
      FROM    insight.mapping.claim_transactions t
              INNER JOIN insight.mapping.transaction_types tt
               ON tt.transaction_type_mapping_key = t.transaction_type_mapping_key
      JOIN insight.dbo.sources src
      ON t.source_key = src.source_key         
      JOIN etl.audit.measure_group mg
      ON mg.measure_group_name = 'Claim'
      JOIN etl.audit.measure_type mt
      ON mg.measure_group_key = mt.measure_group_key
      AND CASE WHEN tt.transaction_type_name = 'RI PREM RETURN' THEN 'Transaction Amount - Fee'
       WHEN tt.transaction_type_name = 'SYND RI PREMIUM' THEN 'Transaction Amount - Indemnity'
       ELSE tt.transaction_type_name
        END = mt.measure_type_name
      JOIN etl.audit.source_type st
      ON st.source_type_name = 'Insight Current'
      AND st.source_system_name = src.source_name
      WHERE 1 = 1
      AND t.modify_datetime IS NULL  -- records that are current - i.e. have not expired
      AND t.end_day_key IS NULL
      GROUP BY st.source_type_key, mg.measure_group_key
      , mt.measure_type_key


      UNION

      --AW_SRC claim transaction amounts (current)
      SELECT st.source_type_key, mg.measure_group_key, mt.measure_type_key,
              SUM(ISNULL(dTotalReserveMovementOrigShare, dTotalReserveMovementSettShare)) AS item_value
      FROM AW_SRC.openbox_insight.ClaimMovement t
      INNER JOIN AW_SRC.openbox_insight.transactiontype tt ON tt.lTransactionTypeKey = t.lTransactionTypeKey
      JOIN etl.audit.measure_group mg
      ON mg.measure_group_name = 'Claim'
      JOIN etl.audit.measure_type mt
      ON mg.measure_group_key = mt.measure_group_key
      AND CASE WHEN tt.sTransactionSearch = 'FEE' THEN 'Transaction Amount - Fee'
       WHEN tt.sTransactionSearch = 'INDEMNITY' THEN 'Transaction Amount - Indemnity'
       ELSE tt.sTransactionSearch
        END = mt.measure_type_name
      JOIN etl.audit.source_type st
      ON st.source_type_name = 'Src Current'
      AND st.source_system_name = 'OPENBOX'
      WHERE 1 = 1
      GROUP BY st.source_type_key, mg.measure_group_key,
       mt.measure_type_key

      --
      -- Step 3.
      -- Claim counts
      --

      UNION

      --Insight claim counts (current)
      SELECT st.source_type_key,
             mt.measure_group_key,
             mt.measure_type_key,
             COUNT(*) AS item_value
      FROM insight.mapping.claims ct
      JOIN insight.dbo.sources src
      ON ct.source_key = src.source_key
      JOIN etl.audit.measure_group mg
      ON mg.measure_group_name = 'Claim'
      JOIN etl.audit.measure_type mt
      ON mg.measure_group_key = mt.measure_group_key
      JOIN etl.audit.source_type st
      ON st.source_type_name = 'Insight Current'
      AND st.source_system_name = src.source_name
      WHERE 1 = 1
      AND mt.measure_type_name = 'Count'
      AND ct.end_datetime IS NULL  -- only current records
      GROUP BY st.source_type_key, mt.measure_group_key, mt.measure_type_key

      UNION

      --AW_SRC claim counts (current)
      SELECT st.source_type_key,
             mt.measure_group_key,
             mt.measure_type_key,
             COUNT(*) AS item_value
      FROM AW_SRC.openbox_insight.Claim ct
      JOIN etl.audit.measure_group mg
      ON mg.measure_group_name = 'Claim'
      JOIN etl.audit.measure_type mt
      ON mg.measure_group_key = mt.measure_group_key
      JOIN etl.audit.source_type st
      ON st.source_type_name = 'Src Current'
      AND st.source_system_name = 'OPENBOX'
      WHERE 1 = 1
      AND mt.measure_type_name = 'Count'
      GROUP BY st.source_type_key, mt.measure_group_key, mt.measure_type_key

      --
      -- Step 4.
      -- Policy transaction amounts (Insight)
      --

      UNION
      
      --Insight policy transaction amounts (current)
      SELECT st.source_type_key, mg.measure_group_key,
       mt.measure_type_key,
              SUM(t.transaction_amount / t.exchange_rate) AS transaction_amount
      FROM    insight.mapping.openbox_underwriting_transactions t
              INNER JOIN insight.mapping.policies p ON p.policy_mapping_key = t.policy_mapping_key
              INNER JOIN insight.mapping.transaction_types tt ON tt.transaction_type_mapping_key = t.transaction_type_mapping_key
      JOIN insight.dbo.sources src
      ON t.source_key = src.source_key
      JOIN etl.audit.measure_group mg
      ON mg.measure_group_name = 'Policy'
      JOIN etl.audit.measure_type mt
      ON mg.measure_group_key = mt.measure_group_key
      AND mt.measure_type_name = 'Transaction Amount - ' + tt.transaction_type_name
      JOIN etl.audit.source_type st
      ON st.source_type_name = 'Insight Current'
      AND st.source_system_name = src.source_name
      WHERE   1 = 1
              AND t.start_datetime < GETDATE()  -- startdate is in the past
              AND ISNULL(t.end_datetime, '9999-12-31') > GETDATE()  -- enddate is in the future
              AND p.policy_status_mapping_key IN ( 8, 9, 10, 11, 12 )
              AND is_original = 1      
      GROUP BY st.source_type_key, mg.measure_group_key
      , mt.measure_type_key

      UNION

      --Insight policy transaction amounts (historic - ITD)
      SELECT st.source_type_key, mg.measure_group_key, mt.measure_type_key,
              SUM(t.transaction_amount / t.exchange_rate) AS item_value
      FROM    insight.mapping.openbox_underwriting_transactions t
              INNER JOIN insight.mapping.policies p
               ON p.policy_mapping_key = t.policy_mapping_key
              INNER JOIN insight.mapping.transaction_types tt
               ON tt.transaction_type_mapping_key = t.transaction_type_mapping_key
      JOIN etl.audit.measure_group mg
      ON mg.measure_group_name = 'Policy'
      JOIN etl.audit.measure_type mt
      ON mg.measure_group_key = mt.measure_group_key
      AND mt.measure_type_name = 'Transaction Amount - ' + tt.transaction_type_name
      JOIN etl.audit.source_type st
      ON st.source_type_name = 'Insight Historic'
      AND st.source_system_name = 'OPENBOX'
      WHERE   1 = 1
              AND t.start_datetime < GETDATE()  -- startdate is in the past
              AND p.policy_status_mapping_key IN ( 8, 9, 10, 11, 12 )
      GROUP BY st.source_type_key, mg.measure_group_key,
       mt.measure_type_key

      --
      -- Step 4.
      -- Policy transaction amounts (source)
      --
      
      UNION

      --Source policy transaction amounts (current)
      SELECT st.source_type_key, mg.measure_group_key, mt.measure_type_key AS measure_type_key,
       SUM(COALESCE(NULLIF(dVersionGrossPremiumShareS / dLiabilityPremiumROE, 0), NULLIF(dVersionGrossPremiumShareT / dLiabilityPremiumROE, 0), NULLIF(dVersionGrossPremiumShareW / dLiabilityPremiumROE, 0), 0)) AS item_value
      FROM AW_SRC.openbox_insight.PolicyLiability t
      JOIN (SELECT DISTINCT external_key FROM #InsightCurrent WHERE deduction_external_key = 0  -- we want premium only
      ) ic
      ON t.lPolicyLiabilityKey = ic.external_key
      JOIN etl.audit.measure_group mg
      ON mg.measure_group_name = 'Policy'
      JOIN etl.audit.measure_type mt
      ON mg.measure_group_key = mt.measure_group_key
      AND mt.measure_type_name = 'Transaction Amount - PREMIUM'
      JOIN etl.audit.source_type st
      ON st.source_type_name = 'Src Current'
      AND st.source_system_name = 'OPENBOX'
      WHERE 1 = 1
      GROUP BY st.source_type_key, mg.measure_group_key, mt.measure_type_key

      UNION

      --Source policy transaction amounts (historic - ITD)
      SELECT st.source_type_key, mg.measure_group_key, mt.measure_type_key AS measure_type_key,
       SUM(SignedMultiplier * transAmount) AS item_value
      FROM
      (
      SELECT tt_1.transaction_type_name,
       CASE ISNULL(t.bAddition, -1) WHEN -1 THEN 1 ELSE -1 END AS SignedMultiplier,
      -- (COALESCE(NULLIF(t.dDeductionAmountS, 0), NULLIF(t.dDeductionAmountW, 0), 0) / t.dPolicyInterestDeductionROE) AS transAmount
         ((CASE WHEN ps.dActualSignedLinePC IS NULL THEN t.dDeductionAmountW ELSE t.dDeductionAmountS END) / t.dPolicyInterestDeductionROE) AS transAmount
      FROM AW_SRC.openbox_insight.PolicyLiabilityDeduction t
      JOIN (SELECT DISTINCT deduction_external_key FROM #InsightCurrent)ic
      ON t.lPolicyLiabilityDeductionKey = ic.deduction_external_key
      JOIN AW_SRC.openbox_insight.PolicySection ps
      ON t.lPolicySectionKey = ps.lPolicySectionKey
      JOIN AW_SRC.openbox_insight.Policy p
      ON t.lPolicyKey = p.lPolicyKey
      AND ps.lPolicyActivityKey = p.lActivePolicyActivityKey
      JOIN INSIGHT.mapping.transaction_types tt_1 ON tt_1.external_key = t.lTypeOfDeductionKey
      AND tt_1.external_group = 'deductions'
      AND t.lTypeOfDeductionKey IS NOT NULL
      AND tt_1.source_key = 1  -- openbox
      WHERE 1 = 1
      )l
      JOIN etl.audit.measure_group mg
      ON mg.measure_group_name = 'Policy'
      JOIN etl.audit.measure_type mt
      ON mg.measure_group_key = mt.measure_group_key
      AND mt.measure_type_name = 'Transaction Amount - ' + l.transaction_type_name
      JOIN etl.audit.source_type st
      ON st.source_type_name = 'Src Current'
      AND st.source_system_name = 'OPENBOX'
      WHERE 1 = 1
      GROUP BY st.source_type_key, mg.measure_group_key, mt.measure_type_key

      --SELECT * FROM #audit_results

      --need to allow for dollars or counts ?
      --what level of tolerance should we build in - .5% ?

      INSERT INTO [ETL].[audit].[audit_results]
      ([audit_datetime],[measure_group_name],[measure_type_name],[source_system_name],[insight_current]
      ,[insight_historic],[diff_between_insight_current_and_insight_historic],[known_variance]
      ,[actual_diff_between_insight_current_and_insight_historic],[audit_current_historic_passed],[insight_current_again]
      ,[src_current],[diff_between_insight_current_and_src_current],[audit_current_src_passed])
      SELECT @Runtime AS [audit_datetime], measure_group_name, measure_type_name, source_system_name, [Insight Current] AS InsightCurrent
      , [Insight Historic] AS InsightHistoric
      , DiffBetweenInsightCurrentAndInsightHistoric
      , known_variance
      , ActualDiffBetweenInsightCurrentAndInsightHistoric
      , CASE WHEN ABS(ActualDiffBetweenInsightCurrentAndInsightHistoric) > ABS((([Insight Current] / 100) * @diffTolerance)) THEN 0 ELSE 1 END AS AuditCurrentHistoricPassed
      , [Insight CurrentAgain] AS InsightCurrentAgain
      , [Src Current] AS SrcCurrent
      , DiffBetweenInsightCurrentAndSrcCurrent
      , CASE WHEN ABS(DiffBetweenInsightCurrentAndSrcCurrent) > ABS((([Insight CurrentAgain] / 100) * @diffTolerance)) THEN 0 ELSE 1 END AS AuditCurrentSrcPassed
      FROM (
        SELECT measure_group_name, measure_type_name, source_system_name, SUM([Insight Current]) AS [Insight Current]
              , SUM([Insight Historic]) AS [Insight Historic]
              , (SUM([Insight Historic]) - SUM([Insight Current])) AS DiffBetweenInsightCurrentAndInsightHistoric
              , SUM(known_variance) AS known_variance
              , (SUM([Insight Historic]) - SUM([Insight Current])) - SUM(known_variance) AS ActualDiffBetweenInsightCurrentAndInsightHistoric
              , SUM([Insight Current]) AS [Insight CurrentAgain]
              , SUM([Src Current]) AS [Src Current]
              , (SUM([Insight Current]) - SUM([Src Current])) AS DiffBetweenInsightCurrentAndSrcCurrent
        FROM (
          SELECT css.measure_type_name, css.measure_group_name, css.source_type_name, css.source_system_name, ar.item_value, kv.known_variance
          FROM audit.comparable_source_system css
          JOIN #audit_results ar
          ON css.measure_type_key = ar.measure_type_key
          AND css.measure_group_key = ar.measure_group_key
          AND css.source_type_key = ar.source_type_key
          --known_variance
          LEFT JOIN audit.Known_Variance kv
          ON ar.source_type_key = kv.source_type_key
          AND ar.measure_group_key = kv.measure_group_key
          AND ar.measure_type_key = kv.measure_type_key
          AND GETDATE() BETWEEN kv.start_datetime AND kv.end_datetime
        ) AS SourceTable
        PIVOT (
          SUM(item_value) FOR source_type_name IN ([Src Current], [Insight Current], [Insight Historic])
        ) AS PivotTable
        GROUP BY measure_group_name, measure_type_name, source_system_name
      )l

/*

--Our new table will support reporting and checking

SELECT source_system_name
, MIN(audit_current_historic_passed) AS AuditCurrentToHistoricComparePassed
, MIN(audit_current_src_passed) AS AuditCurrentToSrcComparePassed
FROM [ETL].[audit].[audit_results]
GROUP BY source_system_name
*/


      
    /*Gather info for etl_controller*/
    	
    SELECT  @v_rows_processed = COUNT(*) FROM #audit_results
        --SELECT  @v_rows_processed = COUNT(*)
        --FROM    INSIGHT.dbo.underwriting_activity_daily (NOLOCK)
        --WHERE   insert_datetime >= @v_process_start_datetime
        --        OR modify_datetime >= @v_process_start_datetime

    SET @v_last_processed_event_id = SCOPE_IDENTITY()
    SET @v_process_end_datetime = CURRENT_TIMESTAMP
    SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
                                        

/*Update etl_controller:*/
           
    EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
        @pn_rows_processed = @v_rows_processed,
        @pdt_data_datetime = @v_data_datetime,
        @pdt_process_start_datetime = @v_process_start_datetime,
        @pdt_process_end_datetime = @v_process_end_datetime,
        @pn_error_number = @v_error, @ps_comment = NULL,
        @pn_max_processed_event_id = @v_max_event_id,
        @ps_parameter = @ps_source_name										
			

      COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH

        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading dbo.underwriting_activity_daily between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR)
            + ' and ' + CAST(@v_max_event_id AS VARCHAR) + '.'

/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id,
            @ps_parameter = @ps_source_name	
    
/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name,
            @user_message = @v_user_message, @status = 0,
            @remedy = 'Contact EDW team'

/* Log failed batch group to [ETL].[dbo].[etl_group_batches] */
        EXEC [ETL].[dbo].[etl_batch_close] @ps_process_name = @v_process_name,
            @ps_group_name = NULL, 
	    @ps_batch_group_name = NULL, 
	    @ps_parameter = @ps_source_name
	
/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE();
        SET @v_error_severity = ERROR_SEVERITY();
        SET @v_error_state = ERROR_STATE();

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH

  END
END
