-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_update_mpd_openbox_staging


CREATE PROCEDURE dbo.usp_update_mpd_openbox_staging
AS /*****************************************************************************
	**		Name:	dbo.usp_update_mpd_openbox_staging
	**		Desc:	Update MAP_POLICY_DIRECT from raw data
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2023/11/16	Vlad. Savchuk	Initial version
	******************************************************************************/

    SET NOCOUNT ON;
   -- SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION; 
 
 		DECLARE @current_accounting_period DATETIME = (SELECT TOP 1 current_partition_date FROM EDW_PREPROD.dbo.partition_manager)

		-- Fix 30 chars truncation of policy names

		DROP TABLE IF EXISTS #columnstore_helper
		CREATE TABLE #columnstore_helper (id int NOT NULL, INDEX c CLUSTERED COLUMNSTORE);

		UPDATE MPD
        SET
			PLCY_NAME = CONVERT(VARCHAR(50),PO.PolicyName),
			MSTR_PLCY_NAME = CONVERT(VARCHAR(50),PO.PolicyName)
		FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
			INNER JOIN EDW_Staging.openbox.Policy PO ON PO.PolicyCode COLLATE DATABASE_DEFAULT = MPD.MSTR_PLCY_CD AND --LEN(PO.PolicyName) > 30 AND 
				CONVERT(VARCHAR(50),PO.PolicyName COLLATE DATABASE_DEFAULT) <> CONVERT(VARCHAR(50),MPD.MSTR_PLCY_NAME)
			LEFT JOIN #columnstore_helper ON 1 = 0
        WHERE    
			MPD.source_key = 1 
			AND MPD.LAST_UPDT_DT >= @current_accounting_period
			AND MPD.MSTR_PLCY_NAME IS NOT NULL
			AND MPD.MSTR_PLCY_NAME <> 'Not classified at this level'

		UPDATE MPD
        SET
			PLCY_SECT_NAME = CONVERT(VARCHAR(50),PS.SectionName),
			MSTR_PLCY_NAME_1 = CONVERT(VARCHAR(50),PS.SectionName)
		FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
			INNER JOIN EDW_Staging.openbox.Section PS ON PS.SectionCode COLLATE DATABASE_DEFAULT = MPD.MSTR_PLCY_CD_1 AND --LEN(PS.SectionName) > 30 AND 
				CONVERT(VARCHAR(50),PS.SectionName COLLATE DATABASE_DEFAULT) <> CONVERT(VARCHAR(50),MPD.MSTR_PLCY_NAME_1)
			LEFT JOIN #columnstore_helper ON 1 = 0
        WHERE    
			MPD.source_key = 1 
			AND MPD.LAST_UPDT_DT >= @current_accounting_period
			AND MPD.MSTR_PLCY_NAME_1 IS NOT NULL
			AND MPD.MSTR_PLCY_NAME_1 <> 'Not classified at this level'
        
		UPDATE MPD
        SET
			MSTR_PLCY_NAME_2 = CONVERT(VARCHAR(50),SD.SectionDetailName)
		FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
			INNER JOIN EDW_Staging.openbox.SectionDetail SD ON SD.SectionDetailCode COLLATE DATABASE_DEFAULT = MPD.MSTR_PLCY_CD_2 AND --LEN(SD.SectionDetailName) > 30 AND
				CONVERT(VARCHAR(50), SD.SectionDetailName COLLATE DATABASE_DEFAULT) <> CONVERT(VARCHAR(50),MPD.MSTR_PLCY_NAME_2)
			LEFT JOIN #columnstore_helper ON 1 = 0
        WHERE    
			MPD.source_key = 1 
			AND MPD.LAST_UPDT_DT >= @current_accounting_period
			AND MPD.MSTR_PLCY_NAME_2 IS NOT NULL
			AND MPD.MSTR_PLCY_NAME_2 <> 'Not classified at this level'

		UPDATE MPD
        SET
			MSTR_PLCY_NAME_3 = CONVERT(VARCHAR(50),COV.CoverageName)
		FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
			INNER JOIN EDW_Staging.openbox.Coverage COV ON COV.CoverageCode COLLATE DATABASE_DEFAULT = MPD.MSTR_PLCY_CD_3 AND --LEN(COV.CoverageName) > 30 AND
				CONVERT(VARCHAR(50), COV.CoverageName COLLATE DATABASE_DEFAULT) <> CONVERT(VARCHAR(50),MPD.MSTR_PLCY_NAME_3)
			LEFT JOIN #columnstore_helper ON 1 = 0
        WHERE    
			MPD.source_key = 1 
			AND MPD.LAST_UPDT_DT >= @current_accounting_period
			AND MPD.MSTR_PLCY_NAME_3 IS NOT NULL
			AND MPD.MSTR_PLCY_NAME_3 <> 'Not classified at this level'
						
		DROP TABLE IF EXISTS #columnstore_helper

		UPDATE MPD
		SET
			PLCY_PUC = PUC.BE_ID, 
			PLCY_PUC_CD = PUC.PLCY_PUC_CD, 
			PLCY_PUC_NAME = PUC.BE_NAME
		FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
			INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_PUC PUC ON PUC.PLCY_PUC_CD = MPD.PUC_CD AND PUC.END_DATE = '9999-12-31'
		WHERE MPD.policy_source = 'OPENBOX' AND MPD.PLCY_PUC_CD <> MPD.PUC_CD

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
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


