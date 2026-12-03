-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_NoCommas_MaxEndorsement



CREATE PROCEDURE [dbo].[usp_NoCommas_MaxEndorsement]
AS

  /*****************************************************************************
            **   Name:  [dbo].[usp_NoCommas_MaxEndorsement]
            **   Desc:     updates table
            **   Tables:    edw_staging.dbo.STG_CBE_Coverage_NOCOMMAS
            **				edw_staging.dbo.STG_CBE_Policy          
            **				edw_staging.dbo.STG_CBE_SECTIONDETAIL_NOCOMMAS
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    9Jan2012    Suzanne Hirbour       Conversion from legacy .sql file
            **
            **
 ******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
                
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

 IF NOT EXISTS (
                  SELECT etl_controller_key 
                  FROM   ETL.dbo.etl_controller
                  WHERE   process_name = @vs_process_name
                  )
                  
BEGIN
              
        SET @vs_user_message = 'Error: Initial logging failed '
            + @vs_process_name  + '.  Process was halted.'
                            
            /*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

            /*Raise error to SQL Agent*/
        
            
            SET @vn_error_severity = 1;
            SET @vn_error_state = 10 ;
			RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
END

ELSE
      
BEGIN


			BEGIN TRY 

					BEGIN TRANSACTION                                
                                  


-- POLICY
DECLARE @STG_CBE_Policy_TMP TABLE
([PolicyCode] [varchar](100) NOT null
	,[PolicyEndorsementNumber] [varchar](10) NOT NULL
	, PolCode_EndorsNum  VARCHAR(150)PRIMARY KEY)


INSERT INTO @STG_CBE_Policy_TMP 
	([PolicyCode] 
	,[PolicyEndorsementNumber]
	,PolCode_EndorsNum )
	
	SELECT     PolicyCode
			, MAX(PolicyEndorsementNumber)--AS PolicyEndorsementNumber
			, [PolicyCode] + MAX(PolicyEndorsementNumber) 
	FROM         edw_staging.dbo.STG_CBE_Policy
	GROUP BY PolicyCode

DECLARE @STG_CBE_PolicyMax TABLE (
	[PolicyCode] [varchar](100) NOT NULL,
	[PolicyName] [varchar](200) NULL,
	[PolicyEndorsementNumber] [varchar](10) NOT NULL,
	[MasterEndorsementStartDate] [varchar](200) NULL,
	[MasterEndorsementEndDate] [varchar](200) NULL,
	[Kalido_TransactionDateTime] [varchar](200) NULL,
	[PolicyReferenceID] [varchar](100) NULL,
	[PolicyRenewalOf] [varchar](100) NULL,
	[LastUpdatedDate] [varchar](200) NULL,
	[AWAC_Percent_Share] [varchar](100) NULL,
	[Commission_Percent] [varchar](100) NULL,
	[ReasonCode] [varchar](100) NULL,
	[CancellationTermsCode] [varchar](200) NULL,
	[ProductCode] [varchar](20) NULL,
	[PolicyTermCode] [varchar](200) NULL,
	[PolicyFormCode] [varchar](20) NULL,
	[BranchCode] [varchar](200) NULL,
	[PolicyCoverageTypeCode] [varchar](20) NULL,
	[InwardOutwardCode] [varchar](200) NULL,
	[PolicyTypeCode] [varchar](20) NULL,
	[NewRenewalCode] [varchar](20) NULL,
	[InstallmentFrequencyCode] [varchar](20) NULL,
	[PolicyStatusCode] [varchar](20) NULL,
	[PolicyRecordTypeCode] [varchar](20) NULL,
	[CountryOfOriginCode] [varchar](200) NULL,
	[NoOfInstallmentsCode] [varchar](20) NULL,
	[Employee_UnderwriterCode] [varchar](20) NULL,
	[Employee_UACode] [varchar](200) NULL,
	[BrokerContact_BrokerCode] [varchar](200) NULL,
	[BrokerContact_OrigBrokerCode] [varchar](200) NULL,
	[Company_BrokerCode] [varchar](200) NULL,
	[Company_InsuredCode] [varchar](200) NULL,
	[Company_AssuredCode] [varchar](200) NULL,
	[Company_ReAssuredCode] [varchar](200) NULL,
	[Company_RSCBrokerCode] [varchar](200) NULL,
	[Company_OriginatingBrokerCode] [varchar](200) NULL,
	[CompanyCaptiveCode] [varchar](200) NULL,
	[LOBCode] [varchar](200) NULL,
	[PolicyInceptionDate] [varchar](200) NULL,
	[PolicyExpiryDate] [varchar](100) NULL,
	[PolicyWrittenDate] [varchar](100) NULL,
	[UnderwritingYear] [varchar](10) NULL,
	[PolicyInternalStatusCode] [varchar](20) NULL,
	[PLCY_RENEW_BUS_CD] [varchar](20) NULL,
	[PLCY_ASSMD_DIRECT_CD] [varchar](20) NULL,
	[DEPT_CD] [varchar](20) NULL,
	[SKELETON_CD] [varchar](20) NULL,
	[AUTH_CD] [varchar](20) NULL,
	[DateRecieved] [varchar](40) NULL,
	[BoundDate] [varchar](40) NULL,
	[DateQuoted] [varchar](40) NULL,
	[PendingLitDate] [varchar](40) NULL,
	[LineOfBusinessCode] [varchar](40) NULL,
	[PUCCode] [varchar](40) NULL,
	[SectionCode] [varchar](40) NULL,
	[FET_Percent] [varchar](100) NULL,
	[Other_Percent] [varchar](100) NULL,
	[Tax_Percent] [varchar](100) NULL,
	[Comm_Percent] [varchar](100) NULL,
	[RSC_Comm_Percent] [varchar](100) NULL,
	[RI_Override_Percent] [varchar](100) NULL,
	[IPT_Tax_Flat_Amount] [varchar](100) NULL,
	[HQ_State] [varchar](5) NULL,
	[HQ_Country] [varchar](5) NULL,
	[HQ_Region] [varchar](5) NULL,
	[LossAdjusterCode] [varchar](50) NULL,
	[AdmittedFlag] [varchar](10) NULL,
	[ICP] [money] NULL,
	[ICP_FLAG] [varchar](10) NULL,
	[USBusType] [varchar](255) NULL,
	[USBusTypeFlag] [varchar](255) NULL,
	[CountType] [varchar](50) NULL,
	[CountAmount] [int] NULL,
	[ADRLevel] [varchar](50) NULL,
	[PGM_RevenuePerPolicy] [decimal](18, 0) NULL,
	[PGM_PrimaryClass] [varchar](50) NULL,
	[PGM_SecondaryClass] [varchar](50) NULL,
	[PolicySource] [varchar](200) NULL,
	[PolicySubProduct] [varchar](200) NULL,
	[DRPrimaryExcess] [varchar](200) NULL,
	[DRPublicFlag] [varchar](200) NULL,
	[DRReinsuranceOnly] [varchar](200) NULL,
	[DRSubDefenseIVO] [varchar](200) NULL,
	[DRSource] [varchar](200) NULL,
	[DRSubprogram] [varchar](200) NULL,
	[DRTypeOfOrg] [varchar](200) NULL,
	[DRTypeOfOrgID] [int] NULL,
	[DRSideADIC] [varchar](200) NULL,
	[DRASPN] [varchar](200) NULL,
	[DRCoreCraft] [varchar](200) NULL,
	[DRGoalGroup] [varchar](200) NULL,
	[DRPlanGroup] [varchar](200) NULL,
	[DRLineOfBusiness] [varchar](200) NULL,
	[DRLeadGroup] [varchar](200) NULL,
	[DRStatusComments] [varchar](200) NULL,
	[DRSubmissionID] [INT] NULL,
	[PGM_ProgramManager] [varchar](200) NULL,
	[AggregateDeductibleFlag] [varchar](10) NULL,
	[AggregateAmount] [varchar](50) NULL,
	[MaintenanceDeductible] [varchar](50) NULL,
	[NumLawyers] [decimal](18, 0) NULL,
	[RenewalNotMatchExpiry] [varchar](10) NULL,
	[POL_PK] [INT]IDENTITY (1,1) PRIMARY KEY)
	
	

