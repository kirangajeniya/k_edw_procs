-- Database: AW_SRC
-- Schema: ebao
-- Procedure: usp_load_claim_t_pty_party


--exec aw_Src.ebao.usp_load_claim_t_pty_party

CREATE PROCEDURE ebao.usp_load_claim_t_pty_party

AS 

	/*****************************************************************************
	**		Name:	ebao.usp_load_claim_t_pty_party
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
 	******************************************************************************/

    SET NOCOUNT ON
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GetDate() ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)
    
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP


	  -- Create a global (##) temporary table to hold the output of the merge
    IF EXISTS (SELECT *  
         FROM   TEMPDB.DBO.SYSOBJECTS  
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_claim_t_pty_party_merge_output'))  
      DROP TABLE ##temp_claim_t_pty_party_merge_output
    
    CREATE TABLE ##temp_claim_t_pty_party_merge_output 
	(
	MergeAction           VARCHAR (10)   NULL,
	[party_type] [nvarchar](3) NOT NULL,
	[party_id] [numeric](19, 0) NOT NULL,
	[insert_by] [numeric](19, 0) NOT NULL,
	[insert_time] [datetime2](6) NULL,
	[update_by] [numeric](19, 0) NOT NULL,
	[update_time] [datetime2](6) NULL,
	[dynamic_fields] [nvarchar](max) NULL,
	[merged_party_id] [numeric](19, 0) NULL,
	[party_code] [nvarchar](40) NULL,
	[party_name] [nvarchar](max) NULL,
	[indi_alias_name] [nvarchar](255) NULL,
	[indi_country_of_birth] [nvarchar](2) NULL,
	[indi_courtesy_title] [nvarchar](255) NULL,
	[indi_date_of_birth] [datetime2](6) NULL,
	[indi_date_of_death] [datetime2](6) NULL,
	[indi_gender] [nvarchar](1) NULL,
	[indi_id_number] [nvarchar](120) NULL,
	[indi_id_type] [nvarchar](70) NULL,
	[indi_language_preferred] [nvarchar](40) NULL,
	[indi_marital_status] [nvarchar](1) NULL,
	[indi_nationality] [numeric](5, 0) NULL,
	[indi_race] [numeric](5, 0) NULL,
	[indi_religion] [nvarchar](255) NULL,
	[org_date_of_registration] [datetime2](6) NULL,
	[org_industry_category] [numeric](5, 0) NULL,
	[org_legal_status] [numeric](1, 0) NULL,
	[org_organization_id_number] [nvarchar](120) NULL,
	[org_organization_id_type] [nvarchar](1) NULL,
	[org_registration_name] [nvarchar](max) NULL,
	[primary_address_id] [numeric](19, 0) NULL,
	[primary_contact_id] [numeric](19, 0) NULL,
	[org_contact_person_id] [numeric](19, 0) NULL,
	[org_contact_person_address_id] [numeric](19, 0) NULL,
	[org_contact_person_contact_id] [numeric](19, 0) NULL,
	[business_object_id] [numeric](19, 0) NOT NULL,
	[org_parent_org_id] [numeric](19, 0) NULL,
	[user_id] [numeric](19, 0) NULL,
	[is_org_party] [nvarchar](1) NOT NULL,
	[indi_nationality_code] [nvarchar](2) NULL,
	[record_usage] [numeric](1, 0) NULL,
	[version_seq] [numeric](19, 0) NOT NULL,
	[payment_method_id] [numeric](10, 0) NULL,
	[description] [nvarchar](max) NULL,
	[ven_joint_venture_name] [nvarchar](max) NULL,
	[group_id] [nvarchar](25) NULL,
	[indi_supervisor_id] [nvarchar](30) NULL,
	[insured_ref_no_rep] [nvarchar](120) NULL,
	[region_source] [tinyint] NOT NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			MERGE aw_src.ebao.claim_t_pty_party target
            USING 
            ( SELECT 
				[party_type],
				[party_id],
				[insert_by],
				[insert_time],
				[update_by],
				[update_time],
				[dynamic_fields],
				[merged_party_id],
				[party_code],
				[party_name],
				[indi_alias_name],
				[indi_country_of_birth],
				[indi_courtesy_title],
				[indi_date_of_birth],
				[indi_date_of_death],
				[indi_gender],
				[indi_id_number],
				[indi_id_type],
				[indi_language_preferred],
				[indi_marital_status],
				[indi_nationality],
				[indi_race],
				[indi_religion],
				[org_date_of_registration],
				[org_industry_category],
				[org_legal_status],
				[org_organization_id_number],
				[org_organization_id_type],
				[org_registration_name],
				[primary_address_id],
				[primary_contact_id],
				[org_contact_person_id],
				[org_contact_person_address_id],
				[org_contact_person_contact_id],
				[business_object_id],
				[org_parent_org_id],
				[user_id],
				[is_org_party],
				[indi_nationality_code],
				[record_usage],
				[version_seq],
				[payment_method_id],
				[description],
				[ven_joint_venture_name],
				[group_id],
				[indi_supervisor_id],
				[insured_ref_no_rep],
				[region_source]
              FROM aw_stg.ebao.claim_t_pty_party_Latest
			  --FROM aw_src.ebao.claim_t_pty_party_Source
            ) src
            ON ( target.[party_id] = src.[party_id] and target.[region_source] = src.[region_source])
            WHEN NOT MATCHED 
              THEN INSERT ( [party_type],	[party_id],	[insert_by],	[insert_time],	[update_by],	[update_time],	[dynamic_fields],	[merged_party_id],	[party_code],	[party_name],	[indi_alias_name],	[indi_country_of_birth],	[indi_courtesy_title],	[indi_date_of_birth],	[indi_date_of_death],	[indi_gender],	[indi_id_number],	[indi_id_type],	[indi_language_preferred],	[indi_marital_status],	[indi_nationality],	[indi_race],	[indi_religion],	[org_date_of_registration],	[org_industry_category],	[org_legal_status],	[org_organization_id_number],	[org_organization_id_type],	[org_registration_name],	[primary_address_id],	[primary_contact_id],	[org_contact_person_id],	[org_contact_person_address_id],	[org_contact_person_contact_id],	[business_object_id],	[org_parent_org_id],	[user_id],	[is_org_party],	[indi_nationality_code],	[record_usage],	[version_seq],	[payment_method_id],	[description],	[ven_joint_venture_name],	[group_id],	[indi_supervisor_id],	[insured_ref_no_rep],	[region_source]
			        )
             VALUES ( src.[party_type],	src.[party_id],	src.[insert_by],	src.[insert_time],	src.[update_by],	src.[update_time],	src.[dynamic_fields],	src.[merged_party_id],	src.[party_code],	src.[party_name],	src.[indi_alias_name],	src.[indi_country_of_birth],	src.[indi_courtesy_title],	src.[indi_date_of_birth],	src.[indi_date_of_death],	src.[indi_gender],	src.[indi_id_number],	src.[indi_id_type],	src.[indi_language_preferred],	src.[indi_marital_status],	src.[indi_nationality],	src.[indi_race],	src.[indi_religion],	src.[org_date_of_registration],	src.[org_industry_category],	src.[org_legal_status],	src.[org_organization_id_number],	src.[org_organization_id_type],	src.[org_registration_name],	src.[primary_address_id],	src.[primary_contact_id],	src.[org_contact_person_id],	src.[org_contact_person_address_id],	src.[org_contact_person_contact_id],	src.[business_object_id],	src.[org_parent_org_id],	src.[user_id],	src.[is_org_party],	src.[indi_nationality_code],	src.[record_usage],	src.[version_seq],	src.[payment_method_id],	src.[description],	src.[ven_joint_venture_name],	src.[group_id],	src.[indi_supervisor_id],	src.[insured_ref_no_rep],	src.[region_source]
              )
            WHEN MATCHED
              THEN UPDATE SET
				target.[party_type] = src.[party_type],
				target.[party_id] = src.[party_id],
				target.[insert_by] = src.[insert_by],
				target.[insert_time] = src.[insert_time],
				target.[update_by] = src.[update_by],
				target.[update_time] = src.[update_time],
				target.[dynamic_fields] = src.[dynamic_fields],
				target.[merged_party_id] = src.[merged_party_id],
				target.[party_code] = src.[party_code],
				target.[party_name] = src.[party_name],
				target.[indi_alias_name] = src.[indi_alias_name],
				target.[indi_country_of_birth] = src.[indi_country_of_birth],
				target.[indi_courtesy_title] = src.[indi_courtesy_title],
				target.[indi_date_of_birth] = src.[indi_date_of_birth],
				target.[indi_date_of_death] = src.[indi_date_of_death],
				target.[indi_gender] = src.[indi_gender],
				target.[indi_id_number] = src.[indi_id_number],
				target.[indi_id_type] = src.[indi_id_type],
				target.[indi_language_preferred] = src.[indi_language_preferred],
				target.[indi_marital_status] = src.[indi_marital_status],
				target.[indi_nationality] = src.[indi_nationality],
				target.[indi_race] = src.[indi_race],
				target.[indi_religion] = src.[indi_religion],
				target.[org_date_of_registration] = src.[org_date_of_registration],
				target.[org_industry_category] = src.[org_industry_category],
				target.[org_legal_status] = src.[org_legal_status],
				target.[org_organization_id_number] = src.[org_organization_id_number],
				target.[org_organization_id_type] = src.[org_organization_id_type],
				target.[org_registration_name] = src.[org_registration_name],
				target.[primary_address_id] = src.[primary_address_id],
				target.[primary_contact_id] = src.[primary_contact_id],
				target.[org_contact_person_id] = src.[org_contact_person_id],
				target.[org_contact_person_address_id] = src.[org_contact_person_address_id],
				target.[org_contact_person_contact_id] = src.[org_contact_person_contact_id],
				target.[business_object_id] = src.[business_object_id],
				target.[org_parent_org_id] = src.[org_parent_org_id],
				target.[user_id] = src.[user_id],
				target.[is_org_party] = src.[is_org_party],
				target.[indi_nationality_code] = src.[indi_nationality_code],
				target.[record_usage] = src.[record_usage],
				target.[version_seq] = src.[version_seq],
				target.[payment_method_id] = src.[payment_method_id],
				target.[description] = src.[description],
				target.[ven_joint_venture_name] = src.[ven_joint_venture_name],
				target.[group_id] = src.[group_id],
				target.[indi_supervisor_id] = src.[indi_supervisor_id],
				target.[insured_ref_no_rep] = src.[insured_ref_no_rep],
				target.[region_source] = src.[region_source]

            OUTPUT $Action Action_Out, src.[party_type],	src.[party_id],	src.[insert_by],	src.[insert_time],	src.[update_by],	src.[update_time],	src.[dynamic_fields],	src.[merged_party_id],	src.[party_code],	src.[party_name],	src.[indi_alias_name],	src.[indi_country_of_birth],	src.[indi_courtesy_title],	src.[indi_date_of_birth],	src.[indi_date_of_death],	src.[indi_gender],	src.[indi_id_number],	src.[indi_id_type],	src.[indi_language_preferred],	src.[indi_marital_status],	src.[indi_nationality],	src.[indi_race],	src.[indi_religion],	src.[org_date_of_registration],	src.[org_industry_category],	src.[org_legal_status],	src.[org_organization_id_number],	src.[org_organization_id_type],	src.[org_registration_name],	src.[primary_address_id],	src.[primary_contact_id],	src.[org_contact_person_id],	src.[org_contact_person_address_id],	src.[org_contact_person_contact_id],	src.[business_object_id],	src.[org_parent_org_id],	src.[user_id],	src.[is_org_party],	src.[indi_nationality_code],	src.[record_usage],	src.[version_seq],	src.[payment_method_id],	src.[description],	src.[ven_joint_venture_name],	src.[group_id],	src.[indi_supervisor_id],	src.[insured_ref_no_rep],	src.[region_source]
            INTO ##temp_claim_t_pty_party_merge_output;
 
        /*Gather info for etl_controller*/
                
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )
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
        

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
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
                      
