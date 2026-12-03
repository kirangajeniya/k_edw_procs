-- Database: EDW_Staging
-- Schema: eBao_na
-- Procedure: usp_load_Actn



CREATE   PROCEDURE  [eBao_na].[usp_load_Actn]
AS

/*************************************************************************************************
**		Date:		    Author:					Description:
**		----------	------------	---------------------------------------
**		08/22/2024	Sonal Pathak    Initial development
**************************************************************************************************/
    SET NOCOUNT ON;
	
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

		TRUNCATE TABLE [eBao_na].[Actn]


        ;WITH actn AS(
			SELECT DISTINCT 'CS'+CASE  WHEN LEFT(TRIM(CLAIM.sev_code),1) = '1' THEN 'R'
										WHEN LEFT(TRIM(CLAIM.sev_code),1) = '2' THEN 'P'
										WHEN LEFT(TRIM(CLAIM.sev_code),1) = '3' THEN 'C'
										WHEN LEFT(TRIM(CLAIM.sev_code),1) = '4' THEN 'B'
										WHEN LEFT(TRIM(CLAIM.sev_code),1) = '5' THEN 'A'
										WHEN LEFT(TRIM(CLAIM.sev_code),1) = '6' THEN 'N'
										WHEN LEFT(TRIM(CLAIM.sev_code),1) = '7' THEN 'D'
										WHEN LEFT(TRIM(CLAIM.sev_code),1) = '8' THEN 'X'
										ELSE LEFT(TRIM(CLAIM.sev_code),1)						
									END ACTN_CD,
			TRIM(CLAIM.sev_code) AS ACTN_NAME 
			FROM AW_SRC.eBao_na.claim_t_clm_case AS CLAIM
			LEFT JOIN AW_SRC.eBao_na.claim_t_clm_object AS SUBCLAIM
				ON SUBCLAIM.case_id = CLAIM.case_id
				AND SUBCLAIM.region_source = CLAIM.region_source
			WHERE CLAIM.sev_code IS NOT NULL
			AND SUBCLAIM.STATUS_CODE IS NOT NULL
			AND UPPER(SUBCLAIM.STATUS_CODE) NOT IN ('FNOL', 'REJECTED','REJECT')
		) 
		INSERT INTO [eBao_na].[Actn](ACTN_CD,ACTN_NAME)
		SELECT ACTN_CD,ACTN_NAME
		FROM actn a
		WHERE NOT EXISTS (SELECT 1  FROM EDW_PREPROD.cognos.att_actn AS AA WHERE  AA.end_date='9999-12-31' AND aa.actn_cd = a.ACTN_CD);




------------------------------------------------------------------------------------
		
		SELECT @vn_rows_processed = COUNT(*) FROM [eBao_na].[Actn]
	

		/*Gather info for etl_controller*/
			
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

        SET @vs_user_message = 'Error: Loading table_name between '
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
	