INSERT INTO @STG_CBE_PolicyMax
           ([PolicyCode]
           ,[PolicyName]
           ,[PolicyEndorsementNumber]
           ,[MasterEndorsementStartDate]
           ,[MasterEndorsementEndDate]
           ,[Kalido_TransactionDateTime]
           ,[PolicyReferenceID]
           ,[PolicyRenewalOf]
           ,[LastUpdatedDate]
           ,[AWAC_Percent_Share]
           ,[Commission_Percent]
           ,[ReasonCode]
           ,[CancellationTermsCode]
           ,[ProductCode]
           ,[PolicyTermCode]
           ,[PolicyFormCode]
           ,[BranchCode]
           ,[PolicyCoverageTypeCode]
           ,[InwardOutwardCode]
           ,[PolicyTypeCode]
           ,[NewRenewalCode]
           ,[InstallmentFrequencyCode]
           ,[PolicyStatusCode]
           ,[PolicyRecordTypeCode]
           ,[CountryOfOriginCode]
           ,[NoOfInstallmentsCode]
           ,[Employee_UnderwriterCode]
           ,[Employee_UACode]
           ,[BrokerContact_BrokerCode]
           ,[BrokerContact_OrigBrokerCode]
           ,[Company_BrokerCode]
           ,[Company_InsuredCode]
           ,[Company_AssuredCode]
           ,[Company_ReAssuredCode]
           ,[Company_RSCBrokerCode]
           ,[Company_OriginatingBrokerCode]
           ,[CompanyCaptiveCode]
           ,[LOBCode]
           ,[PolicyInceptionDate]
           ,[PolicyExpiryDate]
           ,[PolicyWrittenDate]
           ,[UnderwritingYear]
           ,[PolicyInternalStatusCode]
           ,[PLCY_RENEW_BUS_CD]
           ,[PLCY_ASSMD_DIRECT_CD]
           ,[DEPT_CD]
           ,[SKELETON_CD]
           ,[AUTH_CD]
           ,[DateRecieved]
           ,[BoundDate]
           ,[DateQuoted]
           ,[PendingLitDate]
           ,[LineOfBusinessCode]
           ,[PUCCode]
           ,[SectionCode]
           ,[FET_Percent]
           ,[Other_Percent]
           ,[Tax_Percent]
           ,[Comm_Percent]
           ,[RSC_Comm_Percent]
           ,[RI_Override_Percent]
           ,[IPT_Tax_Flat_Amount]
           ,[HQ_State]
           ,[HQ_Country]
           ,[HQ_Region]
           ,[LossAdjusterCode]
           ,[AdmittedFlag]
           ,[ICP]
           ,[ICP_FLAG]
           ,[USBusType]
           ,[USBusTypeFlag]
           ,[CountType]
           ,[CountAmount]
           ,[ADRLevel]
           ,[PGM_RevenuePerPolicy]
           ,[PGM_PrimaryClass]
           ,[PGM_SecondaryClass]
           ,[PolicySource]
           ,[PolicySubProduct]
           ,[DRPrimaryExcess]
           ,[DRPublicFlag]
           ,[DRReinsuranceOnly]
           ,[DRSubDefenseIVO]
           ,[DRSource]
           ,[DRSubprogram]
           ,[DRTypeOfOrg]
           ,[DRTypeOfOrgID]
           ,[DRSideADIC]
           ,[DRASPN]
           ,[DRCoreCraft]
           ,[DRGoalGroup]
           ,[DRPlanGroup]
           ,[DRLineOfBusiness]
           ,[DRLeadGroup]
           ,[DRStatusComments]
           ,[DRSubmissionID]
           ,[PGM_ProgramManager]
           ,[AggregateDeductibleFlag]
           ,[AggregateAmount]
           ,[MaintenanceDeductible]
           ,[NumLawyers]
           ,[RenewalNotMatchExpiry])
		SELECT [PolicyCode]
			  ,[PolicyName]
			  ,[PolicyEndorsementNumber]
			  ,[MasterEndorsementStartDate]
			  ,[MasterEndorsementEndDate]
			  ,[Kalido_TransactionDateTime]
			  ,[PolicyReferenceID]
			  ,[PolicyRenewalOf]
			  ,[LastUpdatedDate]
			  ,[AWAC_Percent_Share]
			  ,[Commission_Percent]
			  ,[ReasonCode]
			  ,[CancellationTermsCode]
			  ,[ProductCode]
			  ,[PolicyTermCode]
			  ,[PolicyFormCode]
			  ,[BranchCode]
			  ,[PolicyCoverageTypeCode]
			  ,[InwardOutwardCode]
			  ,[PolicyTypeCode]
			  ,[NewRenewalCode]
			  ,[InstallmentFrequencyCode]
			  ,[PolicyStatusCode]
			  ,[PolicyRecordTypeCode]
			  ,[CountryOfOriginCode]
			  ,[NoOfInstallmentsCode]
			  ,[Employee_UnderwriterCode]
			  ,[Employee_UACode]
			  ,[BrokerContact_BrokerCode]
			  ,[BrokerContact_OrigBrokerCode]
			  ,[Company_BrokerCode]
			  ,[Company_InsuredCode]
			  ,[Company_AssuredCode]
			  ,[Company_ReAssuredCode]
			  ,[Company_RSCBrokerCode]
			  ,[Company_OriginatingBrokerCode]
			  ,[CompanyCaptiveCode]
			  ,[LOBCode]
			  ,[PolicyInceptionDate]
			  ,[PolicyExpiryDate]
			  ,[PolicyWrittenDate]
			  ,[UnderwritingYear]
			  ,[PolicyInternalStatusCode]
			  ,[PLCY_RENEW_BUS_CD]
			  ,[PLCY_ASSMD_DIRECT_CD]
			  ,[DEPT_CD]
			  ,[SKELETON_CD]
			  ,[AUTH_CD]
			  ,[DateRecieved]
			  ,[BoundDate]
			  ,[DateQuoted]
			  ,[PendingLitDate]
			  ,[LineOfBusinessCode]
			  ,[PUCCode]
			  ,[SectionCode]
			  ,[FET_Percent]
			  ,[Other_Percent]
			  ,[Tax_Percent]
			  ,[Comm_Percent]
			  ,[RSC_Comm_Percent]
			  ,[RI_Override_Percent]
			  ,[IPT_Tax_Flat_Amount]
			  ,[HQ_State]
			  ,[HQ_Country]
			  ,[HQ_Region]
			  ,[LossAdjusterCode]
			  ,[AdmittedFlag]
			  ,[ICP]
			  ,[ICP_FLAG]
			  ,[USBusType]
			  ,[USBusTypeFlag]
			  ,[CountType]
			  ,[CountAmount]
			  ,[ADRLevel]
			  ,[PGM_RevenuePerPolicy]
			  ,[PGM_PrimaryClass]
			  ,[PGM_SecondaryClass]
			  ,[PolicySource]
			  ,[PolicySubProduct]
			  ,[DRPrimaryExcess]
			  ,[DRPublicFlag]
			  ,[DRReinsuranceOnly]
			  ,[DRSubDefenseIVO]
			  ,[DRSource]
			  ,[DRSubprogram]
			  ,[DRTypeOfOrg]
			  ,[DRTypeOfOrgID]
			  ,[DRSideADIC]
			  ,[DRASPN]
			  ,[DRCoreCraft]
			  ,[DRGoalGroup]
			  ,[DRPlanGroup]
			  ,[DRLineOfBusiness]
			  ,[DRLeadGroup]
			  ,[DRStatusComments]
			  ,[DRSubmissionID]
			  ,[PGM_ProgramManager]
			  ,[AggregateDeductibleFlag]
			  ,[AggregateAmount]
			  ,[MaintenanceDeductible]
			  ,[NumLawyers]
			  ,[RenewalNotMatchExpiry]
		  FROM [EDW_Staging].[dbo].[STG_CBE_Policy]
		  WHERE  PolicyCode + PolicyEndorsementNumber in (select PolCode_EndorsNum  from @STG_CBE_Policy_TMP)
  
  
  
TRUNCATE table edw_staging.dbo.STG_CBE_Policy


INSERT INTO edw_staging.dbo.STG_CBE_Policy
           ([PolicyCode]
           ,[PolicyName]
           ,[PolicyEndorsementNumber]
           ,[MasterEndorsementStartDate]
           ,[MasterEndorsementEndDate]
           ,[Kalido_TransactionDateTime]
           ,[PolicyReferenceID]
           ,[PolicyRenewalOf]
           ,[LastUpdatedDate]
           ,[AWAC_Percent_Share]
           ,[Commission_Percent]
           ,[ReasonCode]
           ,[CancellationTermsCode]
           ,[ProductCode]
           ,[PolicyTermCode]
           ,[PolicyFormCode]
           ,[BranchCode]
           ,[PolicyCoverageTypeCode]
           ,[InwardOutwardCode]
           ,[PolicyTypeCode]
           ,[NewRenewalCode]
           ,[InstallmentFrequencyCode]
           ,[PolicyStatusCode]
           ,[PolicyRecordTypeCode]
           ,[CountryOfOriginCode]
           ,[NoOfInstallmentsCode]
           ,[Employee_UnderwriterCode]
           ,[Employee_UACode]
           ,[BrokerContact_BrokerCode]
           ,[BrokerContact_OrigBrokerCode]
           ,[Company_BrokerCode]
           ,[Company_InsuredCode]
           ,[Company_AssuredCode]
           ,[Company_ReAssuredCode]
           ,[Company_RSCBrokerCode]
           ,[Company_OriginatingBrokerCode]
           ,[CompanyCaptiveCode]
           ,[LOBCode]
           ,[PolicyInceptionDate]
           ,[PolicyExpiryDate]
           ,[PolicyWrittenDate]
           ,[UnderwritingYear]
           ,[PolicyInternalStatusCode]
           ,[PLCY_RENEW_BUS_CD]
           ,[PLCY_ASSMD_DIRECT_CD]
           ,[DEPT_CD]
           ,[SKELETON_CD]
           ,[AUTH_CD]
           ,[DateRecieved]
           ,[BoundDate]
           ,[DateQuoted]
           ,[PendingLitDate]
           ,[LineOfBusinessCode]
           ,[PUCCode]
           ,[SectionCode]
           ,[FET_Percent]
           ,[Other_Percent]
           ,[Tax_Percent]
           ,[Comm_Percent]
           ,[RSC_Comm_Percent]
           ,[RI_Override_Percent]
           ,[IPT_Tax_Flat_Amount]
           ,[HQ_State]
           ,[HQ_Country]
           ,[HQ_Region]
           ,[LossAdjusterCode]
           ,[AdmittedFlag]
           ,[ICP]
           ,[ICP_FLAG]
           ,[USBusType]
           ,[USBusTypeFlag]
           ,[CountType]
           ,[CountAmount]
           ,[ADRLevel]
           ,[PGM_RevenuePerPolicy]
           ,[PGM_PrimaryClass]
           ,[PGM_SecondaryClass]
           ,[PolicySource]
           ,[PolicySubProduct]
           ,[DRPrimaryExcess]
           ,[DRPublicFlag]
           ,[DRReinsuranceOnly]
           ,[DRSubDefenseIVO]
           ,[DRSource]
           ,[DRSubprogram]
           ,[DRTypeOfOrg]
           ,[DRTypeOfOrgID]
           ,[DRSideADIC]
           ,[DRASPN]
           ,[DRCoreCraft]
           ,[DRGoalGroup]
           ,[DRPlanGroup]
           ,[DRLineOfBusiness]
           ,[DRLeadGroup]
           ,[DRStatusComments]
           ,[DRSubmissionID]
           ,[PGM_ProgramManager]
           ,[AggregateDeductibleFlag]
           ,[AggregateAmount]
           ,[MaintenanceDeductible]
           ,[NumLawyers]
           ,[RenewalNotMatchExpiry])
		SELECT [PolicyCode]
			  ,[PolicyName]
			  ,[PolicyEndorsementNumber]
			  ,[MasterEndorsementStartDate]
			  ,[MasterEndorsementEndDate]
			  ,[Kalido_TransactionDateTime]
			  ,[PolicyReferenceID]
			  ,[PolicyRenewalOf]
			  ,[LastUpdatedDate]
			  ,[AWAC_Percent_Share]
			  ,[Commission_Percent]
			  ,[ReasonCode]
			  ,[CancellationTermsCode]
			  ,[ProductCode]
			  ,[PolicyTermCode]
			  ,[PolicyFormCode]
			  ,[BranchCode]
			  ,[PolicyCoverageTypeCode]
			  ,[InwardOutwardCode]
			  ,[PolicyTypeCode]
			  ,[NewRenewalCode]
			  ,[InstallmentFrequencyCode]
			  ,[PolicyStatusCode]
			  ,[PolicyRecordTypeCode]
			  ,[CountryOfOriginCode]
			  ,[NoOfInstallmentsCode]
			  ,[Employee_UnderwriterCode]
			  ,[Employee_UACode]
			  ,[BrokerContact_BrokerCode]
			  ,[BrokerContact_OrigBrokerCode]
			  ,[Company_BrokerCode]
			  ,[Company_InsuredCode]
			  ,[Company_AssuredCode]
			  ,[Company_ReAssuredCode]
			  ,[Company_RSCBrokerCode]
			  ,[Company_OriginatingBrokerCode]
			  ,[CompanyCaptiveCode]
			  ,[LOBCode]
			  ,[PolicyInceptionDate]
			  ,[PolicyExpiryDate]
			  ,[PolicyWrittenDate]
			  ,[UnderwritingYear]
			  ,[PolicyInternalStatusCode]
			  ,[PLCY_RENEW_BUS_CD]
			  ,[PLCY_ASSMD_DIRECT_CD]
			  ,[DEPT_CD]
			  ,[SKELETON_CD]
			  ,[AUTH_CD]
			  ,[DateRecieved]
			  ,[BoundDate]
			  ,[DateQuoted]
			  ,[PendingLitDate]
			  ,[LineOfBusinessCode]
			  ,[PUCCode]
			  ,[SectionCode]
			  ,[FET_Percent]
			  ,[Other_Percent]
			  ,[Tax_Percent]
			  ,[Comm_Percent]
			  ,[RSC_Comm_Percent]
			  ,[RI_Override_Percent]
			  ,[IPT_Tax_Flat_Amount]
			  ,[HQ_State]
			  ,[HQ_Country]
			  ,[HQ_Region]
			  ,[LossAdjusterCode]
			  ,[AdmittedFlag]
			  ,[ICP]
			  ,[ICP_FLAG]
			  ,[USBusType]
			  ,[USBusTypeFlag]
			  ,[CountType]
			  ,[CountAmount]
			  ,[ADRLevel]
			  ,[PGM_RevenuePerPolicy]
			  ,[PGM_PrimaryClass]
			  ,[PGM_SecondaryClass]
			  ,[PolicySource]
			  ,[PolicySubProduct]
			  ,[DRPrimaryExcess]
			  ,[DRPublicFlag]
			  ,[DRReinsuranceOnly]
			  ,[DRSubDefenseIVO]
			  ,[DRSource]
			  ,[DRSubprogram]
			  ,[DRTypeOfOrg]
			  ,[DRTypeOfOrgID]
			  ,[DRSideADIC]
			  ,[DRASPN]
			  ,[DRCoreCraft]
			  ,[DRGoalGroup]
			  ,[DRPlanGroup]
			  ,[DRLineOfBusiness]
			  ,[DRLeadGroup]
			  ,[DRStatusComments]
			  ,[DRSubmissionID]
			  ,[PGM_ProgramManager]
			  ,[AggregateDeductibleFlag]
			  ,[AggregateAmount]
			  ,[MaintenanceDeductible]
			  ,[NumLawyers]
			  ,[RenewalNotMatchExpiry]
		  FROM @STG_CBE_PolicyMax





