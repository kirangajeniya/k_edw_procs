-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_darwin_ceded_premium




CREATE PROCEDURE [dbo].[audit_darwin_ceded_premium]
AS 

	/*****************************************************************************
	**		Name:	dbo.audit_darwin_ceded_premium
	**		Desc:	Writes the edw and darwin ceded premium values, 
	**		EDW & Darwin Ceded premium values and EDW and Darwin Ceded Brokerage  to
	**          	edw_staging.dbo.audit_results.
	**          	Called by edw_staging.dbo.spAuditReport.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  04/29/2015  Robert Mc Gonigle  Making the daily audit process more
  **                                   conducive to change by breaking out
  **                                   the audit measure queries into
  **                                   individual stored procs.
	**                                   AccuRev #1377. INC0200984, CCB #5020.
  **	  06/24/2015  Robert Mc Gonigle  Updated to log correctly in etl_controller.
	**                                   AccuRev #1513. INC0214985, CCB #5240.
  **	  07/13/2015  Robert Mc Gonigle  Updated so that both values have the same sign.
  **	  07/14/2015  Robert Mc Gonigle  Replace 'Darwin' with 'Dragon'.
  **	  09/30/2015  Robert Mc Gonigle  Updated code to better handle NULLs, i.e.
  **                                   absence of data.
	**                                   AccuRev #1707. INC0236288, CCB #5670.  
	**	10/04/2019	Dave Chakraborty	Added Sections for Dragon Ceded Commission, 
	**									And Dragon Ceded Brokerage
	**									Also replaced 'D%' for Dragon with Source_key=3 
	**	  10/31/2025  Vitaliy Gryniuk    Read once from RS_RS_DIRECT_UNDERWRITING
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
	  DECLARE @EDW_DRW_CededPremium MONEY = 0
		DECLARE @DRW_CededPremium MONEY = 0
		DECLARE @PCD_DRW_CededPremium MONEY = 0
		DECLARE @EDW_DRW_CededCommission MONEY = 0
		DECLARE @DRW_CededCommission MONEY = 0
		DECLARE @PCD_DRW_CededCommission MONEY = 0
		DECLARE @EDW_DRW_CededBrokerage MONEY = 0
		DECLARE @DRW_CededBrokerage MONEY = 0
		DECLARE @PCD_DRW_CededBrokerage MONEY = 0
    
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
    INSERT INTO	#MeasureResults
    SELECT DISTINCT		am.measure_key AS measure_key 
					,	am.measure_name AS measure_name
					, ISNULL(akv.known_variance, 0) AS known_variance
					 , 0 AS edw_value, 0 AS src_value, 0 AS diff_between_edw_and_src
    FROM dbo.audit_measure am
    LEFT JOIN dbo.audit_known_variance akv
				ON am.measure_key = akv.measure_key
				AND GetDate() BETWEEN akv.start_datetime AND akv.end_datetime
				AND akv.is_active = 1
	WHERE GetDate() BETWEEN am.start_datetime AND am.end_datetime
    AND am.is_active = 1
    AND am.measure_name IN ('Dragon Ceded Premium', 
							'Dragon Ceded Commission', 
							'Dragon Ceded Brokerage')
    
	  -- Set the error message to describe the next step
    SET @vs_user_message = 'Error calculating audit values.'
    
	  --
	  --  Audit values
	  --

		/*****************************************
		Darwin added measures by geastaugh
		*****************************************/
				 
		-- Dragon Ceded Premium
		--Dragon
		SELECT	@DRW_CededPremium=ISNULL(SUM(cast(CEDEDPREMIUM as MONEY)), 0) 
				, @DRW_CededCommission=ISNULL(SUM(cast(CEDEDCOMMISSION as MONEY)), 0)
				, @DRW_CededBROKERAGE=0
		FROM	SRC_DRW_DB.dbo.V_EDW_CEDED_PREMIUM_FULL

		--The below Statement has been added to getting the Procede Data AFTER CUT OFF -- Added by Vikram Bade on 16-Apr-2012
		--The Data in SRC_DRW_DB.dbo.V_EDW_CEDED_PREMIUM_FULL is already cut off until 01-Apr-2012 when we load this table in procedure [SSIS].[usp_DRW_RI_Trx]
		--Procede Dragon Premium with multi currency mas 01/31/2013
		;
		WITH CTE as 
		(SELECT  cast(round(CASE CurrencyCode 
		WHEN	'USD' THEN TransactionAmount
		ELSE	TransactionAmount/ForeignExchangeRate 	END, 2)   as MONEY) as TransactionAmountUSD
		FROM	SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX 
		WHERE	CededTransactionCode in ('WP','EPR') 
		AND		InRiskOriginCode = 'DRAGON')
		SELECT	@PCD_DRW_CededPremium = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0)
				FROM CTE
		Select	@DRW_CededPremium=@DRW_CededPremium+@PCD_DRW_CededPremium

