-- Database: EDW_Staging
-- Schema: premium_au
-- Procedure: usp_load_lineofbusiness


CREATE PROCEDURE premium_au.usp_load_lineofbusiness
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
		
		TRUNCATE TABLE EDW_Staging.premium_au.lineofbusiness;
		TRUNCATE TABLE EDW_Staging.premium_au.transactionlineofbusiness;

        BEGIN TRANSACTION 

		INSERT  INTO  EDW_Staging.premium_au.lineofbusiness
				( LineOfBusinessCode ,
				  LineOfBusinessName
				)
				SELECT DISTINCT
						lob.class ,
						LTRIM(RTRIM(LOB.clsdes)) AS clsdes
				FROM    AW_SRC.premium_australia.xmm016 LOB
				WHERE   1 = 1
						AND NOT EXISTS ( SELECT LineOfBusinessCode
										 FROM   EDW_Staging.premium_au.lineofbusiness lo
										 WHERE  lob.class = lo.LineOfBusinessCode )
						AND lob.class IS NOT NULL	;

		INSERT  INTO  EDW_Staging.premium_au.lineofbusiness
				( LineOfBusinessCode ,
				  LineOfBusinessName
				)
				SELECT DISTINCT
						poltyp AS class ,
						LTRIM(RTRIM(LOB.poldes)) AS clsdes
				FROM    AW_SRC.premium_australia.xmm031 LOB
				WHERE   1 = 1
						AND NOT EXISTS ( SELECT LineOfBusinessCode
										 FROM   EDW_Staging.premium_au.lineofbusiness lo
										 WHERE  poltyp = lo.LineOfBusinessCode )
						AND poltyp IS NOT NULL	;


		INSERT  INTO EDW_Staging.premium_au.transactionlineofbusiness
				( LineOfBusinessCode ,
				  LineOfBusinessName
				)
				SELECT DISTINCT
						lob.class ,
						LTRIM(RTRIM(LOB.clsdes)) AS clsdes
				FROM    AW_SRC.premium_australia.xmm016 LOB
				WHERE   1 = 1
						AND NOT EXISTS ( SELECT LineOfBusinessCode
										 FROM   EDW_Staging.premium_au.transactionlineofbusiness lo
										 WHERE  lob.class = lo.LineOfBusinessCode )
						AND lob.class IS NOT NULL	;

		INSERT  INTO EDW_Staging.premium_au.transactionlineofbusiness
				( LineOfBusinessCode ,
				  LineOfBusinessName
				)
				SELECT DISTINCT
						lob.poltyp AS class ,
						LTRIM(RTRIM(LOB.poldes)) AS clsdes
				FROM    AW_SRC.premium_australia.xmm031 LOB
				WHERE   1 = 1
						AND NOT EXISTS ( SELECT LineOfBusinessCode
										 FROM   EDW_Staging.premium_au.transactionlineofbusiness lo
										 WHERE  lob.poltyp = lo.LineOfBusinessCode )
						AND lob.poltyp IS NOT NULL	;

			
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


