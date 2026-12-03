-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_premium_hk


CREATE PROCEDURE [dbo].[audit_premium_hk]
AS /*****************************************************************************
	**		Name:	dbo.audit_premium_hk
	**		Desc:	Writes HK premium values to edw_staging.dbo.audit_results.
	**          Called by 
	**
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
			12/12/2020  Iryna Deina    		Move SG logic of procede numbers for ceded metrics to proc [dbo].[audit_premium_ceded_procede]	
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
        	  
	--Premium HK measures HK  
    DECLARE @EDW_Premium_HK			MONEY = 0;
    DECLARE @EDW_CededPremium_HK	MONEY = 0;
    DECLARE @EDW_Brokerage_HK		MONEY = 0;
    DECLARE @EDW_CededBrokerage_HK	MONEY = 0;
    DECLARE @EDW_Commission_HK		MONEY = 0;
    DECLARE @EDW_CededCommission_HK	MONEY = 0;
    DECLARE @EDW_CedingCommission_HK MONEY = 0;   
    -- Prem HK
	DECLARE @PRE_Premium_HK			MONEY = 0;
    DECLARE @PRE_CededPremium_HK	MONEY = 0;
    DECLARE @PRE_Brokerage_HK		MONEY = 0;
    DECLARE @PRE_CededBrokerage_HK	MONEY = 0;
    DECLARE @PRE_Commission_HK		MONEY = 0;
    DECLARE @PRE_CededCommission_HK MONEY = 0;
    
    DECLARE @EDW_PremiumTodayPremium_HK		MONEY = 0;
    DECLARE @EDW_PremiumYesterdayPremium_HK MONEY = 0;

	-- Claims measures
    DECLARE @EDW_GrossPaidClaim_HK	MONEY = 0;
	DECLARE @EDW_CededPaidClaim_HK	MONEY = 0;
	DECLARE @EDW_GrossReserve_HK	MONEY = 0;
	DECLARE @EDW_CededReserve_HK	MONEY = 0;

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

    IF EXISTS ( SELECT * FROM tempdb.dbo.sysobjects WHERE id = OBJECT_ID('tempdb.dbo.#MeasureResultsPremiumSource') )
    DROP TABLE #MeasureResultsPremiumSource;  
    
    CREATE TABLE #MeasureResultsPremiumSource
        (
          measure_key		INT NOT NULL ,
          measure_name		NVARCHAR(100) NOT NULL ,
          known_variance	MONEY NULL ,
          src_value			MONEY NULL 
        );

    BEGIN TRY
		-- Set the error message to describe the next step
		SET @vs_user_message = 'Error getting measure details.';

		DECLARE @PremSourceAuditDate_HK	DATETIME;

		SELECT @PremSourceAuditDate_HK = MAX(audit_datetime)
		  FROM dbo.audit_result		AS ar
		  JOIN dbo.audit_measure	AS am	ON am.measure_key = ar.measure_key
		 WHERE ar.is_current = 1
			   AND am.measure_name = 'PREMIUM Premium Hong Kong';	  

		;WITH	
		AuditQry AS
		(
		SELECT 
			am.measure_key,
			am.measure_name,
			ar.audit_datetime,
			src_value
		FROM 
			edw_staging.dbo.audit_measure AS am
			INNER JOIN EDW_Staging.dbo.audit_result	AS ar ON am.measure_key=ar.measure_key
		WHERE ar.audit_datetime IN (@PremSourceAuditDate_HK)
		) 
		INSERT INTO #MeasureResultsPremiumSource
				( 
					measure_key,
					measure_name ,
					known_variance ,
					src_value
				)		
			SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Premium Hong Kong' AND audit_datetime=@PremSourceAuditDate_HK UNION 
			SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Brokerage Hong Kong' AND audit_datetime=@PremSourceAuditDate_HK UNION 
			SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Commission Hong Kong' AND audit_datetime=@PremSourceAuditDate_HK UNION 
			SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Ceded Premium Hong Kong' AND audit_datetime=@PremSourceAuditDate_HK UNION 
			SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Ceded Brokerage Hong Kong' AND audit_datetime=@PremSourceAuditDate_HK UNION 
			SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Ceded Commission Hong Kong' AND audit_datetime=@PremSourceAuditDate_HK UNION 
			SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Premium Hong Kong EDW yesterday / EDW today' AND audit_datetime=@PremSourceAuditDate_HK UNION
			SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Gross Loss ALAE Paid Hong Kong' AND audit_datetime=@PremSourceAuditDate_HK UNION 
			SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Gross Loss ALAE Reserves Hong Kong' AND audit_datetime=@PremSourceAuditDate_HK UNION 
			SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Ceded Loss ALAE Paid Hong Kong' AND audit_datetime=@PremSourceAuditDate_HK UNION 
			SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Ceded Loss ALAE Reserves Hong Kong' AND audit_datetime=@PremSourceAuditDate_HK

		--Look up the measure key. Try to ensure we only get one record even if there is more than one marked active (an error in the table)
		INSERT INTO #MeasureResults
			SELECT DISTINCT
					measure_key		= am.measure_key ,
					measure_name	= am.measure_name ,
					known_variance	= ISNULL(akv.known_variance, 0) ,
					edw_value		= 0 ,
					src_value		= PremSource.src_value ,
					diff_between_edw_and_src = 0 
			FROM    dbo.audit_measure	AS am
					LEFT JOIN dbo.audit_known_variance	AS akv	ON  am.measure_key = akv.measure_key
																AND GETDATE() BETWEEN akv.start_datetime AND akv.end_datetime
																AND akv.is_active = 1
					LEFT JOIN #MeasureResultsPremiumSource	AS PremSource	ON am.measure_key = PremSource.measure_key
			WHERE   GETDATE() BETWEEN am.start_datetime AND am.end_datetime
					AND am.is_active = 1
					AND am.measure_name IN (
											'PREMIUM Premium Hong Kong',
											'PREMIUM Brokerage Hong Kong',
											'PREMIUM Commission Hong Kong',
											'PREMIUM Ceded Premium Hong Kong',
											'PREMIUM Ceded Brokerage Hong Kong',
											'PREMIUM Ceded Commission Hong Kong',                                                 
											'PREMIUM Premium Hong Kong EDW yesterday / EDW today',
											'PREMIUM Gross Loss ALAE Paid Hong Kong',
											'PREMIUM Gross Loss ALAE Reserves Hong Kong',
											'PREMIUM Ceded Loss ALAE Paid Hong Kong',
											'PREMIUM Ceded Loss ALAE Reserves Hong Kong'
											  );
		
		-- Set the error message to describe the next step
		SET @vs_user_message = 'Error calculating audit values.';  

		-- Get EDW Premium values for all sources
		CREATE TABLE #EDW_RSU_Measures 
			(
				source_key			INT,
				PremiumOrig			DECIMAL(20,2),
				CededPremiumOrig	DECIMAL(20,2),
				BrokerageOrig		DECIMAL(20,2),		
				CommissionOrig		DECIMAL(20,2),		
				CedingCommissionOrig DECIMAL(20,2),
				CededBrokerageOrig	DECIMAL(20,2)
			)
		
		-----EDW audits for Premium HK Source_key = 7
		INSERT INTO #EDW_RSU_Measures
				(				
				source_key,
				PremiumOrig,
				CededPremiumOrig,
				BrokerageOrig,		
				CommissionOrig,		
				CedingCommissionOrig,
				CededBrokerageOrig
				)
			SELECT
				/*--multiply by EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING.RPTCURR1*/
				rsu.source_key,
				SUM(PREMIUM       * RSU.RPTCURR1)	AS PremiumOrig,  
				SUM(CEDEDPREMIUM  * RSU.RPTCURR1 )	AS CededPremiumOrig,
				SUM(BROKERAGE     * RSU.RPTCURR1)	AS BrokerageOrig,
				SUM(COMMISION     * RSU.RPTCURR1 )	AS CommissionOrig,
				SUM(CEDING_COMMISSION  * RSU.RPTCURR1) AS CedingCommissionOrig,
				SUM(CEDED_BROKERAGE    * RSU.RPTCURR1) AS CededBrokerageOrig
			FROM
				EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING	 AS RSU 				
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS POL		ON RSU.DIRECT_MSTR_PLCY_OID=POL.BE_ID
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI	 AS RIPOL	ON RSU.CEDED_MSTR_PLCY_OID=RIPOL.BE_ID
			WHERE
				rsu.source_key = 7
				AND rsu.accounting_period_date >= '2015-04-01'
				AND RSU.transaction_Date >= '2015-04-01'
				AND ISNULL(RSU.is_procede,0) = 0
			GROUP BY 
				rsu.source_key

		-- Get EDW Premium Claim values for all sources
		CREATE TABLE #EDW_RSC_Measures 
			(
				source_key			INT,
				GrossPaidClaimOrig	DECIMAL(20,2),
				CededPaidClaimOrig	DECIMAL(20,2),
				GrossReserveOrig	DECIMAL(20,2),
				CededReserveOrig	DECIMAL(20,2)
			)
		
		/* Change it to local currency multiply by EDW_PREPROD.whsusr.RS_DIRECT_CLAIM.RPTCURR1*/
		INSERT INTO #EDW_RSC_Measures
				(				
				source_key,
				GrossPaidClaimOrig,
				CededPaidClaimOrig,
				GrossReserveOrig,
				CededReserveOrig
				)
			SELECT
			  	/*--multiply by EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING.RPTCURR1*/
				rsc.source_key,
				SUM(CLM_PD_ORIG     * RSC.RPTCURR1) AS GrossPaidClaimOrig, 
				SUM(CLM_PD_RI_ORIG  * RSC.RPTCURR1) AS CededPaidClaimOrig, 
				SUM(CLM_RES_ORIG    * RSC.RPTCURR1) AS GrossReserveOrig, 
				SUM(CLM_RES_RI_ORIG * RSC.RPTCURR1) AS CededReserveOrig 
			FROM
				EDW_PREPROD.whsusr.RS_DIRECT_CLAIM	AS RSC
				INNER JOIN EDW_PREPROD.dbo.ATT_DAY_	AS trn	ON trn.BE_ID = RSC.ENTRY_DATE_DAY__OID
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT	AS POL		ON RSC.DIRECT_MSTR_PLCY_OID=POL.BE_ID
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI		AS RIPOL	ON RSC.CEDED_MSTR_PLCY_OID=RIPOL.BE_ID
				INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW			AS CLM		ON RSC.CLM_SECT_OID=CLM.BE_ID
			WHERE
				rsc.source_key = 7
				AND rsc.accounting_period_date >= '2015-04-01'
				AND trn.PERIOD_OF_TIME >= '2015-04-01'
				AND ISNULL(rsc.is_procede,0) = 0
			GROUP BY 
				rsc.source_key
				
	SELECT @EDW_Premium_HK			= SUM(ISNULL(PremiumOrig, 0)),
		   @EDW_Commission_HK		= SUM(ISNULL(CommissionOrig, 0)),
		   @EDW_Brokerage_HK		= SUM(ISNULL(BrokerageOrig,0)),
		   @EDW_CededPremium_HK		= SUM(ISNULL(CededPremiumOrig, 0)),
		   @EDW_CededCommission_HK	= SUM(ISNULL(CedingCommissionOrig, 0)),
		   @EDW_CededBrokerage_HK	= SUM(ISNULL(CededBrokerageOrig, 0))
	FROM  #EDW_RSU_Measures 
	WHERE source_key=7

	SELECT @EDW_GrossPaidClaim_HK = SUM(ISNULL(GrossPaidClaimOrig, 0)),
		   @EDW_CededPaidClaim_HK = SUM(ISNULL(CededPaidClaimOrig, 0)),
		   @EDW_GrossReserve_HK = SUM(ISNULL(GrossReserveOrig,0)),
		   @EDW_CededReserve_HK = SUM(ISNULL(CededReserveOrig, 0))
	FROM  #EDW_RSC_Measures 
	WHERE source_key=7
	
	--'Premium Premium EDW yesterday / EDW today' -- EDW value will be today's EDW value, Source will be yesterday's EDW value
	SET @EDW_PremiumTodayPremium_HK = @EDW_Premium_HK;
	DECLARE @YesterdayMidnight	DATETIME ,
			@MostRecentAuditKey	INT;
	  
	SELECT  @YesterdayMidnight = DATEADD(ss, -1, ( CAST(dbo.getFormattedDateNoTime(GETDATE()) AS DATETIME) ));
    
    --Now get the audit result we want closest (earlier) to that time	
	SELECT  @MostRecentAuditKey = MAX(ar.audit_key)
	FROM    dbo.audit_result ar
			JOIN #MeasureResults mr ON ar.measure_key = mr.measure_key
	WHERE   mr.measure_name = 'PREMIUM Premium Hong Kong'
			AND ar.audit_datetime <= @YesterdayMidnight
			AND ar.edw_value<>0;
   
	SELECT  @EDW_PremiumYesterdayPremium_HK = edw_value
	FROM    dbo.audit_result
	WHERE   audit_key = @MostRecentAuditKey;
              
	-- End Underwriting section
	UPDATE #MeasureResults SET edw_value = @EDW_PremiumTodayPremium_HK, src_value = @EDW_PremiumYesterdayPremium_HK WHERE measure_name = 'PREMIUM Premium Hong Kong EDW yesterday / EDW today'; 
 	
	UPDATE #MeasureResults SET edw_value = @EDW_Premium_HK			WHERE measure_name = 'PREMIUM Premium Hong Kong';
	UPDATE #MeasureResults SET edw_value = @EDW_CededPremium_HK		WHERE measure_name = 'PREMIUM Ceded Premium Hong Kong';
    UPDATE #MeasureResults SET edw_value = @EDW_Brokerage_HK		WHERE measure_name = 'PREMIUM Brokerage Hong Kong';
	UPDATE #MeasureResults SET edw_value = @EDW_CededBrokerage_HK	WHERE measure_name = 'PREMIUM Ceded Brokerage Hong Kong';
	UPDATE #MeasureResults SET edw_value = @EDW_Commission_HK		WHERE measure_name = 'PREMIUM Commission Hong Kong';
	UPDATE #MeasureResults SET edw_value = @EDW_CededCommission_HK	WHERE measure_name = 'PREMIUM Ceded Commission Hong Kong';

	-- Claims
    UPDATE #MeasureResults SET edw_value = @EDW_GrossPaidClaim_HK	WHERE measure_name = 'PREMIUM Gross Loss ALAE Paid Hong Kong' ;
	UPDATE #MeasureResults SET edw_value = @EDW_GrossReserve_HK		WHERE measure_name = 'PREMIUM Gross Loss ALAE Reserves Hong Kong';
	UPDATE #MeasureResults SET edw_value = @EDW_CededPaidClaim_HK	WHERE measure_name = 'PREMIUM Ceded Loss ALAE Paid Hong Kong';
	UPDATE #MeasureResults SET edw_value = @EDW_CededReserve_HK		WHERE measure_name = 'PREMIUM Ceded Loss ALAE Reserves Hong Kong';

    -- Calculate the difference between the sources
    UPDATE #MeasureResults SET diff_between_edw_and_src = ( ( edw_value - src_value ) - known_variance );
    
	--Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
	--and the new values inserted as part of the same task.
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


	