-- SECTION DETAIL

DECLARE @STG_CBE_SECTIONDETAIL_NOCOMMAS_TMP TABLE (
[SectionDetailCode] [varchar](200) NOT NULL
,[SectionDetailEndorsementNumber] [varchar](20) NOT NULL
,[SecCode_EndorsNum] varchar(255) PRIMARY KEY)


INSERT INTO @STG_CBE_SECTIONDETAIL_NOCOMMAS_TMP
([SectionDetailCode]
,[SectionDetailEndorsementNumber] 
,[SecCode_EndorsNum])
 
	SELECT     SectionDetailCode
			, MAX(SectionDetailEndorsementNumber) --AS SectionDetailEndorsementNumber
			,  SectionDetailCode + MAX(SectionDetailEndorsementNumber)
	FROM         edw_staging.dbo.STG_CBE_SECTIONDETAIL_NOCOMMAS
	GROUP BY SectionDetailCode


DECLARE @STG_CBE_SECTIONDETAIL_NOCOMMAS_MAX table
           ([PolicyCode] [varchar](100) NULL,
	[SectionCode] [varchar](100) NULL,
	[SectionDetailCode] [varchar](200) NOT NULL,
	[SectionDetailName] [varchar](200) NULL,
	[SectionDetailEndorsementNumber] [varchar](20) NOT NULL,
	[SectionDetailEndorsementStartDate] [varchar](100) NULL,
	[SectionDetailEndorsementEndDate] [varchar](100) NULL,
	[ProductCode] [varchar](20) NULL,
	[LOBCode] [varchar](50) NULL,
	[PUCCode] [varchar](50) NULL,
	[PLCY_SD_CAPT] [varchar](70) NULL,
	[PLCY_SD_RECUR_FLG] [varchar](20) NULL,
	[PLCY_SD_FLG_5] [varchar](20) NULL,
	[PLCY_SD_FLG_6] [varchar](20) NULL,
	[PLCY_SD_CONST_CD] [varchar](20) NULL,
	[PLCY_SD_RSK_LOC_CD] [varchar](20) NULL,
	[PLCY_SD_AREA_2_CD] [varchar](20) NULL,
	[PLCY_SD_AREA_3_CD] [varchar](20) NULL,
	[PLCY_SD_GEO_CLASS_CD] [varchar](20) NULL,
	[ProductGroup_SectionCode] [varchar](100) NULL,
	[Kalido_TransactionDateTime] [varchar](200) NULL,
	[CNTNT_VAL] [varchar](20) NULL,
	[CNTNT_VAL_USD] [varchar](20) NULL,
	[BI_VAL] [varchar](20) NULL,
	[BI_VAL_USD] [varchar](20) NULL,
	[CAEQ_VAL] [varchar](20) NULL,
	[CAEQ_VAL_USD] [varchar](20) NULL,
	[FL_TX_WIND_VAL] [varchar](20) NULL,
	[FL_TX_WIND_VAL_USD] [varchar](20) NULL,
	[CA_EQ_FLG] [varchar](10) NULL,
	[EQ_FLG] [varchar](10) NULL,
	[FLOOD_FLG] [varchar](10) NULL,
	[DIC_FLG] [varchar](10) NULL,
	[MB_FLG] [varchar](10) NULL,
	[NET_ONLY_FLG] [varchar](10) NULL,
	[AWAC_PART_LYR] [varchar](20) NULL,
	[FF_COMP_NM] [varchar](20) NULL,
	[FF_PLCY_NBR] [varchar](20) NULL,
	[FF_EFF_DT] [varchar](20) NULL,
	[FF_EXP_DT] [varchar](20) NULL,
	[FF_PER_CLM_AMT] [varchar](20) NULL,
	[FF_ANN_AGG] [varchar](20) NULL,
	[FF_PREM] [varchar](20) NULL,
	[FF_PLCY_FORM] [varchar](20) NULL,
	[DAYS_TIL_PREM_DUE] [varchar](20) NULL,
	[EXT_RPTNG_PRD] [varchar](20) NULL,
	[OriginalCurrency] [varchar](20) NULL,
	[Aggregate_Liability_Limit] [varchar](20) NULL,
	[Aggregate_Liability_PartOf] [varchar](20) NULL,
	[Aggregate_Liability_Attach] [varchar](20) NULL,
	[Aggregate_Liability_Defense_InOut] [varchar](20) NULL,
	[Earthquake] [varchar](30) NULL,
	[AGG_Limits_per_Location_Project] [varchar](30) NULL,
	[AGG_Retention] [varchar](30) NULL,
	[Aggregate_Liability_Descript_01] [varchar](30) NULL,
	[Aggregare_Liability_Descript_02] [varchar](30) NULL,
	[Aggregate_Liability_ExchangeRate] [varchar](20) NULL,
	[AWAC_layer_ALAE] [varchar](20) NULL,
	[UL_layer_ALAE] [varchar](20) NULL,
	[SIR_layer_ALAE] [varchar](20) NULL,
	[AOP_Sublimit] [varchar](20) NULL,
	[AOP_Aggregate_Limit] [varchar](20) NULL,
	[AOP_Deductible] [varchar](20) NULL,
	[AOP_Deduct_Type] [varchar](20) NULL,
	[AOP__ExchangeRate] [varchar](20) NULL,
	[AOP_PD] [varchar](20) NULL,
	[AOP_Zone] [varchar](20) NULL,
	[AOP_BI] [varchar](20) NULL,
	[AOP_PER_ded] [varchar](30) NULL,
	[AOP_Min_Deductible] [varchar](30) NULL,
	[AOP_Max_Deductible] [varchar](30) NULL,
	[Acct_Values_Orig] [varchar](20) NULL,
	[Rate_Change] [varchar](500) NULL,
	[BII_Limit] [varchar](20) NULL,
	[BII_ExchangeRate] [varchar](20) NULL,
	[BII_Min] [varchar](20) NULL,
	[BII_Max] [varchar](20) NULL,
	[Buildings_Limit] [varchar](20) NULL,
	[Buildings_Min] [varchar](20) NULL,
	[Buildings_Max] [varchar](20) NULL,
	[Buildings_ExchangeRate] [varchar](20) NULL,
	[CA_EQ_Acct_Values_Orig] [varchar](20) NULL,
	[Reason_I_exposed_AWAC_capital] [varchar](200) NULL,
	[Contents_Limit] [varchar](20) NULL,
	[Contents_Min] [varchar](20) NULL,
	[Contents_Max] [varchar](20) NULL,
	[Contents_ExchangeRate] [varchar](20) NULL,
	[Loss_Record_5_year] [varchar](200) NULL,
	[Pollution_Code] [varchar](50) NULL,
	[Type_of_Count] [varchar](20) NULL,
	[Eff_Rate_Chg] [varchar](20) NULL,
	[Industry_Class] [varchar](50) NULL,
	[Alt_Exp_US] [varchar](20) NULL,
	[Alt_Exp_ROW] [varchar](20) NULL,
	[Layer_Number] [varchar](20) NULL,
	[Alt_Exposure_base_units] [varchar](20) NULL,
	[Flood_Occ_Limit] [varchar](20) NULL,
	[Flood_Agg_Limit] [varchar](20) NULL,
	[Flood_Deductible] [varchar](20) NULL,
	[Flood_ExchangeRate] [varchar](20) NULL,
	[Flood_PD] [varchar](20) NULL,
	[Flood_Zone] [varchar](20) NULL,
	[Flood_BI] [varchar](20) NULL,
	[Flood_PER_ded] [varchar](30) NULL,
	[Flood_Min_Deductible] [varchar](30) NULL,
	[Flooe_Max_Deductible] [varchar](30) NULL,
	[FL_TX_Acct_Values_Orig] [varchar](20) NULL,
	[AAL] [varchar](400) NULL,
	[FL_TX_ExchangeRate] [varchar](20) NULL,
	[Informational] [varchar](20) NULL,
	[Reinstatement_Type] [varchar](20) NULL,
	[Reinstatement_Number] [varchar](20) NULL,
	[Informational_ExchangeRate] [varchar](20) NULL,
	[Machinery_Breakdown_Sublimit] [varchar](20) NULL,
	[Machinery_Breakdown_Aggregate_Limit] [varchar](20) NULL,
	[Machinery_Breakdown_Deductible] [varchar](20) NULL,
	[Machinery_Breakdown_Deduct_Type] [varchar](20) NULL,
	[Machinery_Breakdown_PD] [varchar](20) NULL,
	[Machinery_Breakdown_Zone] [varchar](20) NULL,
	[Machinery_Breakdown_BI] [varchar](20) NULL,
	[Machinery_Breakdown_PER_ded] [varchar](30) NULL,
	[Machinery_Breakdown_Min_Deductible] [varchar](30) NULL,
	[Machinery_Breakdown_Max_Deductible] [varchar](30) NULL,
	[Machinery_Breakdown_ExchangeRate] [varchar](20) NULL,
	[Occurrence_Limit] [varchar](20) NULL,
	[Occurrence_PartOf] [varchar](20) NULL,
	[Occurrence_Attachment] [varchar](20) NULL,
	[Occurrence_ExchangeRate] [varchar](20) NULL,
	[Occurrence_Defense_InOut] [varchar](20) NULL,
	[OCC_Limits_per_Location_Project] [varchar](20) NULL,
	[Flood] [varchar](20) NULL,
	[DIC] [varchar](20) NULL,
	[Premium_100_PER] [varchar](20) NULL,
	[MB] [varchar](20) NULL,
	[OCC_Retention] [varchar](20) NULL,
	[AWAC_PER] [varchar](20) NULL,
	[EO_PER] [varchar](20) NULL,
	[Non_pay_Cancel] [varchar](20) NULL,
	[DO_PER] [varchar](20) NULL,
	[Other_PER] [varchar](20) NULL,
	[Occurrence_Layer_Number] [varchar](20) NULL,
	[Occurrence_Descript_01] [varchar](20) NULL,
	[Blended_Other_Description] [varchar](20) NULL,
	[Coverage] [varchar](20) NULL,
	[Occurrence_Descript_02] [varchar](20) NULL,
	[Other_Coverage] [varchar](20) NULL,
	[Deductible_Limit] [varchar](20) NULL,
	[Deductible_Min] [varchar](20) NULL,
	[Deductible_Max] [varchar](20) NULL,
	[Deductible_ExchangeRate] [varchar](20) NULL,
	[Property_Damage_Acct_Values_Orig] [varchar](20) NULL,
	[Average_Rates] [varchar](200) NULL,
	[Property_Damage_ExchangeRate] [varchar](20) NULL,
	[Prem_Adjustment_Frequency] [varchar](20) NULL,
	[Quake_Occ_Limit] [varchar](20) NULL,
	[Quake_Agg_Limit] [varchar](20) NULL,
	[Quake_Deductible] [varchar](20) NULL,
	[Quake_ExchangeRate] [varchar](20) NULL,
	[Quake_PD] [varchar](20) NULL,
	[Quake_Zone] [varchar](20) NULL,
	[Quake_BI] [varchar](20) NULL,
	[Quake_PER_ded] [varchar](30) NULL,
	[Quake_Min_Deductible] [varchar](30) NULL,
	[Quake_Max_Deductible] [varchar](30) NULL,
	[Per_Occurrence_Retention] [varchar](20) NULL,
	[Aggregate_Retention] [varchar](20) NULL,
	[Retention_ExchangeRate] [varchar](20) NULL,
	[Retention_Defense_InOut] [varchar](20) NULL,
	[RET_Limits_per_Location_Project] [varchar](20) NULL,
	[Reinsurance_Limit] [varchar](20) NULL,
	[Reinsurance_Deductible] [varchar](20) NULL,
	[Reinsurance_ExchangeRate] [varchar](20) NULL,
	[SelfInsuredRetention_Limit] [varchar](20) NULL,
	[SIR_Trigger] [varchar](20) NULL,
	[SIR_ExchangeRate] [varchar](20) NULL,
	[SIR_Descript_01] [varchar](20) NULL,
	[SIR_Descript_02] [varchar](20) NULL,
	[Aggregate_Sublimit_Amount] [varchar](20) NULL,
	[Aggregate_Sublimit_ExchangeRate] [varchar](20) NULL,
	[Aggregate_Sublimit_Part_of] [varchar](20) NULL,
	[Aggregate_Sublimit_Attachment] [varchar](20) NULL,
	[Aggregate_Sublimit_Defense_InOut] [varchar](20) NULL,
	[AGG_SUB_Limits_per_Location_Project] [varchar](20) NULL,
	[Non_Terrorism_Premium_100] [varchar](20) NULL,
	[AWAC_non_Terrorism_Premium] [varchar](20) NULL,
	[Terr_Prem_100] [varchar](20) NULL,
	[Terr_ExchangeRate] [varchar](20) NULL,
	[AWAC_Terr_Prem] [varchar](20) NULL,
	[TIV] [varchar](20) NULL,
	[TIV_ExchangeRate] [varchar](20) NULL,
	[Account_Description] [varchar](500) NULL,
	[Total_AWAC_G_Lim] [varchar](20) NULL,
	[Total_100_prem] [varchar](20) NULL,
	[Gross_Limit_USD] [varchar](20) NULL,
	[Total_100_Prem_USD] [varchar](20) NULL,
	[Total_AWAC_Prem_Orig] [varchar](20) NULL,
	[Total_AWAC_Prem_USD] [varchar](20) NULL,
	[Total_No_of_layers] [varchar](20) NULL,
	[AWAC_Per_Total] [varchar](20) NULL,
	[Wind_Occ_Limit] [varchar](20) NULL,
	[Wind_Agg_Limit] [varchar](20) NULL,
	[Wind_Deductible] [varchar](20) NULL,
	[Wind_PD] [varchar](20) NULL,
	[Wind_Zone] [varchar](20) NULL,
	[Wind_BI] [varchar](20) NULL,
	[Wind_Per_ded] [varchar](30) NULL,
	[Wind_Min_Deductible] [varchar](30) NULL,
	[Wind_Max_Deductible] [varchar](30) NULL,
	[Wind_ExchangeRate] [varchar](20) NULL,
	[ExtraExpense] [varchar](20) NULL,
	[ExtraExpense_ExchangeRate] [varchar](20) NULL,
	[NYFTZ] [varchar](20) NULL,
	[SEC_PK_ID] int IDENTITY (1,1) PRIMARY KEY)
	
	INSERT INTO @STG_CBE_SECTIONDETAIL_NOCOMMAS_MAX 
			([PolicyCode]
           ,[SectionCode]
           ,[SectionDetailCode]
           ,[SectionDetailName]
           ,[SectionDetailEndorsementNumber]
           ,[SectionDetailEndorsementStartDate]
           ,[SectionDetailEndorsementEndDate]
           ,[ProductCode]
           ,[LOBCode]
           ,[PUCCode]
           ,[PLCY_SD_CAPT]
           ,[PLCY_SD_RECUR_FLG]
           ,[PLCY_SD_FLG_5]
           ,[PLCY_SD_FLG_6]
           ,[PLCY_SD_CONST_CD]
           ,[PLCY_SD_RSK_LOC_CD]
           ,[PLCY_SD_AREA_2_CD]
           ,[PLCY_SD_AREA_3_CD]
           ,[PLCY_SD_GEO_CLASS_CD]
           ,[ProductGroup_SectionCode]
           ,[Kalido_TransactionDateTime]
           ,[CNTNT_VAL]
           ,[CNTNT_VAL_USD]
           ,[BI_VAL]
           ,[BI_VAL_USD]
           ,[CAEQ_VAL]
           ,[CAEQ_VAL_USD]
           ,[FL_TX_WIND_VAL]
           ,[FL_TX_WIND_VAL_USD]
           ,[CA_EQ_FLG]
           ,[EQ_FLG]
           ,[FLOOD_FLG]
           ,[DIC_FLG]
           ,[MB_FLG]
           ,[NET_ONLY_FLG]
           ,[AWAC_PART_LYR]
           ,[FF_COMP_NM]
           ,[FF_PLCY_NBR]
           ,[FF_EFF_DT]
           ,[FF_EXP_DT]
           ,[FF_PER_CLM_AMT]
           ,[FF_ANN_AGG]
           ,[FF_PREM]
           ,[FF_PLCY_FORM]
           ,[DAYS_TIL_PREM_DUE]
           ,[EXT_RPTNG_PRD]
           ,[OriginalCurrency]
           ,[Aggregate_Liability_Limit]
           ,[Aggregate_Liability_PartOf]
           ,[Aggregate_Liability_Attach]
           ,[Aggregate_Liability_Defense_InOut]
           ,[Earthquake]
           ,[AGG_Limits_per_Location_Project]
           ,[AGG_Retention]
           ,[Aggregate_Liability_Descript_01]
           ,[Aggregare_Liability_Descript_02]
           ,[Aggregate_Liability_ExchangeRate]
           ,[AWAC_layer_ALAE]
           ,[UL_layer_ALAE]
           ,[SIR_layer_ALAE]
           ,[AOP_Sublimit]
           ,[AOP_Aggregate_Limit]
           ,[AOP_Deductible]
           ,[AOP_Deduct_Type]
           ,[AOP__ExchangeRate]
           ,[AOP_PD]
           ,[AOP_Zone]
           ,[AOP_BI]
           ,[AOP_PER_ded]
           ,[AOP_Min_Deductible]
           ,[AOP_Max_Deductible]
           ,[Acct_Values_Orig]
           ,[Rate_Change]
           ,[BII_Limit]
           ,[BII_ExchangeRate]
           ,[BII_Min]
           ,[BII_Max]
           ,[Buildings_Limit]
           ,[Buildings_Min]
           ,[Buildings_Max]
           ,[Buildings_ExchangeRate]
           ,[CA_EQ_Acct_Values_Orig]
           ,[Reason_I_exposed_AWAC_capital]
           ,[Contents_Limit]
           ,[Contents_Min]
           ,[Contents_Max]
           ,[Contents_ExchangeRate]
           ,[Loss_Record_5_year]
           ,[Pollution_Code]
           ,[Type_of_Count]
           ,[Eff_Rate_Chg]
           ,[Industry_Class]
           ,[Alt_Exp_US]
           ,[Alt_Exp_ROW]
           ,[Layer_Number]
           ,[Alt_Exposure_base_units]
           ,[Flood_Occ_Limit]
           ,[Flood_Agg_Limit]
           ,[Flood_Deductible]
           ,[Flood_ExchangeRate]
           ,[Flood_PD]
           ,[Flood_Zone]
           ,[Flood_BI]
           ,[Flood_PER_ded]
           ,[Flood_Min_Deductible]
           ,[Flooe_Max_Deductible]
           ,[FL_TX_Acct_Values_Orig]
           ,[AAL]
           ,[FL_TX_ExchangeRate]
           ,[Informational]
           ,[Reinstatement_Type]
           ,[Reinstatement_Number]
           ,[Informational_ExchangeRate]
           ,[Machinery_Breakdown_Sublimit]
           ,[Machinery_Breakdown_Aggregate_Limit]
           ,[Machinery_Breakdown_Deductible]
           ,[Machinery_Breakdown_Deduct_Type]
           ,[Machinery_Breakdown_PD]
           ,[Machinery_Breakdown_Zone]
           ,[Machinery_Breakdown_BI]
           ,[Machinery_Breakdown_PER_ded]
           ,[Machinery_Breakdown_Min_Deductible]
           ,[Machinery_Breakdown_Max_Deductible]
           ,[Machinery_Breakdown_ExchangeRate]
           ,[Occurrence_Limit]
           ,[Occurrence_PartOf]
           ,[Occurrence_Attachment]
           ,[Occurrence_ExchangeRate]
           ,[Occurrence_Defense_InOut]
           ,[OCC_Limits_per_Location_Project]
           ,[Flood]
           ,[DIC]
           ,[Premium_100_PER]
           ,[MB]
           ,[OCC_Retention]
           ,[AWAC_PER]
           ,[EO_PER]
           ,[Non_pay_Cancel]
           ,[DO_PER]
           ,[Other_PER]
           ,[Occurrence_Layer_Number]
           ,[Occurrence_Descript_01]
           ,[Blended_Other_Description]
           ,[Coverage]
           ,[Occurrence_Descript_02]
           ,[Other_Coverage]
           ,[Deductible_Limit]
           ,[Deductible_Min]
           ,[Deductible_Max]
           ,[Deductible_ExchangeRate]
           ,[Property_Damage_Acct_Values_Orig]
           ,[Average_Rates]
           ,[Property_Damage_ExchangeRate]
           ,[Prem_Adjustment_Frequency]
           ,[Quake_Occ_Limit]
           ,[Quake_Agg_Limit]
           ,[Quake_Deductible]
           ,[Quake_ExchangeRate]
           ,[Quake_PD]
           ,[Quake_Zone]
           ,[Quake_BI]
           ,[Quake_PER_ded]
           ,[Quake_Min_Deductible]
           ,[Quake_Max_Deductible]
           ,[Per_Occurrence_Retention]
           ,[Aggregate_Retention]
           ,[Retention_ExchangeRate]
           ,[Retention_Defense_InOut]
           ,[RET_Limits_per_Location_Project]
           ,[Reinsurance_Limit]
           ,[Reinsurance_Deductible]
           ,[Reinsurance_ExchangeRate]
           ,[SelfInsuredRetention_Limit]
           ,[SIR_Trigger]
           ,[SIR_ExchangeRate]
           ,[SIR_Descript_01]
           ,[SIR_Descript_02]
           ,[Aggregate_Sublimit_Amount]
           ,[Aggregate_Sublimit_ExchangeRate]
           ,[Aggregate_Sublimit_Part_of]
           ,[Aggregate_Sublimit_Attachment]
           ,[Aggregate_Sublimit_Defense_InOut]
           ,[AGG_SUB_Limits_per_Location_Project]
           ,[Non_Terrorism_Premium_100]
           ,[AWAC_non_Terrorism_Premium]
           ,[Terr_Prem_100]
           ,[Terr_ExchangeRate]
           ,[AWAC_Terr_Prem]
           ,[TIV]
           ,[TIV_ExchangeRate]
           ,[Account_Description]
           ,[Total_AWAC_G_Lim]
           ,[Total_100_prem]
           ,[Gross_Limit_USD]
           ,[Total_100_Prem_USD]
           ,[Total_AWAC_Prem_Orig]
           ,[Total_AWAC_Prem_USD]
           ,[Total_No_of_layers]
           ,[AWAC_Per_Total]
           ,[Wind_Occ_Limit]
           ,[Wind_Agg_Limit]
           ,[Wind_Deductible]
           ,[Wind_PD]
           ,[Wind_Zone]
           ,[Wind_BI]
           ,[Wind_Per_ded]
           ,[Wind_Min_Deductible]
           ,[Wind_Max_Deductible]
           ,[Wind_ExchangeRate]
           ,[ExtraExpense]
           ,[ExtraExpense_ExchangeRate]
           ,[NYFTZ])
		select [PolicyCode]
				   ,[SectionCode]
				   ,[SectionDetailCode]
				   ,[SectionDetailName]
				   ,[SectionDetailEndorsementNumber]
				   ,[SectionDetailEndorsementStartDate]
				   ,[SectionDetailEndorsementEndDate]
				   ,[ProductCode]
				   ,[LOBCode]
				   ,[PUCCode]
				   ,[PLCY_SD_CAPT]
				   ,[PLCY_SD_RECUR_FLG]
				   ,[PLCY_SD_FLG_5]
				   ,[PLCY_SD_FLG_6]
				   ,[PLCY_SD_CONST_CD]
				   ,[PLCY_SD_RSK_LOC_CD]
				   ,[PLCY_SD_AREA_2_CD]
				   ,[PLCY_SD_AREA_3_CD]
				   ,[PLCY_SD_GEO_CLASS_CD]
				   ,[ProductGroup_SectionCode]
				   ,[Kalido_TransactionDateTime]
				   ,[CNTNT_VAL]
				   ,[CNTNT_VAL_USD]
				   ,[BI_VAL]
				   ,[BI_VAL_USD]
				   ,[CAEQ_VAL]
				   ,[CAEQ_VAL_USD]
				   ,[FL_TX_WIND_VAL]
				   ,[FL_TX_WIND_VAL_USD]
				   ,[CA_EQ_FLG]
				   ,[EQ_FLG]
				   ,[FLOOD_FLG]
				   ,[DIC_FLG]
				   ,[MB_FLG]
				   ,[NET_ONLY_FLG]
				   ,[AWAC_PART_LYR]
				   ,[FF_COMP_NM]
				   ,[FF_PLCY_NBR]
				   ,[FF_EFF_DT]
				   ,[FF_EXP_DT]
				   ,[FF_PER_CLM_AMT]
				   ,[FF_ANN_AGG]
				   ,[FF_PREM]
				   ,[FF_PLCY_FORM]
				   ,[DAYS_TIL_PREM_DUE]
				   ,[EXT_RPTNG_PRD]
				   ,[OriginalCurrency]
				   ,[Aggregate_Liability_Limit]
				   ,[Aggregate_Liability_PartOf]
				   ,[Aggregate_Liability_Attach]
				   ,[Aggregate_Liability_Defense_InOut]
				   ,[Earthquake]
				   ,[AGG_Limits_per_Location_Project]
				   ,[AGG_Retention]
				   ,[Aggregate_Liability_Descript_01]
				   ,[Aggregare_Liability_Descript_02]
				   ,[Aggregate_Liability_ExchangeRate]
				   ,[AWAC_layer_ALAE]
				   ,[UL_layer_ALAE]
				   ,[SIR_layer_ALAE]
				   ,[AOP_Sublimit]
				   ,[AOP_Aggregate_Limit]
				   ,[AOP_Deductible]
				   ,[AOP_Deduct_Type]
				   ,[AOP__ExchangeRate]
				   ,[AOP_PD]
				   ,[AOP_Zone]
				   ,[AOP_BI]
				   ,[AOP_PER_ded]
				   ,[AOP_Min_Deductible]
				   ,[AOP_Max_Deductible]
				   ,[Acct_Values_Orig]
				   ,[Rate_Change]
				   ,[BII_Limit]
				   ,[BII_ExchangeRate]
				   ,[BII_Min]
				   ,[BII_Max]
				   ,[Buildings_Limit]
				   ,[Buildings_Min]
				   ,[Buildings_Max]
				   ,[Buildings_ExchangeRate]
				   ,[CA_EQ_Acct_Values_Orig]
				   ,[Reason_I_exposed_AWAC_capital]
				   ,[Contents_Limit]
				   ,[Contents_Min]
				   ,[Contents_Max]
				   ,[Contents_ExchangeRate]
				   ,[Loss_Record_5_year]
				   ,[Pollution_Code]
				   ,[Type_of_Count]
				   ,[Eff_Rate_Chg]
				   ,[Industry_Class]
				   ,[Alt_Exp_US]
				   ,[Alt_Exp_ROW]
				   ,[Layer_Number]
				   ,[Alt_Exposure_base_units]
				   ,[Flood_Occ_Limit]
				   ,[Flood_Agg_Limit]
				   ,[Flood_Deductible]
				   ,[Flood_ExchangeRate]
				   ,[Flood_PD]
				   ,[Flood_Zone]
				   ,[Flood_BI]
				   ,[Flood_PER_ded]
				   ,[Flood_Min_Deductible]
				   ,[Flooe_Max_Deductible]
				   ,[FL_TX_Acct_Values_Orig]
				   ,[AAL]
				   ,[FL_TX_ExchangeRate]
				   ,[Informational]
				   ,[Reinstatement_Type]
				   ,[Reinstatement_Number]
				   ,[Informational_ExchangeRate]
				   ,[Machinery_Breakdown_Sublimit]
				   ,[Machinery_Breakdown_Aggregate_Limit]
				   ,[Machinery_Breakdown_Deductible]
				   ,[Machinery_Breakdown_Deduct_Type]
				   ,[Machinery_Breakdown_PD]
				   ,[Machinery_Breakdown_Zone]
				   ,[Machinery_Breakdown_BI]
				   ,[Machinery_Breakdown_PER_ded]
				   ,[Machinery_Breakdown_Min_Deductible]
				   ,[Machinery_Breakdown_Max_Deductible]
				   ,[Machinery_Breakdown_ExchangeRate]
				   ,[Occurrence_Limit]
				   ,[Occurrence_PartOf]
				   ,[Occurrence_Attachment]
				   ,[Occurrence_ExchangeRate]
				   ,[Occurrence_Defense_InOut]
				   ,[OCC_Limits_per_Location_Project]
				   ,[Flood]
				   ,[DIC]
				   ,[Premium_100_PER]
				   ,[MB]
				   ,[OCC_Retention]
				   ,[AWAC_PER]
				   ,[EO_PER]
				   ,[Non_pay_Cancel]
				   ,[DO_PER]
				   ,[Other_PER]
				   ,[Occurrence_Layer_Number]
				   ,[Occurrence_Descript_01]
				   ,[Blended_Other_Description]
				   ,[Coverage]
				   ,[Occurrence_Descript_02]
				   ,[Other_Coverage]
				   ,[Deductible_Limit]
				   ,[Deductible_Min]
				   ,[Deductible_Max]
				   ,[Deductible_ExchangeRate]
				   ,[Property_Damage_Acct_Values_Orig]
				   ,[Average_Rates]
				   ,[Property_Damage_ExchangeRate]
				   ,[Prem_Adjustment_Frequency]
				   ,[Quake_Occ_Limit]
				   ,[Quake_Agg_Limit]
				   ,[Quake_Deductible]
				   ,[Quake_ExchangeRate]
				   ,[Quake_PD]
				   ,[Quake_Zone]
				   ,[Quake_BI]
				   ,[Quake_PER_ded]
				   ,[Quake_Min_Deductible]
				   ,[Quake_Max_Deductible]
				   ,[Per_Occurrence_Retention]
				   ,[Aggregate_Retention]
				   ,[Retention_ExchangeRate]
				   ,[Retention_Defense_InOut]
				   ,[RET_Limits_per_Location_Project]
				   ,[Reinsurance_Limit]
				   ,[Reinsurance_Deductible]
				   ,[Reinsurance_ExchangeRate]
				   ,[SelfInsuredRetention_Limit]
				   ,[SIR_Trigger]
				   ,[SIR_ExchangeRate]
				   ,[SIR_Descript_01]
				   ,[SIR_Descript_02]
				   ,[Aggregate_Sublimit_Amount]
				   ,[Aggregate_Sublimit_ExchangeRate]
				   ,[Aggregate_Sublimit_Part_of]
				   ,[Aggregate_Sublimit_Attachment]
				   ,[Aggregate_Sublimit_Defense_InOut]
				   ,[AGG_SUB_Limits_per_Location_Project]
				   ,[Non_Terrorism_Premium_100]
				   ,[AWAC_non_Terrorism_Premium]
				   ,[Terr_Prem_100]
				   ,[Terr_ExchangeRate]
				   ,[AWAC_Terr_Prem]
				   ,[TIV]
				   ,[TIV_ExchangeRate]
				   ,[Account_Description]
				   ,[Total_AWAC_G_Lim]
				   ,[Total_100_prem]
				   ,[Gross_Limit_USD]
				   ,[Total_100_Prem_USD]
				   ,[Total_AWAC_Prem_Orig]
				   ,[Total_AWAC_Prem_USD]
				   ,[Total_No_of_layers]
				   ,[AWAC_Per_Total]
				   ,[Wind_Occ_Limit]
				   ,[Wind_Agg_Limit]
				   ,[Wind_Deductible]
				   ,[Wind_PD]
				   ,[Wind_Zone]
				   ,[Wind_BI]
				   ,[Wind_Per_ded]
				   ,[Wind_Min_Deductible]
				   ,[Wind_Max_Deductible]
				   ,[Wind_ExchangeRate]
				   ,[ExtraExpense]
				   ,[ExtraExpense_ExchangeRate]
				   ,[NYFTZ]

		FROM edw_staging.dbo.STG_CBE_SECTIONDETAIL_NOCOMMAS
		WHERE SectionDetailCode + SectionDetailEndorsementNumber in (select SecCode_EndorsNum 
																	from @STG_CBE_SECTIONDETAIL_NOCOMMAS_TMP)


	TRUNCATE table edw_staging.dbo.STG_CBE_SECTIONDETAIL_NOCOMMAS
	
	INSERT INTO [EDW_Staging].[dbo].[STG_CBE_SECTIONDETAIL_NOCOMMAS]
           ([PolicyCode]
           ,[SectionCode]
           ,[SectionDetailCode]
           ,[SectionDetailName]
           ,[SectionDetailEndorsementNumber]
           ,[SectionDetailEndorsementStartDate]
           ,[SectionDetailEndorsementEndDate]
           ,[ProductCode]
           ,[LOBCode]
           ,[PUCCode]
           ,[PLCY_SD_CAPT]
           ,[PLCY_SD_RECUR_FLG]
           ,[PLCY_SD_FLG_5]
           ,[PLCY_SD_FLG_6]
           ,[PLCY_SD_CONST_CD]
           ,[PLCY_SD_RSK_LOC_CD]
           ,[PLCY_SD_AREA_2_CD]
           ,[PLCY_SD_AREA_3_CD]
           ,[PLCY_SD_GEO_CLASS_CD]
           ,[ProductGroup_SectionCode]
           ,[Kalido_TransactionDateTime]
           ,[CNTNT_VAL]
           ,[CNTNT_VAL_USD]
           ,[BI_VAL]
           ,[BI_VAL_USD]
           ,[CAEQ_VAL]
           ,[CAEQ_VAL_USD]
           ,[FL_TX_WIND_VAL]
           ,[FL_TX_WIND_VAL_USD]
           ,[CA_EQ_FLG]
           ,[EQ_FLG]
           ,[FLOOD_FLG]
           ,[DIC_FLG]
           ,[MB_FLG]
           ,[NET_ONLY_FLG]
           ,[AWAC_PART_LYR]
           ,[FF_COMP_NM]
           ,[FF_PLCY_NBR]
           ,[FF_EFF_DT]
           ,[FF_EXP_DT]
           ,[FF_PER_CLM_AMT]
           ,[FF_ANN_AGG]
           ,[FF_PREM]
           ,[FF_PLCY_FORM]
           ,[DAYS_TIL_PREM_DUE]
           ,[EXT_RPTNG_PRD]
           ,[OriginalCurrency]
           ,[Aggregate_Liability_Limit]
           ,[Aggregate_Liability_PartOf]
           ,[Aggregate_Liability_Attach]
           ,[Aggregate_Liability_Defense_InOut]
           ,[Earthquake]
           ,[AGG_Limits_per_Location_Project]
           ,[AGG_Retention]
           ,[Aggregate_Liability_Descript_01]
           ,[Aggregare_Liability_Descript_02]
           ,[Aggregate_Liability_ExchangeRate]
           ,[AWAC_layer_ALAE]
           ,[UL_layer_ALAE]
           ,[SIR_layer_ALAE]
           ,[AOP_Sublimit]
           ,[AOP_Aggregate_Limit]
           ,[AOP_Deductible]
           ,[AOP_Deduct_Type]
           ,[AOP__ExchangeRate]
           ,[AOP_PD]
           ,[AOP_Zone]
           ,[AOP_BI]
           ,[AOP_PER_ded]
           ,[AOP_Min_Deductible]
           ,[AOP_Max_Deductible]
           ,[Acct_Values_Orig]
           ,[Rate_Change]
           ,[BII_Limit]
           ,[BII_ExchangeRate]
           ,[BII_Min]
           ,[BII_Max]
           ,[Buildings_Limit]
           ,[Buildings_Min]
           ,[Buildings_Max]
           ,[Buildings_ExchangeRate]
           ,[CA_EQ_Acct_Values_Orig]
           ,[Reason_I_exposed_AWAC_capital]
           ,[Contents_Limit]
           ,[Contents_Min]
           ,[Contents_Max]
           ,[Contents_ExchangeRate]
           ,[Loss_Record_5_year]
           ,[Pollution_Code]
           ,[Type_of_Count]
           ,[Eff_Rate_Chg]
           ,[Industry_Class]
           ,[Alt_Exp_US]
           ,[Alt_Exp_ROW]
           ,[Layer_Number]
           ,[Alt_Exposure_base_units]
           ,[Flood_Occ_Limit]
           ,[Flood_Agg_Limit]
           ,[Flood_Deductible]
           ,[Flood_ExchangeRate]
           ,[Flood_PD]
           ,[Flood_Zone]
           ,[Flood_BI]
           ,[Flood_PER_ded]
           ,[Flood_Min_Deductible]
           ,[Flooe_Max_Deductible]
           ,[FL_TX_Acct_Values_Orig]
           ,[AAL]
           ,[FL_TX_ExchangeRate]
           ,[Informational]
           ,[Reinstatement_Type]
           ,[Reinstatement_Number]
           ,[Informational_ExchangeRate]
           ,[Machinery_Breakdown_Sublimit]
           ,[Machinery_Breakdown_Aggregate_Limit]
           ,[Machinery_Breakdown_Deductible]
           ,[Machinery_Breakdown_Deduct_Type]
           ,[Machinery_Breakdown_PD]
           ,[Machinery_Breakdown_Zone]
           ,[Machinery_Breakdown_BI]
           ,[Machinery_Breakdown_PER_ded]
           ,[Machinery_Breakdown_Min_Deductible]
           ,[Machinery_Breakdown_Max_Deductible]
           ,[Machinery_Breakdown_ExchangeRate]
           ,[Occurrence_Limit]
           ,[Occurrence_PartOf]
           ,[Occurrence_Attachment]
           ,[Occurrence_ExchangeRate]
           ,[Occurrence_Defense_InOut]
           ,[OCC_Limits_per_Location_Project]
           ,[Flood]
           ,[DIC]
           ,[Premium_100_PER]
           ,[MB]
           ,[OCC_Retention]
           ,[AWAC_PER]
           ,[EO_PER]
           ,[Non_pay_Cancel]
           ,[DO_PER]
           ,[Other_PER]
           ,[Occurrence_Layer_Number]
           ,[Occurrence_Descript_01]
           ,[Blended_Other_Description]
           ,[Coverage]
           ,[Occurrence_Descript_02]
           ,[Other_Coverage]
           ,[Deductible_Limit]
           ,[Deductible_Min]
           ,[Deductible_Max]
           ,[Deductible_ExchangeRate]
           ,[Property_Damage_Acct_Values_Orig]
           ,[Average_Rates]
           ,[Property_Damage_ExchangeRate]
           ,[Prem_Adjustment_Frequency]
           ,[Quake_Occ_Limit]
           ,[Quake_Agg_Limit]
           ,[Quake_Deductible]
           ,[Quake_ExchangeRate]
           ,[Quake_PD]
           ,[Quake_Zone]
           ,[Quake_BI]
           ,[Quake_PER_ded]
           ,[Quake_Min_Deductible]
           ,[Quake_Max_Deductible]
           ,[Per_Occurrence_Retention]
           ,[Aggregate_Retention]
           ,[Retention_ExchangeRate]
           ,[Retention_Defense_InOut]
           ,[RET_Limits_per_Location_Project]
           ,[Reinsurance_Limit]
           ,[Reinsurance_Deductible]
           ,[Reinsurance_ExchangeRate]
           ,[SelfInsuredRetention_Limit]
           ,[SIR_Trigger]
           ,[SIR_ExchangeRate]
           ,[SIR_Descript_01]
           ,[SIR_Descript_02]
           ,[Aggregate_Sublimit_Amount]
           ,[Aggregate_Sublimit_ExchangeRate]
           ,[Aggregate_Sublimit_Part_of]
           ,[Aggregate_Sublimit_Attachment]
           ,[Aggregate_Sublimit_Defense_InOut]
           ,[AGG_SUB_Limits_per_Location_Project]
           ,[Non_Terrorism_Premium_100]
           ,[AWAC_non_Terrorism_Premium]
           ,[Terr_Prem_100]
           ,[Terr_ExchangeRate]
           ,[AWAC_Terr_Prem]
           ,[TIV]
           ,[TIV_ExchangeRate]
           ,[Account_Description]
           ,[Total_AWAC_G_Lim]
           ,[Total_100_prem]
           ,[Gross_Limit_USD]
           ,[Total_100_Prem_USD]
           ,[Total_AWAC_Prem_Orig]
           ,[Total_AWAC_Prem_USD]
           ,[Total_No_of_layers]
           ,[AWAC_Per_Total]
           ,[Wind_Occ_Limit]
           ,[Wind_Agg_Limit]
           ,[Wind_Deductible]
           ,[Wind_PD]
           ,[Wind_Zone]
           ,[Wind_BI]
           ,[Wind_Per_ded]
           ,[Wind_Min_Deductible]
           ,[Wind_Max_Deductible]
           ,[Wind_ExchangeRate]
           ,[ExtraExpense]
           ,[ExtraExpense_ExchangeRate]
           ,[NYFTZ])
     SELECT [PolicyCode]
           ,[SectionCode]
           ,[SectionDetailCode]
           ,[SectionDetailName]
           ,[SectionDetailEndorsementNumber]
           ,[SectionDetailEndorsementStartDate]
           ,[SectionDetailEndorsementEndDate]
           ,[ProductCode]
           ,[LOBCode]
           ,[PUCCode]
           ,[PLCY_SD_CAPT]
           ,[PLCY_SD_RECUR_FLG]
           ,[PLCY_SD_FLG_5]
           ,[PLCY_SD_FLG_6]
           ,[PLCY_SD_CONST_CD]
           ,[PLCY_SD_RSK_LOC_CD]
           ,[PLCY_SD_AREA_2_CD]
           ,[PLCY_SD_AREA_3_CD]
           ,[PLCY_SD_GEO_CLASS_CD]
           ,[ProductGroup_SectionCode]
           ,[Kalido_TransactionDateTime]
           ,[CNTNT_VAL]
           ,[CNTNT_VAL_USD]
           ,[BI_VAL]
           ,[BI_VAL_USD]
           ,[CAEQ_VAL]
           ,[CAEQ_VAL_USD]
           ,[FL_TX_WIND_VAL]
           ,[FL_TX_WIND_VAL_USD]
           ,[CA_EQ_FLG]
           ,[EQ_FLG]
           ,[FLOOD_FLG]
           ,[DIC_FLG]
           ,[MB_FLG]
           ,[NET_ONLY_FLG]
           ,[AWAC_PART_LYR]
           ,[FF_COMP_NM]
           ,[FF_PLCY_NBR]
           ,[FF_EFF_DT]
           ,[FF_EXP_DT]
           ,[FF_PER_CLM_AMT]
           ,[FF_ANN_AGG]
           ,[FF_PREM]
           ,[FF_PLCY_FORM]
           ,[DAYS_TIL_PREM_DUE]
           ,[EXT_RPTNG_PRD]
           ,[OriginalCurrency]
           ,[Aggregate_Liability_Limit]
           ,[Aggregate_Liability_PartOf]
           ,[Aggregate_Liability_Attach]
           ,[Aggregate_Liability_Defense_InOut]
           ,[Earthquake]
           ,[AGG_Limits_per_Location_Project]
           ,[AGG_Retention]
           ,[Aggregate_Liability_Descript_01]
           ,[Aggregare_Liability_Descript_02]
           ,[Aggregate_Liability_ExchangeRate]
           ,[AWAC_layer_ALAE]
           ,[UL_layer_ALAE]
           ,[SIR_layer_ALAE]
           ,[AOP_Sublimit]
           ,[AOP_Aggregate_Limit]
           ,[AOP_Deductible]
           ,[AOP_Deduct_Type]
           ,[AOP__ExchangeRate]
           ,[AOP_PD]
           ,[AOP_Zone]
           ,[AOP_BI]
           ,[AOP_PER_ded]
           ,[AOP_Min_Deductible]
           ,[AOP_Max_Deductible]
           ,[Acct_Values_Orig]
           ,[Rate_Change]
           ,[BII_Limit]
           ,[BII_ExchangeRate]
           ,[BII_Min]
           ,[BII_Max]
           ,[Buildings_Limit]
           ,[Buildings_Min]
           ,[Buildings_Max]
           ,[Buildings_ExchangeRate]
           ,[CA_EQ_Acct_Values_Orig]
           ,[Reason_I_exposed_AWAC_capital]
           ,[Contents_Limit]
           ,[Contents_Min]
           ,[Contents_Max]
           ,[Contents_ExchangeRate]
           ,[Loss_Record_5_year]
           ,[Pollution_Code]
           ,[Type_of_Count]
           ,[Eff_Rate_Chg]
           ,[Industry_Class]
           ,[Alt_Exp_US]
           ,[Alt_Exp_ROW]
           ,[Layer_Number]
           ,[Alt_Exposure_base_units]
           ,[Flood_Occ_Limit]
           ,[Flood_Agg_Limit]
           ,[Flood_Deductible]
           ,[Flood_ExchangeRate]
           ,[Flood_PD]
           ,[Flood_Zone]
           ,[Flood_BI]
           ,[Flood_PER_ded]
           ,[Flood_Min_Deductible]
           ,[Flooe_Max_Deductible]
           ,[FL_TX_Acct_Values_Orig]
           ,[AAL]
           ,[FL_TX_ExchangeRate]
           ,[Informational]
           ,[Reinstatement_Type]
           ,[Reinstatement_Number]
           ,[Informational_ExchangeRate]
           ,[Machinery_Breakdown_Sublimit]
           ,[Machinery_Breakdown_Aggregate_Limit]
           ,[Machinery_Breakdown_Deductible]
           ,[Machinery_Breakdown_Deduct_Type]
           ,[Machinery_Breakdown_PD]
           ,[Machinery_Breakdown_Zone]
           ,[Machinery_Breakdown_BI]
           ,[Machinery_Breakdown_PER_ded]
           ,[Machinery_Breakdown_Min_Deductible]
           ,[Machinery_Breakdown_Max_Deductible]
           ,[Machinery_Breakdown_ExchangeRate]
           ,[Occurrence_Limit]
           ,[Occurrence_PartOf]
           ,[Occurrence_Attachment]
           ,[Occurrence_ExchangeRate]
           ,[Occurrence_Defense_InOut]
           ,[OCC_Limits_per_Location_Project]
           ,[Flood]
           ,[DIC]
           ,[Premium_100_PER]
           ,[MB]
           ,[OCC_Retention]
           ,[AWAC_PER]
           ,[EO_PER]
           ,[Non_pay_Cancel]
           ,[DO_PER]
           ,[Other_PER]
           ,[Occurrence_Layer_Number]
           ,[Occurrence_Descript_01]
           ,[Blended_Other_Description]
           ,[Coverage]
           ,[Occurrence_Descript_02]
           ,[Other_Coverage]
           ,[Deductible_Limit]
           ,[Deductible_Min]
           ,[Deductible_Max]
           ,[Deductible_ExchangeRate]
           ,[Property_Damage_Acct_Values_Orig]
           ,[Average_Rates]
           ,[Property_Damage_ExchangeRate]
           ,[Prem_Adjustment_Frequency]
           ,[Quake_Occ_Limit]
           ,[Quake_Agg_Limit]
           ,[Quake_Deductible]
           ,[Quake_ExchangeRate]
           ,[Quake_PD]
           ,[Quake_Zone]
           ,[Quake_BI]
           ,[Quake_PER_ded]
           ,[Quake_Min_Deductible]
           ,[Quake_Max_Deductible]
           ,[Per_Occurrence_Retention]
           ,[Aggregate_Retention]
           ,[Retention_ExchangeRate]
           ,[Retention_Defense_InOut]
           ,[RET_Limits_per_Location_Project]
           ,[Reinsurance_Limit]
           ,[Reinsurance_Deductible]
           ,[Reinsurance_ExchangeRate]
           ,[SelfInsuredRetention_Limit]
           ,[SIR_Trigger]
           ,[SIR_ExchangeRate]
           ,[SIR_Descript_01]
           ,[SIR_Descript_02]
           ,[Aggregate_Sublimit_Amount]
           ,[Aggregate_Sublimit_ExchangeRate]
           ,[Aggregate_Sublimit_Part_of]
           ,[Aggregate_Sublimit_Attachment]
           ,[Aggregate_Sublimit_Defense_InOut]
           ,[AGG_SUB_Limits_per_Location_Project]
           ,[Non_Terrorism_Premium_100]
           ,[AWAC_non_Terrorism_Premium]
           ,[Terr_Prem_100]
           ,[Terr_ExchangeRate]
           ,[AWAC_Terr_Prem]
           ,[TIV]
           ,[TIV_ExchangeRate]
           ,[Account_Description]
           ,[Total_AWAC_G_Lim]
           ,[Total_100_prem]
           ,[Gross_Limit_USD]
           ,[Total_100_Prem_USD]
           ,[Total_AWAC_Prem_Orig]
           ,[Total_AWAC_Prem_USD]
           ,[Total_No_of_layers]
           ,[AWAC_Per_Total]
           ,[Wind_Occ_Limit]
           ,[Wind_Agg_Limit]
           ,[Wind_Deductible]
           ,[Wind_PD]
           ,[Wind_Zone]
           ,[Wind_BI]
           ,[Wind_Per_ded]
           ,[Wind_Min_Deductible]
           ,[Wind_Max_Deductible]
           ,[Wind_ExchangeRate]
           ,[ExtraExpense]
           ,[ExtraExpense_ExchangeRate]
           ,[NYFTZ]
           FROM @STG_CBE_SECTIONDETAIL_NOCOMMAS_MAX 

