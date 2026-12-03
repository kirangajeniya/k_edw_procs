-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_steadfast


CREATE PROCEDURE dbo.audit_steadfast
AS 

    SET NOCOUNT ON;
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
        	  

    DECLARE @EDW_Premium_SF MONEY = 0;
    DECLARE @EDW_Commission_SF MONEY = 0;
    DECLARE @EDW_Brokerage_SF MONEY = 0;
	
	DECLARE @EDW_GrossPaidClaim_SF MONEY = 0;
	DECLARE @EDW_GrossReserve_SF MONEY = 0;
   		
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
  

    BEGIN TRY   
    
		--Set the error message to describe the next step
        SET @vs_user_message = 'Error getting measure details.';

		DECLARE @steadfast_audit_source DATETIME;

		SELECT @steadfast_audit_source = MAX(audit_datetime)
		FROM dbo.audit_result ar
			JOIN dbo.audit_measure am
				ON am.measure_key = ar.measure_key
		WHERE ar.is_current = 1
			  AND am.measure_name = 'STEADFAST Premium';


    --Look up the measure key.
    --try to ensure we only get one record even if there is more than one marked active (an error in the table)
    --test this for duplicate measures
	
				INSERT  INTO #MeasureResults
                SELECT DISTINCT
                        am.measure_key AS measure_key ,
                        am.measure_name AS measure_name ,
                        ISNULL(akv.known_variance, 0) AS known_variance ,
                        0 AS edw_value ,
                        ISNULL(ar.src_value,0) AS src_value ,
                        0 AS diff_between_edw_and_src 
                FROM    dbo.audit_measure am
                        LEFT JOIN dbo.audit_known_variance akv ON am.measure_key = akv.measure_key
                                                              AND GETDATE() BETWEEN akv.start_datetime AND akv.end_datetime
                                                              AND akv.is_active = 1
                        LEFT JOIN dbo.audit_result ar ON ar.measure_key = am.measure_key AND ar.is_current = 1 AND ar.audit_datetime >= @steadfast_audit_source
                WHERE   GETDATE() BETWEEN am.start_datetime
                                  AND     am.end_datetime
                        AND am.is_active = 1
                        AND am.measure_name IN ( 
												'STEADFAST Premium',
												'STEADFAST Brokerage',
												'STEADFAST Commission',
												'STEADFAST Gross Loss ALAE Paid',
												'STEADFAST Gross Loss ALAE Reserves'
                                               );
    
	  -- Set the error message to describe the next step
        SET @vs_user_message = 'Error calculating audit values.';
    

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
				13 AS source_key,
				SUM(RSU.PREMIUM) AS PremiumOrig,
				SUM(RSU.CEDEDPREMIUM) AS CededPremiumOrig,
				SUM(RSU.BROKERAGE) AS BrokerageOrig,
				SUM(RSU.COMMISION) AS CommissionOrig,
				SUM(RSU.CEDING_COMMISSION) AS CedingCommissionOrig,
				SUM(RSU.CEDED_BROKERAGE) AS CededBrokerageOrig
			FROM
				EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING RSU 
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON RSU.DIRECT_MSTR_PLCY_OID=POL.BE_ID
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RIPOL ON RSU.CEDED_MSTR_PLCY_OID=RIPOL.BE_ID
			WHERE
				rsu.source_key =13;

		
			SELECT
			  @EDW_Premium_SF = SUM(ISNULL(PremiumOrig, 0)),
			  @EDW_Commission_SF = SUM(ISNULL(CommissionOrig, 0)),
			  @EDW_Brokerage_SF = SUM(ISNULL(BrokerageOrig,0))
			FROM 
				#EDW_RSU_Measures 
			WHERE 
				source_key=13;


			UPDATE  #MeasureResults
			SET     edw_value = @EDW_Premium_SF
			WHERE   measure_name = 'STEADFAST Premium';

			UPDATE  #MeasureResults
			SET     edw_value = @EDW_Commission_SF 
			WHERE   measure_name = 'STEADFAST Commission';

			UPDATE  #MeasureResults
			SET     edw_value = @EDW_Brokerage_SF 
			WHERE   measure_name = 'STEADFAST Brokerage';	

    
	 /*****claims Audits******/
	 CREATE TABLE #EDW_RSC_Measures 
			(
				source_key INT,
				GrossPaidClaimOrig DECIMAL(20,2),
				GrossReserveOrig DECIMAL(20,2)
			);
			INSERT INTO #EDW_RSC_Measures
				(				
				source_key,
				GrossPaidClaimOrig,
				GrossReserveOrig
				)
			SELECT
			    13 AS source_key,
				SUM(  CLM_PD_ORIG ) AS GrossPaidClaimOrig,
				SUM(CLM_RES_ORIG ) AS GrossReserveOrig
			FROM
				EDW_PREPROD.whsusr.RS_DIRECT_CLAIM RSC
				INNER JOIN EDW_PREPROD.dbo.ATT_DAY_ trn ON trn.BE_ID = RSC.ENTRY_DATE_DAY__OID
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON RSC.DIRECT_MSTR_PLCY_OID=POL.BE_ID
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RIPOL ON RSC.CEDED_MSTR_PLCY_OID=RIPOL.BE_ID
				INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON RSC.CLM_SECT_OID=CLM.BE_ID
			WHERE
				rsc.source_key = 13
				AND RSC.CLAIM_MVMT_TYPE_2_OID NOT IN ( '614230','614234')
			GROUP BY 
				rsc.source_key;


          	SELECT
          @EDW_GrossPaidClaim_SF = SUM(ISNULL(GrossPaidClaimOrig, 0)),
          @EDW_GrossReserve_SF = SUM(ISNULL(GrossReserveOrig,0))
        FROM 
			#EDW_RSC_Measures 
		WHERE 
			source_key=13

	    UPDATE  #MeasureResults
        SET     edw_value = @EDW_GrossPaidClaim_SF 
        WHERE   measure_name = 'STEADFAST Gross Loss ALAE Paid';
		
	    UPDATE  #MeasureResults
        SET     edw_value = @EDW_GrossReserve_SF 
        WHERE   measure_name = 'STEADFAST Gross Loss ALAE Reserves';
		
		/**End of claim Audits***/
		UPDATE  #MeasureResults
		SET     diff_between_edw_and_src = ( ( edw_value - src_value )
                                             - known_variance );

		SET @vs_user_message = 'Error updating audit values in EDW_Staging.dbo.audit_result.';
   
		--Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
		--and the new values inserted as part of the same task.
        BEGIN TRANSACTION; 
	  
        UPDATE  ar
        SET     ar.is_current = 0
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
