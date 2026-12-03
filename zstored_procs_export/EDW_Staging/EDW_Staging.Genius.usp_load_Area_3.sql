-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_Area_3



CREATE   PROCEDURE  [Genius].[usp_load_Area_3]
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

		TRUNCATE TABLE [genius].[Area_3]


            INSERT INTO [genius].[Area_3](Area_3_Cd,Area_3_Name)
            Select 
distinct
RTRIM(LTRIM(T1.State)) AS Area_3_Cd,
EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(ZHAAS.AAAADS, 'Uncoded') as Area_3_Name
from 
(
SELECT distinct
ZUME.MEMAA1 as Region,
ZUME.MEMAA2 as Country, 
ZUME.MEMAA3 as State
FROM SRC_GENIUS_DB..ZUMEDF00_MasterEndorsement ZUME
where ZUME.memaa1 <>''
union all
SELECT DISTINCT 
ZUEN.ENA1CD as Region, 
ZUEN.ENA2CD as Country, 
ZUEN.ENA3CD as State 
FROM  SRC_GENIUS_DB..ZUENDF00_SectionDetEndorsement ZUEN 
where ENA1CD<>' ') T1
left outer join 
SRC_GENIUS_DB..ZHAADF00_Area ZHAAR
on Region=ZHAAR.AAAACD
left outer join 
SRC_GENIUS_DB..ZHAADF00_Area ZHAAC
on Country=ZHAAC.AAAACD
left outer join 
SRC_GENIUS_DB..ZHAADF00_Area ZHAAS
on State=ZHAAS.AAAACD
where ZHAAS.AAAACD is not null
order by 1

            INSERT INTO [genius].[Area_3](Area_3_Cd,Area_3_Name) VALUES ('-9999','Uncoded')
			DELETE FROM [genius].[Area_3] WHERE Area_3_Cd = 'GA'



------------------------------------------------------------------------------------
		
		SELECT @vn_rows_processed = COUNT(*) FROM [genius].[Area_3]
	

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
	

