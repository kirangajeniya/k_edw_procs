-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_Clm_Policy_Claim_Load


CREATE PROCEDURE SSIS.usp_DRW_Clm_Policy_Claim_Load
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_DRW_Clm_Policy_Claim_Load
	**		Desc:	add description here



			 07/24/2009 rmotiani
			10/13/2009: rmotiani		added OR IS NULL condition to date updates
			 11/27/2012: Tom Pickrell	Update proc for subid >= 1000000
			 1/2/13		rmm				template
			 1/30/13	rmm				performance tune
			 2/19/14	tap				set Occurrence_ExchangeRate = '1' instead of 'USD' in STG_CBE_SectionDetail_DRW table
			 3/10/14	tap				Set PLCY_SD_RECUR_FLG flag in section detail
			 2/17/15	tap				Convert carrier AWSLIC to DSI
			 7/17/15	tap				Convert carrier AWSIC to DNA


	**
	**
	******************************************************************************/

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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		
			----------------------------------------------------------------------------------
			----------------------------------------------------------------------------------
			--	POLICY	- LOAD SKELETON POLICY FOR CLAIMS WITH NO EXISTING POLICY IN DRAGON
			----------------------------------------------------------------------------------
			----------------------------------------------------------------------------------

			DELETE EDW_Staging.dbo.MAP_DRW_POLICY WHERE PolicyCode LIKE 'CLM%'


			INSERT INTO	EDW_Staging.dbo.MAP_DRW_POLICY
				(
			PolicyCode, PolicyName, PolicyEndorsementNumber, MasterEndorsementStartDate, MasterEndorsementEndDate, Kalido_TransactionDateTime, 
			PolicyReferenceID, PolicyRenewalOf, LastUpdatedDate, AWAC_Percent_Share, Commission_Percent, ReasonCode, CancellationTermsCode, 
			ProductCode, PolicyTermCode, PolicyFormCode, BranchCode, PolicyCoverageTypeCode, InwardOutwardCode, PolicyTypeCode, 
			NewRenewalCode, InstallmentFrequencyCode, PolicyStatusCode, PolicyRecordTypeCode, CountryOfOriginCode, NoOfInstallmentsCode, 
			Employee_UnderwriterCode, Employee_UACode, BrokerContact_BrokerCode, BrokerContact_OrigBrokerCode, Company_BrokerCode, 
			Company_InsuredCode, Company_AssuredCode, Company_ReAssuredCode, Company_RSCBrokerCode, Company_OriginatingBrokerCode, 
			CompanyCaptiveCode, LOBCode, PolicyInceptionDate, PolicyExpiryDate, PolicyWrittenDate, UnderwritingYear, PolicyInternalStatusCode, 
			PLCY_RENEW_BUS_CD, PLCY_ASSMD_DIRECT_CD, DEPT_CD, SKELETON_CD, AUTH_CD, DateRecieved, BoundDate, DateQuoted, PendingLitDate, 
			LineOfBusinessCode, PUCCode, SectionCode, FET_Percent, Other_Percent, Tax_Percent, Comm_Percent, RSC_Comm_Percent, 
			RI_Override_Percent, IPT_Tax_Flat_Amount, HQ_State, HQ_Country, HQ_Region, LossAdjusterCode, AdmittedFlag, ICP, ICP_FLAG, USBusType,
			 USBusTypeFlag, CountType, CountAmount, ADRLevel, PGM_RevenuePerPolicy, PGM_PrimaryClass, PGM_SecondaryClass, PolicySource, 
			PolicySubProduct, DRPrimaryExcess, DRPublicFlag, DRReinsuranceOnly, DRSubDefenseIVO, DRSource, DRSubprogram, DRTypeOfOrg, DRTypeOfOrgID, 
			DRSideADIC, DRASPN, DRCoreCraft, DRGoalGroup, DRPlanGroup, DRLineOfBusiness, DRLeadGroup, DRStatusComments, DRSubmissionID, 
			PGM_ProgramManager, DRPolicyNumber, DRSUBAWPRODUCTLINE,SUBNYFTZCODE, ORIGINAL_CURRENCY_CODE, EXCHANGE_RATE, NEW_BUSINESS_RUNOFF
				)

			select 
			[PolicyCode]					= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)),
			[PolicyName]					= CLM.INSURED_NAME1,
			[PolicyEndorsementNumber]		= '000',
			[MasterEndorsementStartDate]	= case when month(CLM.POLICY_EFFECTIVE_DATE) < 10 then '0' else '' end + convert(varchar(2),month(CLM.POLICY_EFFECTIVE_DATE)) + '/' + case when day(CLM.POLICY_EFFECTIVE_DATE) < 10 then '0' else '' end + convert(varchar(2),day(CLM.POLICY_EFFECTIVE_DATE)) + '/' + convert(varchar(4),year(CLM.POLICY_EFFECTIVE_DATE))  ,
			[MasterEndorsementEndDate]		= case when month(CLM.POLICY_EXPIRATION_DATE) < 10 then '0' else '' end + convert(varchar(2),month(CLM.POLICY_EXPIRATION_DATE)) + '/' + case when day(CLM.POLICY_EXPIRATION_DATE) < 10 then '0' else '' end + convert(varchar(2),day(CLM.POLICY_EXPIRATION_DATE)) + '/' + convert(varchar(4),year(CLM.POLICY_EXPIRATION_DATE))  ,
			[Kalido_TransactionDateTime]	= case when month(CLM.POLICY_EFFECTIVE_DATE) < 10 then '0' else '' end + convert(varchar(2),month(CLM.POLICY_EFFECTIVE_DATE)) + '/' + case when day(CLM.POLICY_EFFECTIVE_DATE) < 10 then '0' else '' end + convert(varchar(2),day(CLM.POLICY_EFFECTIVE_DATE)) + '/' + convert(varchar(4),year(CLM.POLICY_EFFECTIVE_DATE))  ,
			[PolicyReferenceID]				= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)),
			[PolicyRenewalOf]				= 'NewPolicy',
			[LastUpdatedDate]				= CONVERT(VARCHAR(10),GETDATE(),101),
			[AWAC_Percent_Share]			= '.0000000',
			[Commission_Percent]			= '0.0000000',
			[ReasonCode]					= '-9999',	-- TBD		
			[CancellationTermsCode]			= '-9999',
			[ProductCode]					= isnull(upper(left(replace(replace(replace(replace(CLM.DRAGON_PRODUCT,' ',''),'/',''),'-',''),'&',''),25)),'-9999'),
			[PolicyTermCode]				= datediff(month,CLM.POLICY_EFFECTIVE_DATE,CLM.POLICY_EXPIRATION_DATE),
			[PolicyFormCode]				= '-9999',
			[BranchCode]					= '-9999', -- CLM.HANDLINGBRANCH, -- tbd
			[PolicyCoverageTypeCode]		= case when CLM.DRAGON_PRODUCT in ('MEDIAOCC','PGUOCC','ALLIEDAPA') then 'OCC' else 'CM' end,
			[InwardOutwardCode]				= '1', -- inwards
			[PolicyTypeCode]				= 'CAS', 
			[NewRenewalCode]				= '1',
			[InstallmentFrequencyCode]		= '01', -- single
			[PolicyStatusCode]				= '-9999',
			[PolicyRecordTypeCode]			= '1', -- 1=policy, 2=quote
			[CountryOfOriginCode]			= 'USA',
			[NoOfInstallmentsCode]			= '-9999',
			[Employee_UnderwriterCode]		= '-9999',
			[Employee_UACode]				= '-9999',
			[BrokerContact_BrokerCode]		= '-9999',
			[BrokerContact_OrigBrokerCode]	= '-9999',
			[Company_BrokerCode]			= '-9999',
			[Company_InsuredCode]			= CASE WHEN CLM.CARRIER_ABBREV='AWNAC' THEN 'NUIC' WHEN CLM.CARRIER_ABBREV='AWSLIC' THEN 'DSI' WHEN CLM.CARRIER_ABBREV='AWSIC' THEN 'DNA' ELSE CLM.CARRIER_ABBREV END,
			[Company_AssuredCode]			= '-9999',
			[Company_ReAssuredCode]			= '-9999',
			[Company_RSCBrokerCode]			= '-9999',
			[Company_OriginatingBrokerCode]	= '-9999',
			[CompanyCaptiveCode]			= '-9999',
			[LOBCode]						= NULL, ---- seee LineOfBusinessCode below
			[PolicyInceptionDate]			= case when month(CLM.POLICY_EFFECTIVE_DATE) < 10 then '0' else '' end + convert(varchar(2),month(CLM.POLICY_EFFECTIVE_DATE)) + '/' + case when day(CLM.POLICY_EFFECTIVE_DATE) < 10 then '0' else '' end + convert(varchar(2),day(CLM.POLICY_EFFECTIVE_DATE)) + '/' + convert(varchar(4),year(CLM.POLICY_EFFECTIVE_DATE))  ,
			[PolicyExpiryDate]				= case when month(CLM.POLICY_EXPIRATION_DATE) < 10 then '0' else '' end + convert(varchar(2),month(CLM.POLICY_EXPIRATION_DATE)) + '/' + case when day(CLM.POLICY_EXPIRATION_DATE) < 10 then '0' else '' end + convert(varchar(2),day(CLM.POLICY_EXPIRATION_DATE)) + '/' + convert(varchar(4),year(CLM.POLICY_EXPIRATION_DATE))  , 
			[PolicyWrittenDate]				= '01/01/1900',
			[UnderwritingYear]				= year(CLM.POLICY_EFFECTIVE_DATE),
			[PolicyInternalStatusCode]		= '1', -- current
			[PLCY_RENEW_BUS_CD]				= 'N',
			[PLCY_ASSMD_DIRECT_CD]			= 'D', -- direct (if sub_reinsusrnace = Y then assumed else direct)
			[DEPT_CD]						= '-9999',
			[SKELETON_CD]					= '0', -- not skeleton
			[AUTH_CD]						= '1', -- 1=auth(policy), 2=unauth(quote),
			[DateRecieved]					= '01/01/1900',
			[BoundDate]						= '01/01/1900',
			[DateQuoted]					= '01/01/1900',
			[PendingLitDate]				= '01/01/1900',	
			[LineOfBusinessCode]			= '-9999' , -- check
			[PUCCode]						= '-9999',
			[SectionCode]					= '-9999',
			[FET_Percent]					= null,
			[Other_Percent]					= null,
			[Tax_Percent]					= null,
			[Comm_Percent]					= '0.0000000' ,
			[RSC_Comm_Percent]				= null,
			[RI_Override_Percent]			= null,
			[IPT_Tax_Flat_Amount]			= null,
			[HQ_State]						= '-9999',
			[HQ_Country]					= '-9999',
			[HQ_Region]						= '-9999',
			[LossAdjusterCode]				= '-9999',
			[AdmittedFlag]					= 'Uncoded',
			[ICP]							= case when CONVERT(DATETIME,CLM.POLICY_EFFECTIVE_DATE) >= '10/20/2008' then '0.7' else '0' end,
			[ICP_FLAG]						= case when CONVERT(DATETIME,CLM.POLICY_EFFECTIVE_DATE) >= '01/01/2008' then 'Gross' else 'Net' end,
			[USBusType]						= 'Uncoded',
			[USBusTypeFlag]					= '-9999',
			[CountType]						= null,
			[CountAmount]					= null,
			[ADRLevel]						= null,
			[PGM_RevenuePerPolicy]			= null,
			[PGM_PrimaryClass]				= null,	
			[PGM_SecondaryClass]			= null,
			[PolicySource]					= 'DRAGON',
			[PolicySubProduct]				= '-9999',
			[DRPrimaryExcess]				= 'Uncoded',
			[DRPublicFlag]					= '',
			[DRReinsuranceOnly]				= '',
			[DRSubDefenseIVO]				= 'Uncoded',
			[DRSource]						= 'Uncoded',
			[DRSubprogram]					= 'Uncoded',
			[DRTypeOfOrg]					= 'Uncoded',
			[DRTypeOfOrgID]					= '-9999',
			[DRSideADIC]					= '',
			[DRASPN]						= '',
			[DRCoreCraft]					= 'Uncoded',
			[DRGoalGroup]					= 'Uncoded',
			[DRPlanGroup] 					= 'Uncoded',
			[DRLineOfBusiness] 				= 'Uncoded',
			[DRLeadGroup]					= 'Uncoded',
			[DRStatusComments]				= NULL,
			[DRSubmissionID]				= NULL,
			PGM_ProgramManager				= NULL,
			[DRPolicyNumber]				= CLM.POLICY_NUMBER,
			DRSUBAWPRODUCTLINE				= 'Uncoded',
			SUBNYFTZCODE					= '-9999',
			ORIGINAL_CURRENCY_CODE			= 'USD',
			EXCHANGE_RATE					= '1',
			NEW_BUSINESS_RUNOFF				= 'No'
			from SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER CLM
			WHERE CLM.subid_EDW NOT IN (SELECT PolicyCode FROM EDW_Staging.dbo.MAP_DRW_POLICY)


			UPDATE SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER 
			SET SUBID_EDW='CLM-' + 'D' + LTRIM(RTRIM(CLAIM_ID)) + LTRIM(RTRIM(CLAIMANT_ID))
			WHERE subid_EDW NOT IN (SELECT PolicyCode FROM EDW_Staging.dbo.MAP_DRW_POLICY)


			-- CLEANUP
			update EDW_Staging.dbo.MAP_DRW_POLICY
			set		policyinceptiondate = '01/01/1900'
			where	PolicyInceptionDate = '//' OR PolicyInceptionDate IS NULL

			update EDW_Staging.dbo.MAP_DRW_POLICY
			set		policyexpirydate = '01/01/1900'
			where	policyexpirydate = '//' OR policyexpirydate IS NULL

			update EDW_Staging.dbo.MAP_DRW_POLICY
			set		MasterEndorsementStartDate = '01/01/1900'
			where	MasterEndorsementStartDate = '//' OR MasterEndorsementStartDate IS NULL

			update EDW_Staging.dbo.MAP_DRW_POLICY
			set		MasterEndorsementEndDate = '01/01/1900'
			where	MasterEndorsementEndDate = '//' OR MasterEndorsementEndDate IS NULL

			update EDW_Staging.dbo.MAP_DRW_POLICY
			set		Kalido_TransactionDateTime = '01/01/1900'
			where	Kalido_TransactionDateTime = '//' OR Kalido_TransactionDateTime IS NULL

			UPDATE 	EDW_Staging.dbo.MAP_DRW_POLICY
			SET		PolicyTermCode='-9999' 
			WHERE	PolicyTermCode IS NULL


			DELETE EDW_Staging.dbo.STG_CBE_POLICY_DRW
			WHERE PolicyCode LIKE 'DCLM%'

			insert into EDW_Staging.dbo.STG_CBE_POLICY_DRW
			(
			[PolicyCode],					
			[PolicyName],					
			[PolicyEndorsementNumber],		
			[MasterEndorsementStartDate],	
			[MasterEndorsementEndDate],		
			[Kalido_TransactionDateTime],	
			[PolicyReferenceID],				
			[PolicyRenewalOf],				
			[LastUpdatedDate],				
			[AWAC_Percent_Share],			
			[Commission_Percent],			
			[ReasonCode],					
			[CancellationTermsCode],			
			[ProductCode],					
			[PolicyTermCode],				
			[PolicyFormCode],				
			[BranchCode],					
			[PolicyCoverageTypeCode],		
			[InwardOutwardCode],				
			[PolicyTypeCode],				
			[NewRenewalCode],				
			[InstallmentFrequencyCode],		
			[PolicyStatusCode],				
			[PolicyRecordTypeCode],			
			[CountryOfOriginCode],			
			[NoOfInstallmentsCode],			
			[Employee_UnderwriterCode],		
			[Employee_UACode],				
			[BrokerContact_BrokerCode],		
			[BrokerContact_OrigBrokerCode],	
			[Company_BrokerCode],			
			[Company_InsuredCode],			
			[Company_AssuredCode],			
			[Company_ReAssuredCode],			
			[Company_RSCBrokerCode],			
			[Company_OriginatingBrokerCode],	
			[CompanyCaptiveCode],			
			[LOBCode],						
			[PolicyInceptionDate],			
			[PolicyExpiryDate],				
			[PolicyWrittenDate],				
			[UnderwritingYear],				
			[PolicyInternalStatusCode],		
			[PLCY_RENEW_BUS_CD],				
			[PLCY_ASSMD_DIRECT_CD],			
			[DEPT_CD],						
			[SKELETON_CD],					
			[AUTH_CD],						
			[DateRecieved],					
			[BoundDate],						
			[DateQuoted],					
			[PendingLitDate],				
			[LineOfBusinessCode],			
			[PUCCode],						
			[SectionCode],					
			[FET_Percent],					
			[Other_Percent],					
			[Tax_Percent],					
			[Comm_Percent],					
			[RSC_Comm_Percent],				
			[RI_Override_Percent],			
			[IPT_Tax_Flat_Amount],			
			[HQ_State],						
			[HQ_Country],					
			[HQ_Region],						
			[LossAdjusterCode],				
			[AdmittedFlag],					
			[ICP],							
			[ICP_FLAG],						
			[USBusType],						
			[USBusTypeFlag],					
			[CountType],						
			[CountAmount],					
			[ADRLevel],						
			[PGM_RevenuePerPolicy],			
			[PGM_PrimaryClass],				
			[PGM_SecondaryClass],			
			[PolicySource],					
			[PolicySubProduct],				
			[DRPrimaryExcess],				
			[DRPublicFlag],					
			[DRReinsuranceOnly],				
			[DRSubDefenseIVO],				
			[DRSource],						
			[DRSubprogram],					
			[DRTypeOfOrg],					
			[DRTypeOfOrgID],					
			[DRSideADIC],					
			[DRASPN],						
			[DRCoreCraft],					
			[DRGoalGroup],					
			[DRPlanGroup], 					
			[DRLineOfBusiness], 				
			[DRLeadGroup],					
			[DRStatusComments],				
			[DRSubmissionID],
			PGM_ProgramManager,
			SUBNYFTZCODE,
			ORIGINAL_CURRENCY_CODE,
			EXCHANGE_RATE,
			NEW_BUSINESS_RUNOFF
			)

			select
			'D' + [PolicyCode],					
			[PolicyName],					
			[PolicyEndorsementNumber],		
			[MasterEndorsementStartDate],	
			[MasterEndorsementEndDate],		
			[Kalido_TransactionDateTime],	
			[PolicyReferenceID],				
			[PolicyRenewalOf],				
			[LastUpdatedDate],				
			[AWAC_Percent_Share],			
			[Commission_Percent],			
			[ReasonCode],					
			[CancellationTermsCode],			
			[ProductCode],					
			[PolicyTermCode],				
			[PolicyFormCode],				
			[BranchCode],					
			[PolicyCoverageTypeCode],		
			[InwardOutwardCode],				
			[PolicyTypeCode],				
			[NewRenewalCode],				
			[InstallmentFrequencyCode],		
			[PolicyStatusCode],				
			[PolicyRecordTypeCode],			
			[CountryOfOriginCode],			
			[NoOfInstallmentsCode],			
			[Employee_UnderwriterCode],		
			[Employee_UACode],				
			[BrokerContact_BrokerCode],		
			[BrokerContact_OrigBrokerCode],	
			[Company_BrokerCode],			
			[Company_InsuredCode],			
			[Company_AssuredCode],			
			[Company_ReAssuredCode],			
			[Company_RSCBrokerCode],			
			[Company_OriginatingBrokerCode],	
			[CompanyCaptiveCode],			
			[LOBCode],						
			[PolicyInceptionDate],			
			[PolicyExpiryDate],				
			[PolicyWrittenDate],				
			[UnderwritingYear],				
			[PolicyInternalStatusCode],		
			[PLCY_RENEW_BUS_CD],				
			[PLCY_ASSMD_DIRECT_CD],			
			[DEPT_CD],						
			[SKELETON_CD],					
			[AUTH_CD],						
			[DateRecieved],					
			[BoundDate],						
			[DateQuoted],					
			[PendingLitDate],				
			[LineOfBusinessCode],			
			[PUCCode],						
			[SectionCode],					
			[FET_Percent],					
			[Other_Percent],					
			[Tax_Percent],					
			[Comm_Percent],					
			[RSC_Comm_Percent],				
			[RI_Override_Percent],			
			[IPT_Tax_Flat_Amount],			
			[HQ_State],						
			[HQ_Country],					
			[HQ_Region],						
			[LossAdjusterCode],				
			[AdmittedFlag],					
			[ICP],							
			[ICP_FLAG],						
			[USBusType],						
			[USBusTypeFlag],					
			[CountType],						
			[CountAmount],					
			[ADRLevel],						
			[PGM_RevenuePerPolicy],			
			[PGM_PrimaryClass],				
			[PGM_SecondaryClass],			
			[PolicySource],					
			[PolicySubProduct],				
			[DRPrimaryExcess],				
			[DRPublicFlag],					
			[DRReinsuranceOnly],				
			[DRSubDefenseIVO],				
			[DRSource],						
			[DRSubprogram],					
			[DRTypeOfOrg],					
			[DRTypeOfOrgID],					
			[DRSideADIC],					
			[DRASPN],						
			[DRCoreCraft],					
			[DRGoalGroup],					
			[DRPlanGroup], 					
			[DRLineOfBusiness], 				
			[DRLeadGroup],					
			[DRStatusComments],				
			[DRSubmissionID],
			PGM_ProgramManager,
			SUBNYFTZCODE,
			ORIGINAL_CURRENCY_CODE,
			EXCHANGE_RATE,
			NEW_BUSINESS_RUNOFF
			from EDW_Staging.dbo.MAP_DRW_POLICY
			WHERE PolicyCode LIKE 'CLM%'


			----------------------------------------------------------------------------------
			----------------------------------------------------------------------------------
			--	SECTION
			----------------------------------------------------------------------------------
			----------------------------------------------------------------------------------

			DELETE EDW_Staging.dbo.MAP_DRW_SECTION  WHERE PolicyCode LIKE 'CLM%'

			insert into EDW_Staging.dbo.MAP_DRW_SECTION
			select 
			[PolicyCode]			= PolicyCode,
			[SectionCode]			= PolicyCode + '01',
			[SectionName]			= 'Darwin Layer',
			[SectionStatus]			= 'Current',
			[SectionType]			= 'Liability - Single Section',
			[SectionStartDate]		= PolicyInceptionDate   + ' 00:00:00.000'
			from EDW_Staging.dbo.MAP_DRW_POLICY pol
			WHERE PolicyCode LIKE 'CLM%'


			DELETE EDW_STAGING.dbo.STG_CBE_Section_DRW WHERE PolicyCode LIKE 'CLM%'

			INSERT INTO EDW_STAGING.dbo.STG_CBE_Section_DRW
					   ([PolicyCode]
					   ,[SectionCode]
					   ,[SectionName]
					   ,[SectionStatus]
					   ,[SectionType]
					   ,[SectionStartDate])

			SELECT 
			[PolicyCode]			= PolicyCode,
			[SectionCode]			= PolicyCode + '01',
			[SectionName]			= 'Darwin Layer',
			[SectionStatus]			= 'Current',
			[SectionType]			= 'Liability - Single Section',
			[SectionStartDate]		= PolicyInceptionDate   + ' 00:00:00.000'
			FROM
			EDW_Staging.dbo.MAP_DRW_POLICY pol
			WHERE PolicyCode LIKE 'CLM%'



			----------------------------------------------------------------------------------
			----------------------------------------------------------------------------------
			--	SECTION DETAIL
			----------------------------------------------------------------------------------
			----------------------------------------------------------------------------------

			DELETE EDW_Staging.dbo.MAP_DRW_SECTIONDETAIL WHERE PolicyCode LIKE 'CLM%'

			INSERT INTO EDW_Staging.dbo.MAP_DRW_SECTIONDETAIL
			select 
			[PolicyCode]						= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) ,
			[SectionCode]						= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) + '01',
			[SectionDetailCode]					= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) + '01001',
			[SectionDetailName]					= 'Liability - Single Section',
			[SectionDetailEndorsementNumber]	= '000',
			[SectionDetailEndorsementStartDate] = CLM.POLICY_EFFECTIVE_DATE,
			[SectionDetailEndorsementEndDate]	= CLM.POLICY_EXPIRATION_DATE,
			[ProductCode]						= upper(left(replace(replace(replace(replace(DRAGON_PRODUCT,' ',''),'/',''),'-',''),'&',''),25)),
			[LOBCode]							= '-9999', -- check
			[PUCCode]							= '-9999',
			[PLCY_SD_RSK_LOC_CD]				= '-9999',
			[PLCY_SD_AREA_2_CD]					= NULL,
			[PLCY_SD_AREA_3_CD]					= NULL,--'-9999',
			[PLCY_SD_GEO_CLASS_CD]				= 'NAMR',
			[ProductGroup_SectionCode]			= '-9999',
			[Kalido_TransactionDateTime]		= CLM.POLICY_EFFECTIVE_DATE,
			[OriginalCurrency]					= 'USD',
			[Aggregate_Liability_Limit]			= 0,
			[Aggregate_Liability_PartOf]		= 0,
			[Aggregate_Liability_Attach]		= ATTACHMENT,
			[Aggregate_Liability_Defense_InOut]	= 0,
			[AGG_Retention]						= 0,
			[Occurrence_Limit]					= PER_CLAIM_LIMIT,
			[Occurrence_PartOf]					= 0,
			[Occurrence_Attachment]				= 0,
			[Occurrence_ExchangeRate]			= '1',
			[Occurrence_Defense_InOut]			= 0,
			[Total_AWAC_Prem_Orig]				= 0,
			[Total_AWAC_Prem_USD]				= 0,
			PLCY_SD_FLG_5						= 'None',
			INDUSTRY_CLASS						= 'Uncoded',
			PLCY_SD_RECUR_FLG					= 'No'
			from SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER CLM
			WHERE CLM.subid_EDW LIKE 'CLM%' 

			delete from EDW_STAGING.dbo.STG_CBE_SectionDetail_DRW WHERE PolicyCode LIKE 'CLM%'

			INSERT INTO EDW_STAGING.dbo.STG_CBE_SectionDetail_DRW
					   (
			[PolicyCode],						
			[SectionCode],						
			[SectionDetailCode],					
			[SectionDetailName],					
			[SectionDetailEndorsementNumber],	
			[SectionDetailEndorsementStartDate], 
			[SectionDetailEndorsementEndDate],	
			[ProductCode],						
			[LOBCode],							
			[PUCCode],
			[PLCY_SD_RECUR_FLG],							
			[PLCY_SD_RSK_LOC_CD],				
			[PLCY_SD_AREA_2_CD],					
			[PLCY_SD_AREA_3_CD],					
			[PLCY_SD_GEO_CLASS_CD],				
			[ProductGroup_SectionCode],			
			[Kalido_TransactionDateTime],		
			[OriginalCurrency],					
			[Aggregate_Liability_Limit],			
			[Aggregate_Liability_PartOf],		
			[Aggregate_Liability_Attach],		
			[Aggregate_Liability_Defense_InOut],	
			[AGG_Retention],						
			[Occurrence_Limit],					
			[Occurrence_PartOf],					
			[Occurrence_Attachment],				
			[Occurrence_ExchangeRate],			
			[Occurrence_Defense_InOut],			
			[Total_AWAC_Prem_Orig],				
			[Total_AWAC_Prem_USD]		
			)
			select 
			[PolicyCode],						
			[SectionCode],						
			[SectionDetailCode],					
			[SectionDetailName],					
			[SectionDetailEndorsementNumber],	
			[SectionDetailEndorsementStartDate], 
			[SectionDetailEndorsementEndDate],	
			[ProductCode],						
			[LOBCode],							
			[PUCCode],							
			[PLCY_SD_RECUR_FLG],							
			[PLCY_SD_RSK_LOC_CD],				
			[PLCY_SD_AREA_2_CD],					
			[PLCY_SD_AREA_3_CD],					
			[PLCY_SD_GEO_CLASS_CD],				
			[ProductGroup_SectionCode],			
			[Kalido_TransactionDateTime],		
			[OriginalCurrency],					
			[Aggregate_Liability_Limit],			
			[Aggregate_Liability_PartOf],		
			[Aggregate_Liability_Attach],		
			[Aggregate_Liability_Defense_InOut],	
			[AGG_Retention],						
			[Occurrence_Limit],					
			[Occurrence_PartOf],					
			[Occurrence_Attachment],				
			[Occurrence_ExchangeRate],			
			[Occurrence_Defense_InOut],			
			[Total_AWAC_Prem_Orig],				
			[Total_AWAC_Prem_USD]		
			from EDW_Staging.dbo.MAP_DRW_SECTIONDETAIL
			WHERE PolicyCode LIKE 'CLM%'


			----------------------------------------------------------------------------------
			----------------------------------------------------------------------------------
			--	COVERAGE
			----------------------------------------------------------------------------------
			----------------------------------------------------------------------------------

			DELETE EDW_Staging.dbo.MAP_DRW_COVERAGE WHERE PolicyCode LIKE 'CLM%'

			-- premium
			INSERT INTO EDW_Staging.dbo.MAP_DRW_COVERAGE
			select 
			[PolicyCode]						= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)),
			[SectionCode]						= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) + '01',
			[SectionDetailCode]					= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) + '01001',
			[CoverageCode]						= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) + '01001001',
			[CoverageEndorsementNumber]			= '000',
			[CoverageName]						= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) + '01001001PREM', -- AGL or OCC or PREM -- work here
			[CoverageCategory]					= 'INT',
			[CoverageType]						= convert(varchar(20),'Premium'), -- work to be done here Aggregate Liability, Occurrence, Premium                                                      
			[CoverageEndorsementStartDate]		 = CLM.POLICY_EFFECTIVE_DATE,
			[CoverageEndorsementEndDate]		= CLM.POLICY_EXPIRATION_DATE,
			[Kalido_TransactionDateTime]		= CLM.POLICY_EFFECTIVE_DATE,
			[CoverageOrigCurrency]				= 'USD',
			[Deductible1Currency]				= 'USD',
			[Deductible2Currency]				= 'USD',
			[PremiumRate]						= '.0000000',
			[Premium]							= 0,
			[PremiumUSD]						= 0,
			[ExchangeRate]						= '1.00000000',
			[RatingBasisAmount]					= '0',
			[LimitAmount]						= convert(varchar(20),'0'), -- if occ or agg then limit else 0
			[LimitAmountUSD]					= convert(varchar(20),'0'), 
			[Deductible1]						= 0, -- if occ or agg then PartOf else subpremium
			[Deductible1USD]					= 0,
			[Deductible2]						= convert(varchar(20),'0'), -- if occ or agg then Attachment else 0
			[Deductible2USD]					= convert(varchar(20),'0'),
			[COV_FLG_1]							= NULL,
			[COV_FLG_2]							= NULL,
			[COV_FLG_3]							= NULL,
			[COV_NBR_1]							= NULL,
			[COV_EXT_CD_1]						= 'Uncoded',
			[COV_EXT_CD_2]						= 'Uncoded',
			[COV_EXT_DT_1]						= '01/01/1900',
			[COV_EXT_DT_2]						= '01/01/1900',
			[COV_EXT_DT_3]						= '01/01/1900',
			[COV_EXT_DT_4]						= '01/01/1900',
			[COV_EXT_NBR_1]						= NULL,
			[COV_EXT_NBR_2]						= NULL,
			[COV_EXT_NBR_3]						= NULL,
			[COV_EXT_NBR_4]						= NULL,
			[COV_EXT_NBR_5]						= NULL,
			[COV_EXT_NBR_6]						= NULL,
			[COV_NARTVE]						= NULL,
			[COV_EXT_REF_1]						= NULL,
			[COV_EXT_REF_2]						= NULL,	
			[COV_ProductCode]					= upper(left(replace(replace(replace(replace(DRAGON_PRODUCT,' ',''),'/',''),'-',''),'&',''),25)),
			[COV_POLL_CD]						= NULL,
			[COV_IND_CLASS]						= NULL,
			[NJ_SURPLUS]						= NULL, 
			[AUDITABLE]							= NULL,
			[ADMITTED]							= 'Uncoded',
			[EXEMPT]							= NULL, 
			[SUB_PROD_COMM_PCT]					= NULL
			from SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER CLM
			WHERE CLM.subid_EDW LIKE 'CLM%'

			-- occ
			INSERT INTO EDW_Staging.dbo.MAP_DRW_COVERAGE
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

			select 
			[PolicyCode]						= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)),
			[SectionCode]						= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) + '01',
			[SectionDetailCode]					= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) + '01001',
			[CoverageCode]						= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) + '01001002',
			[CoverageEndorsementNumber]			= '000',
			[CoverageName]						= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) + '01001002OCC', -- AGL or OCC or PREM -- work here
			[CoverageCategory]					= 'INT',
			[CoverageType]						= 'Occurrence', -- work to be done here Aggregate Liability, Occurrence, Premium                                                      
			[CoverageEndorsementStartDate]		 = CLM.POLICY_EFFECTIVE_DATE,
			[CoverageEndorsementEndDate]		= CLM.POLICY_EXPIRATION_DATE,
			[Kalido_TransactionDateTime]		= getdate(),
			[CoverageOrigCurrency]				= 'USD',
			[Deductible1Currency]				= 'USD',
			[Deductible2Currency]				= 'USD',
			[PremiumRate]						= '.0000000',
			[Premium]							= '0',
			[PremiumUSD]						= '0',
			[ExchangeRate]						= '1.00000000',
			[RatingBasisAmount]					= '0',
			[LimitAmount]						= 0, -- if occ or agg then limit else 0
			[LimitAmountUSD]					= 0, 
			[Deductible1]						= 0, -- if occ or agg then PartOf else subpremium
			[Deductible1USD]					= 0,
			[Deductible2]						= 0, -- if occ or agg then Attachment else 0
			[Deductible2USD]					= 0,
			[COV_FLG_1]							= NULL,
			[COV_FLG_2]							= NULL,
			[COV_FLG_3]							= NULL,
			[COV_NBR_1]							= NULL,
			[COV_EXT_CD_1]						= 'Uncoded',
			[COV_EXT_CD_2]						= 'Uncoded',
			[COV_EXT_DT_1]						= '01/01/1900',
			[COV_EXT_DT_2]						= '01/01/1900',
			[COV_EXT_DT_3]						= '01/01/1900',
			[COV_EXT_DT_4]						= '01/01/1900',
			[COV_EXT_NBR_1]						= NULL,
			[COV_EXT_NBR_2]						= NULL,
			[COV_EXT_NBR_3]						= NULL,
			[COV_EXT_NBR_4]						= NULL,
			[COV_EXT_NBR_5]						= NULL,
			[COV_EXT_NBR_6]						= NULL,
			[COV_NARTVE]						= NULL,
			[COV_EXT_REF_1]						= NULL,
			[COV_EXT_REF_2]						= NULL,	
			[COV_ProductCode]					= upper(left(replace(replace(replace(replace(DRAGON_PRODUCT,' ',''),'/',''),'-',''),'&',''),25)),
			[COV_POLL_CD]						= NULL,
			[COV_IND_CLASS]						= NULL,
			[NJ_SURPLUS]						= NULL, 
			[AUDITABLE]							= NULL,
			[ADMITTED]							= 'Uncoded',
			[EXEMPT]							= NULL, 
			[SUB_PROD_COMM_PCT]				= NULL
			from SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER CLM
			WHERE CLM.subid_EDW LIKE 'CLM%'

			-- agg
			INSERT INTO EDW_Staging.dbo.MAP_DRW_COVERAGE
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

			select 
			[PolicyCode]						= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)),
			[SectionCode]						= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) + '01',
			[SectionDetailCode]					= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) + '01001',
			[CoverageCode]						= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) + '01001003',
			[CoverageEndorsementNumber]			= '000',
			[CoverageName]						= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)) + '01001003AGL', -- AGL or OCC or PREM -- work here
			[CoverageCategory]					= 'INT',
			[CoverageType]						= 'Aggregate Liability', -- work to be done here Aggregate Liability, Occurrence, Premium                                                      
			[CoverageEndorsementStartDate]		 = CLM.POLICY_EFFECTIVE_DATE,
			[CoverageEndorsementEndDate]		= CLM.POLICY_EXPIRATION_DATE,
			[Kalido_TransactionDateTime]		= getdate(),
			[CoverageOrigCurrency]				= 'USD',
			[Deductible1Currency]				= 'USD',
			[Deductible2Currency]				= 'USD',
			[PremiumRate]						= '.0000000',
			[Premium]							= '0',
			[PremiumUSD]						= '0',
			[ExchangeRate]						= '1.00000000',
			[RatingBasisAmount]					= '0',
			[LimitAmount]						= 0, -- if occ or agg then limit else 0
			[LimitAmountUSD]					= 0, 
			[Deductible1]						= 0, -- if occ or agg then PartOf else subpremium
			[Deductible1USD]					= 0,
			[Deductible2]						= 0, -- if occ or agg then Attachment else 0
			[Deductible2USD]					= 0,
			[COV_FLG_1]							= NULL,
			[COV_FLG_2]							= NULL,
			[COV_FLG_3]							= NULL,
			[COV_NBR_1]							= NULL,
			[COV_EXT_CD_1]						= 'Uncoded',
			[COV_EXT_CD_2]						= 'Uncoded',
			[COV_EXT_DT_1]						= '01/01/1900',
			[COV_EXT_DT_2]						= '01/01/1900',
			[COV_EXT_DT_3]						= '01/01/1900',
			[COV_EXT_DT_4]						= '01/01/1900',
			[COV_EXT_NBR_1]						= NULL,
			[COV_EXT_NBR_2]						= NULL,
			[COV_EXT_NBR_3]						= NULL,
			[COV_EXT_NBR_4]						= NULL,
			[COV_EXT_NBR_5]						= NULL,
			[COV_EXT_NBR_6]						= NULL,
			[COV_NARTVE]						= NULL,
			[COV_EXT_REF_1]						= NULL,
			[COV_EXT_REF_2]						= NULL,	
			[COV_ProductCode]					= upper(left(replace(replace(replace(replace(DRAGON_PRODUCT,' ',''),'/',''),'-',''),'&',''),25)),
			[COV_POLL_CD]						= NULL,
			[COV_IND_CLASS]						= NULL,
			[NJ_SURPLUS]						= NULL, 
			[AUDITABLE]							= NULL,
			[ADMITTED]							= 'Uncoded' ,
			[EXEMPT]							= NULL, 
			[SUB_PROD_COMM_PCT]					= NULL
			from SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER CLM
			WHERE CLM.subid_EDW LIKE 'CLM%'

			delete from EDW_STAGING.dbo.STG_CBE_Coverage_DRW WHERE PolicyCode LIKE 'CLM%'

			INSERT INTO EDW_STAGING.dbo.STG_CBE_Coverage_DRW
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
			select cov.* from EDW_Staging.dbo.MAP_DRW_COVERAGE cov
			inner join EDW_Staging.dbo.MAP_DRW_POLICY pol
			on cov.policycode = pol.policycode 
			WHERE cov.PolicyCode LIKE 'CLM%'

						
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

