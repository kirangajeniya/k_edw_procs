-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_SUBJECTIVITIES



CREATE   PROCEDURE  [Genius].usp_load_SUBJECTIVITIES
AS

/*************************************************************************************************
**		Date:		Author:					Description:
**		----------	------------	---------------------------------------
**		04/03/2020	CDA				Created the stored proc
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

							TRUNCATE TABLE [EDW_Staging].[Genius].[SUBJECTIVITIES]

							INSERT INTO [EDW_Staging].[Genius].[SUBJECTIVITIES]
									   ([SUBJ_PLCY_CD]
									   ,[SUBJ_CD]
									   ,[SUBJ_SEQ]
									   ,[SUBJ_NAME]
									   ,[SUBJ_PLCY_NBR]
									   ,[SUBJ_TXT]
									   ,[SUBJ_DUE_DT]
									   ,[SUBJ_ASSGND_TO]
									   ,[SUBJ_ENTRY_DT]
									   ,[SUBJ_ENTRY_TYP_CD]
									   ,[TRANSACTION_DATE]
									   ,[Policy_Transaction_date])

									SELECT DISTINCT ZUMA.MAMANU + ZUMA.MAMASE --as SUBJ_PLCY_CD 
														, DDEL.ELAFNB + DDEL.ELB4NB --as SUBJ_CD
														, DDEL.ELB4NB --AS SUBJ_SEQ
														, DDEL.ELAFNB --AS SUBJ_NAME
														, DDEY.EYAPTX --AS SUBJ_TXT 
														, DDEY.EYAOCD --AS SUBJ_PLCY_NBR 
														, DDEL.ELA0DT --AS TRANSACTION_DATE
														, DDEL.ELALCD --AS SUBJ_ENTRY_TYP_CD 
														, DDEL.ELAEVN --AS SUBJ_ASSGND_TO 
														, DDEL.ELAADT --AS SUBJ_DUE_DT

														, DDEL.ELASTM --AS TRANSACTION_DATE
														, DDEL.ELASTM --as [Policy_Transaction_date]

										FROM       src_genius_db.dbo.DDEYDF00 DDEY 
														INNER JOIN src_genius_db.dbo.DDELDF00 DDEL 
															ON DDEY.EYAFNB = DDEL.ELAFNB 
														INNER JOIN src_genius_db.dbo.ZUMADF00_Master ZUMA 
															ON ZUMA.MAPORF = DDEY.EYAOCD
										WHERE     (DDEL.ELALCD IN ('SUBJ01', 'SUBJ02', 'SUBJ03', 'SUBJ04', 'SUBJ99')) 
													AND DDEY.EYAOCD <> ''

										INSERT INTO Genius.SUBJECTIVITIES (
											SUBJ_PLCY_CD, SUBJ_CD, SUBJ_SEQ, SUBJ_NAME, SUBJ_PLCY_NBR, SUBJ_TXT, SUBJ_DUE_DT, 
											SUBJ_ASSGND_TO, SUBJ_ENTRY_DT, SUBJ_ENTRY_TYP_CD, TRANSACTION_DATE,Policy_Transaction_Date)
										VALUES     ('-9999', '-9999', '-9999', 'Uncoded', '-9999', 'Uncoded', 
													'01/01/1900', 'Uncoded', '01/01/1900', '-9999', '01/01/1900 00:00:00',
													'01/01/1900 00:00:00')

------------------------------------------------------------------------------------
		
		SELECT @vn_rows_processed = COUNT(*) FROM [EDW_Staging].[Genius].[SUBJECTIVITIES]
	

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
	

