-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_ClaimHandler



CREATE   PROCEDURE  [Genius].[usp_load_ClaimHandler]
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

    TRUNCATE TABLE [Genius].[ClaimHandler]


    INSERT  INTO [Genius].[ClaimHandler]
            ( CLM_HNDLR_CD ,
              CLM_HNDLR_NAME
            )

--ClaimHandlerUS
            SELECT DISTINCT
                    LTRIM(RTRIM(ZKFA.FAFAHC)) AS CLM_HNDLR_CD ,
                    EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(( CASE
                                                              WHEN CHARINDEX(',',
                                                              ZNNA.NANANM) > 0
                                                              THEN ( RIGHT(RTRIM(ZNNA.NANANM),
                                                              LEN(ZNNA.NANANM)
                                                              - CHARINDEX(',',
                                                              ZNNA.NANANM) - 1)
                                                              + ' '
                                                              + LEFT(ZNNA.NANANM,
                                                              CHARINDEX(',',
                                                              ZNNA.NANANM) - 1) )
                                                              ELSE ZNNA.NANANM
                                                              END ), 'Uncoded') AS CLM_HNDLR_NAME
            FROM    src_genius_db..ZKFADF00_ClaimMaster ZKFA
                    INNER JOIN src_genius_db..ZNNADF00_Name ZNNA ON ZKFA.FAFAHC = ZNNA.NANACD
                    INNER JOIN src_genius_db..ZUMADF00_Master ZUMA ON ZKFA.FAFANU = ZUMA.MAMANU
                                                       AND ZKFA.FAFASE = ZUMA.MAMASE
--ClaimHandler
    INSERT  INTO [Genius].[ClaimHandler]
            ( CLM_HNDLR_CD ,
              CLM_HNDLR_NAME
            )
            SELECT DISTINCT
                    LTRIM(RTRIM(FAFAL5 + FAFAV5)) AS CLM_HNDLR_CD ,
                    EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(s2.AVAVDS,
                                                              'Uncoded') AS CLM_HNDLR_NAME
            FROM    src_genius_db..ZKFADF00_ClaimMaster ZKFA
                    INNER JOIN src_genius_db..ZUMADF00_Master ZUMA ON ZKFA.FAFANU = ZUMA.MAMANU
                                                       AND ZKFA.FAFASE = ZUMA.MAMASE
                    LEFT OUTER JOIN src_genius_db..ZHAVDF00_Value s2 ON ZKFA.FAFAL5 = s2.AVVLCD
                                                         AND ZKFA.FAFAV5 = s2.AVAVCD
            WHERE   ZUMA.MACNCD NOT IN ( 'NUIC', 'AWAU' )
                    AND ( FAFAV5 <> ' ' )

            INSERT INTO [genius].[ClaimHandler](CLM_HNDLR_CD,CLM_HNDLR_NAME) VALUES ('-9999','Uncoded')



------------------------------------------------------------------------------------
		
		SELECT @vn_rows_processed = COUNT(*) FROM [genius].[ClaimHandler]
	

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
	

