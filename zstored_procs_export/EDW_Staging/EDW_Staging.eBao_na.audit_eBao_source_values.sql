-- Database: EDW_Staging
-- Schema: eBao_na
-- Procedure: audit_eBao_source_values




CREATE PROCEDURE [eBao_na].[audit_eBao_source_values]
AS /*****************************************************************************
	**		Name:	eBao_na.audit_eBao_source_values
	**		Desc:	Writes only the ebao source system values to edw_staging.dbo.audit_results.
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
    **	    08/22/2024  Sonal Pathak  		Initial development. 
	******************************************************************************/

   
    SET NOCOUNT ON;

    DECLARE 
		@vs_process_name	VARCHAR(100) ,
        @vn_max_event_id	BIGINT ,
        @vdt_process_start_datetime	DATETIME = GETDATE() ,
        @vdt_process_end_datetime	DATETIME ,
        @vn_rows_processed	BIGINT ,
        @vs_user_message	VARCHAR(8000) ,
        @vs_user_message2	VARCHAR(8000) ,
        @vn_error			INT ,
        @vn_error_severity	INT ,
        @vn_error_state		INT ,
        @vs_object_name		VARCHAR(50); 
		
    DECLARE @GrossPaidClaim	MONEY = 0;
    DECLARE @GrossReserve	MONEY = 0;
    DECLARE @CededPaidClaim	MONEY = 0;
    DECLARE @CededReserve	MONEY = 0;

    --GET the name of this proc
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
	  
    IF EXISTS ( SELECT * FROM tempdb.dbo.sysobjects WHERE id = OBJECT_ID('tempdb.dbo.#MeasureResults') )
    DROP TABLE #MeasureResults;

    CREATE TABLE #MeasureResults
        (
		  measure_key		INT NOT NULL ,
          measure_name		NVARCHAR(100) NOT NULL ,
          known_variance	MONEY NULL ,
          edw_value			MONEY NULL ,
          src_value			MONEY NULL ,
          diff_between_edw_and_src	MONEY NULL
        );
    
    BEGIN TRY
		--Set the error message to describe the next step
		SET @vs_user_message = 'Error getting measure details.';

		--Look up the measure key. Try to ensure we only get one record even if there is more than one marked active (an error in the table)
		--test this for duplicate measures		
		INSERT INTO #MeasureResults
		SELECT DISTINCT
				measure_key		= am.measure_key,
				measure_name	= am.measure_name,
				known_variance	= ISNULL(akv.known_variance, 0),
				edw_value		= 0,
				src_value		= 0 ,
				diff_between_edw_and_src = 0
		FROM    dbo.audit_measure	AS am
				LEFT JOIN dbo.audit_known_variance	AS akv	ON am.measure_key = akv.measure_key
															AND GETDATE() BETWEEN akv.start_datetime AND akv.end_datetime
															AND akv.is_active = 1
		WHERE   GETDATE() BETWEEN am.start_datetime AND am.end_datetime
				AND am.is_active = 1
				AND am.measure_name IN ('eBao NA Gross Loss ALAE Paid',
										'eBao NA Gross Loss ALAE Reserves',
										'eBao NA Ceded Loss Paid',
										'eBao NA Ceded Loss Reserves'
										);									
    
		--Set the error message to describe the next step
		SET @vs_user_message = 'Error calculating audit values.';
    

		/* ************Claims*********** */					

		   ;WITH payments AS 
				(
					SELECT
					    SETTLE.region_source,
   						SETTLE.CASE_ID ,
						SETTLE_ITEM.ITEM_ID,
						SUM( SETTLE_ITEM.SETTLE_AMOUNT+ISNULL(SETTLE_ITEM.gst_payable,0)+ISNULL(SETTLE_ITEM.gst_recoverable,0)) AS PAYMENT_AMOUNT,
						SUM(SETTLE_ITEM.LOCAL_SETTLE_AMOUNT + ISNULL(SETTLE_ITEM.gst_payable * SETTLE_ITEM.local_exchange_rate,0)
													+ISNULL(SETTLE_ITEM.gst_recoverable * SETTLE_ITEM.local_exchange_rate,0)) AS  PAYMENT_AMOUNT_USD					
					FROM 
					AW_SRC.eBao_na.claim_T_CLM_SETTLE AS SETTLE
					LEFT JOIN AW_SRC.eBao_na.claim_T_CLM_SETTLE_PAYEE AS SETTLE_PAYEE
					ON SETTLE_PAYEE.SETTLE_ID = SETTLE.SETTLE_ID
					AND SETTLE_PAYEE.region_source = SETTLE.region_source
					LEFT JOIN AW_SRC.eBao_na.claim_T_CLM_SETTLE_ITEM AS SETTLE_ITEM
					ON SETTLE_ITEM.SETTLE_PAYEE_ID = SETTLE_PAYEE.SETTLE_PAYEE_ID	
					AND SETTLE_ITEM.region_source = SETTLE_PAYEE.region_source
					WHERE  
					SETTLE.SETTLEMENT_NO IS NOT NULL
					AND SETTLE_ITEM.payment_type  IS NOT NULL
					GROUP BY 	SETTLE.region_source,SETTLE.CASE_ID ,SETTLE_ITEM.ITEM_ID
				),
				reserves AS
				(

						SELECT
						    RESERVE.region_source,
							RESERVE.ITEM_ID,
							SUM(RESERVE_HISTORY.OUTSTANDING_CHANGED) AS MVMT_AMT
						FROM
						AW_SRC.eBao_na.claim_T_CLM_RESERVE AS RESERVE
						LEFT JOIN AW_SRC.eBao_na.claim_T_CLM_RESERVE_TYPE AS RESERVE_TYPE
						ON RESERVE_TYPE.RESERVE_TYPE_CODE = RESERVE.RESERVE_TYPE
						AND RESERVE_TYPE.region_source = RESERVE.region_source
						LEFT JOIN AW_SRC.eBao_na.claim_T_CLM_RESERVE_HIS AS RESERVE_HISTORY
						ON RESERVE_HISTORY.ITEM_ID = RESERVE.ITEM_ID
						AND RESERVE_HISTORY.RESERVE_TYPE = RESERVE.RESERVE_TYPE
						AND RESERVE_HISTORY.region_source = RESERVE.region_source
						WHERE  RESERVE_HISTORY.outstanding_changed <> 0.00
						GROUP BY RESERVE.region_source,RESERVE.ITEM_ID

				)
 		   SELECT  
						@GrossPaidClaim =ROUND(SUM(ISNULL(payments.PAYMENT_AMOUNT,0)),2),
						@GrossReserve = ROUND(SUM(ISNULL(reserves.MVMT_AMT,0)),2),
						@CededPaidClaim = ROUND(0.00,2),
						@CededReserve = ROUND(0.00,2)
			FROM AW_SRC.eBao_na.claim_T_CLM_CASE CLAIM
			LEFT JOIN AW_SRC.eBao_na.claim_T_CLM_OBJECT SUBCLAIM
			ON SUBCLAIM.CASE_ID = CLAIM.CASE_ID   
			AND SUBCLAIM.region_source = CLAIM.region_source
			LEFT JOIN AW_SRC.eBao_na.claim_T_CLM_ITEM ITEM	
			ON  SUBCLAIM.OBJECT_ID = ITEM.OBJECT_ID 
			AND SUBCLAIM.region_source = ITEM.region_source
			LEFT JOIN AW_SRC.eBao_na.claim_t_clm_policy AS POLICY
				ON POLICY.case_id = CLAIM.case_id
				AND policy.region_source = CLAIM.region_source
			LEFT JOIN payments ON payments.case_id = CLAIM.case_id AND payments.item_id = ITEM.item_id AND payments.region_source = ITEM.region_source
			LEFT JOIN reserves ON reserves.ITEM_ID = ITEM.ITEM_ID AND reserves.region_source = ITEM.region_source
			WHERE CAST(claim.product_code as VARCHAR(20)) <> '2020401' --EXCLUDE PRODUCT_TYPE_CODE <> 'GNRC'	  AND PRODUCT.PRODUCT_DESC <> 'GENERIC PRODUCT'
			AND UPPER(SUBCLAIM.STATUS_CODE) NOT IN ('FNOL','REJECT','REJECTED')
			AND SUBCLAIM.STATUS_CODE IS NOT NULL
			AND POLICY.aw_policy_id IS NOT NULL
      ;

		-- Write the values stored in variables to our temporary table in preparation to write to the audit results table
    	UPDATE  #MeasureResults	SET src_value = @GrossPaidClaim	WHERE measure_name = 'eBao NA Gross Loss ALAE Paid';
        UPDATE  #MeasureResults	SET	src_value = @GrossReserve	WHERE measure_name = 'eBao NA Gross Loss ALAE Reserves';
	    UPDATE  #MeasureResults SET src_value = @CededPaidClaim	WHERE measure_name = 'eBao NA Ceded Loss Paid';
        UPDATE  #MeasureResults SET src_value = @CededReserve	WHERE measure_name = 'eBao NA Ceded Loss Reserves';

	--Write to the audit results table inside a transaction to ensure the existing audit values are marked as old and the new values inserted as part of the same task.
	BEGIN TRANSACTION; 
		--Set the error message to describe the next step
		SET @vs_user_message = 'Error inserting audit values in EDW_Staging.dbo.audit_result.';
		
		--Mark any old results for these measures as expired
        UPDATE ar
           SET ar.is_current = 0
          FROM dbo.audit_result	AS ar
		  JOIN #MeasureResults	AS mr	ON ar.measure_key = mr.measure_key
         WHERE ar.is_current = 1;

        INSERT INTO dbo.audit_result
        (
            measure_key,
            audit_datetime,
            edw_value,
            src_value,
            known_variance,
            diff_between_edw_and_src,
            is_current
        )
        SELECT DISTINCT
            measure_key,
            @vdt_process_start_datetime AS audit_datetime,
            edw_value,
            src_value,
            known_variance,
            diff_between_edw_and_src,
            1 AS is_current
        FROM #MeasureResults;
		
		/*Gather info for etl_controller*/
        SET @vn_rows_processed			= ROWCOUNT_BIG();
        SET @vdt_process_end_datetime	= CURRENT_TIMESTAMP;

		/*Update etl_controller:*/                   
        EXEC ETL.dbo.update_etl_controller 
			@ps_process_name			= @vs_process_name,
            @pn_rows_processed			= @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime			= @vdt_process_start_datetime,
            @pdt_process_end_datetime	= @vdt_process_end_datetime,
            @pn_error_number			= @vn_error, 
			@ps_comment					= @vs_user_message2,
            @pn_max_processed_event_id	= @vn_max_event_id;

        COMMIT TRANSACTION;
    END TRY

    BEGIN CATCH        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

		/*Update etl_controller:*/
        EXEC ETL.dbo.update_etl_controller 
			@ps_process_name			= @vs_process_name,
            @pn_rows_processed			= @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime			= @vdt_process_start_datetime,
            @pdt_process_end_datetime	= @vdt_process_end_datetime,
            @pn_error_number			= @vn_error, 
			@ps_comment					= @vs_user_message,
            @pn_max_processed_event_id	= @vn_max_event_id;
            
		/*Log error in error_log table */
        EXEC ETL.dbo.insert_error_log 
			@process_name	= @vs_process_name,
            @object_name	= @vs_object_name, 
			@user_message	= @vs_user_message,
            @status			= 0, 
			@remedy			= 'Contact EDW team';

		/*Raise error to SQL Agent*/
        SET @vs_user_message	= ERROR_MESSAGE();
        SET @vn_error_severity	= ERROR_SEVERITY();
        SET @vn_error_state		= ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );
    END CATCH;
