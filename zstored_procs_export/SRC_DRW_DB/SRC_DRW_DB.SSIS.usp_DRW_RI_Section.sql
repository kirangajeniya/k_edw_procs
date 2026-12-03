-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_RI_Section


CREATE PROCEDURE SSIS.usp_DRW_RI_Section
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_DRW_RI_Section
	**		Desc:	add description here



				07/24/2009		rmotiani
				 1/2/13			rmm			template
				 1/30/13		tap			performance tune
				 
				 
	**
	******************************************************************************/

    SET NOCOUNT ON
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
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		
			TRUNCATE TABLE EDW_Staging.dbo.MAP_DRW_SECTION_RI

			INSERT INTO EDW_Staging.dbo.MAP_DRW_SECTION_RI
			select 
			PolicyCode			= 'DRI_' + replicate('0',6-len(RI.TREATY_ID)) + RI.TREATY_ID + '_' + RI.LAYER_NUM ,
			SectionCode			= 'DRI_' + convert(varchar(20),replicate('0',6-len(RI.TREATY_ID))+RI.TREATY_ID) + replicate('0',2-len(RI.LAYER_NUM))+RI.LAYER_NUM ,--'01',
			SectionName			= TREATYLAYERDESC,
			SectionStatus		= 'Current',
			SectionType			= 'Liability - Single Section',
			SectionStartDate	= case when month(RI.TREATYEFFDATE) < 10 then '0' else '' end + convert(varchar(2),month(RI.TREATYEFFDATE)) + '/' + case when day(RI.TREATYEFFDATE) < 10 then '0' else '' end + convert(varchar(2),day(RI.TREATYEFFDATE)) + '/' + convert(varchar(4),year(RI.TREATYEFFDATE))   + ' 00:00:00.000'
			from 
				SRC_DRW_DB.dbo.V_EDW_RI_TREATY RI

			TRUNCATE TABLE EDW_Staging.dbo.STG_CBE_Section_DRW_RI

			INSERT INTO EDW_Staging.dbo.STG_CBE_Section_DRW_RI
			SELECT * FROM EDW_Staging.dbo.MAP_DRW_SECTION_RI

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

