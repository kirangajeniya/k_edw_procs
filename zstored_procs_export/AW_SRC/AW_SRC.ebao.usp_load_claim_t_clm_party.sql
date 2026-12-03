-- Database: AW_SRC
-- Schema: ebao
-- Procedure: usp_load_claim_t_clm_party


--exec aw_Src.ebao.usp_load_claim_t_clm_party

CREATE PROCEDURE ebao.usp_load_claim_t_clm_party

AS 

	/*****************************************************************************
	**		Name:	ebao.usp_load_claim_t_clm_party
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_claim_t_clm_party_merge_output'))  
      DROP TABLE ##temp_claim_t_clm_party_merge_output
    
    CREATE TABLE ##temp_claim_t_clm_party_merge_output 
	(
	MergeAction           VARCHAR (10)   NULL,
    [party_id] [numeric](19, 0) NOT NULL,
	[case_id] [numeric](19, 0) NOT NULL,
	[insured_relation] [nvarchar](10) NULL,
	[seq_no] [nvarchar](10) NULL,
	[certi_type] [nvarchar](10) NULL,
	[certi_code] [nvarchar](60) NULL,
	[party_name] [nvarchar](max) NULL,
	[party_role] [nvarchar](2) NULL,
	[license_no] [nvarchar](60) NULL,
	[license_type] [nvarchar](10) NULL,
	[license_initial_date] [datetime2](6) NULL,
	[license_expiry_date] [datetime2](6) NULL,
	[pty_party_id] [numeric](19, 0) NULL,
	[pty_address_id] [numeric](19, 0) NULL,
	[pty_account_id] [numeric](19, 0) NULL,
	[dynamic_fields] [nvarchar](max) NULL,
	[business_object_id] [numeric](10, 0) NULL,
	[insert_by] [numeric](19, 0) NOT NULL,
	[insert_time] [datetime2](6) NULL,
	[update_by] [numeric](19, 0) NOT NULL,
	[update_time] [datetime2](6) NULL,
	[pty_contact_id] [numeric](19, 0) NULL,
	[new_role_type] [nvarchar](20) NULL,
	[email] [nvarchar](100) NULL,
	[legal_name_uws] [nvarchar](300) NULL,
	[payee_name_uws] [nvarchar](300) NULL,
	[region_source] [tinyint] NOT NULL,
	[employer_uen] [nvarchar](240) NULL,
	[occupier_uen] [nvarchar](240) NULL,
	[occupier_name] [nvarchar](240) NULL,
	[occupational_disease_code] [nvarchar](240) NULL,
	[other_occupational_disease] [nvarchar](240) NULL,
	[mom_employer_name] [nvarchar](240) NULL,
	[expert_subtype_role] [nvarchar](90) NULL,
	[notified_occupational_disease1] [nvarchar](240) NULL,
	[occupation] [nvarchar](240) NULL,
	[insurer_uen] [nvarchar](240) NULL,
	[hcm_appointed] [nvarchar](240) NULL,
	[embassy_addr] [nvarchar](240) NULL,
	[embassy_addr1] [nvarchar](240) NULL,
	[embassy_addr2] [nvarchar](240) NULL,
	[embassy_addr3] [nvarchar](240) NULL,
	[employer_post_code] [nvarchar](240) NULL,
	[employer_addr_line1] [nvarchar](240) NULL,
	[employer_addr_line2] [nvarchar](240) NULL,
	[entity] [nvarchar](240) NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			MERGE aw_src.ebao.claim_t_clm_party target
            USING 
            ( SELECT 
			    [party_id],
				[case_id],
				[insured_relation],
				[seq_no],
				[certi_type],
				[certi_code],
				[party_name],
				[party_role],
				[license_no],
				[license_type],
				[license_initial_date],
				[license_expiry_date],
				[pty_party_id],
				[pty_address_id],
				[pty_account_id],
				[dynamic_fields],
				[business_object_id],
				[insert_by],
				[insert_time],
				[update_by],
				[update_time],
				[pty_contact_id],
				[new_role_type],
				[email],
				[legal_name_uws],
				[payee_name_uws],
				[region_source],
				[employer_uen],
				[occupier_uen],
				[occupier_name],
				[occupational_disease_code],
				[other_occupational_disease],
				[mom_employer_name],
				[expert_subtype_role],
				[notified_occupational_disease1],
				[occupation],
				[insurer_uen],
				[hcm_appointed],
				[embassy_addr],
				[embassy_addr1],
				[embassy_addr2],
				[embassy_addr3],
				[employer_post_code],
				[employer_addr_line1],
				[employer_addr_line2],
				[entity]
              FROM aw_stg.ebao.claim_t_clm_party_Latest
			  --FROM aw_src.ebao.claim_t_clm_party_Source
            ) src
            ON ( target.[party_id] = src.[party_id] and target.[region_source] = src.[region_source])
            WHEN NOT MATCHED 
              THEN INSERT ( [party_id],	[case_id],	[insured_relation],	[seq_no],	[certi_type],	[certi_code],	[party_name],	[party_role],	[license_no],	[license_type],	[license_initial_date],	[license_expiry_date],	[pty_party_id],	[pty_address_id],	[pty_account_id],	[dynamic_fields],	[business_object_id],	[insert_by],	[insert_time],	[update_by],	[update_time],	[pty_contact_id],	[new_role_type],	[email],	[legal_name_uws],	[payee_name_uws],	[region_source],	[employer_uen],	[occupier_uen],	[occupier_name],	[occupational_disease_code],	[other_occupational_disease],	[mom_employer_name],	[expert_subtype_role],	[notified_occupational_disease1],	[occupation],	[insurer_uen],	[hcm_appointed],	[embassy_addr],	[embassy_addr1],	[embassy_addr2],	[embassy_addr3],	[employer_post_code],	[employer_addr_line1],	[employer_addr_line2],	[entity]
			        )
             VALUES ( src.[party_id],	src.[case_id],	src.[insured_relation],	src.[seq_no],	src.[certi_type],	src.[certi_code],	src.[party_name],	src.[party_role],	src.[license_no],	src.[license_type],	src.[license_initial_date],	src.[license_expiry_date],	src.[pty_party_id],	src.[pty_address_id],	src.[pty_account_id],	src.[dynamic_fields],	src.[business_object_id],	src.[insert_by],	src.[insert_time],	src.[update_by],	src.[update_time],	src.[pty_contact_id],	src.[new_role_type],	src.[email],	src.[legal_name_uws],	src.[payee_name_uws],	src.[region_source],	src.[employer_uen],	src.[occupier_uen],	src.[occupier_name],	src.[occupational_disease_code],	src.[other_occupational_disease],	src.[mom_employer_name],	src.[expert_subtype_role],	src.[notified_occupational_disease1],	src.[occupation],	src.[insurer_uen],	src.[hcm_appointed],	src.[embassy_addr],	src.[embassy_addr1],	src.[embassy_addr2],	src.[embassy_addr3],	src.[employer_post_code],	src.[employer_addr_line1],	src.[employer_addr_line2],	src.[entity]
              )
            WHEN MATCHED
              THEN UPDATE SET
                target.[party_id] = src.[party_id],
				target.[case_id] = src.[case_id],
				target.[insured_relation] = src.[insured_relation],
				target.[seq_no] = src.[seq_no],
				target.[certi_type] = src.[certi_type],
				target.[certi_code] = src.[certi_code],
				target.[party_name] = src.[party_name],
				target.[party_role] = src.[party_role],
				target.[license_no] = src.[license_no],
				target.[license_type] = src.[license_type],
				target.[license_initial_date] = src.[license_initial_date],
				target.[license_expiry_date] = src.[license_expiry_date],
				target.[pty_party_id] = src.[pty_party_id],
				target.[pty_address_id] = src.[pty_address_id],
				target.[pty_account_id] = src.[pty_account_id],
				target.[dynamic_fields] = src.[dynamic_fields],
				target.[business_object_id] = src.[business_object_id],
				target.[insert_by] = src.[insert_by],
				target.[insert_time] = src.[insert_time],
				target.[update_by] = src.[update_by],
				target.[update_time] = src.[update_time],
				target.[pty_contact_id] = src.[pty_contact_id],
				target.[new_role_type] = src.[new_role_type],
				target.[email] = src.[email],
				target.[legal_name_uws] = src.[legal_name_uws],
				target.[payee_name_uws] = src.[payee_name_uws],
				target.[region_source] = src.[region_source],
				target.[employer_uen] = src.[employer_uen],
				target.[occupier_uen] = src.[occupier_uen],
				target.[occupier_name] = src.[occupier_name],
				target.[occupational_disease_code] = src.[occupational_disease_code],
				target.[other_occupational_disease] = src.[other_occupational_disease],
				target.[mom_employer_name] = src.[mom_employer_name],
				target.[expert_subtype_role] = src.[expert_subtype_role],
				target.[notified_occupational_disease1] = src.[notified_occupational_disease1],
				target.[occupation] = src.[occupation],
				target.[insurer_uen] = src.[insurer_uen],
				target.[hcm_appointed] = src.[hcm_appointed],
				target.[embassy_addr] = src.[embassy_addr],
				target.[embassy_addr1] = src.[embassy_addr1],
				target.[embassy_addr2] = src.[embassy_addr2],
				target.[embassy_addr3] = src.[embassy_addr3],
				target.[employer_post_code] = src.[employer_post_code],
				target.[employer_addr_line1] = src.[employer_addr_line1],
				target.[employer_addr_line2] = src.[employer_addr_line2],
				target.[entity] = src.[entity]



            OUTPUT $Action Action_Out, src.[party_id],	src.[case_id],	src.[insured_relation],	src.[seq_no],	src.[certi_type],	src.[certi_code],	src.[party_name],	src.[party_role],	src.[license_no],	src.[license_type],	src.[license_initial_date],	src.[license_expiry_date],	src.[pty_party_id],	src.[pty_address_id],	src.[pty_account_id],	src.[dynamic_fields],	src.[business_object_id],	src.[insert_by],	src.[insert_time],	src.[update_by],	src.[update_time],	src.[pty_contact_id],	src.[new_role_type],	src.[email],	src.[legal_name_uws],	src.[payee_name_uws],	src.[region_source],	src.[employer_uen],	src.[occupier_uen],	src.[occupier_name],	src.[occupational_disease_code],	src.[other_occupational_disease],	src.[mom_employer_name],	src.[expert_subtype_role],	src.[notified_occupational_disease1],	src.[occupation],	src.[insurer_uen],	src.[hcm_appointed],	src.[embassy_addr],	src.[embassy_addr1],	src.[embassy_addr2],	src.[embassy_addr3],	src.[employer_post_code],	src.[employer_addr_line1],	src.[employer_addr_line2],	src.[entity]
            INTO ##temp_claim_t_clm_party_merge_output;
 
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
                      