--EXEC sp_rename 'STG_CBE_SECTIONDETAIL_NOCOMMAS_MAX', 'STG_CBE_SECTIONDETAIL_NOCOMMAS'

--Coverage
DECLARE @STG_CBE_Coverage_NOCOMMAS_TMP TABLE (
[CoverageCode] [varchar](200) NOT NULL
, [CoverageEndorsementNumber] [varchar](200) NOT NULL
,CovCode_EndorsNum VARCHAR (400) PRIMARY KEY)

INSERT INTO @STG_CBE_Coverage_NOCOMMAS_TMP 
	([CoverageCode] 
	, [CoverageEndorsementNumber] 
	,CovCode_EndorsNum )

		SELECT     CoverageCode
				, MAX(CoverageEndorsementNumber) --AS CoverageEndorsementNumber
				, CoverageCode + MAX(CoverageEndorsementNumber)
			FROM         edw_staging.dbo.STG_CBE_Coverage_NOCOMMAS
		GROUP BY CoverageCode
		
DECLARE @STG_CBE_Coverage_NOCOMMAS_MAX TABLE (
	[PolicyCode] [varchar](200) NULL,
	[SectionCode] [varchar](20) NULL,
	[SectionDetailCode] [varchar](200) NULL,
	[CoverageCode] [varchar](200) NOT NULL,
	[CoverageEndorsementNumber] [varchar](200) NOT NULL,
	[CoverageName] [varchar](200) NULL,
	[CoverageCategory] [varchar](200) NULL,
	[CoverageType] [varchar](200) NULL,
	[CoverageEndorsementStartDate] [varchar](200) NULL,
	[CoverageEndorsementEndDate] [varchar](200) NULL,
	[Kalido_TransactionDateTime] [varchar](200) NULL,
	[CoverageOrigCurrency] [varchar](200) NULL,
	[Deductible1Currency] [varchar](200) NULL,
	[Deductible2Currency] [varchar](200) NULL,
	[PremiumRate] [varchar](200) NULL,
	[Premium] [varchar](200) NULL,
	[PremiumUSD] [varchar](30) NULL,
	[ExchangeRate] [varchar](20) NULL,
	[RatingBasisAmount] [varchar](200) NULL,
	[LimitAmount] [varchar](200) NULL,
	[LimitAmountUSD] [varchar](200) NULL,
	[Deductible1] [varchar](200) NULL,
	[Deductible1USD] [varchar](200) NULL,
	[Deductible2] [varchar](200) NULL,
	[Deductible2USD] [varchar](200) NULL,
	[COV_FLG_1] [varchar](20) NULL,
	[COV_FLG_2] [varchar](20) NULL,
	[COV_FLG_3] [varchar](20) NULL,
	[COV_NBR_1] [varchar](200) NULL,
	[COV_EXT_CD_1] [varchar](20) NULL,
	[COV_EXT_CD_2] [varchar](20) NULL,
	[COV_EXT_DT_1] [varchar](20) NULL,
	[COV_EXT_DT_2] [varchar](20) NULL,
	[COV_EXT_DT_3] [varchar](20) NULL,
	[COV_EXT_DT_4] [varchar](20) NULL,
	[COV_EXT_NBR_1] [varchar](50) NULL,
	[COV_EXT_NBR_2] [varchar](50) NULL,
	[COV_EXT_NBR_3] [varchar](50) NULL,
	[COV_EXT_NBR_4] [varchar](50) NULL,
	[COV_EXT_NBR_5] [varchar](50) NULL,
	[COV_EXT_NBR_6] [varchar](50) NULL,
	[COV_NARTVE] [varchar](1200) NULL,
	[COV_EXT_REF_1] [varchar](20) NULL,
	[COV_EXT_REF_2] [varchar](20) NULL,
	[COV_ProductCode] [varchar](20) NULL,
	[COV_POLL_CD] [varchar](50) NULL,
	[COV_IND_CLASS] [varchar](50) NULL,
	[NJ_SURPLUS] [varchar](50) NULL,
	[AUDITABLE] [varchar](50) NULL,
	[ADMITTED] [varchar](50) NULL,
	[EXEMPT] [varchar](50) NULL,
	[SUB_PROD_COMM_PCT] [varchar](50) NULL,
	[COV_PK_ID]INT IDENTITY (1,1)PRIMARY KEY)

