-- Database: AW_STG
-- Schema: actuarial
-- Procedure: usp_load_northamerica_policy


--EXEC [actuarial].[usp_load_northamerica_policy]

CREATE PROCEDURE [actuarial].[usp_load_northamerica_policy]
AS

	/*****************************************************************************
	*		Name:	actuarial.usp_load_northamerica_policy
	*		Desc:	Loads policy fact table which is then pushed to shared services server.
	*		Tables:  
	*			actuarial.northamerica_Policy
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
    -- northamerica POlicy Ref Data
    -- **************************************

    IF OBJECT_ID('tempdb..##rsd') IS NOT NULL
        DROP TABLE ##rsd;

    SELECT DISTINCT
            DIRECT_MSTR_PLCY_OID ,
            FINPRODGROUP ,
            COVERAGE ,
            BUSINESSTYPECODE
    INTO    ##rsd
    FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
    WHERE   DIRECT_MSTR_PLCY_OID LIKE 'd%';


      TRUNCATE TABLE [AW_STG].[actuarial].northamerica_policy

INSERT INTO [AW_STG].[actuarial].[northamerica_Policy]
           ([PolicyNumber]
           ,[ActuarialLOB]
           ,[FinancialProductGroup]
           ,[AssuredState]
           ,[AssuredPostalCode]
           ,[PolicyName]
           ,[AWWFlag]
           ,[BranchGroup]
           ,[Branch]
           ,[InceptionDate]
           ,[ExpiryDate]
           ,[ProductDepartmentName]
           ,[LOB]
           ,[Product]
           ,[ProductGroupName]
           ,[SubProduct]
           ,[PolicyRecordType]
           ,[PolicySource]
           ,[PolicyStatus]
           ,[PolicyForm]
           ,[RenewalBusiness]
           ,[NumberofInstallments]
           ,[RiskLocationCountry]
           ,[RiskLocationRegion]
           ,[RiskLocationState]
           ,[PolicySpecificAssuredCountry]
           ,[PolicySpecificAssuredRegion]
           ,[PolicySpecificAssuredState]
           ,[AssuredNAICIndustryGroup]
           ,[USBusinessType]
           ,[AssuredLegalName]
           ,[BrokerLegalName]
           ,[BrokerGroup]
           ,[BrokerProductionRegion]
           ,[BrokerType]
           ,[BrokerCommissionPercent]
           ,[InsurerName]
           ,[UnderwriterName]
           ,[MasterAffiliateFlag]
           ,[MasterPolicyNumber]
           ,[AWWTiedLimits]
           ,[AWWTiedLimitsDetails]
           ,[AffiliateBusinessType]
           ,[AffiliateBusinessTypeName]
           ,[AffiliateBranch]
           ,[AffiliateBranchCode]
           ,[AffiliateBranchName]
           ,[IssuingBranch]
           ,[AffiliateDepartment]
           ,[AffiliateDepartmentCode]
           ,[AffiliateDepartmentName]
           ,[AffiliateBranchGroup]
           ,[AffiliateBranchGroupCode]
           ,[AffiliateBranchGroupName]
           ,[AffiliatePolicyLineofBusiness]
           ,[AffiliatePolicyLineofBusinessCode]
           ,[AffiliatePolicyLineofBusinessName]
           ,[MasterPolicyNumber_fromAffiliate]
           ,[AffiliateGLT1Code]
           ,[DRSubmissionID]
           ,[DRSubprogram]
           ,[DRTreatyAllocation]
           ,[DRTypeofOrg]
           ,[DRTypeofOrgID]
           ,[DRCoverage]
           ,[DRDefenseInOut]
           ,[DRGoalGroup]
           ,[DRPublicFlag]
           ,[DRReinsuranceOnly]
           ,[DRSideADIC]
           ,[DRSource]
           ,[PolicyRevenue_PRGM]
           ,[PrimaryCode_PRGM]
           ,[ProgramManager_PRGM]
           ,[SecondaryCode_PRGM]
           ,[DRPollutionAttachment]
           ,[DRPollutionPrimaryLImit]
           ,[DRPremOpsAttachment]
           ,[DRPremOpsPrimaryLimit]
           ,[DRPrimaryExcess]
           ,[DRProductAttachment]
           ,[DRProductPrimaryLimit]
           ,[DRAutoAttachment]
           ,[DRAutoPrimaryLimit]
           ,[DRConstruction]
           ,[DRPrimaryExcessFlag]
           ,[DRStackedFlag]
           ,[DRStackedOverPolicyNumber]
           ,[DRStackedOverSubid]
           ,[OccurrenceDefenseInOut]
           ,[OccurrenceDescription1]
           ,[OccurrenceDescription2]
           ,[OccurrenceCoverage]
           ,[OccurrenceOtherCoverage]
           ,[OccurrenceRetention]
           ,[OccurrenceExchangeRate]
           ,[OccurrenceLimit_USD]
           ,[OccurrencePartOf_USD]
           ,[OccurrenceAttachment_USD]
           ,[AggregateLiabilityLimit_USD]
           ,[AggregateLiabilityPartOf_USD]
           ,[AggregateLiabilityAttachment_USD]
           ,[PGUPROGRAMCODE]
		   ,[PolicyAdmittedFlag]
		   
,[SUBDED1] 
,[SUBDED2] 
,[SUBDED3] 
,[SUBDED4] 
,[SUBDED5] 
,[SUBDED6] 
,[SUBDED7] 
,[SUBDED8] 
,[SUBDED9] 
,[SUBDED10]
,[SUBDED11]
,[SUBDED12]
,[SUBDED13]
,[SUBDED14]
,[SUBDED15]
,[SUBDED16]
,[SUBDED17]
,[SUBDED18]
,[SUBDED19]
,[SUBDED20]
,[SUBDED21]
,[SUBDED22]
,[SUBDED23]
,[SUBDED24]
,[SUBDED25]
,[SUBDED26]
,[SUBDED27]
,[SUBDED28]
,[SUBDED29]
,[SUBDED30]
,[SUBDED31]
,[SUBDED32]
,[SUBDED33]
,[SUBDED34]
,[SUBDED35]
,[SUBDED36]
,[SUBDED37]
,[SUBDED38]
,[SUBDED39]
,[SUBDED40]
,[SUBDED41]
,[SUBDED42]
,[SUBDED43]
,[SUBDED44]
,[SUBDED45]
,[SUBDED46]
,[SUBDED47]
,[SUBDED48]

,[SUBLIMIT1] 
,[SUBLIMIT2] 
,[SUBLIMIT3] 
,[SUBLIMIT4] 
,[SUBLIMIT5] 
,[SUBLIMIT6] 
,[SUBLIMIT7] 
,[SUBLIMIT8] 
,[SUBLIMIT9] 
,[SUBLIMIT10]
,[SUBLIMIT11]
,[SUBLIMIT12]
,[SUBLIMIT13]
,[SUBLIMIT14]
,[SUBLIMIT15]
,[SUBLIMIT16]
,[SUBLIMIT17]
,[SUBLIMIT18]
,[SUBLIMIT19]
,[SUBLIMIT20]
,[SUBLIMIT21]
,[SUBLIMIT22]
,[SUBLIMIT23]
,[SUBLIMIT24]
,[SUBLIMIT25]
,[SUBLIMIT26]
,[SUBLIMIT27]
,[SUBLIMIT28]
,[SUBLIMIT29]
,[SUBLIMIT30]
,[SUBLIMIT31]
,[SUBLIMIT32]
,[SUBLIMIT33]
,[SUBLIMIT34]
,[SUBLIMIT35]
,[SUBLIMIT36]
,[SUBLIMIT37]
,[SUBLIMIT38]
,[SUBLIMIT39]
,[SUBLIMIT40]
,[SUBLIMIT41]
,[SUBLIMIT42]
,[SUBLIMIT43]
,[SUBLIMIT44]
,[SUBLIMIT45]
,[SUBLIMIT46]
,[SUBLIMIT47]
,[SUBLIMIT48]
,[SUBLIMIT49]
,[SUBLIMIT50]
,[SUBLIMIT51]
,[SUBLIMIT52]
,[SUBLIMIT53]
,[SUBLIMIT54]
,[SUBLIMIT55]
,[SUBLIMIT56]
,[SUBLIMIT57]
,[SUBLIMIT58]
,[SUBLIMIT59]
,[SUBLIMIT60]
,[SUBLIMIT61]
,[SUBLIMIT62]
,[SUBLIMIT63]
,[SUBLIMIT64]
,[SUBLIMIT65]
,[SUBLIMIT66]
,[SUBLIMIT67]
,[SUBLIMIT68]
,[SUBLIMIT69]
,[SUBLIMIT70]
,[SUBLIMIT71]
,[SUBLIMIT72]
,[SUBLIMIT73]
,[SUBLIMIT74]
,[SUBLIMIT75]
,[SUBLIMIT76]
,[SUBLIMIT77]
,[SUBLIMIT78]
,[SUBLIMIT79]
,[SUBLIMIT80]
,[SUBLIMIT81]
,[SUBLIMIT82]
,[SUBLIMIT83]
,[SUBLIMIT84]
,[SUBLIMIT85]
,[SUBLIMIT86]
,[SUBLIMIT87]
,[SUBLIMIT88]
,[SUBLIMIT89]
,[BRKR_ADDR_LN_3]	
,[SubPolicyType]
		   )


SELECT  DISTINCT --TOP 10000
        PolicyNumber = mpd.PLCY_NBR ,
        ActuarialLOB = ACTUARIAL_LOB ,
        FinancialProductGroup = rs.FINPRODGROUP ,
        AssuredState = mpd.ASSRD_ST ,
        AssuredPostalCode = mpd.ASSRD_POSTAL_CD ,
        PolicyName = PLCY_NAME ,
        AWWFlag = AwwFlag ,
        BranchGroup = BRCH_GRP_NAME ,
        Branch = BRANCH_NAME ,
        InceptionDate = mpd.INCEPT__1 ,
        ExpiryDate = mpd.EXP__1 ,
        ProductDepartmentName = PLCY_PROD_DEPT_NAME ,
        LOB = LOB_NAME ,
        Product = PROD_NAME ,
        ProductGroupName = PROD_GRP_NAME ,
        SubProduct = POLICY_SUBPRODUCT ,
        PolicyRecordType = PLCY_REC_TYPE_NAME ,
        PolicySource = attp.POLICY_SOURCE ,
        PolicyStatus = PLCY_STAT_NAME ,
        PolicyForm = PLCY_FORM_NAME ,
        RenewalBusiness = mpd.RENEW_BUS_NAME ,
        NumberofInstallments = mpd.NBR_OF_INST_NAME ,
        RiskLocationCountry = mpd.RISK_LOC_CTRY_NAME ,
        RiskLocationRegion = mpd.RISK_LOC_REG_NAME ,
        RiskLocationState = mpd.RISK_LOC_ST_NAME ,
        PolicySpecificAssuredCountry = mpd.ASSRD_CTRY ,
        PolicySpecificAssuredRegion = mpd.ASSRD_REG ,
        PolicySpecificAssuredState = mpd.ASSRD_ST ,
        AssuredNAICIndustryGroup = mpd.ASSRD_NAIC ,
        USBusinessType = BUSINESSTYPECODE ,
        AssuredLegalName = mpd.ASSRD_LEGAL_NM ,
        BrokerLegalName = mpd.BRKR_LEGAL_NM ,
        BrokerGroup = mpd.BRKRGRP_NAME ,
		-- changed 8/11/2016
        BrokerProductionRegion = brok.BROKER_ZONE ,
        BrokerType = DRBROKERTYPE ,
        BrokerCommissionPercent = mpd.COMM_P_1 , 
		-- changed 8/11/2016
        InsurerName = mpd.INSRD_NAME ,
        UnderwriterName = mpd.UW_NAME ,
        MasterAffiliateFlag = attp.MasterAffiliateFlag ,
        MasterPolicyNumber = attp.MasterPolicyNumber ,
        AWWTiedLimits = attp.AwwTiedLimits ,
        AWWTiedLimitsDetails = attp.AwwTiedLimitsDetails ,
        AffiliateBusinessType = aff.AFFILIATE_BUSINESSTYPE ,
        AffiliateBusinessTypeName = aff.AFFILIATE_BUSINESSTYPE_NAME ,
        AffiliateBranch = aff.AFFILIATE_BRANCH ,
        AffiliateBranchCode = aff.AFFILIATE_BRANCH_CD ,
        AffiliateBranchName = aff.AFFILIATE_BRANCH_NAME ,
        IssuingBranch = CASE WHEN attp.MasterAffiliateFlag IN ( 'A', 'S' )
                             THEN aff.AFFILIATE_BRANCH_NAME
                             ELSE mpd.BRANCH_NAME
                        END ,
        AffiliateDepartment = aff.AFFILIATE_DEPT ,
        AffiliateDepartmentCode = aff.AFFILIATE_DEPT_CD ,
        AffiliateDepartmentName = aff.AFFILIATE_DEPT_NAME ,
        AffiliateBranchGroup = aff.AFFILIATE_BRCH_GROUP ,
        AffiliateBranchGroupCode = aff.Affiliate_Branch_Group_CD ,
        AffiliateBranchGroupName = aff.AFFILIATE_BRANCH_GROUP_NAME ,
        AffiliatePolicyLineofBusiness = aff.AFFILIATE_PLCY_LOB ,
        AffiliatePolicyLineofBusinessCode = aff.AFFILIATE_PLCY_LOB_CD ,
        AffiliatePolicyLineofBusinessName = aff.AFFILIATE_PLCY_LOB_NAME ,
        MasterPolicyNumber_fromAffiliate = aff.MSTR_PLCY_NBR ,
        AffiliateGLT1Code = aff.AFFILIATE_GL_T1CODE ,
        DRSubmissionID = attp.DR_SUBMISSIONID ,
        DRSubprogram = attp.DR_SUBPROGRAM ,
        DRTreatyAllocation = attp.SUBTREATYALLOC ,
        DRTypeofOrg = attp.DR_TYPEOFORG ,
        DRTypeofOrgID = attp.DR_TYPEOFORGID ,
        DRCoverage = rs.COVERAGE ,
        DRDefenseInOut = attp.DR_SUBDEFENSEIVO ,
        DRGoalGroup = attp.DR_GOALGROUP ,
        DRPublicFlag = attp.DR_PUBLICFLAG ,
        DRReinsuranceOnly = attp.DR_REINSURANCEONLY ,
        DRSideADIC = attp.DR_SIDEADIC ,
        DRSource = attp.DR_SOURCE ,
        PolicyRevenue_PRGM = attp.PGM_POL_REVENUE ,
        PrimaryCode_PRGM = attp.PGM_ ,
        ProgramManager_PRGM = attp.PGM_PROGRAM_MANAGER ,
        SecondaryCode_PRGM = attp.PGM_SECONDARY_CODE ,
        DRPollutionAttachment = DR_POLLUTION_ATTACH ,
        DRPollutionPrimaryLImit = sd.DR_POLLUTION_PRIMARY_LIMIT ,
        DRPremOpsAttachment = sd.DR_PREMOPS_ATTACH ,
        DRPremOpsPrimaryLimit = sd.DR_PREMOPS_PRIMARY_LIMIT ,
        DRPrimaryExcess = attp.DR ,
        DRProductAttachment = sd.DR_PRODUCT_ATTACH ,
        DRProductPrimaryLimit = sd.DR_PRODUCT_PRIMARY_LIMIT ,
        DRAutoAttachment = sd.DR_AUTO_ATTACH ,
        DRAutoPrimaryLimit = sd.DR_AUTO_PRIMARY_LIMIT ,
        DRConstruction = attp.CONSTRUCTION ,
        DRPrimaryExcessFlag = attp.DR ,
        attp.STACKED AS DRStackedFlag ,
        STACKED_OVER_PLCY_NBR DRStackedOverPolicyNumber ,
        attp.STACKED_OVER_SUBID DRStackedOverSubid ,
        OccurrenceDefenseInOut = sd.OCC_DEFENSE_IN_OUT ,
        OccurrenceDescription1 = sd.OCC_DESC_1 ,
        OccurrenceDescription2 = sd.OCC_DESC_2 ,
        OccurrenceCoverage = sd.OCC_COVERAGE ,
        OccurrenceOtherCoverage = sd.OCC_OTHER_COVERAGE ,
        OccurrenceRetention = sd.OCC_RETENTION ,
        OccurrenceExchangeRate = sd.OCC_EXCH_RT ,
        OccurrenceLimit_USD = sd.OCC_LIMIT * sd.OCC_EXCH_RT ,
        OccurrencePartOf_USD = sd.OCC_PART_OF * sd.OCC_EXCH_RT ,
        OccurrenceAttachment_USD = sd.OCC_ATTACH * sd.OCC_EXCH_RT ,
        AggregateLiabilityLimit_USD = sd.AGG_LIAB_LIMIT * sd.OCC_EXCH_RT ,
        AggregateLiabilityPartOf_USD = sd.AGG_LIAB_PART_OF * sd.OCC_EXCH_RT ,
        AggregateLiabilityAttachment_USD = sd.AGG_LIAB_ATTACH
        * sd.AGG_LIAB_EXCH_RT ,
        pgu.PGUPROGRAMCODE      ,
		[PolicyAdmittedFlag] = attp.PLCY_ADMITTED_FLAG ,

attp.[SUBDED1] 
,attp.[SUBDED2] 
,attp.[SUBDED3] 
,attp.[SUBDED4] 
,attp.[SUBDED5] 
,attp.[SUBDED6] 
,attp.[SUBDED7] 
,attp.[SUBDED8] 
,attp.[SUBDED9] 
,attp.[SUBDED10]
,attp.[SUBDED11]
,attp.[SUBDED12]
,attp.[SUBDED13]
,attp.[SUBDED14]
,attp.[SUBDED15]
,attp.[SUBDED16]
,attp.[SUBDED17]
,attp.[SUBDED18]
,attp.[SUBDED19]
,attp.[SUBDED20]
,attp.[SUBDED21]
,attp.[SUBDED22]
,attp.[SUBDED23]
,attp.[SUBDED24]
,attp.[SUBDED25]
,attp.[SUBDED26]
,attp.[SUBDED27]
,attp.[SUBDED28]
,attp.[SUBDED29]
,attp.[SUBDED30]
,attp.[SUBDED31]
,attp.[SUBDED32]
,attp.[SUBDED33]
,attp.[SUBDED34]
,attp.[SUBDED35]
,attp.[SUBDED36]
,attp.[SUBDED37]
,attp.[SUBDED38]
,attp.[SUBDED39]
,attp.[SUBDED40]
,attp.[SUBDED41]
,attp.[SUBDED42]
,attp.[SUBDED43]
,attp.[SUBDED44]
,attp.[SUBDED45]
,attp.[SUBDED46]
,attp.[SUBDED47]
,attp.[SUBDED48]

,attp.[SUBLIMIT1] 
,attp.[SUBLIMIT2] 
,attp.[SUBLIMIT3] 
,attp.[SUBLIMIT4] 
,attp.[SUBLIMIT5] 
,attp.[SUBLIMIT6] 
,attp.[SUBLIMIT7] 
,attp.[SUBLIMIT8] 
,attp.[SUBLIMIT9] 
,attp.[SUBLIMIT10]
,attp.[SUBLIMIT11]
,attp.[SUBLIMIT12]
,attp.[SUBLIMIT13]
,attp.[SUBLIMIT14]
,attp.[SUBLIMIT15]
,attp.[SUBLIMIT16]
,attp.[SUBLIMIT17]
,attp.[SUBLIMIT18]
,attp.[SUBLIMIT19]
,attp.[SUBLIMIT20]
,[SUBLIMIT21]
,[SUBLIMIT22]
,[SUBLIMIT23]
,[SUBLIMIT24]
,[SUBLIMIT25]
,[SUBLIMIT26]
,[SUBLIMIT27]
,[SUBLIMIT28]
,[SUBLIMIT29]
,[SUBLIMIT30]
,[SUBLIMIT31]
,[SUBLIMIT32]
,[SUBLIMIT33]
,[SUBLIMIT34]
,[SUBLIMIT35]
,[SUBLIMIT36]
,[SUBLIMIT37]
,[SUBLIMIT38]
,[SUBLIMIT39]
,[SUBLIMIT40]
,[SUBLIMIT41]
,[SUBLIMIT42]
,[SUBLIMIT43]
,[SUBLIMIT44]
,[SUBLIMIT45]
,[SUBLIMIT46]
,[SUBLIMIT47]
,[SUBLIMIT48]
,[SUBLIMIT49]
,[SUBLIMIT50]
,[SUBLIMIT51]
,[SUBLIMIT52]
,[SUBLIMIT53]
,[SUBLIMIT54]
,[SUBLIMIT55]
,[SUBLIMIT56]
,[SUBLIMIT57]
,[SUBLIMIT58]
,[SUBLIMIT59]
,[SUBLIMIT60]
,[SUBLIMIT61]
,[SUBLIMIT62]
,[SUBLIMIT63]
,[SUBLIMIT64]
,[SUBLIMIT65]
,[SUBLIMIT66]
,[SUBLIMIT67]
,[SUBLIMIT68]
,[SUBLIMIT69]
,[SUBLIMIT70]
,[SUBLIMIT71]
,[SUBLIMIT72]
,[SUBLIMIT73]
,[SUBLIMIT74]
,[SUBLIMIT75]
,[SUBLIMIT76]
,[SUBLIMIT77]
,[SUBLIMIT78]
,[SUBLIMIT79]
,[SUBLIMIT80]
,[SUBLIMIT81]
,[SUBLIMIT82]
,[SUBLIMIT83]
,[SUBLIMIT84]
,[SUBLIMIT85]
,[SUBLIMIT86]
,[SUBLIMIT87]
,[SUBLIMIT88]
,[SUBLIMIT89]
,brok.BRKR_ADDR_LN_3 
,sub.SUBPOLICYTYPE AS SubPolicyType


        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
        INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
        LEFT OUTER JOIN EDW_PREPROD..ATT_PLCY_AFFILIATE_EDW aff ON aff.PLCY_NBR = mpd.PLCY_NBR
        INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd ON sd.BE_ID = mpd.BE_ID
        LEFT OUTER JOIN ( SELECT    DIRECT_MSTR_PLCY_OID ,
                                    FINPRODGROUP ,
                                    COVERAGE ,
                                    BUSINESSTYPECODE
                          FROM      ##rsd
                        ) rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
        INNER JOIN EDW_PREPROD.dbo.ATT_BRKR_EDW brok ON brok.BE_ID = mpd.BRKR
                                                        AND brok.END_DATE = '12/31/9999'
        LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_SUBMISSION sub
		ON sub.SUBID = attp.DR_SUBMISSIONID

        LEFT OUTER JOIN ( SELECT DISTINCT
                                    PGU_PUBLICOFFICIALS_SUBID ,
                                    PGUPROGRAMCODE
                          FROM      AW_SRC.darwin.DW_POLICY_PGU_PUBLICOFFICIALS
                        ) pgu ON pgu.PGU_PUBLICOFFICIALS_SUBID = attp.DR_SUBMISSIONID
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
        );

        					
		    /*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        
        		-- New Request Add CyberFlag

        UPDATE  pol
        SET     pol.CyberFlag = ISNULL(uw.CyberFlag, 'No')
        FROM    [AW_STG].[actuarial].northamerica_policy pol
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_UWFLAGS uw ON uw.PolicyNumber COLLATE Latin1_General_CI_AI = pol.PolicyNumber;

        --correct missing branch groups
        UPDATE nap
        SET nap.BranchGroup = usbm.BranchGroup
        --SELECT nap.PolicyNumber, nap.Branch, nap.BranchGroup, usbm.BranchGroup
        FROM [AW_STG].[actuarial].northamerica_policy nap
        LEFT JOIN DM_DataStandard.dbo.USBranchMappings usbm
        ON nap.Branch = usbm.BranchName COLLATE DATABASE_DEFAULT
        WHERE nap.Branch = 'AWAC Bermuda Lloyds'
        AND nap.BranchGroup LIKE 'Not classi%'
                
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,@v_max_event_id)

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

        SET @v_user_message = 'Error: Loading fact table dbo.northamerica_policy for northamerica Reporting'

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


