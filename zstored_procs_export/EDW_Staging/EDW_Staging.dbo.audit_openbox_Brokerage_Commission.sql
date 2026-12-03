-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_openbox_Brokerage_Commission


/*
SELECT * FROM EDW_Staging.dbo.audit_result
WHERE is_current = 1
AND measure_key IN (17, 27)

SELECT * FROM EDW_Staging.dbo.audit_measure
WHERE is_active = 1
AND is_premium = 1
ORDER BY measure_order


*/
--exec edw_staging.dbo.[audit_openbox_Brokerage_Commission]

CREATE PROCEDURE [dbo].[audit_openbox_Brokerage_Commission]
AS 

	/*****************************************************************************
	**		Name:	dbo.[audit_openbox_Brokerage_Commission]
	**		Desc:	generates daily audit report
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  07/09/2020  Pavan Modem    the daily audit process for OB Brokerage 
  **                                   and Commission 
  **	  02/09/2022  Tom Pickrell   remove abs functions from the code - they were skewing the numbers
	******************************************************************************/

--    SET NOCOUNT ON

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
		DECLARE @EDW_Openbox_Brokerage MONEY = 0
		DECLARE @SRC_Lloyds_DB_Openbox_Brokerage MONEY = 0

		DECLARE @EDW_Openbox_Commission MONEY = 0
		DECLARE @SRC_Lloyds_DB_Openbox_Commission MONEY = 0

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

	IF EXISTS (SELECT *  
    FROM   TEMPDB.DBO.SYSOBJECTS  
    WHERE  ID = OBJECT_ID('tempdb.dbo.#Diffs'))  

     DROP TABLE #diffs  ;

  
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
    AND am.measure_name IN ('OpenBox Brokerage', 'Openbox Commission')

	    -- Set the error message to describe the next step
    SET @vs_user_message = 'Error calculating audit values.';
    
	  --
	  --  Audit values
	  --

	WITH ob AS (

              SELECT	'openbox' AS source_system ,
						ob_deductions.policy_number ,
                        ob_deductions.status_name ,
                        SUM(ob_deductions.amount_orig) AS amount_orig ,
                        SUM(ob_deductions.amount_usd) AS amount_usd ,
                        ob_deductions.amount_type 
              FROM (
              SELECT  p.sPolicyReference policy_number,
                           ESM.sEntityStateMember AS status_name ,
						   CASE
								WHEN p.sPolicyReference = 'P06837L14A' THEN pld.dDeductionAmountW  
								WHEN PS.dActualSignedLinePC IS NOT NULL THEN pld.dDeductionAmountS 
								WHEN PS.dActualSignedLinePC IS NULL THEN pld.dDeductionAmountW 
							END * case when pld.bAddition = -1 then -1 else 1 end amount_orig,
						   CASE
								WHEN p.sPolicyReference = 'P06837L14A' THEN pld.dDeductionAmountW / pld.dPolicyInterestDeductionROE
								WHEN PS.dActualSignedLinePC IS NOT NULL THEN pld.dDeductionAmountS / pld.dPolicyInterestDeductionROE
								WHEN PS.dActualSignedLinePC IS NULL THEN pld.dDeductionAmountW / pld.dPolicyInterestDeductionROE
							END * case when pld.bAddition = -1 then -1 else 1 end AS amount_usd,                           
                           CASE 
								  WHEN tod.ltypeofdeductionkey IN (12,15,16,17,22,23,28) THEN 'commission'
                                  WHEN tod.ltypeofdeductionkey IN (7,8,10,14,19,26,37) THEN 'brokerage'
								  WHEN tod.ltypeofdeductionkey IN (1,11,21,35) THEN 'tax'
								  ELSE CAST(tod.ltypeofdeductionkey AS VARCHAR(30))
                           END AS amount_type ,
						   tod.ltypeofdeductionkey
              FROM    SRC_LLOYDS_DB.dbo.Policy p
                     INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection ps ON ps.lPolicyKey = p.lPolicyKey
                     INNER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity pa ON p.lActivePolicyActivityKey = pa.lPolicyActivityKey
                     INNER JOIN SRC_LLOYDS_DB.dbo.PolicyLiabilityDeduction pld ON p.lPolicyKey = pld.lPolicyKey
                                                                                         AND ps.lPolicySectionKey = pld.lPolicySectionKey
                                                                                         AND pa.lPolicyActivityKey = pld.lPolicyActivityKey
                     INNER JOIN Insight.mapping.policies ip ON p.lPolicyKey = ip.external_key
                                                                                         AND ip.end_day_key IS NULL
                                                                                         AND ip.source_key = 1
                     INNER JOIN Insight.dbo.business_types bt ON bt.business_type_key = ip.business_type_key
                     INNER JOIN SRC_LLOYDS_DB.dbo.TypeOfDeduction tod ON tod.ltypeofdeductionkey = pld.ltypeofdeductionkey    
                     LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS ON EIS.lInstanceKey = ps.lPolicySectionKey
                     LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON ESM.lEntityStateMemberKey = EIS.lEntityStateMemberKey                                                                     
              WHERE   1 = 1
                          AND EIS.lEntityKey = 614
                           AND bt.business_type_name = 'direct'
                           AND ESM.sEntityStateMember NOT IN ( 'Submission Data Entry','Declined', 'Quoted', 'Void', 'NTU' )
                           --AND tod.ltypeofdeductionkey IN (16,15,19,35)
						   --AND p.sPolicyReference IN ('P15474D17A','P22649A18A','P19067F18A','P15472G17A','P15473S17A','P19068Q18A','P02490C15A','P07859Z15A','P09902C15A','P10206Z15A','P19066X18A','P24883X19A')
              ) AS ob_deductions
              GROUP BY ob_deductions.policy_number ,
                        ob_deductions.amount_type ,
                        ob_deductions.status_name
						)

