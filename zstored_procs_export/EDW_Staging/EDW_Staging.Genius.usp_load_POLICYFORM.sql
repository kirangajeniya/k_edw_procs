-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_POLICYFORM



CREATE   PROCEDURE  [Genius].[usp_load_POLICYFORM]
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

		TRUNCATE TABLE [genius].[POLICYFORM]


            INSERT INTO [genius].[POLICYFORM](PolicyFormCode,PolicyFormName)
SELECT DISTINCT CVVG01 + CVV243 AS PolicyFormCode, CVV235 AS PolicyFormName
 FROM SRC_GENIUS_DB.dbo.ZHCVDF00 
 WHERE CVVG01 = 'PF'
 --ORDER BY (CVVG01 + CVV243), CVV235
 
 /*
 --old version
 select distinct t1.MEMA2W, t1.MEMA2V, t2.AVVLCD, t2.AVAVCD, t2.AVAVDS   from (
 SELECT  DISTINCT ZUME.MEMA2W, ZUME.MEMA2V 
 FROM SRC_GENIUS_DB.dbo.SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ZUME
 WHERE len(MEMA2W) > 1  or  len(MEMA2V) > 1 
 UNION ALL
 SELECT  DISTINCT ZUMA.MAMA2W, ZUMA.MAMA2V 
 FROM SRC_GENIUS_DB.dbo.SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA
 WHERE len(MAMA2W) > 1  or  len(MAMA2V) > 1 
 and ZUMA.MAMA2W + ZUMA.MAMA2V not in (
 SELECT  DISTINCT ZUME.MEMA2W + ZUME.MEMA2V FROM SRC_GENIUS_DB.dbo.SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ZUME
 )) t1
 LEFT OUTER JOIN
 "ZHAVDF00_Value" AS t2 ON  RTRIM(LTRIM(t1.MEMA2W)) = t2.AVVLCD AND RTRIM(LTRIM(t1.MEMA2V)) = t2.AVAVCD
 order by 1,2
 */

            INSERT INTO [genius].[POLICYFORM](PolicyFormCode,PolicyFormName) VALUES ('-9999','Uncoded')



------------------------------------------------------------------------------------
		
		SELECT @vn_rows_processed = COUNT(*) FROM [genius].[POLICYFORM]
	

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
	