INSERT INTO @STG_CBE_Coverage_NOCOMMAS_MAX
	([PolicyCode]
      ,[SectionCode]
      ,[SectionDetailCode]
      ,[CoverageCode]
      ,[CoverageEndorsementNumber]
      ,[CoverageName]
      ,[CoverageCategory]
      ,[CoverageType]
      ,[CoverageEndorsementStartDate]
      ,[CoverageEndorsementEndDate]
      ,[Kalido_TransactionDateTime]
      ,[CoverageOrigCurrency]
      ,[Deductible1Currency]
      ,[Deductible2Currency]
      ,[PremiumRate]
      ,[Premium]
      ,[PremiumUSD]
      ,[ExchangeRate]
      ,[RatingBasisAmount]
      ,[LimitAmount]
      ,[LimitAmountUSD]
      ,[Deductible1]
      ,[Deductible1USD]
      ,[Deductible2]
      ,[Deductible2USD]
      ,[COV_FLG_1]
      ,[COV_FLG_2]
      ,[COV_FLG_3]
      ,[COV_NBR_1]
      ,[COV_EXT_CD_1]
      ,[COV_EXT_CD_2]
      ,[COV_EXT_DT_1]
      ,[COV_EXT_DT_2]
      ,[COV_EXT_DT_3]
      ,[COV_EXT_DT_4]
      ,[COV_EXT_NBR_1]
      ,[COV_EXT_NBR_2]
      ,[COV_EXT_NBR_3]
      ,[COV_EXT_NBR_4]
      ,[COV_EXT_NBR_5]
      ,[COV_EXT_NBR_6]
      ,[COV_NARTVE]
      ,[COV_EXT_REF_1]
      ,[COV_EXT_REF_2]
      ,[COV_ProductCode]
      ,[COV_POLL_CD]
      ,[COV_IND_CLASS]
      ,[NJ_SURPLUS]
      ,[AUDITABLE]
      ,[ADMITTED]
      ,[EXEMPT]
      ,[SUB_PROD_COMM_PCT])
	SELECT     [PolicyCode]
      ,[SectionCode]
      ,[SectionDetailCode]
      ,[CoverageCode]
      ,[CoverageEndorsementNumber]
      ,[CoverageName]
      ,[CoverageCategory]
      ,[CoverageType]
      ,[CoverageEndorsementStartDate]
      ,[CoverageEndorsementEndDate]
      ,[Kalido_TransactionDateTime]
      ,[CoverageOrigCurrency]
      ,[Deductible1Currency]
      ,[Deductible2Currency]
      ,[PremiumRate]
      ,[Premium]
      ,[PremiumUSD]
      ,[ExchangeRate]
      ,[RatingBasisAmount]
      ,[LimitAmount]
      ,[LimitAmountUSD]
      ,[Deductible1]
      ,[Deductible1USD]
      ,[Deductible2]
      ,[Deductible2USD]
      ,[COV_FLG_1]
      ,[COV_FLG_2]
      ,[COV_FLG_3]
      ,[COV_NBR_1]
      ,[COV_EXT_CD_1]
      ,[COV_EXT_CD_2]
      ,[COV_EXT_DT_1]
      ,[COV_EXT_DT_2]
      ,[COV_EXT_DT_3]
      ,[COV_EXT_DT_4]
      ,[COV_EXT_NBR_1]
      ,[COV_EXT_NBR_2]
      ,[COV_EXT_NBR_3]
      ,[COV_EXT_NBR_4]
      ,[COV_EXT_NBR_5]
      ,[COV_EXT_NBR_6]
      ,[COV_NARTVE]
      ,[COV_EXT_REF_1]
      ,[COV_EXT_REF_2]
      ,[COV_ProductCode]
      ,[COV_POLL_CD]
      ,[COV_IND_CLASS]
      ,[NJ_SURPLUS]
      ,[AUDITABLE]
      ,[ADMITTED]
      ,[EXEMPT]
      ,[SUB_PROD_COMM_PCT]
	FROM edw_staging.dbo.STG_CBE_Coverage_NOCOMMAS
	WHERE CoverageCode+CoverageEndorsementNumber in 
										(SELECT CovCode_EndorsNum from @STG_CBE_Coverage_NOCOMMAS_TMP)


