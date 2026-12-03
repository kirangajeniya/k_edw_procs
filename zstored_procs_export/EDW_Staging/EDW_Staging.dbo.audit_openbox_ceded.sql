-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_openbox_ceded


/*
SELECT * FROM etl.dbo.etl_controller
WHERE process_name LIKE '%audit%'
and group_name='Build Audit'

SELECT * FROM EDW_Staging.dbo.audit_result
WHERE --is_current = 1
 measure_key IN (100, 101,102,103,104)

SELECT * FROM EDW_Staging.dbo.audit_measure
WHERE is_active = 1
--AND is_premium = 1
ORDER BY measure_order

--audit results
SELECT ar.audit_key, am.measure_name, ar.edw_value, ar.src_value, ar.known_variance, ar.diff_between_edw_and_src
, ar.audit_datetime
FROM EDW_Staging.dbo.audit_result ar
JOIN EDW_Staging.dbo.audit_measure am
ON ar.measure_key = am.measure_key
WHERE is_current = 1
ORDER BY am.measure_order
*/
--exec edw_staging.dbo.audit_websure

CREATE PROCEDURE [dbo].audit_openbox_ceded
AS
 /*****************************************************************************
	**		Name:	dbo.audit_openbox_ceded
	**		Desc:	Writes the openbox ceded edw to edw_staging.dbo.audit_results.
	**          Called by edw_staging.dbo.spAuditReport.
	**
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
    **	  08/30/2018		MAS				Initial development.
	**										EDW-, CCB- #5020.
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
	--EDW values     
    DECLARE @CededPremium MONEY = 0;
    DECLARE @CededCommission MONEY = 0;
    DECLARE @CededLossPaid MONEY = 0;
    DECLARE @CededLossReserves MONEY = 0; 
	DECLARE @CededTax MONEY = 0;
		
    --Procede values
	DECLARE @PCD_CededPremium MONEY = 0;
	DECLARE @PCD_CededCommission MONEY= 0;
	DECLARE @PCD_CededLossPaid MONEY = 0;
	DECLARE @PCD_CededLossReserve MONEY = 0;
	DECLARE @PCD_CededTax MONEY = 0;
	
	
	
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
    -- test this for duplicate measures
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
                        AND am.measure_name IN ( 'OpenBox Ceded Premium',
                                                 'OpenBox Ceded Commission',
												 'OpenBox Ceded Taxes',
                                                 'OpenBox Ceded Loss Paid',
                                                 'OpenBox Ceded Loss Reserves');

             UPDATE mr 
             SET audit_key = ar.audit_key, src_value = ar.src_value
             FROM #MeasureResults mr
             JOIN (
             SELECT TOP 5 ar.audit_key, ar.measure_key, ar.src_value, ar.audit_datetime FROM EDW_Staging.dbo.audit_result ar
             LEFT JOIN EDW_Staging.dbo.audit_measure am ON ar.measure_key = am.measure_key
                             WHERE   GETDATE() BETWEEN am.start_datetime
                                  AND     am.end_datetime
                        AND am.is_active = 1
                        AND am.measure_name IN ( 'OpenBox Ceded Premium',
                                                 'OpenBox Ceded Commission',
												 'OpenBox Ceded Taxes',
                                                 'OpenBox Ceded Loss Paid',
                                                 'OpenBox Ceded Loss Reserves')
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

	  --EDW
	  -- Direct Underwriting Amounts
    	SELECT
		@CededPremium=isNull(SUM(CEDEDPREMIUMUSD),0),
		@CededCommission=isNull(SUM(CEDING_COMMISSION_USD),0),
		@CededTax=SUM(CEDED_TAX_USD)
		FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS  WITH(NOLOCK)
		INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
		INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
		WHERE MP.POLICY_SOURCE = 'OPENBOX'
		AND CEDED_MSTR_PLCY_OID like 'RI%'
		
		-- End Underwriting section
		
		--Claims
    	SELECT
		@CededLossPaid=isNull(SUM(clm.CLM_PD_RI_USD),0),
		@CededLossReserves=isNull(SUM(clm.CLM_RES_RI_USD),0)
		FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM clm	WITH(NOLOCK)
		INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW map WITH(NOLOCK) ON clm.CLM_SECT_OID = map.BE_ID
		INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL WITH(NOLOCK) ON clm.DIRECT_MSTR_PLCY_OID=POL.BE_ID
		INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON clm.CEDED_MSTR_PLCY_OID=RI.BE_ID
		where POL.POLICY_SOURCE = 'OPENBOX'
			AND [CLM_TXN_HDR]  LIKE  'PROCEDE%' 
		
		 --end claims
		
		--Procede OpenBox
		--Premium
		;
		WITH CTE AS 
			(
			SELECT  cast(round(CASE CurrencyCode 
			WHEN 'USD' THEN TransactionAmount
			ELSE TransactionAmount/ForeignExchangeRate 	END, 2)   as MONEY) as TransactionAmountUSD
			FROM SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX WITH(NOLOCK) 
			where CededTransactionCode in ('WP','EPR') and InRiskOriginCode = 'OBOX'			
			)
		SELECT @PCD_CededPremium = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0)*-1 
		FROM CTE
		;
		--Commissions
		WITH CTE as (
			SELECT  cast(round(
			CASE CurrencyCode 
			WHEN 'USD' THEN TransactionAmount
			ELSE TransactionAmount/ForeignExchangeRate END, 2)   as MONEY) as TransactionAmountUSD
			FROM SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX  WITH(NOLOCK)
			where CededTransactionCode IN ('COM', 'COMTAX', 'COMIPT') and InRiskOriginCode = 'OBOX'
			)
		SELECT @PCD_CededCommission = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
		FROM CTE
					;
					
			--Procede Paid Losses 
			WITH CTE as (
				SELECT  cast(round(
				CASE CurrencyCode 
				WHEN 'USD' THEN TransactionAmount
				ELSE TransactionAmount/ForeignExchangeRate 	
				END
				* (CASE TransactionSubTypeCode WHEN 'IND' THEN  -1 WHEN 'LAE' THEN -1 ELSE 1 END )
									, 2)   as MONEY) as TransactionAmountUSD
				FROM SRC_Procede_DB.dbo.V_Procede_RI_Claim_TRX  WITH(NOLOCK)
				Where PaidReserveFlag='P' and InRiskOriginCode = 'OBOX'
						)
			SELECT @PCD_CededLossPaid = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
			FROM CTE
							;
			--Procede  Reserves
			WITH CTE as (
				SELECT  cast(round(
				CASE CurrencyCode 
				WHEN 'USD' THEN TransactionAmount
				ELSE TransactionAmount/ForeignExchangeRate 	END
					* (CASE TransactionSubTypeCode WHEN 'IND' THEN  -1 WHEN 'LAE' THEN -1 ELSE 1 END )
								, 2)   as MONEY) as TransactionAmountUSD
				FROM SRC_Procede_DB.dbo.V_Procede_RI_Claim_TRX WITH(NOLOCK)
				Where PaidReserveFlag='R' and InRiskOriginCode = 'OBOX')
			SELECT  @PCD_CededLossReserve = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
			FROM CTE
			;
				
		--Procede Taxes
					WITH CTE as 
							(SELECT  cast(round(CASE CurrencyCode 
							WHEN 'USD' THEN TransactionAmount
							ELSE TransactionAmount/ForeignExchangeRate 	END, 2)   as MONEY) as TransactionAmountUSD
							from SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX WITH(NOLOCK) where CededTransactionCode IN ('TAX', 'IPT') and InRiskOriginCode = 'OBOX')
					SELECT @PCD_CededTax = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
					FROM CTE
		
		-- Write the values stored in variables to our temporary table in preparation to write to the audit results table
        UPDATE  #MeasureResults
        SET     edw_value = @CededPremium
		,		src_value = @PCD_CededPremium
        WHERE   measure_name = 'OpenBox Ceded Premium';

        UPDATE  #MeasureResults
        SET     edw_value = @CededCommission
		,		src_value = @PCD_CededCommission
        WHERE   measure_name = 'OpenBox Ceded Commission';

        UPDATE  #MeasureResults
        SET     edw_value = @CededLossPaid
		,		src_value = @PCD_CededLossPaid
        WHERE   measure_name = 'OpenBox Ceded Loss Paid';

        UPDATE  #MeasureResults
        SET     edw_value = @CededLossReserves
		,		src_value = @PCD_CededLossReserve
        WHERE   measure_name = 'OpenBox Ceded Loss Reserves';

		UPDATE  #MeasureResults
        SET     edw_value = @CededTax
		,		src_value = @PCD_CededTax
        WHERE   measure_name = 'OpenBox Ceded Taxes';


    -- Calculate the difference between the sources
        UPDATE  #MeasureResults
        SET     diff_between_edw_and_src = ( ( edw_value - src_value )
                                             - known_variance );
    
    -- Set the error message to describe the next step
       SET @vs_user_message = 'Error inserting audit values in EDW_Staging.dbo.audit_result.';
    
		--Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
		-- and the new values inserted as part of the same task.
        BEGIN TRANSACTION; 
	    
		
		  --mark any old results for these measures as expired
        UPDATE ar
        SET ar.is_current = 0
        --SELECT ar.is_current
        FROM dbo.audit_result ar
            JOIN #MeasureResults mr
                ON ar.measure_key = mr.measure_key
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
            GETDATE() AS audit_datetime,
            edw_value,
            src_value,
            known_variance,
            diff_between_edw_and_src,
            1 AS is_current
        FROM #MeasureResults;

      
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
