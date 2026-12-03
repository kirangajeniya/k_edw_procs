-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_LineOfBusiness



CREATE   PROCEDURE  [Genius].[usp_load_LineOfBusiness]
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

		TRUNCATE TABLE Genius.LineOfBusiness

        INSERT INTO Genius.LineOfBusiness (
			[LineOfBusinessCode],
			[LineOfBusinessName]
		) 		
		SELECT  TRIM(Z_SDE.ENC2CD)
		,CASE WHEN LEN(TRIM(Z_C2.C2C2DS)) < 0 or TRIM(Z_C2.C2C2DS) is null THEN 'Uncoded' ELSE TRIM(Z_C2.C2C2DS) END
		FROM src_genius_db.dbo.ZUENDF00_SectionDetEndorsement AS Z_SDE 
		LEFT OUTER JOIN src_genius_db.dbo.ZHC2DF00_Class2 AS Z_C2 ON Z_SDE.ENC2CD = Z_C2.C2C2CD 
		WHERE enc2cd <>''
		--use NOT IN so we overwrite any matching LOB codes that are in ZHC2DF00_Class2 (with no name, e.g. PR03) with the the ZHC3DF00_Class3 entry
		AND Z_SDE.ENC2CD NOT IN (SELECT  Z_SDE.ENC3CD
		FROM src_genius_db.dbo.ZUENDF00_SectionDetEndorsement AS Z_SDE
		JOIN src_genius_db.dbo.ZHC3DF00_Class3 AS Z_C3 ON Z_SDE.ENC3CD = Z_C3.C3C3CD 
		WHERE ENC3CD <>''
		AND ENPRCO IN ('CASTCQ', 'CASTC')  -- make this as restrictive as possible to reduce risk
		GROUP BY Z_SDE.ENC3CD, Z_C3.C3C3DS
		)
		UNION
		SELECT  TRIM(Z_SDE.ENC3CD)
		,CASE WHEN LEN(TRIM(Z_C3.C3C3DS)) < 0 or TRIM(Z_C3.C3C3DS) is null THEN 'Uncoded' ELSE TRIM(Z_C3.C3C3DS) END
		FROM src_genius_db.dbo.ZUENDF00_SectionDetEndorsement AS Z_SDE
		JOIN src_genius_db.dbo.ZHC3DF00_Class3 AS Z_C3 ON Z_SDE.ENC3CD = Z_C3.C3C3CD 
		WHERE ENC3CD <>''
		AND ENPRCO IN ('CASTCQ', 'CASTC')
		GROUP BY Z_SDE.ENC3CD, Z_C3.C3C3DS

		INSERT INTO Genius.LineOfBusiness (
			[LineOfBusinessCode],
			[LineOfBusinessName]
		)
		VALUES ('-9999','Uncoded')

------------------------------------------------------------------------------------
		
		SELECT @vn_rows_processed = COUNT(*) FROM [EDW_Staging].Genius.LineOfBusiness
	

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
	

