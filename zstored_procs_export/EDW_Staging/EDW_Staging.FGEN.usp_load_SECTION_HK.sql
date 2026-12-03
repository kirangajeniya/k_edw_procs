-- Database: EDW_Staging
-- Schema: FGEN
-- Procedure: usp_load_SECTION_HK


CREATE PROCEDURE FGEN.usp_load_SECTION_HK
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

		/*Set Source Key*/
		DECLARE @source_key TINYINT
		SELECT @source_key = source_key 
		FROM insight.dbo.sources WITH (NOLOCK) 
		WHERE source_name = 'FGEN HONG KONG';
        
		/*delete table before load*/
		DELETE EDW_Staging.FGEN.Section 
		WHERE source_key = @source_key 	
		
        INSERT  INTO EDW_Staging.FGEN.Section
                ( 
				  PolicyCode ,
                  SectionCode ,
                  SectionName ,
                  SectionStatus ,
                  SectionType ,
                  SectionStartDate,
				  source_key
                )
          
		SELECT  DISTINCT 
				item.IUWP2_POL_NO AS PolicyCode ,
                item.IUWP2_POL_NO + '_' + item.IUWP2_ITEM_NO AS SectionCode ,
                ISNULL(class.IAXCL_DC, 'Uncoded') AS SectionName ,
                'Current' AS SectionStatus ,
                '-9999' AS SectionType ,
                DATEADD(DAY, item.IUWP2_ITEM_EFF_DT,CONVERT(DATETIME, '31-12-1799', 103)) AS SectionStartDate ,
                @source_key AS source_key
        FROM    
				AW_SRC.FGEN_HK.IUMPL2I AS item WITH ( NOLOCK )
                INNER JOIN AW_SRC.FGEN_HK.IUMPL2H AS itemh ON itemh.IUWP2_POL_NO = item.IUWP2_POL_NO
                                                              AND item.IUWP2_POL_ENDT_NO = itemh.IUWP2_LAST_POL_ENDT_NO
															  AND itemh.IUWP2_ITEM_NO = item.IUWP2_ITEM_NO
                LEFT JOIN AW_SRC.FGEN_HK.IAXMCLCD AS class WITH ( NOLOCK ) ON item.IUWP2_SECT_CL = class.IAXCL_CD  
				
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