------------------------------------------------------------------------------------
-- Dragon CEDED Commission Source Side --
------------------------------------------------------------------------------------
			
		;
		WITH CTE as 
		(SELECT	cast(round(CASE CurrencyCode 
		WHEN	'USD' THEN TransactionAmount
		ELSE	TransactionAmount/ForeignExchangeRate 	END, 2)   as MONEY) as TransactionAmountUSD
		FROM	SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX 
		WHERE	CededTransactionCode in ('COM') 
		AND		InRiskOriginCode = 'DRAGON')

		SELECT	@PCD_DRW_CededCommission = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0)
		FROM	CTE
		Select	@DRW_CededCommission=@DRW_CededCommission+@PCD_DRW_CededCommission

------------------------------------------------------------------------------------
-- Dragon CEDED Brokerage Source Side --
------------------------------------------------------------------------------------

	/* For Future Use */
	/*;
		WITH CTE as 
		(SELECT	cast(round(CASE CurrencyCode 
		WHEN	'USD' THEN TransactionAmount
		ELSE	TransactionAmount/ForeignExchangeRate 	END, 2)   as MONEY) as TransactionAmountUSD
		FROM	SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX 
		WHERE	CededTransactionCode in ('COM') 
		AND		InRiskOriginCode = 'DRAGON')

		SELECT	@PCD_DRW_CededBrokerage = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0)
		FROM	CTE
		Select	@DRW_CededBrokerage=@DRW_CededBRokerage+@PCD_DRW_CededBrokerage*/




		--EDW

		SELECT
				@EDW_DRW_CededPremium=SUM(ISNULL(CEDEDPREMIUMUSD,0))
				, @EDW_DRW_CededCommission=SUM(ISNULL(RS.CEDING_COMMISSION_USD,0))
				, @EDW_DRW_CededBROKERAGE=SUM(ISNULL(CEDED_BROKERAGE_USD,0))
		FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS 
		WHERE	RS.Source_Key=3
		AND EXISTS (
			SELECT 1 
			FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP 
			WHERE RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
				AND policy_source = 'DRAGON'
				)






			
			
		-- Write the values stored in variables to our temporary table in preparation to write to the audit results table

    UPDATE	#MeasureResults
    SET		edw_value = @EDW_DRW_CededPremium
			, src_value = (@DRW_CededPremium * -1)
    WHERE	measure_name = 'Dragon Ceded Premium'

	UPDATE	#MeasureResults
    SET		edw_value = @EDW_DRW_CededCommission
			, src_value = @DRW_CededCommission
    WHERE	measure_name = 'Dragon Ceded Commission'

	UPDATE	#MeasureResults
    SET		edw_value = @EDW_DRW_CededBrokerage
			, src_value = @DRW_CededBrokerage
    WHERE	measure_name = 'Dragon Ceded Brokerage'



    -- Calculate the difference between the sources
    UPDATE	#MeasureResults
    SET		diff_between_edw_and_src = ((edw_value - src_value) + known_variance)
    
    -- Set the error message to describe the next step
    SET @vs_user_message = 'Error updating audit values in EDW_Staging.dbo.audit_result.'
    
		--Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
		-- and the new values inserted as part of the same task.
	  BEGIN TRANSACTION 
	  
    	--SELECT * FROM #MeasureResults
    	
	    UPDATE ar
      SET	ar.is_current = 0
      FROM	dbo.audit_result ar
      JOIN	#MeasureResults mr
      ON	ar.measure_key = mr.measure_key
      WHERE ar.is_current = 1

      INSERT INTO dbo.audit_result (measure_key, 
									audit_datetime, 
									edw_value, 
									src_value,
									known_variance, 
									diff_between_edw_and_src, 
									is_current)

      SELECT DISTINCT	measure_key, 
						@vdt_process_start_datetime AS audit_datetime, 
						edw_value, 
						src_value,
						known_variance, 
						diff_between_edw_and_src, 
						1 AS is_current
      FROM	#MeasureResults

      /*Gather info for etl_controller*/

      SET	@vn_rows_processed = ROWCOUNT_BIG()
      SET	@vdt_process_end_datetime = CURRENT_TIMESTAMP

      /*Update etl_controller:*/
                   
     EXEC	etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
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
                      
