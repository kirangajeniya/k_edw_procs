-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_NoCommas_MaxEndorsement_Policy


CREATE PROCEDURE [dbo].[usp_NoCommas_MaxEndorsement_Policy]
AS

  /*****************************************************************************
            **   Name:  [dbo].[usp_NoCommas_MaxEndorsement_Policy]
            **   Desc:     updates table
            **   Tables:   edw_staging.dbo.STG_CBE_Policy
            **               
            **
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




