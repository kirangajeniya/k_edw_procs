-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_att_ul_carrier_edw



CREATE PROCEDURE dbo.usp_load_att_ul_carrier_edw
AS
    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50) 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN
        BEGIN TRY 
			BEGIN TRANSACTION 

			
			
				TRUNCATE TABLE [dbo].[ATT_UL_CARRIER_EDW]
			
				INSERT INTO [dbo].[ATT_UL_CARRIER_EDW]
					 SELECT * FROM [dbo].[ATT_UL_CARRIER] WHERE END_DATE = '12-31-9999'


			-- Cognos ATT_UL_CARRIER table is not available.

			--	INSERT INTO [dbo].[ATT_UL_CARRIER_EDW]
			--		   ([BE_ID]
			--		   ,[START_DATE]
			--		   ,[END_DATE]
			--		   ,[BE_NAME]
			--		   ,[UL_CARRIER_CODE]
			--		   ,[CARRIERGROUP]
			--		   ,[KNOWNAS]
			--		   ,[COMPANYLEGALNAME]
			--		   ,[ADDRESSLINE1]
			--		   ,[ADDRESSLINE2]
			--		   ,[ADDRESSLINE3]
			--		   ,[ADDRESSLINE4]
			--		   ,[ADDRESSLINE5]
			--		   ,[CI_1]
			--		   ,[STATE]
			--		   ,[POSTALCODE]
			--		   ,[NAIC]
			--		   ,[DBNUMBER]
			--		   ,[PARENTDBNUMBER]
			--		   ,[REGION]
			--		   ,[MARKETCAP]
			--		   ,[ANNUALREVENUE]
			--		   ,[SIC]
			--		   ,[TICKER]
			--		   ,[AMBEST]
			--		   ,[TOTALREVENUE]
			--		   ,[PHONE]
			--		   ,[FAX]
			--		   ,[FORTUNE500])
			--	SELECT  'P'+CAST([be_id] AS varchar) AS be_id
			--			,a.start_date
			--			,a.end_date
			--			,a.be_name
			--			,a.risk_loc_st_cd
			--	FROM [cognos].[ATT_UL_CARRIER] a
			--	WHERE NOT EXISTS (SELECT * FROM [dbo].[ATT_UL_CARRIER] b
			--					   WHERE a. = b.UL_CARRIER_CODE COLLATE SQL_Latin1_General_CP1_CI_AS AND b.END_DATE = '12-31-9999')
           

		/*Gather info for etl_controller*/
			SET @v_last_processed_event_id = SCOPE_IDENTITY()
            SET @v_process_end_datetime = CURRENT_TIMESTAMP
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id)                                                      

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id	
							
		COMMIT TRANSACTION
  
       END TRY

	   BEGIN CATCH
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END

            SET @v_process_end_datetime = CURRENT_TIMESTAMP

            SET @v_user_message = 'Error: Loading dbo.ATT tables failed'
                
		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team'
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

        END CATCH

    END
	

