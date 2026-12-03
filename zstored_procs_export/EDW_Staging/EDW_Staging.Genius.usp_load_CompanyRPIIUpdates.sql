-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_CompanyRPIIUpdates



CREATE   PROCEDURE  [Genius].usp_load_CompanyRPIIUpdates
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

			/*
			Updates RPII Flag, ParentDBNUmber and effective dates
			on the CBE_Company Table
			*/


			DECLARE @tmp_CompanyCBE TABLE (
				pkDBNumber	nvarchar(50)PRIMARY KEY	     	     	
				,RPIIEffectiveFrom char(16)	     	     	
				,RPIIEffectiveTo	char(16)    	     	
				,UltimateDBNumber nvarchar(106)	 
				) 
	
			INSERT INTO @tmp_CompanyCBE
			SELECT DISTINCT    rpii.pkDBNumber --as pkDBNumber, 
						, CONVERT(char(16), rpii.RPIIEffectiveFrom, 20) --AS RPIIEffectiveFrom, 
						, CONVERT(char(16), rpii.RPIIEffectiveTo, 20) --AS RPIIEffectiveTo, 
						, rpii.UltimateDBNumber
	
				FROM         EDW_Staging.dbo.MAP_RPIIParty rpii 
						INNER JOIN 	EDW_Staging.Genius.Company 
						ON rpii.pkDBNumber = DunnandBradstreetNumber  
			
			UPDATE EDW_Staging.Genius.Company 
			SET RPIIEffectiveFrom='01/01/1900',
				RPIIEffectiveTo='01/01/1900',
				RPIIFlag='N',
				ParentDBNumber='-9999'

			-- RPII_Update_0
			UPDATE  EDW_Staging.Genius.Company 
			Set RPIIEffectiveFrom=T.RPIIEffectiveFrom
				,RPIIEffectiveTo=T.RPIIEffectiveTo
				,RPIIFlag='Y'
				,ParentDBNumber=T.UltimateDBNumber
				FROM EDW_Staging.Genius.Company
					INNER JOIN @tmp_CompanyCBE T
						ON T.pkDBNumber=DunnandBradstreetNumber			 	     	

			-- Updated DB Number to be Uncoded
			UPDATE    EDW_Staging.Genius.Company
			SET              DunnandBradstreetNumber = 'Uncoded'
			WHERE     (DunnandBradstreetNumber LIKE '0000%')
	
-----------------------------------------------------------------------------------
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
	

