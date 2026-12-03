-- Database: EDW_Staging
-- Schema: Dragon
-- Procedure: usp_load_LossArea


CREATE PROCEDURE Dragon.usp_load_LossArea
AS 

    SET NOCOUNT ON
	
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

		TRUNCATE TABLE EDW_Staging.Dragon.LossArea;

		INSERT  INTO EDW_Staging.Dragon.LossArea
        ( LOSS_AREA_CD ,
          LOSS_AREA_NAME
        )
		SELECT DISTINCT 
			ISNULL(LTRIM(RTRIM(ACCIDENT_STATE)),'-9999') as LOSS_AREA_CD,
			CASE 
					WHEN LTRIM(RTRIM(ACCIDENT_STATE)) = 'FC' THEN 'Foreign Country'
				ELSE 
					ISNULL(LTRIM(RTRIM(ACCIDENT_STATE)),'Uncoded') 
				END as LOSS_AREA_NAME
		FROM 
			src_drw_db.dbo.V_EDW_CLAIM_MASTER
		WHERE ACCIDENT_STATE IS NOT NULL
		UNION
		SELECT DISTINCT 
			ISNULL(LTRIM(RTRIM(CLAIMCOUNTRY)),'-9999') as LOSS_AREA_CD,
			CASE 
					WHEN LTRIM(RTRIM(CLAIMCOUNTRY)) = 'FC' THEN 'Foreign Country'
				ELSE 
					ISNULL(LTRIM(RTRIM(CLAIMCOUNTRY)),'Uncoded') 
				END as LOSS_AREA_NAME
		FROM 
			src_drw_db.dbo.V_EDW_CLAIM_MASTER
		WHERE CLAIMCOUNTRY IS NOT NULL

		update dragon
		set loss_area_name = genius.loss_area_name
		  FROM EDW_Staging.Dragon.LossArea dragon
		  inner join EDW_Staging.dbo.STG_CLM_CBE_LossArea genius on genius.loss_area_cd = dragon.loss_area_cd
		
		UPDATE EDW_Staging.Dragon.LossArea
		set loss_area_name = 'ARAB EMIRATES'
		where loss_area_cd = 'AE'
						
		UPDATE EDW_Staging.Dragon.LossArea
		set loss_area_name = 'ANTARCTICA'
		where loss_area_cd = 'ANTAR'
						
		UPDATE EDW_Staging.Dragon.LossArea
		set loss_area_name = 'Armed Forces Pacific'
		where loss_area_cd = 'AP'
						
		UPDATE EDW_Staging.Dragon.LossArea
		set loss_area_name = 'MOLDOVA'
		where loss_area_cd = 'MOLDO'
						
		UPDATE EDW_Staging.Dragon.LossArea
		set loss_area_name = 'NEWFOUNDLAND AND LABRADOR'
		where loss_area_cd = 'NL'
						
		UPDATE EDW_Staging.Dragon.LossArea
		set loss_area_name = 'NUNAVUT'
		where loss_area_cd = 'NNT'
						
		UPDATE EDW_Staging.Dragon.LossArea
		set loss_area_name = 'PALESTINE'
		where loss_area_cd = 'PALES'
						
		UPDATE EDW_Staging.Dragon.LossArea
		set loss_area_name = 'VIRGIN ISLANDS'
		where loss_area_cd = 'VI'
						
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

        SET @vs_user_message = 'Error: Loading table_name between '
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

