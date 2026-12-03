-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_fgen



--exec edw_staging.dbo.audit_fgen

CREATE PROCEDURE [dbo].[audit_fgen]
AS 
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
	
	-- SG
    DECLARE @EDW_Premium_SG MONEY = 0;
    DECLARE @EDW_CededPremium_SG MONEY = 0;
    DECLARE @EDW_Brokerage_SG MONEY = 0;
    DECLARE @EDW_CededBrokerage_SG MONEY = 0;
    DECLARE @EDW_Commission_SG MONEY = 0;
    DECLARE @EDW_CededCommission_SG MONEY = 0;
    DECLARE @EDW_CedingCommission_SG MONEY = 0;

	-- HK    
    DECLARE @EDW_Premium_HK MONEY = 0;
    DECLARE @EDW_CededPremium_HK MONEY = 0;
    DECLARE @EDW_Brokerage_HK MONEY = 0;
    DECLARE @EDW_CededBrokerage_HK MONEY = 0;
    DECLARE @EDW_Commission_HK MONEY = 0;
    DECLARE @EDW_CededCommission_HK MONEY = 0;
    DECLARE @EDW_CedingCommission_HK MONEY = 0;

    -- Prem SG
    DECLARE @FGen_Premium_SG MONEY = 0;
    DECLARE @FGen_CededPremium_SG MONEY = 0;
    DECLARE @FGen_Brokerage_SG MONEY = 0;
    DECLARE @FGen_CededBrokerage_SG MONEY = 0;
    DECLARE @FGen_Commission_SG MONEY = 0;
    DECLARE @FGen_CededCommission_SG MONEY = 0;
    
    DECLARE @FGen_Premium_HK MONEY = 0;
    DECLARE @FGen_CededPremium_HK MONEY = 0;
    DECLARE @FGen_Brokerage_HK MONEY = 0;
    DECLARE @FGen_CededBrokerage_HK MONEY = 0;
    DECLARE @FGen_Commission_HK MONEY = 0;
    DECLARE @FGen_CededCommission_HK MONEY = 0;

    DECLARE @EDW_PremiumTodayPremium_SG MONEY = 0;
    DECLARE @EDW_PremiumYesterdayPremium_SG MONEY = 0; 
    DECLARE @EDW_PremiumTodayPremium_HK MONEY = 0;
    DECLARE @EDW_PremiumYesterdayPremium_HK MONEY = 0; 


-- Claims measures
    DECLARE @EDW_GrossPaidClaim_SG MONEY=0;
	DECLARE @EDW_CededPaidClaim_SG MONEY=0;
	DECLARE @EDW_GrossReserve_SG MONEY=0;
	DECLARE @EDW_CededReserve_SG MONEY=0;
	
	DECLARE @EDW_GrossPaidClaim_HK MONEY=0;
	DECLARE @EDW_CededPaidClaim_HK MONEY=0;
	DECLARE @EDW_GrossReserve_HK MONEY=0;
	DECLARE @EDW_CededReserve_HK MONEY=0;
		
		
    --Get the name of this proc
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
	  
    IF EXISTS ( SELECT  *
                FROM    tempdb.dbo.sysobjects
                WHERE   id = OBJECT_ID('tempdb.dbo.#MeasureResults') )
        DROP TABLE #MeasureResults;  
    
    CREATE TABLE #MeasureResults
        (
          measure_key INT NOT NULL ,
          measure_name NVARCHAR(100) NOT NULL ,
          known_variance MONEY NULL ,
          edw_value MONEY NULL ,
          src_value MONEY NULL ,
          diff_between_edw_and_src MONEY NULL
        );
  

    IF EXISTS ( SELECT  *
                FROM    tempdb.dbo.sysobjects
                WHERE   id = OBJECT_ID('tempdb.dbo.#MeasureResultsFGenSource') )
        DROP TABLE #MeasureResultsFGenSource;  
    
    CREATE TABLE #MeasureResultsFGenSource
        (
          measure_key INT NOT NULL ,
          measure_name NVARCHAR(100) NOT NULL ,
          known_variance MONEY NULL ,
          src_value MONEY NULL 
        );

    BEGIN TRY   
    
   
