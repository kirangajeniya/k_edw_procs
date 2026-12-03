-- Database: EDW_Staging
-- Schema: FGEN
-- Procedure: usp_Load_Additional_ClaimSection_Fields_SG


CREATE PROCEDURE FGEN.usp_Load_Additional_ClaimSection_Fields_SG
AS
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

/* following is added by Satya. will remove it later

        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'FGEN SINGAPORE';
        
        DELETE  EDW_Staging.FGEN.additional_claimsection_fields
        WHERE   source_key = @source_key; 

        
        INSERT INTO FGEN.additional_claimsection_fields (
				CLM_CD ,
				SECT_CD ,,
				DAMAGEPART ,
				TOTALLOSS ,
				KNOCKFORKNOCK ,
				LEGALSTATUS ,
				EVENTTYPE ,
				SOURCE_KEY 
				)
		SELECT	DISTINCT
				CLAIMNO AS CLM_CD ,
				CLAIMNO + '_' + MVMTNO AS SECT_CD ,
				LOSSPART AS DAMAGEDPART ,
				TOTALLOSS AS TOTALLOSS ,
				KOK AS KNOCKFORKNOCK ,
				LEGALSTATUS AS LEGALSTATUS ,
				CLAIMTYPE AS EVENTTYPE ,
				@source_key AS SOURCE_KEY
		FROM	
				AW_SRC.FGEN_SG.FICC_M_CHDR
*/

