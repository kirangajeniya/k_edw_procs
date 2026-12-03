-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_eBao


CREATE PROCEDURE [dbo].[audit_eBao]
AS /*****************************************************************************
	**		Name:	dbo.audit_eBao
	**		Desc:	Writes eBao values to edw_staging.dbo.audit_results.
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
			05/04/2022  Punna Reddy    		eBao EDW  audit proc- Initial Version
	**      05/2023     Punna Reddy         eBao HK EDW Audits CDP-243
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
        	  
	-- Claims measures
    DECLARE @EDW_GrossPaidClaim	MONEY = 0;
	DECLARE @EDW_CededPaidClaim	MONEY = 0;
	DECLARE @EDW_GrossReserve	MONEY = 0;
	DECLARE @EDW_CededReserve	MONEY = 0;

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
	
	IF EXISTS ( SELECT * FROM tempdb.dbo.sysobjects WHERE id = OBJECT_ID('tempdb.dbo.#MeasureResultseBaoSource') )
    DROP TABLE #MeasureResultseBaoSource;  
    
    CREATE TABLE #MeasureResultseBaoSource
        (
          measure_key		INT NOT NULL ,
          measure_name		NVARCHAR(100) NOT NULL ,
          known_variance	MONEY NULL ,
          src_value			MONEY NULL 
        );

   
    BEGIN TRY
		-- Set the error message to describe the next step
		SET @vs_user_message = 'Error getting measure details.';

		DECLARE @eBao_audit_source DATETIME;

		SELECT @eBao_audit_source = MAX(audit_datetime)
		FROM dbo.audit_result ar
			JOIN dbo.audit_measure am
				ON am.measure_key = ar.measure_key
		WHERE ar.is_current = 1
			  AND am.measure_name = 'eBao Gross Loss ALAE Paid';	  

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
		WHERE ar.audit_datetime IN (@eBao_audit_source)
		) 
		INSERT INTO #MeasureResultseBaoSource
				( 
					measure_key,
					measure_name ,
					known_variance ,
					src_value
				)		
            SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='eBao Gross Loss ALAE Paid' AND audit_datetime=@eBao_audit_source UNION 
			SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='eBao Gross Loss ALAE Reserves' AND audit_datetime=@eBao_audit_source UNION 
			SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='eBao Ceded Loss Paid' AND audit_datetime=@eBao_audit_source UNION 
			SELECT measure_key, measure_name,NULL AS KnownVar, src_value   FROM AuditQry WHERE measure_name='eBao Ceded Loss Reserves' AND audit_datetime=@eBao_audit_source

		--Look up the measure key. Try to ensure we only get one record even if there is more than one marked active (an error in the table)
				INSERT  INTO #MeasureResults
					SELECT DISTINCT
					measure_key		= am.measure_key ,
					measure_name	= am.measure_name ,
					known_variance	= ISNULL(akv.known_variance, 0) ,
					edw_value		= 0 ,
					src_value		= eBSource.src_value ,
					diff_between_edw_and_src = 0 
			FROM    dbo.audit_measure	AS am
					LEFT JOIN dbo.audit_known_variance	AS akv	ON  am.measure_key = akv.measure_key
																AND GETDATE() BETWEEN akv.start_datetime AND akv.end_datetime
																AND akv.is_active = 1
					LEFT JOIN #MeasureResultseBaoSource	AS eBSource	ON am.measure_key = eBSource.measure_key
			WHERE   GETDATE() BETWEEN am.start_datetime AND am.end_datetime
					AND am.is_active = 1
					AND am.measure_name IN
											(
											'eBao Gross Loss ALAE Paid',
											'eBao Gross Loss ALAE Reserves',
											'eBao Ceded Loss Paid',
											'eBao Ceded Loss Reserves'
											)
											;
		
		-- Set the error message to describe the next step
		SET @vs_user_message = 'Error calculating audit values.';  
		-- Get EDW Premium Claim values for all sources
		CREATE TABLE #EDW_RSC_Measures 
			(
				source_key			INT,
				GrossPaidClaim	DECIMAL(20,2),
				CededPaidClaim	DECIMAL(20,2),
				GrossReserve	DECIMAL(20,2),
				CededReserve	DECIMAL(20,2)
			)
		
		/* Change it to local currency multiply by EDW_PREPROD.whsusr.RS_DIRECT_CLAIM.RPTCURR1*/
		INSERT INTO #EDW_RSC_Measures
				(				
				source_key,
				GrossPaidClaim,
				CededPaidClaim,
				GrossReserve,
				CededReserve
				)
			SELECT
				rsc.source_key,
				SUM(RSC.CLM_PD_ORIG     ) AS GrossPaidClaim, 
				SUM(CLM_PD_RI_ORIG  ) AS CededPaidClaim, 
				SUM(CLM_RES_ORIG   ) AS GrossReserve, 
				SUM(CLM_RES_RI_ORIG ) AS CededReserve 
			FROM
				EDW_PREPROD.whsusr.RS_DIRECT_CLAIM	AS RSC
				INNER JOIN EDW_PREPROD.dbo.ATT_DAY_	AS trn	ON trn.BE_ID = RSC.ENTRY_DATE_DAY__OID
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT	AS POL		ON RSC.DIRECT_MSTR_PLCY_OID=POL.BE_ID
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI		AS RIPOL	ON RSC.CEDED_MSTR_PLCY_OID=RIPOL.BE_ID
				INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW			AS CLM		ON RSC.CLM_SECT_OID=CLM.BE_ID
			WHERE
				rsc.source_key = 17
				AND ISNULL(rsc.is_procede,0) = 0
			GROUP BY 
				rsc.source_key
				
	
	SELECT @EDW_GrossPaidClaim = SUM(ISNULL(GrossPaidClaim, 0)),
		   @EDW_CededPaidClaim = SUM(ISNULL(CededPaidClaim, 0)),
		   @EDW_GrossReserve = SUM(ISNULL(GrossReserve,0)),
		   @EDW_CededReserve = SUM(ISNULL(CededReserve, 0))
	FROM  #EDW_RSC_Measures 
	WHERE source_key=17
	
	-- Claims
    UPDATE #MeasureResults SET edw_value = @EDW_GrossPaidClaim	WHERE measure_name = 'eBao Gross Loss ALAE Paid' ;
	UPDATE #MeasureResults SET edw_value = @EDW_GrossReserve		WHERE measure_name = 'eBao Gross Loss ALAE Reserves';
	UPDATE #MeasureResults SET edw_value = @EDW_CededPaidClaim	WHERE measure_name = 'eBao Ceded Loss Paid';
	UPDATE #MeasureResults SET edw_value = @EDW_CededReserve		WHERE measure_name = 'eBao Ceded Loss Reserves';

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


	
