-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_openbox_gross_loss



/*
  SELECT am.measure_name, ISNULL(ar.edw_value, 0) AS edw_value, ISNULL(ar.src_value, 0) AS src_value
  , ISNULL(ar.known_variance, 0) AS known_variance, ISNULL(ar.diff_between_edw_and_src, 0) AS diff_between_edw_and_src
  FROM dbo.audit_measure am
  LEFT JOIN dbo.audit_result ar
  ON am.measure_key = ar.measure_key
  AND ar.is_current = 1
  WHERE am.is_active = 1
  AND GetDate() BETWEEN start_datetime AND end_datetime

*/

--exec edw_staging.dbo.audit_openbox_gross_loss

CREATE PROCEDURE [dbo].[audit_openbox_gross_loss]
AS

	/*****************************************************************************
	**		Name:	dbo.audit_openbox_gross_loss
	**		Desc:	Writes the edw and openbox gross loss values to
	**          edw_staging.dbo.audit_results.
	**          Called by edw_staging.dbo.spAuditReport.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  06/25/2015  Robert Mc Gonigle  Initial creation.
  **                                   Claim query code sourced from
  **                                   SRC_LLOYDS_DB.SSIS.usp_LLYDS_Audit_SRC_EDW_Compare.
	**                                   AccuRev #1513. INC0214985, CCB #5240.
  **	  07/13/2015  Robert Mc Gonigle  Corrected measure calculation.
  **	  11/09/2021  Robert Mc Gonigle  Include expenses when calculating edw claims paid assumed.
  **	  5/15/2022   Pavan Modem         filtered LF transactoins out SD-120339
  **	  7/11/2022   Tom Pickrell        update source value query to not filter out by sEntitySTateMember value, causing false audit variance
  **	  9/05/2023   Tom Pickrell        remove claimovementkey 125124 from exclusion list
  **		09/16/2023	CDA				add isnull for sFILCode4 -  isnull(TFIL4.sFILCode4,'*')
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
	  DECLARE @vnEDWClaimReserveDirect MONEY = 0
		DECLARE @vnEDWClaimPaymentDirect MONEY = 0
		DECLARE @vnEDWClaimReserveAssumed MONEY = 0
		DECLARE @vnEDWClaimPaymentAssumed MONEY = 0
		DECLARE @vnSCRClaimReserveDirectAssumed MONEY = 0
		DECLARE @vnSCRClaimPaymentDirectAssumed MONEY = 0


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
    --test this for duplicate measures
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
    AND am.measure_name IN ('Openbox Gross Loss ALAE Paid', 'Openbox Gross Loss ALAE Reserves')

	  -- Set the error message to describe the next step
    SET @vs_user_message = 'Error calculating audit values.'

	  --
	  --  Audit values
	  --

		-- Gross loss and alae paid
		--EDW
    -- summary for reserve + payment by direct or assumed
    select
     @vnEDWClaimReserveDirect = isnull(SUM(CLM_RES_ORIG),0)-- represent field from ClaimMovement.dTotalReserveMovementSettShare
    ,@vnEDWClaimPaymentDirect = isnull(SUM(CLM_PD_ORIG),0) -- represent field from ClaimMovement.dPaidThisTimeSettShare
    FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM c
    WHERE CLM_SECT_OID LIKE 'L%'

    SELECT  @vnEDWClaimReserveAssumed = ISNULL(SUM(CHNG_R_1
                                                   + CHNG_AC_R_1
                                                   + CHNG_RES_F_1), 0)-- represent field FROM ClaimMovement.dTotalReserveMovementSettShare
            ,
            @vnEDWClaimPaymentAssumed = ISNULL(SUM(IDMNT_A_1
                                                 + EXPNS_A_1), 0)-- represent field FROM ClaimMovement.dPaidThisTimeSettShare
    FROM    EDW_PREPROD.WHSUSR.RS_RI_CLAIMS
    WHERE   CLM_CD LIKE 'L%'

	--openbox
	select
      @vnSCRClaimReserveDirectAssumed = isnull(SUM(CM.dTotalReserveMovementOrigShare ),0)
    , @vnSCRClaimPaymentDirectAssumed = isnull(SUM(CM.dPaidThisTimeOrigShare ),0)
    from
    SRC_LLOYDS_DB.dbo.ClaimMovement CM
    JOIN SRC_LLOYDS_DB.dbo.ClaimSection CS ON CM.lClaimSectionKey=CS.lClaimSectionKey
    JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ON PS.lPolicySectionKey=CS.lPolicySectionKey

	/*  Added to exlcude LF transactions  */
	LEFT JOIN SRC_LLOYDS_DB.dbo.ClaimBureauLloyds CBL ON CBL.lClaimKey = CM.lClaimKey
	LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfFILCode4 TFIL4 ON TFIL4.lTypeOfFILCode4Key = CBL.lLatestTypeOfFILCode4Key

    WHERE ps.sSectionReference not like '0%'

    AND (isnull(TFIL4.sFILCode4,'*')   not like 'LF%'	 OR   CM.lClaimMovementKey in ( 45052,65500,86964, 164346, 175748,
				60208,122617,165565,182285,182286,103005,162987,175765,89704,162972,177641,136361,158241,176525))

		-- Write the values stored in variables to our temporary table in preparation to write to the audit results table
    UPDATE #MeasureResults
    SET edw_value = (@vnEDWClaimPaymentDirect + @vnEDWClaimPaymentAssumed)
      , src_value = @vnSCRClaimPaymentDirectAssumed
    WHERE measure_name = 'Openbox Gross Loss ALAE Paid'

    UPDATE #MeasureResults
    SET edw_value = (@vnEDWClaimReserveDirect + @vnEDWClaimReserveAssumed)
      , src_value = @vnSCRClaimReserveDirectAssumed
    WHERE measure_name = 'Openbox Gross Loss ALAE Reserves'

    -- Calculate the difference between the sources
    UPDATE #MeasureResults
    SET diff_between_edw_and_src = ((edw_value - src_value) - known_variance)

    -- Set the error message to describe the next step
    SET @vs_user_message = 'Error updating audit values in EDW_Staging.dbo.audit_result.'

		--Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
		-- and the new values inserted as part of the same task.
	  BEGIN TRANSACTION

    	--SELECT * FROM #MeasureResults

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

