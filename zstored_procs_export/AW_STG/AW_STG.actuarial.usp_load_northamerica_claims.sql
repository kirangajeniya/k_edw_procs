-- Database: AW_STG
-- Schema: actuarial
-- Procedure: usp_load_northamerica_claims


--exec AW_STG.[actuarial].[usp_load_northamerica_claims]

CREATE PROCEDURE [actuarial].[usp_load_northamerica_claims]
AS

	/*****************************************************************************
	*		Name:	actuarial.usp_load_northamerica_claims
	*		Desc:	Loads policy fact table which is then pushed to shared services server.
	*		Tables:  
	*			actuarial.northamerica_claims
	*
	*		Date:		    Author:			       Description:
	*		----------	------------	     ---------------------------------------
  **  11/23/2015	Robert Mc Gonigle  Initial version.
  **                                 Add monthly task to populate and push
  **                                 new northamerica tables to shared services server.
  **                                 AccuRev 1802. INC0248599, CCB #5915.
  **  02/02/2016	Robert Mc Gonigle  Updates.
  **                                 AccuRev 1908. INC0263431, CCB #6257.
  **  07/06/2017	Robert Mc Gonigle  Include records with ActuarialLOB LIKE 'LlyBermuda%'.
	**	                               AccuRev #3714, Jira #: SD-5847, CCB #: 8867  
  **  08/14/2017	Robert Mc Gonigle  Correct branch group for LlyBermuda records.
	**	                               AccuRev #3897, Jira #: SD-5847, CCB #: 9055
	******************************************************************************/

	SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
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
        @v_object_name VARCHAR(50),
        @v_date_time datetime = GETDATE()

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    SELECT @v_data_datetime = CAST(etlData AS DATETIME)
    FROM edw_staging.dbo.[_ETLControl]
    WHERE etlKey = 'Build_date'

    BEGIN TRY 

      -- **************************************
      -- northamerica Claims Ref Data
      -- **************************************

      TRUNCATE TABLE [AW_STG].[actuarial].northamerica_Claims

      INSERT INTO [AW_STG].actuarial.northamerica_Claims
               ([ClaimMasterReference]
               ,[ActuarialLOB]
               ,[FinancialProductGroup]
               ,[BranchName]
               ,[BranchGroupName]
               ,[MasterClaim]
               ,[MasterClaimNumber]
               ,[MedicalClashesDesc]
               ,[MedicalClashedFlagDesc]
               ,[ClaimantName]
               ,[ActionCode]
               ,[SeverityCode]
               ,[HandlingBranchName]
               ,[ClaimHandlerName]
               ,[ClaimSource]
               ,[ClaimStatusName]
               ,[AdditionalClaimStatusName]
               ,[EventDate]
               ,[AccidentDate]
               ,[IncidentDescription]
               ,[CauseofLossName]
               ,[ClaimCauseGroupCode]
               ,[ClaimCauseGroup]
               ,[ClaimAlternateCauseCode]
               ,[ClaimAlternateCause]
               ,[ClaimAlternateCauseGroupCode]
               ,[ClaimAlternateCauseGroup]
               ,[ClaimsTPAID]
               ,[ClaimsTPAName]
               ,[DarwinExaminer]
               ,[InsuranceType]
               ,[InvolvedDoctor]
               ,[Litigated]
               ,[LitigatedType]
               ,[AdvisedDate]
               ,[AttachmentDate]
               ,[ClaimClosedDate]
               ,[PolicyNumber]
               ,[InceptionDate]
               ,[ExpiryDate]
               ,[InsurerName]
               ,[LOB]
               ,[AWWFlag]
               ,[MasterAffiliateFlag]
               ,[MasterPolicyNumber]
               ,[DRASPN]
               ,[DRCoreCraft]
               ,[DRDefenseInOut]
               ,[DRGoalGroup]
               ,[DRLeadGroup]
               ,[DRLOB]
               ,[DRPlanGroup]
               ,[DRPrimaryExcess]
               ,[DRPublicFlag]
               ,[DRReincuranceOnly]
               ,[DRSideADIC]
               ,[DRSource]
               ,[DRStatusComments]
               ,[DRSubprogram]
               ,[DRSubAWProductLine]
               ,[DRTypeofOrigin]
               ,[AOPDesc]
               ,[PerClaimDeductible]
               ,[PerClaimLimit]
               ,[OccurrenceLimitUSD]
               ,[OccurrencePartOfUSD]
               ,[OccurrenceAttachmentUSD]
               ,[OccurrenceRetention]
               ,[WarHazardStatusCode]
               ,[WarHazardStatusDescription]
               ,[WarHazardSubmitted]
               ,[WarHazardApproved]
               ,[AssuredState]
               ,[AssuredRegion]
               ,[AssuredPostalCode]
               ,[AssuredName]
               ,[AssuredNAIC]
               ,[RiskLocationRegion]
               ,[RiskLocationRegionCode]
               ,[RiskLocationCountry]
               ,[RiskLocationCountryCode]
               ,[RiskLocationState]
               ,[RiskLocationStateCode]
               ,[InsurerCode]
               ,[ProductDepartmentName]
               ,[BrokerName]
               ,[BrokerLegalName]
               ,[IVOSProduct]
               ,[Level1CatastropheCode]
               ,[Level2CatastropheCode]
               ,[Level3CatastropheCode]
               ,[DateOfLossFrom])
    SELECT 
            mce.CLM_MSTR_REF AS ClaimMasterReference ,
            ACTUARIAL_LOB AS ActuarialLOB ,
            mce.FINPRODGRP AS FinancialProductGroup ,
            mpd.BRANCH_NAME AS BranchName ,
            mpd.BRCH_GRP_NAME AS BranchGroupName ,
            mce.MASTERCLAIM AS MasterClaim ,
            mce.MASTER_CLAIM_NUMBER AS MasterClaimNumber ,
            mce.MEDICAL_CLASHES_DESC AS MedicalClashesDesc ,
            mce.MEDICAL_CLASHES_FLAG_DESC AS MedicalClashedFlagDesc ,
            mce.CLAIMANT_NAME AS ClaimantName ,
            mce.ACTN_CD AS ActionCode ,
            mce.SEVERITY_CODE AS SeverityCode ,
            mce.HNDL_BRNCH_NAME AS HandlingBranchName ,
            mce.CLM_HNDLR_NAME AS ClaimHandlerName ,
            mce.CLAIM_SOURCE AS ClaimSource ,
            mce.CLM_STAT_NAME AS ClaimStatusName ,
            mce.ADDTL_CLAIMANT_STATUS_DESC AS AdditionalClaimStatusName ,
            mce.EVNT_DT AS EventDate ,
            mce.ACCIDENT_DATE AS AccidentDate ,
            mce.INCIDENT_DESC AS IncidentDescription ,
            mce.LOSS_CAUSE_NAME AS CauseofLossName ,
            mce.CLAIM_CAUSE_GROUP_CODE AS ClaimCauseGroupCode ,
            mce.CLAIM_CAUSE_GROUP_DESC AS ClaimCauseGroup ,
            mce.CLAIM_ALTERNATE_CAUSE_CODE AS ClaimAlternateCauseCode ,
            mce.CLAIM_ALTERNATE_CAUSE_DESC AS ClaimAlternateCause ,
            mce.CLAIM_ALT_CAUSE_GROUP_CODE AS ClaimAlternateCauseGroupCode ,
            mce.CLAIM_ALT_CAUSE_GROUP_DESC AS ClaimAlternateCauseGroup ,
            mce.CLAIMSTPAID AS ClaimsTPAID ,
            mce.CLAIMSTPADESC AS ClaimsTPAName ,
            mce.EXAMINER1 AS DarwinExaminer ,
            mce.INSURANCE_TYPE_DESC AS InsuranceType ,
            mce.INCIDENT_LOCATION_DESC AS InvolvedDoctor ,
            mce.LITIGATED AS Litigated ,
            mce.LITIGATION_TYPE_DESC AS LitigatedType ,
            mce.ADVSD_DT AS AdvisedDate ,
            mce.ATTCH_DT AS AttachmentDate ,
            mce.CLAIM_CLOSED_DATE AS ClaimClosedDate ,
            mpd.PLCY_NBR AS PolicyNumber ,
            mpd.INCEPT__1 AS InceptionDate ,
            mpd.EXP__1 AS ExpiryDate ,
            mpd.INSRD_NAME AS InsurerName ,
            mpd.PLCY_LOB_NAME AS LOB ,
            attp.AwwFlag AS AWWFlag ,
            attp.MasterAffiliateFlag AS MasterAffiliateFlag ,
            attp.MasterPolicyNumber AS MasterPolicyNumber ,
            attp.DR_ASPN AS DRASPN ,
            attp.DR_CORECRAFT AS DRCoreCraft ,
            attp.DR_SUBDEFENSEIVO AS DRDefenseInOut ,
            attp.DR_GOALGROUP AS DRGoalGroup ,
            attp.DR_LEADGROUP AS DRLeadGroup ,
            attp.DR_LINEOFBUSINESS AS DRLOB ,
            attp.DR_PLANGROUP AS DRPlanGroup ,
            attp.DR AS DRPrimaryExcess ,
            attp.DR_PUBLICFLAG AS DRPublicFlag ,
            attp.DR_REINSURANCEONLY AS DRReincuranceOnly ,
            attp.DR_SIDEADIC AS DRSideADIC ,
            attp.DR_SOURCE AS DRSource ,
            attp.DR_STATUSCOMMENTS AS DRStatusComments ,
            attp.DR_SUBPROGRAM AS DRSubprogram ,
            attp.DRSubAWProductLine AS DRSubAWProductLine ,
            attp.DR_TYPEOFORG AS DRTypeofOrigin ,
            mce.AOP_DESC AS AOPDesc ,
            mce.PER_CLAIM_DEDUCTIBLE AS PerClaimDeductible ,
            mce.PER_CLAIM_LIMIT AS PerClaimLimit ,
            MAX(sd.OCC_LIMIT * sd.OCC_EXCH_RT) AS OccurrenceLimitUSD ,
            MAX(sd.OCC_PART_OF * sd.OCC_EXCH_RT) AS OccurrencePartOfUSD ,
            MAX(sd.OCC_ATTACH * sd.OCC_EXCH_RT) AS OccurrenceAttachmentUSD ,
            MAX(sd.OCC_RETENTION) AS OccurrenceRetention ,
            mce.WAR_HAZARD_STATUS_CODE AS WarHazardStatusCode ,
            mce.WAR_HAZARD_STATUS_DESC AS WarHazardStatusDescription ,
            mce.WAR_HAZARD_DATE_SUBMITTED AS WarHazardSubmitted ,
            mce.WAR_HAZARD_DATE_APPROVED AS WarHazardApproved ,
            mpd.ASSRD_ST AS AssuredState ,
            mpd.ASSRD_REG AS AssuredRegion ,
            mpd.ASSRD_POSTAL_CD AS AssuredPostalCode ,
            mpd.ASSRD_NAME AS AssuredName ,
            mpd.ASSRD_NAIC AS AssuredNAIC ,
            mpd.RISK_LOC_REG_NAME AS RiskLocationRegion ,
            mpd.RISK_LOC_REG_CD AS RiskLocationRegionCode ,
            mpd.RISK_LOC_CTRY_NAME AS RiskLocationCountry ,
            mpd.RISK_LOC_CTRY_CD AS RiskLocationCountryCode ,
            mpd.RISK_LOC_ST_NAME AS RiskLocationState ,
            mpd.RISK_LOC_ST_CD AS RiskLocationStateCode ,
            mpd.INSRD_CD AS InsurerCode ,
            mpd.PLCY_PROD_DEPT_NAME AS ProductDepartmentName ,
            mpd.BRKR_NAME AS BrokerName ,
            mpd.BRKR_LEGAL_NM AS BrokerLegalName ,
            mce.IVOS_PRODUCT AS IVOSProduct ,
            mce.LVL1_CAT_CD AS Level1CatastropheCode ,
            mce.LVL2_CAT_CD AS Level2CatastropheCode ,
            mce.LVL3_CAT_CD AS Level3CatastropheCode ,
            mce.DT_LOSS_FROM AS DateOfLossFrom
    FROM    EDW_PREPROD.dbo.MAP_CLM_EDW mce
            LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.BE_ID = mce.MSTR_PLCY_PARENT
            LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd ON sd.BE_ID = mpd.BE_ID
            LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
            LEFT OUTER JOIN EDW_PREPROD..ATT_PLCY_AFFILIATE_EDW aff ON aff.PLCY_NBR = mpd.PLCY_NBR
    WHERE   ( ( attp.POLICY_SOURCE = 'DRAGON' )
    --)
              OR ( attp.POLICY_SOURCE = 'GENIUS'
                   AND ( attp.ACTUARIAL_LOB LIKE 'US%'
                         OR attp.ACTUARIAL_LOB LIKE 'Bermuda%'
                         OR attp.ACTUARIAL_LOB LIKE 'BDA/SWI%'
                         OR attp.ACTUARIAL_LOB LIKE 'LlyBermuda%'
                       )
                 )
              OR ( attp.AwwFlag = 'Y'
                   AND mpd.BRCH_GRP_NAME IN ( 'Bermuda', 'USA' )
                 )
            )
    GROUP BY mce.CLM_MSTR_REF ,
            ACTUARIAL_LOB ,
            mce.FINPRODGRP ,
            mpd.BRANCH_NAME ,
            mpd.BRCH_GRP_NAME ,
            mce.MASTERCLAIM ,
            mce.MASTER_CLAIM_NUMBER ,
            mce.MEDICAL_CLASHES_DESC ,
            mce.MEDICAL_CLASHES_FLAG_DESC ,
            mce.CLAIMANT_NAME ,
            mce.ACTN_CD ,
            mce.SEVERITY_CODE ,
            mce.HNDL_BRNCH_NAME ,
            mce.CLM_HNDLR_NAME ,
            mce.CLAIM_SOURCE ,
            mce.CLM_STAT_NAME ,
            mce.ADDTL_CLAIMANT_STATUS_DESC ,
            mce.EVNT_DT ,
            mce.ACCIDENT_DATE ,
            mce.INCIDENT_DESC ,
            mce.LOSS_CAUSE_NAME ,
            mce.CLAIM_CAUSE_GROUP_CODE ,
            mce.CLAIM_CAUSE_GROUP_DESC ,
            mce.CLAIM_ALTERNATE_CAUSE_CODE ,
            mce.CLAIM_ALTERNATE_CAUSE_DESC ,
            mce.CLAIM_ALT_CAUSE_GROUP_CODE ,
            mce.CLAIM_ALT_CAUSE_GROUP_DESC ,
            mce.CLAIMSTPAID ,
            mce.CLAIMSTPADESC ,
            mce.EXAMINER1 ,
            mce.INSURANCE_TYPE_DESC ,
            mce.INCIDENT_LOCATION_DESC ,
            mce.LITIGATED ,
            mce.LITIGATION_TYPE_DESC ,
            mce.ADVSD_DT ,
            mce.ATTCH_DT ,
            mce.CLAIM_CLOSED_DATE ,
            mpd.PLCY_NBR ,
            mpd.INCEPT__1 ,
            mpd.EXP__1 ,
            mpd.INSRD_NAME ,
            mpd.PLCY_LOB_NAME ,
            attp.AwwFlag ,
            attp.MasterAffiliateFlag ,
            attp.MasterPolicyNumber ,
            attp.DR_ASPN ,
            attp.DR_CORECRAFT ,
            attp.DR_SUBDEFENSEIVO ,
            attp.DR_GOALGROUP ,
            attp.DR_LEADGROUP ,
            attp.DR_LINEOFBUSINESS ,
            attp.DR_PLANGROUP ,
            attp.DR ,
            attp.DR_PUBLICFLAG ,
            attp.DR_REINSURANCEONLY ,
            attp.DR_SIDEADIC ,
            attp.DR_SOURCE ,
            attp.DR_STATUSCOMMENTS ,
            attp.DR_SUBPROGRAM ,
            attp.DRSubAWProductLine ,
            attp.DR_TYPEOFORG ,
            mce.AOP_DESC ,
            mce.PER_CLAIM_DEDUCTIBLE ,
            mce.PER_CLAIM_LIMIT ,
            mce.WAR_HAZARD_STATUS_CODE ,
            mce.WAR_HAZARD_STATUS_DESC ,
            mce.WAR_HAZARD_DATE_SUBMITTED ,
            mce.WAR_HAZARD_DATE_APPROVED ,
            mpd.ASSRD_ST ,
            mpd.ASSRD_REG ,
            mpd.ASSRD_POSTAL_CD ,
            mpd.ASSRD_NAME ,
            mpd.ASSRD_NAIC ,
            mpd.RISK_LOC_REG_NAME ,
            mpd.RISK_LOC_REG_CD ,
            mpd.RISK_LOC_CTRY_NAME ,
            mpd.RISK_LOC_CTRY_CD ,
            mpd.RISK_LOC_ST_NAME ,
            mpd.RISK_LOC_ST_CD ,
            mpd.INSRD_CD ,
            mpd.PLCY_PROD_DEPT_NAME ,
            mpd.BRKR_NAME ,
            mpd.BRKR_LEGAL_NM ,
            mce.IVOS_PRODUCT ,
            mce.LVL1_CAT_CD ,
            mce.LVL2_CAT_CD ,
            mce.LVL3_CAT_CD ,
            mce.DT_LOSS_FROM
        					
		    /*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,@v_max_event_id)
        
        --correct missing branch groups
        UPDATE nap
        SET nap.BranchGroupName = usbm.BranchGroup
        --SELECT nap.PolicyNumber, nap.BranchName, nap.BranchGroupName, usbm.BranchGroup
        FROM [AW_STG].[actuarial].northamerica_Claims nap
        LEFT JOIN DM_DataStandard.dbo.USBranchMappings usbm
        ON nap.BranchName = usbm.BranchName COLLATE DATABASE_DEFAULT
        WHERE nap.BranchName = 'AWAC Bermuda Lloyds'
        AND nap.BranchGroupName LIKE 'Not classi%'

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
           @pn_rows_processed = @v_rows_processed,
           @pdt_data_datetime = @v_data_datetime,
           @pdt_process_start_datetime = @v_process_start_datetime,
           @pdt_process_end_datetime = @v_process_end_datetime,
           @pn_error_number = @v_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @v_max_event_id						
						

    END TRY

    BEGIN CATCH
        

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading fact table dbo.northamerica_claims for northamerica Reporting'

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
            @status = 0, @remedy = 'Contact EDW team.'

		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	


