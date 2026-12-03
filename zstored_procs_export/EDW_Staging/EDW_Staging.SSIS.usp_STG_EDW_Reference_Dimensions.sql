-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_STG_EDW_Reference_Dimensions


CREATE PROCEDURE ssis.usp_STG_EDW_Reference_Dimensions
AS /*****************************************************************************
	**		Name:	EDW_Staging.SSIS.usp_STG_EDW_Reference_Dimensions.sql

	

	08/10/2016		Kevin Broderick		Create proc to load lookups early in build
	08/10/2016		Kevin Broderick		usp_load_LOOKUP_POLICY_ADDITIONAL_DETAILS
	08/10/2016		Kevin Broderick		usp_load_LOOKUP_FX_RATES
	08/24/2016		Kevin Broderick		usp_load_LOOKUP_TIME_PERIOD
	09/29/2016		Kevin Broderick		usp_load_LOOKUP_CONDUCT_RISK
	11/09/2016		Chris O Toole		usp_load_LOOKUP_INVOICE_BY_HEADERSEQ
	16/01/2017		Kevin Broderick		usp_load_MAP_PARTICIPANT_GROUPS
	29/03/2017		Kevin Broderick		usp_load_LOOKUP_POLICY_SECTION_ADDITIONAL_DETAILS
	16/06/2017		Kevin Broderick		usp_load_LOOKUP_LCODES
	FEB-2019		Robert Mc Gonigle	ADD EXECUTE PROC dbo.usp_load_TYPE_OF_ELECTRONIC_PLACEMENT_METHOD, usp_load_LOOKUP_CLIENT_CLASSIFICATION_TYPE
	07/29/2021		Tom Pickrell		move usp_load_LOOKUP_LOSS_RUN into proc for usp_STG_Lookup_Tables_Build_Others proc
  10/28/2021		Robert Mc Gonigle	Added procs EDW_PreProd.dbo.usp_load_LOOKUP_PROFITABILITY_CLAIMS_DETAIL, usp_load_LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY
                                   , usp_load_LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY_DETAIL
	08/03/2022		Robert Chamberlain  Added EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_DOPRIV]
	01/02/2024		Tom Pickrell		move usp_load_STG_BRANCH_DETAILS into proc from usp_STG_Lookup_Tables_Build_Others proc to avoid report blocks
	2024-09-07      Stuart STeedman     SD-302342 rismith_create_lookup_soa_contacts_MDS_materialisation
	07/25/2025		Vladyslav Kovalov	RPT-68 Added [EDW_PREPROD].[dbo].[usp_load_LOOKUP_CLAIM_ADDITIONAL_DETAILS]
	************************************************************************************************************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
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
		SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
			+ OBJECT_NAME(@@PROCID)
		SET @vn_rows_processed = 0
		SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

			-- SD-302342 rismith_create_lookup_soa_contacts_MDS_materialisation (ststeedman)
			EXEC EDW_PREPROD.dbo.usp_LOAD_LOOKUP_SOA_CONTACTS;
				
			--08/03/2022 Robert Chamberlain 1 proc added
			EXEC EDW_PREPROD.[dbo].[usp_load_LOOKUP_POLICY_DOPRIV]
			-- 08/10/2016	Kevin Broderick Initial procs(2) added
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_ADDITIONAL_DETAILS;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_FX_RATES;

			-- 24/10/2016	Kevin Broderick 1 proc added
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_TIME_PERIOD;

			-- 29/09/2016	Kevin Broderick 1 proc added
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_CONDUCT_RISK;

			-- 11/09/2016	Chris O Toole 1 proc added
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_INVOICE_BY_HEADERSEQ

			-- 16/01/2017	Kevin Broderick 1 proc added
			-- EXEC EDW_PREPROD.dbo.usp_load_MAP_PARTICIPANT_GROUPS

			-- 29/03/2017	Kevin Broderick 1 proc added
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_SECTION_ADDITIONAL_DETAILS;
		
			-- 16/06/2017	Kevin Broderick 1 proc added
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_LCODES;

			--
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_ASSURED;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_PRODUCT_DEPT_LOB;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_US_BUSINESSTYPE;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_RISK_LOCATION;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_SPECIFIC_REVENUE;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_GENIUS_UWFLAGS;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_GENIUS_ISSUANCE;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_GENIUS_MAINT_DEDUCTIBLE;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_GENIUS_NZMGA;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_GENIUS_INDUSTRY_CLASS;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_GENIUS_PML;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_LLOYDS_TYPEOFSUBCLASS;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_GENIUS_CEAR;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_GENIUS_PRODUCT;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_NOTES WITH RECOMPILE;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_NOTES_PIVOT;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_CLAIM_NOTES;

			--Added RMG 14-02-2019
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_TYPE_OF_ELECTRONIC_PLACEMENT_METHOD;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_CLIENT_CLASSIFICATION_TYPE;
		
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_DEDUCTIBLE;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_SIR;
			EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_LOSS_RUN;

      EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_PROFITABILITY_CLAIMS_DETAIL;
      EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY
      EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_LOSS_RUN_US_DRAGON_IVOS_MEDICAL_LIABILITY_DETAIL
			
			EXEC [EDW_PREPROD].[dbo].[usp_load_LOOKUP_CLAIM_ADDITIONAL_DETAILS];

			EXEC EDW_Staging.dbo.usp_load_STG_BRANCH_DETAILS;

    	BEGIN TRY 

        BEGIN TRANSACTION 
		
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = 0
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
                ROLLBACK TRANSACTION;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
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

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

