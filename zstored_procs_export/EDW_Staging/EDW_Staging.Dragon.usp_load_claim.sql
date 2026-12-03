-- Database: EDW_Staging
-- Schema: Dragon
-- Procedure: usp_load_claim


CREATE   PROCEDURE  [Dragon].[usp_load_claim]
AS

/*************************************************************************************************
**		Date:		Author:					Description:
**		----------	------------	---------------------------------------
**		10/10/2019	Dave Chakraborty		Created the stored proc
**		16/08/2023	Venkatesam N		CDP-351 code changes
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
        
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'Dragon';

		Declare @NumberOfdays int
		Set @NumberOfDays=(SELECT	control_value_int 
							FROM	EDW_PREPROD.EDW2.BUILD_CONTROL
							WHERE	control_name='edw2_dragon_days_to_stage');

        UPDATE  SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER
        SET     SUBID_EDW = 'D' + SUBID_EDW
        WHERE   SUBID_EDW LIKE 'CLM%';

		SELECT	CASE WHEN CLM.SUBID_EDW LIKE 'DCLM%' THEN CLM.SUBID_EDW ELSE 'D' + CLM.SUBID_EDW END AS MSTR_PLCY_CD,
				LTRIM(RTRIM(MAS.FIRST_NAME)) AS CLAIMANT_FIRST_NAME,
				LTRIM(RTRIM(MAS.MIDDLE_NAME)) As CLAIMANT_MIDDLE_NAME,
				LTRIM(RTRIM(MAS.last_NAME)) As CLAIMANT_LAST_NAME,
				LTRIM(RTRIM(MAS.SEX)) AS CLAIMANT_GENDER,
				MAS.PTSD_FLAG,
				LOSSCAUSE.LOSS_CAUSE_CD,
				LVL3.LVL3_CAT_CD,
				LA.LOSS_AREA_CD,
				CLM.*
		into    #claimmstr
		FROM	SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER CLM
				LEFT JOIN SRC_DRW_DB.dbo.V_EDW_CLAIMANT_MASTER MAS
								ON CLM.CLAIM_ID = MAS.CLAIM_ID
								AND CLM.CLAIMANT_ID = MAS.CLAIMANT_ID
				LEFT JOIN EDW_PREPROD.cognos.ATT_LOSS_CAUSE AS LOSSCAUSE ON CLM.CLAIM_CAUSE_CODE_EDW = LOSSCAUSE.LOSS_CAUSE_CD COLLATE DATABASE_DEFAULT
						   AND LOSSCAUSE.END_DATE = '12/31/9999'
				LEFT JOIN EDW_PREPROD.cognos.ATT_LVL3_CAT AS LVL3 
								ON CLM.CATASTROPHE_CODE_EDW = LVL3.LVL3_CAT_CD COLLATE DATABASE_DEFAULT
								AND LVL3.END_DATE = '12/31/9999'
				LEFT JOIN EDW_PREPROD.cognos.ATT_LOSS_AREA AS LA ON CASE
							  WHEN CLM.ACCIDENT_STATE IN ('-9999', 'MISC' )
							  AND CLM.CLAIMCOUNTRY NOT IN ( '-9999', 'USA' )
							  THEN CLM.CLAIMCOUNTRY
							  ELSE CLM.ACCIDENT_STATE
							  END = LA.LOSS_AREA_CD COLLATE DATABASE_DEFAULT
							  AND LA.END_DATE = '12/31/9999'
		WHERE DATE_LAST_UPDATED >= DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@NumberOfDays,GETDATE())), 0)

		TRUNCATE TABLE[Dragon].[Claim]
        INSERT INTO [Dragon].[Claim]
		   ([CLM_CD]
           ,[CLM_NAME]
           ,[CLM_MSTR_REF]
           ,[MSTR_PLCY_CD]
           ,[CLM_TYP_CD]
           ,[CLM_STATUS_CD]
           ,[LOSS_BRKR_REF1]
           ,[LOSS_BRKR_REF2]
           ,[DT_LOSS_FROM]
           ,[DT_LOSS_TO]
           ,[EVNT_DT]
           ,[ADVSD_DT]
           ,[ATTACH_DT]
           ,[DT_LAST_MVMT]
           ,[DT_LAST_SEEN]
           ,[NEXT_REV_DT]
           ,[DT_LAST_UPDT]
           ,[CLM_CLSD_DT]
           ,[DT_LOSS_QUAL_CD]
           ,[LVL1_CAT_CD]
           ,[LVL2_CAT_CD]
           ,[LVL3_CAT_CD]
           ,[HNDL_BRANCH_CD]
           ,[ORGN_BRANCH_CD]
           ,[SBRGTN_CD]
           ,[DNL_REASON_CD]
           ,[ACTN_CD]
           ,[CLM_HNDLR_CD]
           ,[EMP_CLM_HNDLR_CD]
           ,[INTGRTD_OCC_CD]
           ,[NRTV_GRP_CD]
           ,[CLMT_CD]
           ,[ASSRD_CD]
           ,[USR_LAST_UPDT_CD]
           ,[LOSS_AREA_CD]
           ,[LOSS_CAUSE_CD]
           ,[LOSS_ANLYS2_CD]
           ,[LOSS_ANLYS3_CD]
           ,[LOSS_ANLYS4_CD]
           ,[ADVICE_TYPE_QUALIFIER]
           ,[DIARY_DUE_DT]
           ,[DIARY_FREQ]
           ,[DIARY_EMPLOYEE_NM]
           ,[source_key]
           ,[CLAIMNO],
			[SEVERITY],
			[SEVERE_REPORTABLE],
			[INSURANCE_TYPE_DESC],
			[INSURANCE_TYPE_CODE],
			[CLAIM_SOURCE],
			[CLAIM_CAUSE_GROUP_CODE],
			[CLAIM_CAUSE_GROUP_DESC],
			[CLAIM_MADE_DATE],
			[CLAIM_CAUSE_CODE],
			[CLAIM_CAUSE_CODE_EDW],
			[CLAIM_CAUSE_DESC],
			[CLAIMCOUNTRY],
			[CLAIMINTREGION],
			[CLAIMSTATE],
			[MASTER_CLAIM_NUMBER],
			[MASTERCLAIM],
			[INCIDENT_DESC],
			[ACCIDENT_DATE],
			[ACCIDENT_STATE],
			[ACCIDENT_ZIP],
			[ACCIDENT_LOSS_TYPE],
			[ACCIDENT_LOSS_TYPE_CODE],
			[ACCIDENT_LOSS_TYPE_GROUP_CODE],
			[ACCIDENT_LOSS_TYPE_GROUP_DESC],
			[INCIDENT_LOCATION_DESC],
			[LOSS_INDICATOR],
			[CARRIER],
			[CARRIER_ABBREV],
			[CARRIER_EDW],
			[CATASTROPHE_CODE_EDW],
			[CATASTROPHE_DESC],
			[CATASTROPHE_DESC_L1],
			[CATASTROPHE_DESC_L2],
			[DATE_REPORTED_TO_DARWIN],
			[NATURE_OF_INJURY_DESC],
			[NATURE_OF_INJURY_GROUP],
			[NATURE_OF_ALLEGATION],
			[NATURE_OF_ALLEGATION_GROU],
			[CLAIM_ALTERNATE_CAUSE_CODE],
			[CLAIM_ALTERNATE_CAUSE_DESC],
			[CLAIM_ALT_CAUSE_GROUP_CODE],
			[CLAIM_ALT_CAUSE_GROUP_DESC],
			[INCIDENT_ADDRESS1],
			[INCIDENT_ADDRESS2],
			[INCIDENT_CITY],
			[INCIDENT_STATE],
			[INCIDENT_ZIP_CODE],
			[INCIDENT_COUNTY],
			[INSURED_COUNTRY_CODE],
			[INSURED_DBA],
			[INSURED_INT_REGION],
			[INSURED_NAME1],
			[INSURED_ZIP_CODE],
			[POLICY_NUMBER],
			[POLICY_EFFECTIVE_DATE],
			[POLICY_EXPIRATION_DATE],
			[POLICYEFFYEAR],
			[PRIMARY_OR_EXCESS],
			[CLAIMANT_ID_EDW],
			[CLAIMANT_FIRST_NAME],
			[CLAIMANT_MIDDLE_NAME],
			[CLAIMANT_LAST_NAME],
			[CLAIMANT_GENDER],
			[CLAIMANT_STATUS_DESC],
			[CLAIMANTLOSSDESCRIPTION],
			[CLAIMANT_AFFILIATE_NUMBER],
			[CLAIMANT_MINOR_COVERAGE],
			[CLAIMANT_REOPENED_DATE],
			[CLAIMANT_CLASSIFICATION],
			[ADDTL_CLAIMANT_STATUS_CODE],
			[ADDTL_CLAIMANT_STATUS_DESC],
			[EXAMINER],
			[EXAMINER1],
			[EXAMINER2],
			[EXAMINER3],
			[EXAMINER_CODE],
			[EXAMINER1_CODE],
			[NSMEXAMINERPHONENUMBER],
			[NSMEXAMINEREMAILADDRESS],
			[LITIGATED],
			[LITIGATION_TYPE_DESC],
			[REPRESENTED],
			[INSURED_STATE],
			[PER_CLAIM_DEDUCTIBLE],
			[PER_CLAIM_LIMIT],
			[AFFILIATE_CLAIM_NUMBER],
			[ADDUSERID],
			[ADDUSERNAME],
			[CLAIMSTPAID],
			[CLAIMSTPADESC],
			[WAR_HAZARD_STATUS_CODE],
			[WAR_HAZARD_STATUS_DESC],
			[WAR_HAZARD_DATE_SUBMITTED],
			[WAR_HAZARD_DATE_APPROVED],
			[AOP_DESC],
			[DATE_IN_INBOX],
			[COVERAGE_CONFIRMATION_DESC],
			[CONTRACT_AGENCY],
			[CONTRACT_NUMBER],
			[PTSD_FLAG],
			[CLAIMSMADE_OCCURRENCE],
			[MEDICAL_CLASHES_FLAG_DESC],
			[MEDICAL_CLASHES_DESC],
			[LOCATION_UNIT],
			[SPECIALTY],
			[INITIAL_DEMAND],
			[DRG_COVERAGE],
			[DATE_CLAIM_ASSERTED],
			[RPGCERTIFICATEMEMBER],
			[RPGCERTIFICATENUMBER],
			[SSN],
			[BIRTH_DATE],
			[ADD_DATE],
			[ATTACHMENT],
			[DRAGON_PRODUCT],
			[DUTY_TO_DEFEND_DESC],
			[INSURER_REPORTED_DATE],
			[FILE_TYPE],
			[IVOS_PRODUCT],
			[FINPRODGRP],
			[RESERVEGROUP],
			[RESERVEMAPPINGKEY],
			[SUBID],
			[SUBID_EDW],
			[TEAM_DESC],
			CA_SIC_CD,
			CA_DOM_RGN_CD,
			CA_DOM_CTRY_CD,
			CA_DOM_ST_CD,
			ULU,
			ECH,
			ECH_NAME,
			ECH_CD,
			ECH_FIRST_NM,
			ECH_LAST_NM,
			UA_LN_TYPE,
			PART_GRP_NBR,
			MSTR_PLCY_PARENT,
			BE_START_DATE,
			BE_END_DATE,
			LB,
			Loss_BRKR_CD,
			ULU_CD
			) 

		SELECT		
			'D' + LTRIM(RTRIM(CLM.[CLAIM_ID])) + LTRIM(RTRIM(CLM.[CLAIMANT_ID])) AS CLM_CD
			,LEFT(LTRIM(RTRIM(ISNULL(INCIDENT_NAME, CLM.[CLAIMANT_NAME]))),100) AS CLM_NAME
			,LTRIM(RTRIM(CLAIMNO)) AS CLM_MSTR_REF
			,CLM.MSTR_PLCY_CD
			, '1' AS CLM_TYP_CD
		    ,CASE   
			WHEN CLAIMANT_STATUS_DESC = 'Open' THEN '1'  
									  WHEN CLAIMANT_STATUS_DESC = 'Re-Open' THEN '2'  
									  WHEN CLAIMANT_STATUS_DESC ='Finalized Pending Subrogation' THEN '3'
									  WHEN CLAIMANT_STATUS_DESC = 'Closed' THEN '4' 
									  WHEN CLAIMANT_STATUS_DESC ='WH-Recovery' THEN '6' 
		    END AS CLM_STATUS_CD,  
			'Uncoded' AS LOSS_BRKR_REF1
			,'Uncoded' AS LOSS_BRKR_REF2
			,ACCIDENTDATE AS DT_LOSS_FROM
			, ACCIDENTDATE as DT_LOSS_TO
			,INCIDENT_DATE as EVNT_DT
			,INSURER_REPORTED_DATE as ADVSD_DT
			,CLM.ADD_DATE as ATTACH_DT
			,CLAIM_MADE_DATE as DT_LAST_MVMT
			,CAST('01/01/1900' AS DATETIME) AS DT_LAST_SEEN
			,NEXTREVIEWDATE as NEXT_REV_DT
			,DATE_LAST_UPDATED as DT_LAST_UPDT	
			,CLOSED_DATE as CLM_CLSD_DT
			, '-9999' AS DT_LOSS_QUAL_CD
			, CLM.CATASTROPHE_CODE_EDW_L1 AS LVL1_CAT_CD
			, CLM.CATASTROPHE_CODE_EDW_L2 AS LVL2_CAT_CD
			, CLM.LVL3_CAT_CD
			, HANDLINGBRANCH AS HNDL_BRANCH_CD
			, HANDLINGBRANCH AS ORGN_BRANCH_CD
			, '-9999' AS SBRGTN_CD
			, '-9999' AS DNL_REASON_CD
			, '-9999' AS ACTN_CD
			,	CAST(UPPER('DRW_' + REPLACE(LTRIM(RTRIM(EXAMINER1)),' ', '')) AS VARCHAR(255)) AS CLM_HNDLR_CD
			, '-9999' AS EMP_CLM_HNDLR_CD
			, '-9999' AS INTGRTD_OCC_CD
			, '-9999' AS NRTV_GRP_CD
			, CLAIMANT_ID_EDW
			, CASE	WHEN ASSRD.ASSRD_CD is not null THEN ASSRD.ASSRD_CD 
					Else '-9999' 
					END ASSRD_CD
			,'-9999' AS USR_LAST_UPDT_CD
			, CLM.LOSS_AREA_CD
			, CLM.LOSS_CAUSE_CD
			, '-9999' AS LOSS_ANLYS2_CD
			, '-9999' AS LOSS_ANLYS3_CD
			, '-9999' AS LOSS_ANLYS4_CD
			, 'Uncoded' AS ADVICE_TYPE_QUALIFIER
			, CAST('01/01/1900' AS DATETIME) AS  DIARY_DUE_DT
			, '-9999' AS DIARY_FREQ
			, '-9999' AS DIARY_EMPLOYEE_NM 
			, @source_key AS source_key
			,[CLAIMNO],
			[SEVERITY],
			[SEVEREREPORTABLE] as SEVERE_REPORTABLE,
			[INSURANCE_TYPE_DESC],
			[INSURANCE_TYPE_CODE],
			'IVOS' as [CLAIM_SOURCE],
			[CLAIM_CAUSE_GROUP_CODE],
			[CLAIM_CAUSE_GROUP_DESC],
			[CLAIM_MADE_DATE],
			[CLAIM_CAUSE_CODE],
			[CLAIM_CAUSE_CODE_EDW],
			[CLAIM_CAUSE_DESC],
			[CLAIMCOUNTRY],
			[CLAIMINTREGION],
			[CLAIMSTATE],
			[MASTER_CLAIM_NUMBER],
			[MASTERCLAIM],
			[INCIDENT_DESC],
			ACCIDENTDATE as [ACCIDENT_DATE],
			[ACCIDENT_STATE],
			[ACCIDENT_ZIP],
			[ACCIDENT_LOSS_TYPE],
			[ACCIDENT_LOSS_TYPE_CODE],
			[ACCIDENT_LOSS_TYPE_GROUP_CODE],
			[ACCIDENT_LOSS_TYPE_GROUP_DESC],
			[INCIDENT_LOCATION_DESC],
			[LOSS_INDICATOR],
			[CARRIER],
			[CARRIER_ABBREV],
			[CARRIER_EDW],
			[CATASTROPHE_CODE_EDW],
			[CATASTROPHE_DESC],
			[CATASTROPHE_DESC_L1],
			[CATASTROPHE_DESC_L2],
			[DATE_REPORTED_TO_DARWIN],
			[NATURE_OF_INJURY_DESC],
			[NATURE_OF_INJURY_GROUP],
			[NATURE_OF_ALLEGATION],
			NATURE_OF_ALLEGATION_GROUP as [NATURE_OF_ALLEGATION_GROU],
			[CLAIM_ALTERNATE_CAUSE_CODE],
			[CLAIM_ALTERNATE_CAUSE_DESC],
			[CLAIM_ALT_CAUSE_GROUP_CODE],
			[CLAIM_ALT_CAUSE_GROUP_DESC],
			[INCIDENT_ADDRESS1],
			[INCIDENT_ADDRESS2],
			[INCIDENT_CITY],
			CLAIMSTATE AS INCIDENT_STATE,
			[INCIDENT_ZIP_CODE],
			[INCIDENT_COUNTY],
			[INSURED_COUNTRY_CODE],
			[INSURED_DBA],
			[INSURED_INT_REGION],
			[INSURED_NAME1],
			[INSURED_ZIP_CODE],
			[POLICY_NUMBER],
			[POLICY_EFFECTIVE_DATE],
			[POLICY_EXPIRATION_DATE],
			[POLICYEFFYEAR],
			[PRIMARY_OR_EXCESS],
			[CLAIMANT_ID_EDW],
			CLAIMANT_FIRST_NAME,
			CLAIMANT_MIDDLE_NAME,
			CLAIMANT_LAST_NAME,
			CLAIMANT_GENDER,
			[CLAIMANT_STATUS_DESC],
			[CLAIMANTLOSSDESCRIPTION],
			[CLAIMANT_AFFILIATE_NUMBER],
			[CLAIMANT_MINOR_COVERAGE],
			[CLAIMANT_REOPENED_DATE],
			[CLAIMANT_CLASSIFICATION],
			[ADDTL_CLAIMANT_STATUS_CODE],
			[ADDTL_CLAIMANT_STATUS_DESC],
			[EXAMINER],
			[EXAMINER1],
			[EXAMINER2],
			[EXAMINER3],
			[EXAMINER_CODE],
			[EXAMINER1_CODE],
			[NSMEXAMINERPHONENUMBER],
			[NSMEXAMINEREMAILADDRESS],
			[LITIGATED],
			[LITIGATION_TYPE_DESC],
			[REPRESENTED],
			[INSURED_STATE],
			[PER_CLAIM_DEDUCTIBLE],
			[PER_CLAIM_LIMIT],
			[AFFILIATE_CLAIM_NUMBER],
			[ADDUSERID],
			[ADDUSERNAME],
			[CLAIMSTPAID],
			[CLAIMSTPADESC],
			[WAR_HAZARD_STATUS_CODE],
			[WAR_HAZARD_STATUS_DESC],
			[WAR_HAZARD_DATE_SUBMITTED],
			[WAR_HAZARD_DATE_APPROVED],
			[AOP_DESC],
			[DATE_IN_INBOX],
			[COVERAGE_CONFIRMATION_DESC],
			[CONTRACT_AGENCY],
			[CONTRACT_NUMBER],
			[PTSD_FLAG],
			[CLAIMSMADE_OCCURRENCE],
			[MEDICAL_CLASHES_FLAG_DESC],
			[MEDICAL_CLASHES_DESC],
			[LOCATION_UNIT],
			[SPECIALTY],
			[INITIAL_DEMAND],
			[DRG_COVERAGE],
			[DATE_CLAIM_ASSERTED],
			[RPGCERTIFICATEMEMBER],
			[RPGCERTIFICATENUMBER],
			[SSN],
			CLM.BIRTH_DATE AS [BIRTH_DATE],
			CLM.[ADD_DATE] As ADD_DATE,
			[ATTACHMENT],
			[DRAGON_PRODUCT],
			[DUTY_TO_DEFEND_DESC],
			[INSURER_REPORTED_DATE],
			filetype as [FILE_TYPE],
			[IVOS_PRODUCT],
			[FINPRODGRP],
			[RESERVEGROUP],
			[RESERVEMAPPINGKEY],
			CLM.[SUBID] AS SUBID,
			[SUBID_EDW],
			[TEAM_DESC],
			'Uncoded' AS CA_SIC_CD ,
			'' AS CA_DOM_RGN_CD ,
			'' AS CA_DOM_CTRY_CD ,
            		'' AS CA_DOM_ST_CD,
			'DR_00000' AS ULU , 
			mp.UW AS ECH ,
              		mp.UW_NAME AS ECH_NAME ,
			mp.UW_CD AS ECH_CD,
             		mp.UW_FIRST_NM AS ECH_FIRST_NM ,
              		mp.UW_LAST_NM AS ECH_LAST_NM ,
			'Uncoded' AS UA_LN_TYPE ,
			'Uncoded' AS PART_GRP_NBR ,
			  CASE WHEN SUBID_EDW LIKE 'DCLM%' THEN SUBID_EDW ELSE 'D' + SUBID_EDW END AS MSTR_PLCY_PARENT ,
                        '01/01/2008' AS BE_START_DATE ,
                        '12/31/9999' AS BE_END_DATE,
			brkr.be_ID as LB,
			brkr.brkr_CD as Loss_BRKR_CD,
 			UPPER('DRW_' + REPLACE(LTRIM(RTRIM(EXAMINER1)), ' ', '')) AS ULU_CD

		FROM	#claimmstr CLM
				LEFT JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON CLM.MSTR_PLCY_CD collate database_default = MP.BE_ID
				LEFT JOIN EDW_PREPROD.cognos.ATT_ASSRD AS ASSRD 
								ON MP.ASSRD = ASSRD.old_BE_ID COLLATE DATABASE_DEFAULT
								AND ASSRD.END_DATE = '12/31/9999'
				LEFT JOIN EDW_PREPROD.cognos.ATT_BRKR AS BRKR ON MP.BRKR = BRKR.OLD_BE_ID COLLATE DATABASE_DEFAULT
																	  AND BRKR.END_DATE = '12/31/9999'

		where mp.policy_source = 'DRAGON'
		
		SELECT @vn_rows_processed = COUNT(*) FROM [EDW_Staging].Dragon.Claim
	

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

