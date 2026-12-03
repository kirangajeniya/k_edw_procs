-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_premium_premium



--exec edw_staging.dbo.audit_premium_premium

CREATE PROCEDURE [dbo].[audit_premium_premium]
AS /*****************************************************************************
	**		Name:	dbo.audit_premium_premium
	**		Desc:	Writes the edw and premium (AAO source system) premium values to
	**          edw_staging.dbo.audit_results.
	**          Called by edw_staging.dbo.spAuditReport.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  06/22/2016  Robert Mc Gonigle  Initial development.
	**                                   AccuRev #2470. INC0294322, CCB #7123.
  **	  09/09/2016  Robert Mc Gonigle  Updated so that Singapore and Labuan are rolled
  **                                   into one figure, and Hong Kong is in another.
		  05/12/2017  Gray Eastaugh		Rewrite to use split source and EDW audit process
		  29/10/2018  Punna Reddy	Adding EDW audits for Premium HK sourceKey 7 
		  12/12/2020  Iryna Deina    		Move logic of procede numbers for ceded metrics to proc [dbo].[audit_premium_ceded_procede]		  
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

	--LB
	DECLARE @PremSourceAuditDate_Labuan DATETIME;
    DECLARE @EDW_PremiumTodayPremium_LB		MONEY = 0;
    DECLARE @EDW_PremiumYesterdayPremium_LB	MONEY = 0;	
	
    DECLARE @EDW_Premium_LB			MONEY = 0;
    DECLARE @EDW_Commission_LB		MONEY = 0;
    DECLARE @EDW_Brokerage_LB		MONEY = 0;
	
    DECLARE @EDW_CededPremium_LB	MONEY = 0;
    DECLARE @EDW_CededCommission_LB MONEY = 0;
    DECLARE @EDW_CededBrokerage_LB	MONEY = 0;
	--LB Claims measures
    DECLARE @EDW_GrossPaidClaim_LB	MONEY = 0;
	DECLARE @EDW_CededPaidClaim_LB	MONEY = 0;
	DECLARE @EDW_GrossReserve_LB	MONEY = 0;
	DECLARE @EDW_CededReserve_LB	MONEY = 0;			
	--SG
	DECLARE @PremSourceAuditDate_Singapore DATETIME;	
    DECLARE @EDW_PremiumTodayPremium_SG		MONEY = 0;
    DECLARE @EDW_PremiumYesterdayPremium_SG	MONEY = 0; 
	
    DECLARE @EDW_Premium_SG			MONEY = 0;
    DECLARE @EDW_Commission_SG		MONEY = 0;
    DECLARE @EDW_Brokerage_SG		MONEY = 0;
	
    DECLARE @EDW_CededPremium_SG	MONEY = 0;
    DECLARE @EDW_CededCommission_SG	MONEY = 0;	
    DECLARE @EDW_CededBrokerage_SG	MONEY = 0;
	--SG Claims measures
    DECLARE @EDW_GrossPaidClaim_SG	MONEY = 0;
	DECLARE @EDW_CededPaidClaim_SG	MONEY = 0;
	DECLARE @EDW_GrossReserve_SG	MONEY = 0;
	DECLARE @EDW_CededReserve_SG	MONEY = 0;
	
    --Get the name of this proc
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
	  
    IF EXISTS (SELECT * FROM tempdb.dbo.sysobjects WHERE id = OBJECT_ID('tempdb.dbo.#MeasureResults') )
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

		SELECT @PremSourceAuditDate_Labuan = MAX(audit_datetime)
		  FROM dbo.audit_result		AS ar
		  JOIN dbo.audit_measure	AS am	ON am.measure_key = ar.measure_key
		 WHERE am.measure_name = 'PREMIUM Premium Labuan'
		   AND ar.is_current = 1

		SELECT @PremSourceAuditDate_Singapore = MAX(audit_datetime)
		  FROM dbo.audit_result		AS ar
		  JOIN dbo.audit_measure	AS am	ON am.measure_key = ar.measure_key
		 WHERE am.measure_name = 'PREMIUM Premium Singapore'
		   AND ar.is_current = 1

		;WITH	
		AuditQry AS	(
			SELECT am.measure_key,
				   am.measure_name,
				   ar.audit_datetime,
				   src_value
			  FROM dbo.audit_measure		AS am
			 INNER JOIN dbo.audit_result	AS ar ON am.measure_key=ar.measure_key
			 WHERE ar.audit_datetime IN (@PremSourceAuditDate_Labuan,@PremSourceAuditDate_Singapore)
		) 
		INSERT INTO #MeasureResultsPremiumSource
				( 
					measure_key ,
					measure_name ,
					known_variance ,
					src_value
				)
		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Premium Labuan EDW yesterday / EDW today' AND audit_datetime=@PremSourceAuditDate_Labuan UNION 
		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Premium Labuan' AND audit_datetime=@PremSourceAuditDate_Labuan UNION 
		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Brokerage Labuan' AND audit_datetime=@PremSourceAuditDate_Labuan UNION 
		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Commission Labuan' AND audit_datetime=@PremSourceAuditDate_Labuan UNION 
		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Ceded Premium Labuan' AND audit_datetime=@PremSourceAuditDate_Labuan UNION 
		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Ceded Brokerage Labuan' AND audit_datetime=@PremSourceAuditDate_Labuan UNION 
		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Ceded Commission Labuan' AND audit_datetime=@PremSourceAuditDate_Labuan UNION 
		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Gross Loss ALAE Paid Labuan' AND audit_datetime=@PremSourceAuditDate_Labuan UNION 
		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Gross Loss ALAE Reserves Labuan' AND audit_datetime=@PremSourceAuditDate_Labuan UNION 
		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Ceded Loss ALAE Paid Labuan' AND audit_datetime=@PremSourceAuditDate_Labuan UNION 
		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Ceded Loss ALAE Reserves Labuan' AND audit_datetime=@PremSourceAuditDate_Labuan UNION

		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Premium Singapore EDW yesterday / EDW today' AND audit_datetime=@PremSourceAuditDate_Singapore UNION 
		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Premium Singapore' AND audit_datetime=@PremSourceAuditDate_Singapore UNION 	
		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Brokerage Singapore' AND audit_datetime=@PremSourceAuditDate_Singapore UNION 			
		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Commission Singapore' AND audit_datetime=@PremSourceAuditDate_Singapore UNION 
		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Ceded Premium Singapore' AND audit_datetime=@PremSourceAuditDate_Singapore UNION 
		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Ceded Brokerage Singapore' AND audit_datetime=@PremSourceAuditDate_Singapore UNION 
		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Ceded Commission Singapore' AND audit_datetime=@PremSourceAuditDate_Singapore UNION 
		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Gross Loss ALAE Paid Singapore' AND audit_datetime=@PremSourceAuditDate_Singapore UNION 
		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Gross Loss ALAE Reserves Singapore' AND audit_datetime=@PremSourceAuditDate_Singapore UNION 
		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Ceded Loss ALAE Paid Singapore' AND audit_datetime=@PremSourceAuditDate_Singapore UNION 
		SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='PREMIUM Ceded Loss ALAE Reserves Singapore' AND audit_datetime=@PremSourceAuditDate_Singapore
		
		--Look up the measure key.
		--try to ensure we only get one record even if there is more than one marked active (an error in the table)
		--test this for duplicate measures	
        INSERT  INTO #MeasureResults
                SELECT DISTINCT
                       measure_key		= am.measure_key ,
                       measure_name		= am.measure_name ,
                       known_variance	= ISNULL(akv.known_variance,0) ,
                       edw_value		= 0,
                       src_value		= PremSource.src_value ,
                       diff_between_edw_and_src = 0 
                  FROM dbo.audit_measure	AS am
				  LEFT JOIN #MeasureResultsPremiumSource AS PremSource	ON am.measure_key = PremSource.measure_key				  
				  LEFT JOIN dbo.audit_known_variance	 AS akv			ON am.measure_key = akv.measure_key
																		AND GETDATE() BETWEEN akv.start_datetime AND akv.end_datetime
																		AND akv.is_active = am.is_active
                 WHERE GETDATE() BETWEEN am.start_datetime AND am.end_datetime
                   AND am.is_active = 1
				   AND am.measure_name IN ( 'PREMIUM Premium Labuan',												
											'PREMIUM Brokerage Labuan',                                                
											'PREMIUM Commission Labuan',                                                
											'PREMIUM Ceded Premium Labuan',                                                
											'PREMIUM Ceded Brokerage Labuan',                                                
											'PREMIUM Ceded Commission Labuan',
											'PREMIUM Gross Loss ALAE Paid Labuan' ,
											'PREMIUM Gross Loss ALAE Reserves Labuan',
											'PREMIUM Ceded Loss ALAE Paid Labuan',
											'PREMIUM Ceded Loss ALAE Reserves Labuan',
											'PREMIUM Premium Labuan EDW yesterday / EDW today',	
											----
											'PREMIUM Premium Singapore',
											'PREMIUM Brokerage Singapore',
											'PREMIUM Commission Singapore',
											'PREMIUM Ceded Premium Singapore',
											'PREMIUM Ceded Brokerage Singapore',
											'PREMIUM Ceded Commission Singapore',
											'PREMIUM Gross Loss ALAE Paid Singapore' ,
											'PREMIUM Gross Loss ALAE Reserves Singapore',
											'PREMIUM Ceded Loss ALAE Paid Singapore',
											'PREMIUM Ceded Loss ALAE Reserves Singapore',	
											'PREMIUM Premium Singapore EDW yesterday / EDW today'												
                                         );
    
		-- Set the error message to describe the next step
        SET @vs_user_message = 'Error calculating audit values.';    

		-- Get EDW Premium values for all sources
		IF EXISTS (SELECT 1 FROM tempdb.dbo.sysobjects WHERE id=OBJECT_ID('TEMPDB.DBO.#EDW_RSU_Measures'))
		DROP TABLE #EDW_RSU_Measures;

		CREATE TABLE #EDW_RSU_Measures 
			(
				source_key			INT,
				PremiumOrig			DECIMAL(20,2),
				CededPremiumOrig 	DECIMAL(20,2),
				BrokerageOrig 		DECIMAL(20,2),		
				CommissionOrig 		DECIMAL(20,2),		
				CedingCommissionOrig DECIMAL(20,2),
				CededBrokerageOrig 	DECIMAL(20,2)
			);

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
			SELECT rsu.source_key,
				   SUM(CASE WHEN RSU.accounting_period_date <'2015-04-01' AND RSU.source_key = 5 THEN 0 ELSE  PREMIUM			END) AS PremiumOrig,
				   SUM(CASE WHEN RSU.accounting_period_date <'2015-04-01' AND RSU.source_key = 5 THEN 0 ELSE  CEDEDPREMIUM		END) AS CededPremiumOrig,
				   SUM(CASE WHEN RSU.accounting_period_date <'2015-04-01' AND RSU.source_key = 5 THEN 0 ELSE  BROKERAGE			END) AS BrokerageOrig,
				   SUM(CASE WHEN RSU.accounting_period_date <'2015-04-01' AND RSU.source_key = 5 THEN 0 ELSE  COMMISION			END) AS CommissionOrig,
				   SUM(CASE WHEN RSU.accounting_period_date <'2015-04-01' AND RSU.source_key = 5 THEN 0 ELSE  CEDING_COMMISSION	END) AS CedingCommissionOrig,
				   SUM(CASE WHEN RSU.accounting_period_date <'2015-04-01' AND RSU.source_key = 5 THEN 0 ELSE  CEDED_BROKERAGE 	END) AS CededBrokerageOrig
			  FROM EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING	AS RSU 
			 INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT		AS POL		ON RSU.DIRECT_MSTR_PLCY_OID = POL.BE_ID
			 INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI			AS RIPOL	ON RSU.CEDED_MSTR_PLCY_OID = RIPOL.BE_ID
			 WHERE RSU.source_key IN (5,6)
			   AND ISNULL(RSU.is_procede,0) = 0
		  GROUP BY RSU.source_key

		-- Get EDW Premium Claim values for all sources
		IF EXISTS (SELECT 1 FROM tempdb.dbo.sysobjects WHERE id=OBJECT_ID('TEMPDB.DBO.#EDW_RSC_Measures'))
		DROP TABLE #EDW_RSC_Measures;
		CREATE TABLE #EDW_RSC_Measures 
			(
				source_key			INT,
				GrossPaidClaimOrig	DECIMAL(20,2),
				CededPaidClaimOrig	DECIMAL(20,2),
				GrossReserveOrig	DECIMAL(20,2),
				CededReserveOrig	DECIMAL(20,2)
			);

		INSERT INTO #EDW_RSC_Measures
				(				
				source_key,
				GrossPaidClaimOrig,
				CededPaidClaimOrig,
				GrossReserveOrig,
				CededReserveOrig
				)
			SELECT rsc.source_key,
				   SUM(CASE WHEN RSC.accounting_period_date <'2015-04-01' AND RSC.source_key IN(5) THEN 0 ELSE  CLM_PD_ORIG		END) AS GrossPaidClaimOrig,
				   SUM(CASE WHEN RSC.accounting_period_date <'2015-04-01' AND RSC.source_key IN(5) THEN 0 ELSE  CLM_PD_RI_ORIG	END) AS CededPaidClaimOrig,
				   SUM(CASE WHEN RSC.accounting_period_date <'2015-04-01' AND RSC.source_key IN(5) THEN 0 ELSE  CLM_RES_ORIG	END) AS GrossReserveOrig,
				   SUM(CASE WHEN RSC.accounting_period_date <'2015-04-01' AND RSC.source_key IN(5) THEN 0 ELSE  CLM_RES_RI_ORIG END) AS CededReserveOrig
			  FROM EDW_PREPROD.whsusr.RS_DIRECT_CLAIM		AS RSC
			 INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT	AS POL		ON RSC.DIRECT_MSTR_PLCY_OID=POL.BE_ID
			 INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI		AS RIPOL 	ON RSC.CEDED_MSTR_PLCY_OID=RIPOL.BE_ID
			 INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW			AS CLM		ON RSC.CLM_SECT_OID=CLM.BE_ID
			 WHERE rsc.source_key IN (5,6)
			   AND ISNULL(RSC.is_procede,0) = 0
		  GROUP BY rsc.source_key

	    --LB Audit values - Direct Underwriting Amounts
		 SELECT @EDW_Premium_LB			= SUM(ISNULL(PremiumOrig, 0)),
				@EDW_Commission_LB		= SUM(ISNULL(CommissionOrig, 0)),
				@EDW_Brokerage_LB		= SUM(ISNULL(BrokerageOrig,0)),
				@EDW_CededPremium_LB	= SUM(ISNULL(CededPremiumOrig, 0)),
				@EDW_CededCommission_LB	= SUM(ISNULL(CedingCommissionOrig, 0)),
				@EDW_CededBrokerage_LB	= SUM(ISNULL(CededBrokerageOrig, 0))
           FROM #EDW_RSU_Measures 
		  WHERE source_key = 6

	    --LB Audit values - Direct Claims Amounts
		 SELECT @EDW_GrossPaidClaim_LB	= SUM(ISNULL(GrossPaidClaimOrig, 0)),
				@EDW_CededPaidClaim_LB	= SUM(ISNULL(CededPaidClaimOrig, 0)),
				@EDW_GrossReserve_LB	= SUM(ISNULL(GrossReserveOrig,0)),
				@EDW_CededReserve_LB	= SUM(ISNULL(CededReserveOrig, 0))
           FROM #EDW_RSC_Measures 
		  WHERE source_key = 6


	    --SG Audit values - Direct Underwriting Amounts
         SELECT @EDW_Premium_SG			= SUM(ISNULL(PremiumOrig, 0)),
				@EDW_Commission_SG		= SUM(ISNULL(CommissionOrig, 0)),
				@EDW_Brokerage_SG		= SUM(ISNULL(BrokerageOrig,0)),
				@EDW_CededPremium_SG	= SUM(ISNULL(CededPremiumOrig, 0)),
				@EDW_CededCommission_SG	= SUM(ISNULL(CedingCommissionOrig, 0)),
				@EDW_CededBrokerage_SG	= SUM(ISNULL(CededBrokerageOrig, 0))
		   FROM #EDW_RSU_Measures 
		  WHERE source_key = 5

	    --SG Audit values - Direct Claims Amounts
		 SELECT @EDW_GrossPaidClaim_SG	= SUM(ISNULL(GrossPaidClaimOrig, 0)),
				@EDW_CededPaidClaim_SG	= SUM(ISNULL(CededPaidClaimOrig, 0)),
				@EDW_GrossReserve_SG	= SUM(ISNULL(GrossReserveOrig,0)),
				@EDW_CededReserve_SG	= SUM(ISNULL(CededReserveOrig, 0))
		   FROM #EDW_RSC_Measures 
		  WHERE source_key = 5
     
		--EDW value will be today's EDW value, Source will be yesterday's EDW value
		--'Premium Premium EDW yesterday / EDW today' 
        SET @EDW_PremiumTodayPremium_LB = @EDW_Premium_LB;
        SET @EDW_PremiumTodayPremium_SG = @EDW_Premium_SG;
		
		--Get the audit result we want closest (earlier) to that time  	
        DECLARE @YesterdayMidnight	DATETIME;
		 SELECT @YesterdayMidnight = DATEADD(ss, -1,( CAST(dbo.getFormattedDateNoTime(GETDATE()) AS DATETIME) ));   

		--LB
        SELECT  @EDW_PremiumYesterdayPremium_LB = edw_value
        FROM    dbo.audit_result
        WHERE   audit_key = (--LB yesterday max audit key
							SELECT MostRecentAuditKey = MAX(ar.audit_key)
							  FROM dbo.audit_result	AS ar
							  JOIN #MeasureResults	AS mr	ON ar.measure_key = mr.measure_key
							 WHERE mr.measure_name = 'PREMIUM Premium Labuan'
							   AND ar.audit_datetime <= @YesterdayMidnight
							   AND ar.edw_value <> 0
							);     
		--SG
        SELECT  @EDW_PremiumYesterdayPremium_SG = edw_value
        FROM    dbo.audit_result
        WHERE   audit_key = (--SG yesterday max audit key		
							SELECT MostRecentAuditKey = MAX(ar.audit_key)
							  FROM dbo.audit_result	AS ar
							  JOIN #MeasureResults	AS mr	ON ar.measure_key = mr.measure_key
							 WHERE mr.measure_name = 'PREMIUM Premium Singapore'
							   AND ar.audit_datetime <= @YesterdayMidnight
							   AND ar.edw_value <> 0
							);     
		
		-- Write the values stored in variables to our temporary table in preparation to write to the audit results table
		--LB
        UPDATE #MeasureResults SET edw_value = @EDW_PremiumTodayPremium_LB, src_value = @EDW_PremiumYesterdayPremium_LB	WHERE measure_name = 'PREMIUM Premium Labuan EDW yesterday / EDW today';
		UPDATE #MeasureResults SET edw_value = @EDW_Premium_LB			WHERE measure_name = 'PREMIUM Premium Labuan';
        UPDATE #MeasureResults SET edw_value = @EDW_Commission_LB		WHERE measure_name = 'PREMIUM Commission Labuan';
        UPDATE #MeasureResults SET edw_value = @EDW_Brokerage_LB		WHERE measure_name = 'PREMIUM Brokerage Labuan';
        UPDATE #MeasureResults SET edw_value = @EDW_CededPremium_LB 	WHERE measure_name = 'PREMIUM Ceded Premium Labuan';
        UPDATE #MeasureResults SET edw_value = @EDW_CededCommission_LB	WHERE measure_name = 'PREMIUM Ceded Commission Labuan';		
        UPDATE #MeasureResults SET edw_value = @EDW_CededBrokerage_LB	WHERE measure_name = 'PREMIUM Ceded Brokerage Labuan';
		--LB Claims
        UPDATE #MeasureResults SET edw_value = @EDW_GrossPaidClaim_LB	WHERE measure_name = 'PREMIUM Gross Loss ALAE Paid Labuan' ;
        UPDATE #MeasureResults SET edw_value = @EDW_GrossReserve_LB		WHERE measure_name = 'PREMIUM Gross Loss ALAE Reserves Labuan';
        UPDATE #MeasureResults SET edw_value = @EDW_CededPaidClaim_LB	WHERE measure_name = 'PREMIUM Ceded Loss ALAE Paid Labuan';
        UPDATE #MeasureResults SET edw_value = @EDW_CededReserve_LB		WHERE measure_name = 'PREMIUM Ceded Loss ALAE Reserves Labuan';			
		--SG
        UPDATE #MeasureResults SET edw_value = @EDW_PremiumTodayPremium_SG, src_value = @EDW_PremiumYesterdayPremium_SG	WHERE measure_name = 'PREMIUM Premium Singapore EDW yesterday / EDW today';		
        UPDATE #MeasureResults SET edw_value = @EDW_Premium_SG			WHERE measure_name = 'PREMIUM Premium Singapore';
        UPDATE #MeasureResults SET edw_value = @EDW_CededPremium_SG		WHERE measure_name = 'PREMIUM Ceded Premium Singapore';
        UPDATE #MeasureResults	SET edw_value = @EDW_Brokerage_SG		WHERE measure_name = 'PREMIUM Brokerage Singapore';
        UPDATE #MeasureResults SET edw_value = @EDW_CededBrokerage_SG	WHERE measure_name = 'PREMIUM Ceded Brokerage Singapore';   
        UPDATE #MeasureResults SET edw_value = @EDW_Commission_SG		WHERE measure_name = 'PREMIUM Commission Singapore';
        UPDATE #MeasureResults SET edw_value = @EDW_CededCommission_SG	WHERE measure_name = 'PREMIUM Ceded Commission Singapore';
		--SG Claims											
        UPDATE #MeasureResults SET	edw_value = @EDW_GrossPaidClaim_SG	WHERE measure_name = 'PREMIUM Gross Loss ALAE Paid Singapore';
        UPDATE #MeasureResults SET edw_value = @EDW_GrossReserve_SG		WHERE measure_name = 'PREMIUM Gross Loss ALAE Reserves Singapore';
        UPDATE #MeasureResults SET edw_value = @EDW_CededPaidClaim_SG	WHERE measure_name = 'PREMIUM Ceded Loss ALAE Paid Singapore';
        UPDATE #MeasureResults SET edw_value = @EDW_CededReserve_SG		WHERE measure_name = 'PREMIUM Ceded Loss ALAE Reserves Singapore';

		-- Calculate the difference between the sources
        UPDATE  #MeasureResults SET diff_between_edw_and_src = ( ( edw_value - src_value ) - known_variance );
 
	--Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
	-- and the new values inserted as part of the same task.
    BEGIN TRANSACTION; 
		-- Set the error message to describe the next step
        SET @vs_user_message = 'Error updating audit values in EDW_Staging.dbo.audit_result.';
		
        UPDATE ar
           SET ar.is_current = 0
          FROM dbo.audit_result	AS ar
          JOIN #MeasureResults	AS mr ON ar.measure_key = mr.measure_key
         WHERE ar.is_current = 1;

        INSERT INTO dbo.audit_result
                ( measure_key ,
                  audit_datetime ,
                  edw_value ,
                  src_value ,
                  known_variance ,
                  diff_between_edw_and_src ,
                  is_current
                )
        SELECT DISTINCT
               mr.measure_key ,
               @vdt_process_start_datetime	AS audit_datetime ,
               mr.edw_value ,
               mr.src_value ,
               mr.known_variance ,
               mr.diff_between_edw_and_src ,
               1	AS is_current
          FROM #MeasureResults as mr;
				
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
        SET @vn_error_state	= ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );
    END CATCH;	