TRUNCATE table edw_staging.dbo.STG_CBE_Coverage_NOCOMMAS

INSERT INTO edw_staging.dbo.STG_CBE_Coverage_NOCOMMAS
	([PolicyCode]
      ,[SectionCode]
      ,[SectionDetailCode]
      ,[CoverageCode]
      ,[CoverageEndorsementNumber]
      ,[CoverageName]
      ,[CoverageCategory]
      ,[CoverageType]
      ,[CoverageEndorsementStartDate]
      ,[CoverageEndorsementEndDate]
      ,[Kalido_TransactionDateTime]
      ,[CoverageOrigCurrency]
      ,[Deductible1Currency]
      ,[Deductible2Currency]
      ,[PremiumRate]
      ,[Premium]
      ,[PremiumUSD]
      ,[ExchangeRate]
      ,[RatingBasisAmount]
      ,[LimitAmount]
      ,[LimitAmountUSD]
      ,[Deductible1]
      ,[Deductible1USD]
      ,[Deductible2]
      ,[Deductible2USD]
      ,[COV_FLG_1]
      ,[COV_FLG_2]
      ,[COV_FLG_3]
      ,[COV_NBR_1]
      ,[COV_EXT_CD_1]
      ,[COV_EXT_CD_2]
      ,[COV_EXT_DT_1]
      ,[COV_EXT_DT_2]
      ,[COV_EXT_DT_3]
      ,[COV_EXT_DT_4]
      ,[COV_EXT_NBR_1]
      ,[COV_EXT_NBR_2]
      ,[COV_EXT_NBR_3]
      ,[COV_EXT_NBR_4]
      ,[COV_EXT_NBR_5]
      ,[COV_EXT_NBR_6]
      ,[COV_NARTVE]
      ,[COV_EXT_REF_1]
      ,[COV_EXT_REF_2]
      ,[COV_ProductCode]
      ,[COV_POLL_CD]
      ,[COV_IND_CLASS]
      ,[NJ_SURPLUS]
      ,[AUDITABLE]
      ,[ADMITTED]
      ,[EXEMPT]
      ,[SUB_PROD_COMM_PCT])
      
	SELECT     [PolicyCode]
      ,[SectionCode]
      ,[SectionDetailCode]
      ,[CoverageCode]
      ,[CoverageEndorsementNumber]
      ,[CoverageName]
      ,[CoverageCategory]
      ,[CoverageType]
      ,[CoverageEndorsementStartDate]
      ,[CoverageEndorsementEndDate]
      ,[Kalido_TransactionDateTime]
      ,[CoverageOrigCurrency]
      ,[Deductible1Currency]
      ,[Deductible2Currency]
      ,[PremiumRate]
      ,[Premium]
      ,[PremiumUSD]
      ,[ExchangeRate]
      ,[RatingBasisAmount]
      ,[LimitAmount]
      ,[LimitAmountUSD]
      ,[Deductible1]
      ,[Deductible1USD]
      ,[Deductible2]
      ,[Deductible2USD]
      ,[COV_FLG_1]
      ,[COV_FLG_2]
      ,[COV_FLG_3]
      ,[COV_NBR_1]
      ,[COV_EXT_CD_1]
      ,[COV_EXT_CD_2]
      ,[COV_EXT_DT_1]
      ,[COV_EXT_DT_2]
      ,[COV_EXT_DT_3]
      ,[COV_EXT_DT_4]
      ,[COV_EXT_NBR_1]
      ,[COV_EXT_NBR_2]
      ,[COV_EXT_NBR_3]
      ,[COV_EXT_NBR_4]
      ,[COV_EXT_NBR_5]
      ,[COV_EXT_NBR_6]
      ,[COV_NARTVE]
      ,[COV_EXT_REF_1]
      ,[COV_EXT_REF_2]
      ,[COV_ProductCode]
      ,[COV_POLL_CD]
      ,[COV_IND_CLASS]
      ,[NJ_SURPLUS]
      ,[AUDITABLE]
      ,[ADMITTED]
      ,[EXEMPT]
      ,[SUB_PROD_COMM_PCT]
      FROM @STG_CBE_Coverage_NOCOMMAS_MAX
                                                                                                
                                /*Gather info for etl_controller*/
                                                
					SET @vn_rows_processed = ROWCOUNT_BIG()
					SET @vn_last_processed_event_id = SCOPE_IDENTITY()
					SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
					SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
													 @vn_max_event_id)
			                                         
					 SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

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

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

		END CATCH     

END




