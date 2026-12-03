-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_UA



CREATE   PROCEDURE  [Genius].[usp_load_UA]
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

		TRUNCATE TABLE Genius.UA

        INSERT INTO Genius.UA (
			[UACode],
			[UAName],
			[FirstName],
			[LastName]
		) 		
		SELECT DISTINCT
			TRIM(t1.MEMALU) as [USER_LAST_UPDT_CD]
			, case when LEN(t1.SRNAME) = 0 or t1.SRNAME is null then 'NoName' else (t1.SRNAME) end as [USR_LAST_UPDT_NAME]
			, case when LEN(t1.SRNAME) = 0 or t1.SRNAME is null then 'NoFirstName' when t1.SRNAME = 'Uncoded' then 'Uncoded'
			else LEFT(LTRIM(RTRIM(t1.SRNAME)),CHARINDEX(' ',LTRIM(RTRIM(t1.SRNAME)))) 
			 END as FirstName
			, case when LEN(t1.SRNAME) = 0 or t1.SRNAME is null then 'NoLastName'  when t1.SRNAME = 'Uncoded' then ''
			else CASE WHEN CHARINDEX(' ',RIGHT(LTRIM(RTRIM(t1.SRNAME)),LEN(LTRIM(RTRIM(t1.SRNAME))) - CHARINDEX(' ',LTRIM(RTRIM(t1.SRNAME))))) > 0 THEN
			LEFT(LTRIM(RTRIM(
			RIGHT(LTRIM(RTRIM(t1.SRNAME)),LEN(LTRIM(RTRIM(t1.SRNAME))) - CHARINDEX(' ',LTRIM(RTRIM(t1.SRNAME))))
			)),CHARINDEX(' ',LTRIM(RTRIM(
			RIGHT(LTRIM(RTRIM(t1.SRNAME)),LEN(LTRIM(RTRIM(t1.SRNAME))) - CHARINDEX(' ',LTRIM(RTRIM(t1.SRNAME))))
			))))
			ELSE RIGHT(LTRIM(RTRIM(t1.SRNAME)),LEN(LTRIM(RTRIM(t1.SRNAME))) - CHARINDEX(' ',LTRIM(RTRIM(t1.SRNAME)))) END 
			END as LastName
		FROM    ( SELECT DISTINCT
							Z_ME.MEMALU ,
							ISNULL(Z_U.SRNAME, 'Uncoded ') SRNAME
				  FROM      src_genius_db.dbo.ZUMEDF00_MasterEndorsement AS Z_ME
							LEFT OUTER JOIN src_genius_db.dbo.ZASRDF00_User AS Z_U ON Z_ME.MEMALU = Z_U.SRUSER
				  UNION ALL
				  SELECT DISTINCT
							NINACD MEMALU ,
							NANANM SRNAME
				  FROM      SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement
							INNER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name ON NINACD = NANACD
							INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ON MAMANU = NIMANU
																	  AND MAMASE = NIMASE
				  WHERE     1 = 1
							AND NINUCD = 'UWA'
							AND NINACD NOT IN ( SELECT DISTINCT
														MEMALU
												FROM    src_genius_db.dbo.ZUMEDF00_MasterEndorsement )
				) t1
		ORDER BY 1

		INSERT INTO Genius.UA (
			[UACode],
			[UAName],
			[FirstName],
			[LastName]
		)
		VALUES ('-9999','Uncoded','Uncoded','Uncoded')



------------------------------------------------------------------------------------
		
		SELECT @vn_rows_processed = COUNT(*) FROM [EDW_Staging].Genius.UA
	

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
	

