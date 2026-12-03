-- Database: EDW_Staging
-- Schema: premium_hk
-- Procedure: usp_load_dm_datastandard_premium_mapdata


CREATE PROCEDURE premium_hk.usp_load_dm_datastandard_premium_mapdata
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

		--populate new incoming class into the DM_DataStandard.premium.map_premium_lob
		INSERT INTO DM_DataStandard.premium.MAP_PREMIUM_LOB
		(
				ProductGroupCode,
				ProductGroupName,
				ProductDepartmentCode,
				ProductDepartmentName,
				SectionCode,
				SectionName,
				EDWSectionCode,
				source_key,
				isclass,
				ispoltyp
		)
		SELECT 
				'-9999' AS ProductGroupCode ,
				'Uncoded' AS ProductGroupName ,
				'-9999' AS ProductDepartmentCode ,
				'Uncoded' AS ProductDepartmentName ,
				LTRIM(RTRIM(c.class)) AS SectionCode ,
				LTRIM(RTRIM(c.clsdes)) AS SectionName ,
				LTRIM(RTRIM(c.class))+'_HK' AS EDWSectionCode ,
				7 AS source_key,
				1 AS isclass,
				(CASE WHEN pt.poltyp IS NULL THEN 0 ELSE 1 END) AS ispoltyp
		FROM 
				AW_SRC.premium_hongkong.xmm016 c
				LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB l ON l.SectionCode = c.class AND l.source_key = 7
				LEFT JOIN AW_SRC.premium_hongkong.xmm031 pt ON pt.poltyp = c.class
		WHERE
				l.SectionCode IS NULL ;

		--populate new incoming poltyp into the DM_DataStandard.premium.map_premium_lob
		INSERT INTO DM_DataStandard.premium.MAP_PREMIUM_LOB
		(
				ProductGroupCode,
				ProductGroupName,
				ProductDepartmentCode,
				ProductDepartmentName,
				SectionCode,
				SectionName,
				EDWSectionCode,
				source_key,
				isclass,
				ispoltyp
		)
		SELECT 
				'-9999' AS ProductGroupCode ,
				'Uncoded' AS ProductGroupName ,
				'-9999' AS ProductDepartmentCode ,
				'Uncoded' AS ProductDepartmentName ,
				LTRIM(RTRIM(pt.poltyp)) AS SectionCode ,
				LTRIM(RTRIM(pt.poldes)) AS SectionName ,
				LTRIM(RTRIM(pt.poltyp))+'_HK' AS EDWSectionCode ,
				7 AS source_key,
				(CASE WHEN c.class IS NULL THEN 0 ELSE 1 END) AS isclass,
				1 AS ispoltyp
		FROM 
				AW_SRC.premium_hongkong.xmm031 pt
				LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB l ON l.SectionCode = pt.poltyp AND l.source_key = 7
				LEFT JOIN AW_SRC.premium_hongkong.xmm016 c ON pt.poltyp = c.class
		WHERE
				l.SectionCode IS NULL ;
        

				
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
