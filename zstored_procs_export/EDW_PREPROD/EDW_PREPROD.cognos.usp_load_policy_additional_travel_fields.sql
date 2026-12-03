-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_policy_additional_travel_fields


CREATE PROCEDURE cognos.usp_load_policy_additional_travel_fields
AS
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF;

    DECLARE @v_process_name VARCHAR(100),
        @v_last_processed_event_id BIGINT,
        @v_max_event_id BIGINT,
        @v_process_start_datetime DATETIME,
        @v_process_end_datetime DATETIME,
        @v_data_datetime DATETIME,
        @v_rows_processed BIGINT,
        @v_user_message VARCHAR(8000),
        @v_error INT,
        @v_error_severity INT,
        @v_error_state INT,
        @v_object_name VARCHAR(50);

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN

        BEGIN TRY

            BEGIN TRANSACTION;

            INSERT INTO cognos.att_policy_additional_travel_fields
            (
                 be_id
				,policy_code
				,trip_type
				,policy_created_time
				,policy_holder_title
				,policy_holder_dob
				,policy_holder_email_address_1
				,policy_holder_email_address_2
				,policy_holder_home_phone
				,policy_holder_office_phone
				,nric_number
				,passport_number
				,method_of_pay
				,primary_insured_details
				,additional_insured_details
				,adults_count
				,children_count
				,promotion_code
				,clause_code
				,booked_date	
				,source_key
				,old_be_id
				,hash_value
				,china_medical_pass_cover_count
				,portal_flag
            )
            SELECT 
				 be_id
				,policy_code
				,trip_type
				,policy_created_time
				,policy_holder_title
				,policy_holder_dob
				,policy_holder_email_address_1
				,policy_holder_email_address_2
				,policy_holder_home_phone
				,policy_holder_office_phone
				,nric_number
				,passport_number
				,method_of_pay
				,primary_insured_details
				,additional_insured_details
				,adults_count
				,children_count
				,promotion_code
				,clause_code	
				,booked_date
				,source_key
				,old_be_id
				,hash_value
				,china_medical_pass_cover_count
				,portal_flag

            FROM(
			
					MERGE EDW_PREPROD.cognos.att_policy_additional_travel_fields AS t USING
						(
							SELECT 
							 be_id
							,policy_code
							,trip_type
							,policy_created_time
							,policy_holder_title
							,policy_holder_dob
							,policy_holder_email_address_1
							,policy_holder_email_address_2
							,policy_holder_home_phone
							,policy_holder_office_phone
							,nric_number
							,passport_number
							,method_of_pay
							,primary_insured_details
							,additional_insured_details
							,adults_count
							,children_count
							,promotion_code
							,clause_code
							,booked_date
							,source_key
							,old_be_id
							,hash_value
							,china_medical_pass_cover_count
							,portal_flag
							FROM AW_STG.cognos.stage_att_policy_additional_travel_fields WITH (NOLOCK)
						) s
                ON
                (
                    s.policy_code = t.policy_code COLLATE DATABASE_DEFAULT AND s.source_key = t.source_key
                )
                WHEN NOT MATCHED THEN
                    INSERT
                    (
                         be_id
						,policy_code
						,trip_type
						,policy_created_time
						,policy_holder_title
						,policy_holder_dob
						,policy_holder_email_address_1
						,policy_holder_email_address_2
						,policy_holder_home_phone
						,policy_holder_office_phone
						,nric_number
						,passport_number
						,method_of_pay
						,primary_insured_details
						,additional_insured_details
						,adults_count
						,children_count
						,promotion_code
						,clause_code
						,booked_date
						,start_date
						,source_key
						,old_be_id
						,hash_value
						,china_medical_pass_cover_count
						,portal_flag
                    )
                    VALUES
                    (
						 be_id
						,policy_code
						,trip_type
						,policy_created_time
						,policy_holder_title
						,policy_holder_dob
						,policy_holder_email_address_1
						,policy_holder_email_address_2
						,policy_holder_home_phone
						,policy_holder_office_phone
						,nric_number
						,passport_number
						,method_of_pay
						,primary_insured_details
						,additional_insured_details
						,adults_count
						,children_count
						,promotion_code
						,clause_code
						,booked_date
						,GETDATE()
						,source_key
						,old_be_id
						,hash_value
						,china_medical_pass_cover_count
						,portal_flag
                    )
                WHEN MATCHED AND t.end_date = '9999-12-31'
                                 AND (s.hash_value <> t.hash_value COLLATE DATABASE_DEFAULT) THEN
                    UPDATE SET t.end_date = GETDATE()
                OUTPUT $Action Action_Out,
							 s.be_id
							,s.policy_code
							,s.trip_type
							,s.policy_created_time
							,s.policy_holder_title
							,s.policy_holder_dob
							,s.policy_holder_email_address_1
							,s.policy_holder_email_address_2
							,s.policy_holder_home_phone
							,s.policy_holder_office_phone
							,s.nric_number
							,s.passport_number
							,s.method_of_pay
							,s.primary_insured_details
							,s.additional_insured_details
							,s.adults_count
							,s.children_count
							,s.promotion_code
							,s.clause_code
							,s.booked_date
							,s.source_key
							,s.old_be_id
							,s.hash_value
							,s.china_medical_pass_cover_count
							,s.portal_flag
					) AS MERGE_OUT
            WHERE MERGE_OUT.Action_Out = 'UPDATE';

            /*Gather info for etl_controller*/

            SELECT @v_rows_processed = COUNT(*)
            FROM EDW_PREPROD.cognos.att_policy_additional_travel_fields (NOLOCK)
            WHERE start_date >= @v_process_start_datetime
                  OR end_date >= @v_process_start_datetime;

            SET @v_last_processed_event_id = SCOPE_IDENTITY();
            SET @v_process_end_datetime = CURRENT_TIMESTAMP;
            SELECT @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                               @v_max_event_id
                                           );

            /*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error,
                @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id;


            COMMIT TRANSACTION;

        END TRY
        BEGIN CATCH

            IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message
                = 'Error: Loading cognos.att_policy_additional_travel_fields between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
                  + CAST(@v_max_event_id AS VARCHAR) + '.';

            /*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error,
                @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id;

            /*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name,
                @user_message = @v_user_message,
                @status = 0,
                @remedy = 'Contact EDW team';

            /*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR(@v_user_message, @v_error_severity, @v_error_state);

        END CATCH;

    END;

