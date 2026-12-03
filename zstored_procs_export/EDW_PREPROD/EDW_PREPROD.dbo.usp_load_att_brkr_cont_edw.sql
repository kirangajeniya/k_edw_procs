-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_att_brkr_cont_edw


CREATE PROCEDURE [dbo].[usp_load_att_brkr_cont_edw]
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
        @v_object_name VARCHAR(50),
		@v_last_good_build_date DATETIME;

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT @v_last_good_build_date = control_value_date FROM edw2.build_control WHERE control_name ='_edw date' AND  is_active = 1

    BEGIN
        BEGIN TRY 
			BEGIN TRANSACTION 

			
				MERGE [dbo].[ATT_BRKR_CONT_EDW] t
				USING
				(SELECT   (replace(old_be_id,'$NOOID','P0')) as be_id,
						start_date
						,end_date
						,be_name
						,brkr_cont_cd
						,[brkr_cont_comp_cd]
						,[brkr_cont_comp_nm]
						,[broker_contact_email]
						,[broker_contact_phone]
						,[broker_contact_last_name]
						,[broker_contact_first_name]
						,[broker_contact_title]
						,a.Old_be_ID
				 FROM [cognos].[ATT_BRKR_CONT] a
				 WHERE a.end_date = '12/31/9999'
				 AND a.START_DATE>=@v_last_good_build_date-2 ) s
				 ON t.be_id=s.Old_Be_ID

				WHEN MATCHED 
				THEN

				UPDATE 
				SET		start_date=s.Start_Date
						,end_date=s.End_Date
						,be_name=s.be_Name
						,brkr_cont_cd=s.brkr_cont_cd
						,brkr_cont_comp_cd=s.brkr_cont_comp_cd
						,brkr_cont_comp_nm=s.brkr_cont_comp_nm
						,broker_contact_email=s.broker_contact_email
						,broker_contact_phone=s.broker_contact_phone
						,broker_contact_last_name=s.broker_contact_last_name
						,broker_contact_first_name=s.broker_contact_first_name
						,broker_contact_title=s.broker_contact_title
			
				WHEN	NOT MATCHED 
				THEN
				INSERT ([BE_ID]
					   ,[START_DATE]
					   ,[END_DATE]
					   ,[BE_NAME]
					   ,[BRKR_CONT_CD]
					   ,[BRKR_CONT_COMP_CD]
					   ,[BRKR_CONT_COMP_NM]
					   ,[BROKER_CONTACT_EMAIL]
					   ,[BROKER_CONTACT_PHONE]
					   ,[BROKER_CONTACT_LAST_NAME]
					   ,[BROKER_CONTACT_FIRST_NAME]
					   ,[BROKER_CONTACT_TITLE])
					   Values ( replace(s.old_be_id,'$NOOID','P0') 
						,s.start_date
						,s.end_date
						,s.be_name
						,s.brkr_cont_cd
						,s.brkr_cont_comp_cd
						,s.brkr_cont_comp_nm
						,s.broker_contact_email
						,s.broker_contact_phone
						,s.broker_contact_last_name
						,s.broker_contact_first_name
						,s.broker_contact_title);

		delete from [EDW_PREPROD].[dbo].[ATT_BRKR_CONT_EDW] where be_id in (
				select be_id from [EDW_PREPROD].[dbo].[ATT_BRKR_CONT_EDW] edw
				where edw.brkr_cont_cd in (
				SELECT 
					   brkr_cont_cd 
				  FROM [EDW_PREPROD].[dbo].[ATT_BRKR_CONT_EDW]
				  where end_date = '12/31/9999' and brkr_cont_cd <> 'NOOID'
				  group by brkr_cont_cd 
				  having count(*) > 1) and edw.be_id like 'P%'
				  and exists (select 1 from [EDW_PREPROD].[dbo].[ATT_BRKR_CONT_EDW] x where x.brkr_cont_cd = edw.brkr_cont_cd and x.be_id not like 'P%'))
   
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