/*code from santosh below*/			

		DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'FGEN SINGAPORE';
        
        DELETE  EDW_Staging.FGEN.Additional_ClaimSection_Fields
        WHERE   source_key = @source_key; 

					INSERT  INTO EDW_Staging.FGEN.Additional_ClaimSection_Fields
					(
						 CLM_CD
						,SEC_CD

					/*Claim Movements Summary page*/			
						,MVMTNO
						,MVMTTYPE
						,MOVEMENTDATE
						,MV_OB_LOSS_ORG		
						,MV_OB_EXPENSE_ORG									
						,MV_TR_LOSS_ORG
						,MV_TR_EXPENSE_ORG
						,MV_TR_TAX_ORG
						,MV_TR_CHARGES_ORG
						,MV_TR_WITHOLD_ORG	
						,ENTRYOPERATOR
						,CHANGEBY
					/*Claim Movements Summary page*/

					/*FNOL - Policy Details*/
						,LOSSDATE	
						,LOSSTIME	
						,POLICYNO	
						,ITEMNO	
						,SECTIONNO	
						,RBGNO	
						,CLIENT_NAME
						,IDNUMBER
						,CATAGERYCD	
						,PRODUCTCD	
						,BRANCHCD
						,INTERMEDIARY_FULL_NAME	
						,POLICY_HOLDER_FULL_NAME								
						,POLFROMDATE	
						,POLTODATE
						,OSPREMAMT	
						,RENEWALSTATUSCD	
						,CLAIMNO
					/*FNOL - Policy Details*/

					/*FNOL - Notification Details*/
						,NOTICEDATE
						,NOTICETIME
						,NOTICEBY
						,NOTIFIER_FULL_NAME
						,CELL_PHONE
						,EMAILID
						,CLAIM_CONTACT_PERSON_EMAIL
						,ENQKEY
						,DESC_OF_LOSS
						,INTERMEDIARY_REF_NO
						,REMARKS						
						,NOTIFICATION_STATUS
					/*FNOL - Notification Details*/

					/*FNOL - Loss Details*/						
						,CLIENT_AGE
						,CLIENT_OCCUPATION
						,PLACE_OF_TRAVEL
						,PLACE_OF_LOSS_CD
						,LOSS_DESC
						,POLICE_REPORT_INTIMATE
						,POLICE_REPORT_INIMATE_DT
						,CLAIMANTNAME						
						,BENEFIT_CLAIMED
						,OTHER_CLAIMED
						,CURRENCY
						,AMOUNT
						,DOCUMENTS
						,SURVEYOR_CD
						,SURVEYOR_TYPE_CD
						,ALLOTMENTDATE
						,EXPECTEDDATE
						,ACTUALDATE
						,WITNESS_NAME
						,WITNESS_PHONE
						,WITNESS_EMAIL	
					/*FNOL - Loss Details*/

					/*Registration - Details*/
						,EVENTCODE
						,SEVERITY_CODE
						,CONVERSIONFLAG
						,GST_REGISTERED
						,AGENTCD						
						,SIAMT
						,COINSURANCE
						,POLHOLDERNAME
						,ID_NUMBER
						,PLAN_TYPE
						,EXCESS
						,SUB_PRODUCT
					/*Registration - Details*/

					/*Payments - Settlements*/
						,PRIMARY_CLAIMS_HANDLER_CD
						,PAYMENT_EXPRESS
						,MAIL_CHEQUE_TO_AGENT
						,CLIENTCD
					/*Payments - Settlements*/

					/*Close Claims - Registration Details*/
						,LOCATIONCODE						
						,CLAIM100X
					/*Close Claims - Registration Details*/

					/*Close Claims - Claim Feedback*/
						,REASONCD
						,SAL_CURR
						,SAL_CURR_RATE
					/*Close Claims - Claim Feedback*/

					/*Recovery - Recovery Details*/
						,CLAIMCURR
					/*Recovery - Recovery Details*/

					/*Recovery - Claim Feedback*/
						,XOL_CURR
						,XOL_CURR_RATE
					/*Recovery - Claim Feedback*/

						,source_key
					)               
					 SELECT DISTINCT 
						 
						 mvm.CLAIMNO AS CLM_CD
						,mvm.CLAIMNO + '_' + mvm.MVMTNO  AS SEC_CD	

			/*Claim Movements Summary page*/
						,mvm.MVMTNO													
						,mvm.MVMTTYPE
						,EDW_Staging.FGEN.convert_to_date(mvm.MOVEMENTDATE) AS MOVEMENTDATE
						,mvm.MV_OB_LOSS_ORG
						,mvm.MV_OB_EXPENSE_ORG	
						,mvm.MV_TR_LOSS_ORG									
						,mvm.MV_TR_EXPENSE_ORG
						,mvm.MV_TR_TAX_ORG
						,mvm.MV_TR_CHARGES_ORG
						,mvm.MV_TR_WITHOLD_ORG	
						,mvm.ENTRYOPERATOR
						,mvm.CHANGEBY
			/*Claim Movements Summary page*/

			/*FNOL - Policy Details*/
						,EDW_Staging.FGEN.convert_to_date(m_claim.LOSSDATE) AS LOSSDATE
						,m_claim.LOSSTIME
						,m_claim.POLICYNO
						,m_claim.ITEMNO
						,m_claim.SECTIONNO
						,m_claim.RBGNO
						--,m_claim.POLHOLDERNAME
						,claim_sg.CLIENT_NAME
						,NULL AS IDNUMBER -- need to find source for this column.
						,m_claim.CATAGERYCD
						,m_claim.PRODUCTCD
						,m_claim.BRANCHCD
						,p_agent.FULL_NAME AS INTERMEDIARY_FULL_NAME
						,p_polholder.FULL_NAME AS POLICY_HOLDER_FULL_NAME
						,EDW_Staging.FGEN.convert_to_date(m_claim.POLFROMDATE) AS POLFROMDATE
						,EDW_Staging.FGEN.convert_to_date(m_claim.POLTODATE) AS POLTODATE
						,m_claim.OSPREMAMT
						,m_claim.RENEWALSTATUSCD
						,m_claim.CLAIMNO
			/*FNOL - Policy Details*/

			/*FNOL - Notification Details*/
						,EDW_Staging.FGEN.convert_to_date(m_claim.NOTICEDATE) AS NOTICEDATE
						,m_claim.NOTICETIME
						,m_claim.NOTICEBY--get the right value, right now it's a code but in UI it's a description
						,p_notifier.FULL_NAME AS NOTIFIER_FULL_NAME
						,c.CELL_PHONE
						,c.EMAILID
						,NULL AS CLAIM_CONTACT_PERSON_EMAIL -- need to find source for this column.
						,m_claim.ENQKEY
						,NULL AS DESC_OF_LOSS -- need to find source for this column.
						,NULL AS INTERMEDIARY_REF_NO -- need to find source for this column.
						,NULL AS REMARKS -- need to find source for this column.
						,claim_sg.NOTIFICATION_STATUS	
			/*FNOL - Notification Details*/

			/*FNOL - Loss Details*/						
						,claim_sg.CLIENT_AGE
						,claim_sg.CLIENT_OCCUPATION
						,claim_sg.PLACE_OF_TRAVEL
						,claim_sg.PLACE_OF_LOSS_CD
						,claim_sg.LOSS_DESC
						,claim_sg.POLICE_REPORT_INTIMATE
						,claim_sg.POLICE_REPORT_INIMATE_DT
						,m_claim.CLAIMANTNAME						
						,NULL AS BENEFIT_CLAIMED
						,NULL AS OTHER_CLAIMED
						,NULL AS CURRENCY
						,NULL AS AMOUNT
						,NULL AS DOCUMENTS
						,surv.SURVEYOR_CD
						,surv.SURVEYOR_TYPE_CD
						,surv.ALLOTMENTDATE
						,surv.EXPECTEDDATE
						,surv.ACTUALDATE
						,wit.WITNESS_NAME
						,wit.WITNESS_PHONE
						,wit.WITNESS_EMAIL						
				/*FNOL - Loss Details*/

				/*Registration - Details*/
						,NULL AS EVENTCODE -- need to find source for this column.
						,claim_sg.SEVERITY_CODE
						,m_claim.CONVERSIONFLAG
						,NULL AS GST_REGISTERED -- need to find source for this column.
						,m_claim.AGENTCD						
						,m_claim.SIAMT
						,m_claim.COINSURANCE
						,m_claim.POLHOLDERNAME
						,NULL AS ID_NUMBER
						,claim_sg.PLAN_TYPE
						,claim_sg.EXCESS
						,claim_sg.SUB_PRODUCT
				/*Registration - Details*/

				/*Registration - Loss Details*/
						--all columns are part of the FNOL - Loss Details
				/*Registration - Loss Details*/


				/*Registration - Payee Information*/
						--we need to map this later. The grain is different. claim => mvmt no => payee

				/*Registration - Payee Information*/

				/*Registration - Reserve Details*/
						--These fields are mapped to TDS Claims Additional tables
				/*Registration - Reserve Details*/

				/*Payments - Settlements*/

						,claim_sg.PRIMARY_CLAIMS_HANDLER_CD
						,claim_sg.PAYMENT_EXPRESS
						,claim_sg.MAIL_CHEQUE_TO_AGENT
						,m_claim.CLIENTCD

				/*Payments - Settlements*/


				/*Close Claims - Registration Details*/
						,m_claim.LOCATIONCODE						
						,m_claim.CLAIM100X
				/*Close Claims - Registration Details*/

				/*Close Claims - Claim Feedback*/
						,mvm.REASONCD
						,mvm.SAL_CURR
						,mvm.SAL_CURR_RATE
				/*Close Claims - Claim Feedback*/


				/*Recovery - Recovery Details*/
						,m_claim.CLAIMCURR
				/*Recovery - Recovery Details*/

				/*Recovery - Claim Feedback*/
						,mvm.XOL_CURR
						,mvm.XOL_CURR_RATE
				/*Recovery - Claim Feedback*/

						,@source_key

					FROM 
						
						AW_SRC.FGEN_SG.FICC_M_CMOVT AS mvm WITH (NOLOCK) LEFT OUTER JOIN 
						AW_SRC.FGEN_SG.FICC_M_CHDR AS m_claim WITH (NOLOCK) ON mvm.CLAIMNO = m_claim.CLAIMNO COLLATE DATABASE_DEFAULT AND mvm.MVMTNO=m_claim.MVMTNO COLLATE DATABASE_DEFAULT  LEFT OUTER JOIN
						AW_SRC.FGEN_SG.FICC_M_SURVEYOR AS surv WITH (NOLOCK) ON mvm.CLAIMNO = surv.CLAIMNO COLLATE DATABASE_DEFAULT  AND mvm.MVMTNO=surv.MVMTNO COLLATE DATABASE_DEFAULT  AND m_claim.SURVEYORCD = surv.SURVEYOR_CD COLLATE DATABASE_DEFAULT  LEFT OUTER JOIN
						AW_SRC.FGEN_SG.FICC_M_WITNESS_SG AS wit WITH (NOLOCK) ON mvm.CLAIMNO = wit.CLAIMNO COLLATE DATABASE_DEFAULT  AND mvm.MVMTNO=wit.MVMTNO COLLATE DATABASE_DEFAULT  LEFT OUTER JOIN
						AW_SRC.FGEN_SG.FICC_M_CHDR_SG AS claim_sg WITH (NOLOCK) ON mvm.CLAIMNO = claim_sg.CLAIMNO COLLATE DATABASE_DEFAULT  AND mvm.MVMTNO = claim_sg.MVMTNO COLLATE DATABASE_DEFAULT LEFT OUTER JOIN
						AW_SRC.FGEN_SG.PARTY AS p_agent WITH (NOLOCK) ON m_claim.AGENTCD = p_agent.PARTYID LEFT OUTER JOIN
						AW_SRC.FGEN_SG.PARTY AS p_polholder WITH (NOLOCK) ON m_claim.POLICYCLIENTCD = p_polholder.PARTYID LEFT OUTER JOIN
						AW_SRC.FGEN_SG.PARTY AS p_notifier WITH (NOLOCK) ON m_claim.CLIENTCD = p_notifier.PARTYID LEFT OUTER JOIN
						AW_SRC.FGEN_SG.PARTY_CONTACT AS c WITH (NOLOCK) ON m_claim.CLIENTCD = c.PARTYID AND c.PURPOSE = 'M' 					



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
