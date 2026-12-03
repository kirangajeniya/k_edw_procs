-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_llyds_staging_lookup_lloyds_workflow_submissions_insert



CREATE PROCEDURE SSIS.usp_llyds_staging_lookup_lloyds_workflow_submissions_insert
AS 


/**********************************************************************************
**     Name:    usp_llyds_staging_lookup_lloyds_workflow_submissions_insert
**     Desc:    Loads submissions data into table tbl_staging_lookup_lloyds_workflow
**     Tables:  
**		   EDW_Staging.dbo.tbl_staging_lookup_lloyds_workflow
**
**		Date:       Author:         Description:
**		----------	------------    -------------------------------------
**		08/30/2010	Rohit Motiani   Initial Version
**		09/08/2011	Rohit Motiani   Added entered_date
**********************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

			/* Start logic */

				TRUNCATE TABLE EDW_Staging.dbo.tbl_staging_lookup_lloyds_workflow
				
				/******************************************
				Create CTE for submissions
				*****************************************/

				;WITH cte_tirs_workflow_submissions
				
					AS

					(

						--TIRS Submissions

						SELECT
						LTRIM(RTRIM(submis_key)) + CONVERT(VARCHAR(10),YEAR(eff_dt)) AS policy_number
						,COALESCE(contract_nm,'Unknown') AS policy_name
						,eff_dt AS period_from
						,NULL AS period_to--ask tq
						,COALESCE(CASE sd.pro_cas_flg WHEN 'P' THEN 'Treaty Property' ELSE 'Treaty Casualty' END,'Unknown') AS lloyds_class_name
						,CASE WHEN sa.action_no in (2,4) THEN 'Dead' ELSE 'Pending' END AS policy_status
						,YEAR(eff_dt) AS underwriting_year
						,COALESCE(ec.exposure_nm,'Unknown') AS exposure_territory
						,CASE WHEN sa.action_no in (2,4) AND sa.action_desc <> 'Declined'THEN sa.action_desc ELSE 'Unknown' END AS declinature_reason--ask tq
						,'Unknown' AS quote_ntu_reason--ask tq
						,0 AS exposure_territory_key---added for updating exposure country
						,0 AS product_key
						,0 AS department_key
						,0 AS line_of_business_key
						,1 AS is_submission
						,tm.create_dt AS entered_date
						
						FROM SRC_TIRS_DB.dbo.trty_submis tm --treaty
						JOIN SRC_TIRS_DB.dbo.xrf_rpt_ofc ro --reporting office
						ON tm.rpt_ofc_cd = ro.rpt_ofc_cd AND ro.rpt_ofc_cd='10'--Lloyds
						LEFT JOIN SRC_TIRS_DB.dbo.xrf_sub_dept_cds sd ---sub department
						ON sd.sub_dept_key = tm.sub_dept_key--on sub dept key
						LEFT JOIN SRC_TIRS_DB.dbo.xrf_sub_actions sa --status
						ON sa.action_no= tm.action_no--status key
						LEFT JOIN SRC_TIRS_DB.dbo.xrf_exposure_cds ec --exposure location
						ON ec.exposure_cd=tm.exposure_cd--exposure location code
						WHERE sa.action_no NOT IN (1,7)---exclude bound submissions

						UNION ALL
						
						--OB Submissions

						SELECT 
						PS.sSectionReference AS policy_number
						,COALESCE(PS.sSectionDescription,'Unknown') AS policy_name
						,PA.dtPeriodFrom AS period_from
						,COALESCE(PA.dtCancel,PA.dtPeriodTo) AS period_to
						,NULL AS lloyds_class_name
						,ESM.sEntitySTateMember AS policy_status
						,YEAR(PA.dtPeriodFrom) AS underwriting_year
						,'Unknown' AS exposure_territory
						,COALESCE(DR.sDeclinatureReasonDescription,'Unknown') AS declinature_reason
						,COALESCE(NTUR.sNTUReasonDescription,'Unknown')  AS quote_ntu_reason
						,COALESCE(NULLIF(PS.lTypeOfGeographicAreaKey,801),PA.lDomicileofReassuredKey,PA.lDomicileofAssuredKey,0) AS exposure_territory_key ---for exposure country
						,PA.lTypeOfReportingLayerKey AS product_key---for COB
						,PA.lActivitySubDivisionKey AS department_key---for COB
						,ISNULL(PS.lTypeOfSectionKey,0) AS line_of_business_key--for COB
						,1 AS is_submission
						,PS.dtDateEntered AS entered_date

						FROM
						SRC_LLOYDS_DB.dbo.PolicySection PS--policy section
						JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA--policy activity
						ON PS.lPolicyActivityKey=PA.lPolicyActivityKey--policy activity key
						JOIN SRC_LLOYDS_DB.dbo.Policy PO--policy
						ON PO.lActivePolicyActivityKey=PA.lPolicyActivityKey--get active policy activities only
						LEFT JOIN SRC_LLOYDS_DB.dbo.PolicyLiability PL--policy liability
						ON PS.lPolicySectionKey=PL.lPolicySectionKey--policy section key
						LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS --entity instance to get status
						ON EIS.lInstanceKey = PS.lPolicySectionKey--entity instance key
						LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON --entity state member to get status
						ESM.lEntitystatememberKey = EIS.LentitySTateMemberkey--entity state member key
						LEFT JOIN SRC_LLOYDS_DB.dbo.DeclinatureReason DR--declinature reason
						ON PS.lDeclineReasonkey=DR.lDeclinatureReasonKey--declainature reason key
						LEFT JOIN SRC_LLOYDS_DB.dbo.NTUReason NTUR --ntu reason
						ON PS.lNTUReasonKey=NTUR.lNTUReasonKey--ntu reason key

						WHERE 1=1
						AND EIS.lEntitykey = 614 --policy section table entity
						AND PL.lPolicySectionKey IS NULL--ignore records which do not have liabilities
						
					
					)

				/****************************************************
				Insert submissions from CTE
				****************************************************/


				INSERT INTO EDW_Staging.dbo.tbl_staging_lookup_lloyds_workflow
					(			
							policy_number
						   ,policy_name
						   ,period_from
						   ,period_to
						   ,lloyds_class_name
						   ,policy_status
						   ,underwriting_year
						   ,exposure_territory
						   ,declinature_reason
						   ,quote_ntu_reason
						   ,exposure_territory_key
						   ,product_key
						   ,department_key
						   ,line_of_business_key
						   ,is_submission
						   ,entered_date
				     )

				SELECT		
						   policy_number
						   ,policy_name
						   ,period_from
						   ,period_to
						   ,lloyds_class_name
						   ,policy_status
						   ,underwriting_year
						   ,exposure_territory
						   ,declinature_reason
						   ,quote_ntu_reason
						   ,exposure_territory_key
						   ,product_key
						   ,department_key
						   ,line_of_business_key
						   ,is_submission
						   ,entered_date
				FROM cte_tirs_workflow_submissions

			
			/* End of Logic */
			
						
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
            
        /*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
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
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading submissions in tbl_staging_lookup_lloyds_workflow '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

			/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )
			
    END CATCH	


