-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_WORDINGS



CREATE   PROCEDURE  [Genius].usp_load_WORDINGS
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

						truncate table [EDW_Staging].Genius.[WORDINGS]

						INSERT INTO [EDW_Staging].Genius.[WORDINGS]
								   ([PLCY_WRDNG_CD]
								   ,[PLCY_WRDNG_NAME]
								   ,[WRDNG_CD]
								   ,[WRDNG_PLCY_CD]
								   ,[WRDNG_END_NBR]
								   ,[WRDNG_SEQ]
								   ,[WRDNG_DOC_CD]
								   ,[WRDNG_START_DT]
								   ,[WRDNG_END_DT]
								   ,[WRDNG_TXT]
								   ,[TRANS_DT])

									SELECT DISTINCT CWMANU+CWMASE+convert(varchar(50),CWCWPS)--PLCY_WRDNG_CD	
											 , replace(CWPWLN,',','')--PLCY_WRDNG_NAME	
											 , CWRWCD--WRDNG_CD		
											 , CWMANU+CWMASE--WRDNG_PLCY_CD	
											 , cwedno--WRDNG_END_NBR	
											 , cwcwps--WRDNG_SEQ
											 , isnull(cwdodc,'-9999')--WRDNG_DOC_CD	
											 ,  SRC_GENIUS_DB.dbo.udfConvertDateFromIbm(CWPWSD)--WRDNG_START_DT	
											 , SRC_GENIUS_DB.dbo.udfConvertDateFromIbm(CWPWED)--WRDNG_END_DT	
											 , replace(cwpwdt,',','')--WRDNG_TXT		
											 , SRC_GENIUS_DB.dbo.udfConvertDateFromIbm(CWPWSD)--TRANS_DATE		
											FROM SRC_GENIUS_DB.dbo.ZUCWDF00 
											where  CWRWCD <> ' ' 

						insert into edw_staging.Genius.WORDINGS
							(PLCY_WRDNG_CD, PLCY_WRDNG_NAME, WRDNG_CD, WRDNG_PLCY_CD, WRDNG_END_NBR, WRDNG_SEQ, WRDNG_DOC_CD, 
							WRDNG_START_DT, WRDNG_END_DT, WRDNG_TXT, TRANS_DT)
						VALUES     ('-9999', 'Uncoded', '-9999', '-9999', '-9999', '-9999', '-9999', 
									'01/01/1900', '01/01/1900', 'Uncoded', '01/01/1900')

------------------------------------------------------------------------------------
		
		SELECT @vn_rows_processed = COUNT(*) FROM [EDW_Staging].[Genius].WORDINGS
	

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
	