-- Load Premium Source Values 

DECLARE @FGenSourceAuditDate_SG DATETIME;
DECLARE @FGenSourceAuditDate_HK DATETIME;

SELECT @FGenSourceAuditDate_HK = MAX(audit_datetime),
    @FGenSourceAuditDate_SG = MAX(audit_datetime)
FROM dbo.audit_result ar
    JOIN dbo.audit_measure am
        ON am.measure_key = ar.measure_key
WHERE ar.is_current = 1
      AND am.measure_name LIKE 'FGen%'

;WITH	
AuditQry AS
(
SELECT 
	am.measure_key,
	am.measure_name,
	ar.audit_datetime,
	src_value
FROM 
	edw_staging.dbo.audit_measure am
	LEFT JOIN EDW_Staging.dbo.audit_result ar ON am.measure_key=ar.measure_key 
	WHERE am.measure_name LIKE '%FGEN%'
)
INSERT INTO #MeasureResultsFGenSource
        ( 
			measure_key,
			measure_name ,
			known_variance ,
			src_value
        )
	SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='FGen Premium SG' AND audit_datetime=@FGenSourceAuditDate_SG UNION 
	SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='FGen Premium HK' AND audit_datetime=@FGenSourceAuditDate_HK UNION 
	SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='FGen Brokerage SG' AND audit_datetime=@FGenSourceAuditDate_SG UNION 
	SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='FGen Brokerage HK' AND audit_datetime=@FGenSourceAuditDate_HK UNION 
	SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='FGen Commission SG' AND audit_datetime=@FGenSourceAuditDate_SG UNION 
	SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='FGen Commission HK' AND audit_datetime=@FGenSourceAuditDate_HK UNION 
	SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='FGen Ceded Premium SG' AND audit_datetime=@FGenSourceAuditDate_SG UNION 
	SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='FGen Ceded Premium HK' AND audit_datetime=@FGenSourceAuditDate_HK UNION 
	SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='FGen Ceded Brokerage SG' AND audit_datetime=@FGenSourceAuditDate_SG UNION 
	SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='FGen Ceded Brokerage HK' AND audit_datetime=@FGenSourceAuditDate_HK UNION 
	SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='FGen Ceded Commission SG' AND audit_datetime=@FGenSourceAuditDate_SG UNION 
	SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='FGen Ceded Commission HK' AND audit_datetime=@FGenSourceAuditDate_HK UNION 
	SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='FGen Premium SG EDW yesterday / EDW today' AND audit_datetime=@FGenSourceAuditDate_SG UNION 
	SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='FGen Premium HK EDW yesterday / EDW today' AND audit_datetime=@FGenSourceAuditDate_HK UNION
	SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='FGen Gross Loss ALAE Paid SG' AND audit_datetime=@FGenSourceAuditDate_SG UNION 
	SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='FGen Gross Loss ALAE Reserves SG' AND audit_datetime=@FGenSourceAuditDate_SG UNION 
	SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='FGen Gross Loss ALAE Paid HK' AND audit_datetime=@FGenSourceAuditDate_HK UNION 
	SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='FGen Gross Loss ALAE Reserves HK' AND audit_datetime=@FGenSourceAuditDate_HK

    -- Look up the measure key.
    -- try to ensure we only get one record even if there is more than one marked active (an error in the table)
    --test this for duplicate measures
	
        INSERT  INTO #MeasureResults
                SELECT DISTINCT
                        am.measure_key AS measure_key ,
                        am.measure_name AS measure_name ,
                        ISNULL(akv.known_variance, 0) AS known_variance ,
                        0.00 AS edw_value ,
                        PremSource.src_value AS src_value ,
                        0.00 AS diff_between_edw_and_src 
                FROM    dbo.audit_measure am
                        LEFT JOIN dbo.audit_known_variance akv ON am.measure_key = akv.measure_key
                                                              AND GETDATE() BETWEEN akv.start_datetime
                                                              AND
                                                              akv.end_datetime
                                                              AND akv.is_active = 1
                        LEFT JOIN #MeasureResultsFGenSource PremSource 
									ON am.measure_key = PremSource.measure_key
                WHERE   GETDATE() BETWEEN am.start_datetime
                                  AND     am.end_datetime
                        AND am.is_active = 1
                        AND am.measure_name IN ( 
												'FGen Premium SG',
                                                'FGen Premium HK',
                                                'FGen Brokerage SG',
                                                'FGen Brokerage HK',
                                                'FGen Commission SG',
                                                'FGen Commission HK',
                                                'FGen Ceded Premium SG',
                                                'FGen Ceded Premium HK',
                                                'FGen Ceded Brokerage SG',
                                                'FGen Ceded Brokerage HK',
                                                'FGen Ceded Commission SG',
                                                'FGen Ceded Commission HK',                                                 
                                                'FGen Premium SG EDW yesterday / EDW today',
                                                'FGen Premium HK EDW yesterday / EDW today',
												'FGen Gross Loss ALAE Paid SG' ,
												'FGen Gross Loss ALAE Reserves SG',
												'FGen Gross Loss ALAE Paid HK' ,
												'FGen Gross Loss ALAE Reserves HK'
                                                  );
   
		-- Get EDW Premium values for all sources
		CREATE TABLE #EDW_RSU_Measures 
			(
				source_key INT,
				PremiumOrig DECIMAL(20,2),
				CededPremiumOrig DECIMAL(20,2),
				BrokerageOrig DECIMAL(20,2),		
				CommissionOrig DECIMAL(20,2),		
				CedingCommissionOrig DECIMAL(20,2),
				CededBrokerageOrig DECIMAL(20,2)
			)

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
				rsu.source_key,
				SUM(PREMIUM) AS PremiumOrig,
				SUM(CEDEDPREMIUM) AS CededPremiumOrig,
				SUM(BROKERAGE) AS BrokerageOrig,		
				SUM(COMMISION) AS CommissionOrig,		
				SUM(CEDING_COMMISSION) AS CedingCommissionOrig,
				SUM(CEDED_BROKERAGE) AS CededBrokerageOrig
			FROM
				EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING RSU 
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON RSU.DIRECT_MSTR_PLCY_OID=POL.BE_ID
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RIPOL ON RSU.CEDED_MSTR_PLCY_OID=RIPOL.BE_ID
			WHERE
				rsu.source_key IN (9,10)
			GROUP BY 
				rsu.source_key


		-- Get EDW Premium Claim values for all sources
		CREATE TABLE #EDW_RSC_Measures 
			(
				source_key INT,
				GrossPaidClaimOrig DECIMAL(20,2),
				CededPaidClaimOrig DECIMAL(20,2),
				GrossReserveOrig DECIMAL(20,2),
				CededReserveOrig DECIMAL(20,2)
			)

			INSERT INTO #EDW_RSC_Measures
				(				
				source_key,
				GrossPaidClaimOrig,
				CededPaidClaimOrig,
				GrossReserveOrig,
				CededReserveOrig
				)
			SELECT
				rsc.source_key,
				SUM(CLM_PD_ORIG) AS GrossPaidClaimOrig,
				SUM(CLM_PD_RI_ORIG) AS CededPaidClaimOrig,
				SUM(CLM_RES_ORIG) AS GrossReserveOrig,
				SUM(CLM_RES_RI_ORIG) AS CededReserveOrig
			FROM
				EDW_PREPROD.whsusr.RS_DIRECT_CLAIM RSC
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON RSC.DIRECT_MSTR_PLCY_OID=POL.BE_ID
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RIPOL ON RSC.CEDED_MSTR_PLCY_OID=RIPOL.BE_ID
				INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON RSC.CLM_SECT_OID=CLM.BE_ID
			WHERE
				rsc.source_key IN (9,10)
			GROUP BY 
				rsc.source_key

		  --
	      --  Audit values
	
		SELECT
          @EDW_GrossPaidClaim_SG = SUM(ISNULL(GrossPaidClaimOrig, 0)),
          @EDW_CededPaidClaim_SG = SUM(ISNULL(CededPaidClaimOrig, 0)),
          @EDW_GrossReserve_SG = SUM(ISNULL(GrossReserveOrig,0)),
          @EDW_CededReserve_SG = SUM(ISNULL(CededReserveOrig, 0))
        FROM 
			#EDW_RSC_Measures 
		WHERE 
			source_key IN (9)

		SELECT
          @EDW_GrossPaidClaim_HK = SUM(ISNULL(GrossPaidClaimOrig, 0)),
          @EDW_CededPaidClaim_HK = SUM(ISNULL(CededPaidClaimOrig, 0)),
          @EDW_GrossReserve_HK = SUM(ISNULL(GrossReserveOrig,0)),
          @EDW_CededReserve_HK = SUM(ISNULL(CededReserveOrig, 0))
        FROM 
			#EDW_RSC_Measures 
		WHERE 
			source_key IN (10)


        SELECT
          @EDW_Premium_SG = SUM(ISNULL(PremiumOrig, 0)),
          @EDW_Commission_SG = SUM(ISNULL(CommissionOrig, 0)),
          @EDW_Brokerage_SG = SUM(ISNULL(BrokerageOrig,0)),
          @EDW_CededPremium_SG = SUM(ISNULL(CededPremiumOrig, 0)),
          @EDW_CededCommission_SG = SUM(ISNULL(CedingCommissionOrig, 0)),
          @EDW_CededBrokerage_SG = SUM(ISNULL(CededBrokerageOrig, 0))
		FROM
			#EDW_RSU_Measures 
		WHERE 
			source_key=9
	
        SELECT
          @EDW_Premium_HK = SUM(ISNULL(PremiumOrig, 0)),
          @EDW_Commission_HK = SUM(ISNULL(CommissionOrig, 0)),
          @EDW_Brokerage_HK = SUM(ISNULL(BrokerageOrig,0)),
          @EDW_CededPremium_HK = SUM(ISNULL(CededPremiumOrig, 0)),
          @EDW_CededCommission_HK = SUM(ISNULL(CedingCommissionOrig, 0)),
          @EDW_CededBrokerage_HK = SUM(ISNULL(CededBrokerageOrig, 0))
        FROM 
			#EDW_RSU_Measures 
		WHERE 
			source_key=10
        
	  --'Premium Premium EDW yesterday / EDW today' -- EDW value will be today's EDW value, Source will be yesterday's EDW value
        SET @EDW_PremiumTodayPremium_SG = @EDW_Premium_SG;
        SET @EDW_PremiumTodayPremium_HK = @EDW_Premium_HK;
  	
        DECLARE @YesterdayMidnight DATETIME ,
            @MostRecentAuditKey INT;
          
        SELECT  @YesterdayMidnight = DATEADD(ss, -1,
                                             ( CAST(dbo.getFormattedDateNoTime(GETDATE()) AS DATETIME) ));
    
    --Now get the audit result we want closest (earlier) to that time

		--SG
        SELECT @MostRecentAuditKey = MAX(ar.audit_key)
        FROM    dbo.audit_result ar
                JOIN #MeasureResults mr ON ar.measure_key = mr.measure_key
        WHERE   mr.measure_name = 'FGen Premium SG'
                AND ar.audit_datetime <= @YesterdayMidnight
				AND ar.edw_value<>0;
       
        SELECT  @EDW_PremiumYesterdayPremium_SG = edw_value
        FROM    dbo.audit_result
        WHERE   audit_key = @MostRecentAuditKey;

		-- HK
        SELECT  @MostRecentAuditKey = MAX(ar.audit_key)
        FROM    dbo.audit_result ar
                JOIN #MeasureResults mr ON ar.measure_key = mr.measure_key
        WHERE   mr.measure_name = 'FGen Premium HK'
                AND ar.audit_datetime <= @YesterdayMidnight
				AND ar.edw_value<>0;
       
        SELECT  @EDW_PremiumYesterdayPremium_HK = edw_value
        FROM    dbo.audit_result
        WHERE   audit_key = @MostRecentAuditKey;
              
		-- End Underwriting section
		
		-- Write the values stored in variables to our temporary table in preparation to write to the audit results table
        
        UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_Premium_SG ,0.00)
        WHERE   measure_name = 'FGen Premium SG';
		
        UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_PremiumTodayPremium_SG,0.00) ,
                src_value = ISNULL(@EDW_PremiumYesterdayPremium_SG,0.00)
        WHERE   measure_name = 'FGen Premium SG EDW yesterday / EDW today'; 
    
        UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_CededPremium_SG ,0.00)
        WHERE   measure_name = 'FGen Ceded Premium SG';

        UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_Brokerage_SG ,0.00)
        WHERE   measure_name = 'FGen Brokerage SG';
		
        UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_CededBrokerage_SG ,0.00)
        WHERE   measure_name = 'FGen Ceded Brokerage SG';
		    
        UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_Commission_SG ,0.00)
        WHERE   measure_name = 'FGen Commission SG';

		UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_CededCommission_SG ,0.00)
        WHERE   measure_name = 'FGen Ceded Commission SG';

    -- HK
        UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_Premium_HK ,0.00)
        WHERE   measure_name = 'FGen Premium HK';

        UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_PremiumTodayPremium_HK,0.00) ,
                src_value = ISNULL(@EDW_PremiumYesterdayPremium_HK,0.00)
        WHERE   measure_name = 'FGen Premium HK EDW yesterday / EDW today'; 
    
        UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_CededPremium_HK ,0.00)
        WHERE   measure_name = 'FGen Ceded Premium HK';

        UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_Brokerage_HK ,0.00)
        WHERE   measure_name = 'FGen Brokerage HK';

        UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_CededBrokerage_HK ,0.00)
        WHERE   measure_name = 'FGen Ceded Brokerage HK';

        UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_Commission_HK ,0.00)
        WHERE   measure_name = 'FGen Commission HK';
    
        UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_CededCommission_HK ,0.00)
        WHERE   measure_name = 'FGen Ceded Commission HK';

