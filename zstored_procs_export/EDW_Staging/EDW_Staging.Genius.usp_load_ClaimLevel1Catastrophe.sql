-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_ClaimLevel1Catastrophe



CREATE   PROCEDURE  [Genius].[usp_load_ClaimLevel1Catastrophe]
AS

/*************************************************************************************************
**		Date:		    Author:					Description:
**		----------	------------	---------------------------------------
**		04/29/2020	RMG           Created the stored proc
**								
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

		TRUNCATE TABLE genius.ClaimLevel1Catastrophe

        INSERT INTO genius.ClaimLevel1Catastrophe(LVL1_CAT_CD,LVL1_CAT_NAME,LVL1_CAT_QUAL)
		SELECT DISTINCT RTRIM(LTRIM(zkff.FFFFCD)) as LVL1_CAT_CD, 
		 EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(zkff.FFFFDS,'Uncoded') as LVL1_CAT_NAME,
		 RTRIM(LTRIM(ZKFADF00_ClaimMaster.FAFA1Q)) as LVL1_CAT_QUAL
		 FROM SRC_GENIUS_DB.dbo.ZKFFDF00_Catastrophe zkff LEFT OUTER JOIN
							   SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ON zkff.FFFFCD = ZKFADF00_ClaimMaster.FAFA1C
		 WHERE     (zkff.FFFFCD <> ' ')

		INSERT INTO genius.ClaimLevel1Catastrophe(LVL1_CAT_QUAL,LVL1_CAT_NAME,LVL1_CAT_CD) VALUES ('Uncoded','Uncoded','-9999')

		UPDATE ivoscat
		set LVL1_CAT_NAME = geniuscat.LVL1_CAT_NAME,
		    LVL1_CAT_QUAL = geniuscat.LVL1_CAT_QUAL
		FROM EDW_Staging.Dragon.Level1Catastrophe ivoscat
			INNER JOIN EDW_Staging.Genius.ClaimLevel1Catastrophe geniuscat on ivoscat.LVL1_CAT_CD = geniuscat.LVL1_CAT_CD

		SELECT @vn_rows_processed = COUNT(*) FROM genius.ClaimLevel1Catastrophe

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
	
