-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_dm_datastandard_premium_mapdata


CREATE PROCEDURE dbo.usp_load_dm_datastandard_premium_mapdata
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

		--Stage new incoming class-prfcde combinations into the DM_DataStandard.premium.map_sectiondetail_lob
		--premium sg
		INSERT INTO DM_DataStandard.premium.map_sectiondetail_lob
		SELECT 

			   pf.prod_group_code,
			   pf.prod_group_name,
			   pf.prod_dept_code,
			   pf.prod_dept_name,
			   new.class,
			   new.prfcde
		FROM 
				(
				SELECT	DISTINCT
						r.class ,
						r.prfcde
				FROM	AW_SRC.premium_singapore.uwm120 r 
				WHERE	ISNULL(r.prfcde,'') != ''
						AND NOT EXISTS (SELECT 1 FROM DM_DataStandard.premium.map_sectiondetail_lob l3 WHERE l3.class = r.class AND l3.profitcenter = r.prfcde)
				) new
				LEFT JOIN DM_DataStandard.premium.map_profitcenter_l3 pf ON pf.prfcde = new.prfcde;
		
		--premium lb
        INSERT INTO DM_DataStandard.premium.map_sectiondetail_lob
				SELECT 

			   pf.prod_group_code,
			   pf.prod_group_name,
			   pf.prod_dept_code,
			   pf.prod_dept_name,
			   new.class,
			   new.prfcde
		FROM 
				(
				SELECT	DISTINCT
						r.class ,
						r.prfcde
				FROM	AW_SRC.premium_labuan.uwm120 r 
				WHERE	ISNULL(r.prfcde,'') != ''
						AND NOT EXISTS (SELECT 1 FROM DM_DataStandard.premium.map_sectiondetail_lob l3 WHERE l3.class = r.class AND l3.profitcenter = r.prfcde)
				) new
				LEFT JOIN DM_DataStandard.premium.map_profitcenter_l3 pf ON pf.prfcde = new.prfcde;
	
				
        SET @vn_rows_processed = ROWCOUNT_BIG();

        		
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