-- Claims
        UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_GrossPaidClaim_SG ,0.00)
        WHERE   measure_name = 'FGen Gross Loss ALAE Paid SG' ;

        UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_GrossReserve_SG,0.00)
        WHERE   measure_name = 'FGen Gross Loss ALAE Reserves SG';

        UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_CededPaidClaim_SG ,0.00)
        WHERE   measure_name = 'FGen Ceded Loss ALAE Paid SG';

        UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_CededReserve_SG,0.00)
        WHERE   measure_name = 'FGen Ceded Loss ALAE Reserves SG';
	
        UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_GrossPaidClaim_HK ,0.00)
        WHERE   measure_name = 'FGen Gross Loss ALAE Paid HK' ;

        UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_GrossReserve_HK,0.00)
        WHERE   measure_name = 'FGen Gross Loss ALAE Reserves HK';

        UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_CededPaidClaim_HK  ,0.00)
        WHERE   measure_name = 'FGen Ceded Loss ALAE Paid HK';

        UPDATE  #MeasureResults
        SET     edw_value = ISNULL(@EDW_CededReserve_HK,0.00)
        WHERE   measure_name = 'FGen Ceded Loss ALAE Reserves HK';												
        
    -- Calculate the difference between the sources
        UPDATE  #MeasureResults
        SET     diff_between_edw_and_src = ( ( edw_value - src_value )
                                             - known_variance );
   
		--Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
		-- and the new values inserted as part of the same task.
    	--SELECT * FROM #MeasureResults
    	
        BEGIN TRANSACTION; 
	  
        UPDATE  ar
        SET     ar.is_current = 0
      --SELECT ar.is_current
        FROM    dbo.audit_result ar
                JOIN #MeasureResults mr ON ar.measure_key = mr.measure_key
        WHERE   ar.is_current = 1;

        INSERT  INTO dbo.audit_result
                ( measure_key ,
                  audit_datetime ,
                  edw_value ,
                  src_value ,
                  known_variance ,
                  diff_between_edw_and_src ,
                  is_current
                )
                SELECT DISTINCT
                        measure_key ,
                        @vdt_process_start_datetime AS audit_datetime ,
                        edw_value ,
                        src_value ,
                        known_variance ,
                        diff_between_edw_and_src ,
                        1 AS is_current
                FROM    #MeasureResults;
				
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

    END CATCH;	