, edw AS (
	SELECT  'edw' as source_system
		   , mpd.PLCY_NBR AS policy_number,
			CASE WHEN pst.BE_NAME IN ( 'NTU' ) THEN 0
				 ELSE SUM(rs.PREMIUMUSD)
			END AS premium_usd ,
			SUM(rs.COMMISSIONUSD) AS commission_usd ,
			SUM(rs.BROKERAGEUSD) AS brokerage_usd ,
			SUM(rs.DIRECT_TAX_USD) AS tax_usd
	FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
			JOIN EDW_PREPROD..MAP_POLICY_DIRECT mpd ON mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
			LEFT JOIN EDW_PREPROD..ATT_PLCY_STAT pst ON pst.PLCY_STAT_CD = mpd.PLCY_STAT_CD
	WHERE   rs.source_key = 1 and rs.CEDED_MSTR_PLCY_OID = '9033237' -- means no ceded policy associated - direct only.   
			--AND mpd.PLCY_NBR IN ('P15474D17A','P22649A18A','P19067F18A','P15472G17A','P15473S17A','P19068Q18A','P02490C15A','P07859Z15A','P09902C15A','P10206Z15A','P19066X18A','P24883X19A')
	GROUP BY mpd.PLCY_NBR ,
			pst.BE_NAME
)

SELECT openbox.policy_number
	, openbox.commission_usd AS commission_usd_openbox
	, edw.commission_usd AS commission_usd_edw
	, openbox.commission_usd + edw.commission_usd AS ob_edw_commission_diff 
	, openbox.brokerage_usd AS brokerage_usd_openbox
	, edw.brokerage_usd AS brokerage_usd_edw
	, openbox.brokerage_usd + edw.brokerage_usd AS ob_edw_brokerage_diff 
	, openbox.tax_usd AS tax_usd_openbox
	, edw.tax_usd AS tax_usd_edw
	, openbox.tax_usd + edw.tax_usd AS ob_edw_tax_diff 

	into #Diffs
FROM 

(
SELECT source_system
	   , policy_number
       , premium AS premium_usd
       , COALESCE(commission,0)  AS commission_usd
       , COALESCE(brokerage,0)  AS brokerage_usd
	   , COALESCE(tax, 0)  AS tax_usd
FROM (
SELECT ob.source_system ,
	   ob.policy_number ,
       ob.status_name ,
       ob.amount_usd ,
       ob.amount_type
FROM ob) p 
PIVOT (SUM(amount_usd) 
FOR amount_type IN ([premium],[commission],[brokerage],[tax])
) AS pvt ) as openbox
LEFT OUTER JOIN edw on openbox.policy_number = edw.policy_number collate database_default;
  	
  
select @EDW_Openbox_Brokerage = Sum(brokerage_usd_edw),
@SRC_Lloyds_DB_Openbox_Brokerage = sum(brokerage_usd_openbox)*-1,
@EDW_Openbox_Commission = sum(commission_usd_edw),
@SRC_Lloyds_DB_Openbox_Commission = sum(commission_usd_openbox)*-1

From #Diffs

	
    DECLARE @YesterdayMidnight DATETIME
          , @MostRecentAuditKey INT
          
    SELECT @YesterdayMidnight = DATEADD(ss, -1, (CAST(dbo.getFormattedDateNoTime(GETDATE()) AS DATETIME)))
    
    --Now get the audit result we want closest (earlier) to that time
	/*
    SELECT @MostRecentAuditKey = MAX(ar.audit_key)
    FROM dbo.audit_result ar
    JOIN #MeasureResults mr
    ON ar.measure_key = mr.measure_key
    WHERE mr.measure_name = 'Openbox Premium'
    AND ar.audit_datetime <= @YesterdayMidnight
       
  	SELECT @EDW_OpenboxYesterdayPremium = edw_value
    FROM dbo.audit_result
    WHERE audit_key = @MostRecentAuditKey
*/
		-- Write the values stored in variables to our temporary table in preparation to write to the audit results table
    UPDATE #MeasureResults
    SET edw_value = @EDW_Openbox_Brokerage
      , src_value = @SRC_Lloyds_DB_Openbox_Brokerage
    WHERE measure_name = 'OpenBox Brokerage'
    
		-- Write the values stored in variables to our temporary table in preparation to write to the audit results table
    UPDATE #MeasureResults
    SET edw_value = @EDW_Openbox_Commission
      , src_value = @SRC_Lloyds_DB_Openbox_Commission
    WHERE measure_name = 'Openbox Commission'
      
    -- Calculate the difference between the sources
    UPDATE #MeasureResults
    SET diff_between_edw_and_src = ((edw_value - src_value) - known_variance)

    select * from #MeasureResults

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

