-- Database: EDW_PREPROD
-- Schema: edw2
-- Procedure: usp_load_TDS_DIRECT_UL


CREATE PROCEDURE edw2.usp_load_TDS_DIRECT_UL
	
AS
    SET NOCOUNT ON;

    DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY

        BEGIN TRANSACTION;

		--SELECT DISTINCT UL.audit_number
  --      INTO #missing_rs_audit_numbers
  --      FROM 
		--	EDW_STAGING.genius.ul UL LEFT OUTER JOIN
		--	EDW_PREPROD.edw2.TDS_DIRECT_UL TDS ON 
		--		UL.audit_number COLLATE DATABASE_DEFAULT =TDS.audit_number 
  --      WHERE 
		--	TDS.source_key IS NULL
		DELETE FROM EDW_PREPROD.edw2.TDS_DIRECT_UL WHERE audit_number IS NOT NULL;

		INSERT INTO EDW_PREPROD.edw2.TDS_DIRECT_UL
		(
		   [TRANSACTION_DATE]
		  ,[TRANSACTION_REF]
		  ,[UL_CARRIER]
		  ,[DIRECT_MASTER_POLICY]
		  ,[UL_PREMIUM]
		  ,[UL_RATE_PER_MILLION]
		  ,[UL_CD]
		  ,[LIMIT]
		  ,[PER_OCC]
		  ,[ATTACHMENT]
		  ,[COMP_OPS_AGG]
		  ,[EFF_DATE]
		  ,[EXPIRY_DATE]
		  ,[LIMIT_PER_LOC]
		  ,[DEFENSE_IN_OUT]
		  ,[GN]
		  ,[UL_POL_NBR]
		  ,[DESCRIPTION]
		  ,[POL_CURR]
		  ,[FF]
		  ,[POLICY_FORM]
		  ,[PART_OF1]
		  ,[ANNUAL_AGGREGATE]
		  ,[AGGREGATE_LIMIT]
		  ,[OTHER_AGGREGATE]
		  ,[UL_VERSION]
		  ,[UL_START_DATE]
		  ,[UL_END_DATE]
		  ,[AUDIT_NUMBER]
		  ,[SOURCE_KEY]	
		  ,[INSERT_DATETIME]		
		) 

			SELECT
			   getdate() as [TRANSACTION_DATE]
			  ,MasterPolicyNumber as [TRANSACTION_REF]
			  ,ul_carr.BE_ID as UL_CARRIER
			  ,sect_det.OLD_BE_ID as DIRECT_MASTER_POLICY			  
			  ,[Premium] as [UL_PREMIUM]
			  ,[RatePerMill] as [UL_RATE_PER_MILLION]			  
			   , UL_CD as [UL_CD]
			  ,[Limit] as [LIMIT]
			  ,[PerOcc] as [PER_OCC]
			  ,[Attachment] as [ATTACHMENT]
			  ,[CompletedOpsAgg] as [COMP_OPS_AGG]
			  ,[EffectiveDate] as [EFF_DATE]
			  ,[ExpiryDate] as [EXPIRY_DATE]
			  ,[LimitPerLoc] as [LIMIT_PER_LOC]
			  ,[DefenseInOut] as [DEFENSE_IN_OUT]
			  ,[GN] as [GN]
			  ,[ULPolNum] as [UL_POL_NBR]
			  ,[Decription] as [DESCRIPTION]
			  ,[PolicyCurr] as [POL_CURR]
			  ,[FF] as [FF]
			  ,[PolicyForm] as [POLICY_FORM]
			  ,[PartOf] as [PART_OF1]
			  ,[AnnualAggregate] as [ANNUAL_AGGREGATE]
			  ,[AggregateLimit] as [AGGREGATE_LIMIT]
			  ,[OtherAggregate] as [OTHER_AGGREGATE]
			  ,[UL_Vers_Nbr] as [UL_VERSION]
			  ,[UL_Start_Date] as [UL_START_DATE]
			  ,[UL_End_Date] as [UL_END_DATE]	
			  ,[AUDIT_NUMBER] as [AUDIT_NUMBER]	
			  ,'2' as [SOURCE_KEY]	
			  ,getdate() as [INSERT_DATETIME]			
			from 
				EDW_STAGING.GENIUS.UL K0
				LEFT JOIN [EDW_PREPROD].cognos.[ATT_PLCY_SECT_DET] sect_det ON K0.UL_SECT_DETL_CD COLLATE DATABASE_DEFAULT = sect_det.PLCY_SECT_DET_CD 
				AND sect_det.end_date = '9999-12-31 00:00:00.000'
				LEFT JOIN [EDW_PREPROD].[dbo].[ATT_UL_CARRIER_EDW] ul_carr ON K0.ULCarrierCode COLLATE DATABASE_DEFAULT = ul_carr.UL_CARRIER_CODE 
				AND ul_carr.end_date = '9999-12-31 00:00:00.000'
			WHERE     1 = 1
				--AND K0.audit_number IN
				--(
				--	SELECT audit_number FROM #missing_rs_audit_numbers
				--)
				;
		
        

        /*Gather info for etl_controller*/

        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                            @vn_max_event_id
                                        );

        SELECT @vdt_data_datetime =
        (
            SELECT sql_date FROM ETL.dbo.day WHERE today = 1
        );

		ENDPROC:
			SET @vdt_process_end_datetime  =  CURRENT_TIMESTAMP

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message
            = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
              + CAST(@vn_max_event_id AS VARCHAR) + '.';
		
		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;

        /*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name,
            @user_message = @vs_user_message,
            @status = 0,
            @remedy = 'Contact EDW team';

        /*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

    END CATCH;

