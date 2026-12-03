-- Database: EDW_Staging
-- Schema: Dragon
-- Procedure: usp_load_ClaimSection


CREATE PROCEDURE [Dragon].[usp_load_ClaimSection]
AS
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

		/*--set Source key --*/
		DECLARE @source_key TINYINT
		SELECT @source_key = source_key 
		FROM insight.dbo.sources WITH (NOLOCK)
		WHERE source_name = 'Dragon'
        
		/*delete table before load*/
		DELETE EDW_Staging.Dragon.ClaimSection 
		WHERE source_key = @source_key 

		Declare @NumberOfdays int
		Set @NumberOfDays=(SELECT	control_value_int 
							FROM	EDW_PREPROD.EDW2.BUILD_CONTROL
							WHERE	control_name='edw2_dragon_days_to_stage');

				INSERT  INTO EDW_Staging.Dragon.ClaimSection
				(
				     CLM_CD
					,SECT_CD
					,SECT_NAME
					,UALN_TYP
					,PART_GRP_NUM
					,MJR_PART_TYP_CD
					,MJR_PART_TYP
					,MVMT1_TYP1_LST_MVD_CD
					,MVMT2_TYP1_LST_MVD_CD
					,MVMT3_TYP1_LST_MVD_CD
					,AUTH_BY_CD
					,source_key
				)			

				 SELECT DISTINCT                     
						 'D' + LTRIM(RTRIM(CLAIM_ID)) + LTRIM(RTRIM(CLAIMANT_ID)) AS CLM_CD						
						,'D' + LTRIM(RTRIM(CLAIM_ID)) + LTRIM(RTRIM(CLAIMANT_ID)) AS SECT_CD
						,'Darwin Claim Section' AS SECT_NAME
						,'Uncoded' AS UALN_TYP
						,'Uncoded' AS PART_GRP_NUM
						,'-9999' AS MJR_PART_TYP_CD
						,'Uncoded' AS MJR_PART_TYP
						,1 AS MVMT1_TYP1_LST_MVD_CD
						,1 AS MVMT2_TYP1_LST_MVD_CD
						,1 AS MVMT3_TYP1_LST_MVD_CD
						,examiner_code AS AUTH_BY_CD
						,@source_key AS source_key
				
					FROM	SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER
					WHERE DATE_LAST_UPDATED >= DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@NumberOfDays,GETDATE())), 0)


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

