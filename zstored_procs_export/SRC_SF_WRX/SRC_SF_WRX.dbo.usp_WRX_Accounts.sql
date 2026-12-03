-- Database: SRC_SF_WRX
-- Schema: dbo
-- Procedure: usp_WRX_Accounts


CREATE PROCEDURE [dbo].[usp_WRX_Accounts]
AS /*****************************************************************************
	**		Name:	dbo.[usp_WRX_Accounts]
	* Purpose:	Extracts account and opportunity data for FrameWRX
	* Created By: tq
	* Created On: 09/27/2016
	* Modified by:
	**
	** tq 9/27/16	Initial Version
	** tq 12/15/16	Added filter for NONPRIVACY
	** AND ((wrx.FRAMEWRX_SERVICES IS NOT NULL) or (wrx.framewrx_bound_date is not NULL))
	** ----- tq 01/09/17 
	** comment out 2 fields on account
	** chg logic for recordtype on opportunity
	** change owner on everything to Jonelle
	** ----- tq 03/07/2017
	** add logic for 3 new fields as per Jonelle - New/Renewal, Override, Bound date
	** ----- tp 07/23/2018
	** add logic for data for awcyber policies
	** ----- tp 10/18/2018
	** adjust grouping to avoid duplicates when inserting into SRC_SF_WRX.dbo.FrameWRX_Policies
	** add  polstate.[State Code] <> 'PRIC3' in where clause to avoid dups for Puerto Rico
    
    4/4/19
    Can you please assist us with the following changes.  
    Currently within the FrameWRX instance we are receiving policies which are not Primary Tech E&O FrameWRX policies.

    1)  Can you send only the Primary policies(No Excess policies) AND attp.DR = 'Primary'
    2)  Can you send only policies within the Tech E&O product segment(No General Casualty policies)

    3) Within the Accounts object we have created and Underwriter field, can you populate the Underwriter name(From Dragon) associated with each policy.
    Salesforce: Object Name= Accounts & API Name= Underwriter__c

	** tp 11/12/2020 Update Owner ID from Jonelle Horta to Maria Long using _ETLControl table
        ** BD 06/16/2021 Update ATT_BRKR_CONT to ATT_BRKR_CONT_EDW
        ** BD 06/16/2021 Optimization (Remove GROUP BY, aggregate GWP separately)
 
	******************************************************************************/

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

		declare @vs_OwnerID nchar(18)
		
		select  @vs_OwnerID = etlData
		from edw_staging.dbo._ETLControl
		where etlkey = 'SFWRXOwnerID'

		-- get list of accounts 
        IF EXISTS ( SELECT  *
                    FROM    SRC_SF_WRX.dbo.sysobjects
                    WHERE   name = 'FrameWRX_Policies' )
            DROP TABLE SRC_SF_WRX.dbo.FrameWRX_Policies;
			
        SELECT  CAST(REPLACE(mpd.ASSRD_CD, 'DRA', '') AS VARCHAR(50)) AccountNumber ,
                mpd.PLCY_NBR PolicyNumber , 
                LEFT(mpd.PLCY_NBR, CHARINDEX('/', mpd.PLCY_NBR, 1) - 1) DragonPolicy ,
                wrx.FRAMEWRX_CARRIER DefaultCarrier ,
                mpd.PROD_CD Product ,
                attp.DR PrimaryExcess ,
                attp.SUBPRODUCTIONSEGMENTDESC ProductionSegment ,
                mpd.ASSRD_LEGAL_NM NamedInsured ,
                mpd.ASSRD_ADDR AssuredAddress ,
                mpd.ASSRD_ADDR_1 AssuredAddressLine1 ,
                CAST(REPLACE(ISNULL(mpd.ASSRD_ADDR_2, ''), 'Uncoded', '') AS VARCHAR(50)) AssuredAddressLine2 ,
                CAST(REPLACE(ISNULL(mpd.ASSRD_ADDR_3, ''), 'Uncoded', '') AS VARCHAR(50)) AssuredAddressCity ,
                mpd.ASSRD_ADDR_4 AssuredAddressLine4 ,
                mpd.ASSRD_ADDR_5 AssuredAddressLine5 ,
                mpd.ASSRD_POSTAL_CD AssuredZip ,
                polstate.[State Code] AssuredAddressState ,
                mpd.ASSRD_CTRY AssuredCountry ,
                CAST(REPLACE(mpd.ASSRD_PHONE_NBR, 'Uncoded', '') AS VARCHAR(30)) AssuredPhone ,
                CAST(REPLACE(ISNULL(naics.US_Industry, ''), 'Uncoded', '') AS VARCHAR(500)) AS AssuredIndustry ,
                ISNULL(wrx.FRAMEWRX_PRIMARY_STATE, polstate.[State Code]) PrimaryState ,
                CAST(0 AS DECIMAL(18,0)) AS PremiumUSD,
                ISNULL(wrx.FRAMEWRX_SERVICE_FEE, 0) ServiceFee ,
                ISNULL(wrx.FRAMEWRX_BROKER_REF_FEE, 0) BrokerReferralFee ,
                mpd.INCEPT__1 PrimaryPolicyEffectiveDate ,
                mpd.EXP__1 PrimaryPolicyExpiryDate ,
                ISNULL(wrx.FRAMEWRX_EFFECTIVE_DT, '') FrameWRXEffectiveDate ,
                ISNULL(wrx.FRAMEWRX_EXPIRATION_DT, '') FrameWRXExpiryDate ,
                ISNULL(wrx.FRAMEWRX_BIND_OPTION, '') TypeOfService ,
                CAST('' AS VARCHAR(50)) TypeOfAccount ,
                mpd.BRKR_CD BrokerCode ,
                mpd.BRKR_NAME BrokerName ,
                mpd.PLCY_STAT_NAME PolicyStatus ,
                'NONPRIVACY' DataSource,
				mpd.RENEW_BUS_NAME TypeOfBusiness,
				NULL AS FrameWRXOverride,
				mpd.BOUND_DT BoundDate,
                mpd.UW_NAME UnderwriterName
        INTO    SRC_SF_WRX.dbo.FrameWRX_Policies
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_FRAMEWRX wrx ON wrx.PLCY_NBR = mpd.PLCY_NBR
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_STATE polstate ON polstate.[State Name] = mpd.ASSRD_ST
                LEFT OUTER JOIN EDW_PREPROD.dbo.NAIC_2007 naics ON naics.NAIC_Code = mpd.ASSRD_NAIC
                LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_BRKR_CONT_EDW bco ON bco.BE_ID = mpd.BRKR_CONT
                                                              AND bco.END_DATE = '12/31/9999'
        WHERE   mpd.policy_source = 'DRAGON'
                AND attp.DR = 'Primary'
                AND attp.SUBPRODUCTIONSEGMENTDESC in ( 'Tech E&O' , 'Miscellaneous E&O' )
                AND mpd.PLCY_STAT_NAME <> 'Cancelled'
				AND polstate.[State Code] <> 'PRIC3'
                AND ( ( wrx.FRAMEWRX_SERVICES IS NOT NULL )
                      OR ( wrx.framewrx_bound_date IS NOT NULL )
                    )

-----
        UNION
----
        SELECT  CAST(REPLACE(mpd.ASSRD_CD, 'DRA', '') AS VARCHAR(50)) AccountNumber ,
                mpd.PLCY_NBR PolicyNumber ,
                LEFT(mpd.PLCY_NBR, CHARINDEX('/', mpd.PLCY_NBR, 1) - 1) DragonPolicy ,
                mpd.INSRD_LEGAL_NM DefaultCarrier ,
                mpd.PROD_CD Product ,
                attp.DR PrimaryExcess ,
                attp.SUBPRODUCTIONSEGMENTDESC ProductionSegment ,
                mpd.ASSRD_LEGAL_NM NamedInsured ,
                mpd.ASSRD_ADDR AssuredAddress ,
                mpd.ASSRD_ADDR_1 AssuredAddressLine1 ,
                CAST(REPLACE(ISNULL(mpd.ASSRD_ADDR_2, ''), 'Uncoded', '') AS VARCHAR(50)) AssuredAddressLine2 ,
                CAST(REPLACE(ISNULL(mpd.ASSRD_ADDR_3, ''), 'Uncoded', '') AS VARCHAR(50)) AssuredAddressCity ,
                mpd.ASSRD_ADDR_4 AssuredAddressLine4 ,
                mpd.ASSRD_ADDR_5 AssuredAddressLine5 ,
                mpd.ASSRD_POSTAL_CD AssuredZip ,
                polstate.[State Code] AssuredAddressState ,
                mpd.ASSRD_CTRY AssuredCountry ,
                CAST(REPLACE(mpd.ASSRD_PHONE_NBR, 'Uncoded', '') AS VARCHAR(30)) AssuredPhone ,
                CAST(REPLACE(ISNULL(naics.US_Industry, ''), 'Uncoded', '') AS VARCHAR(500)) AS AssuredIndustry ,
                polstate.[State Code] PrimaryState ,
                CAST(0 AS DECIMAL(18,0)) AS PremiumUSD,
                ISNULL(CONVERT(DECIMAL(18, 2), wrx.FRAMEWRX_FEE), 0) ServiceFee ,
                0 BrokerReferralFee ,
                mpd.INCEPT__1 PrimaryPolicyEffectiveDate ,
                mpd.EXP__1 PrimaryPolicyExpiryDate ,
                mpd.INCEPT__1 FrameWRXEffectiveDate ,
                mpd.EXP__1 FrameWRXExpiryDate ,
                ISNULL(wrx.RISK_MANAGEMENT_SERVICES, '') TypeOfService ,
                ISNULL(wrx.SRVS2_TYPE_OF_ACCOUNT, '') TypeOfAccount ,
                mpd.BRKR_CD BrokerCode ,
                mpd.BRKR_NAME BrokerName ,
                mpd.PLCY_STAT_NAME PolicyStatus ,
                'TECHEO' DataSource,
				mpd.RENEW_BUS_NAME TypeOfBusiness,
				wrx.FRAMEWRX_OVERRIDE AS FrameWRXOverride,
				mpd.BOUND_DT BoundDate,
                mpd.UW_NAME UnderwriterName
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_TECHEO wrx ON wrx.PLCY_NBR = mpd.PLCY_NBR
                                                              AND wrx.RISK_MANAGEMENT_SERVICES IS NOT NULL
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_STATE polstate ON polstate.[State Name] = mpd.ASSRD_ST
                LEFT OUTER JOIN EDW_PREPROD.dbo.NAIC_2007 naics ON naics.NAIC_Code = mpd.ASSRD_NAIC
                LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_BRKR_CONT_EDW bco ON bco.BE_ID = mpd.BRKR_CONT
                                                              AND bco.END_DATE = '12/31/9999'
        WHERE   mpd.policy_source = 'DRAGON'
                AND attp.DR = 'Primary'
                AND attp.SUBPRODUCTIONSEGMENTDESC in ( 'Tech E&O' , 'Miscellaneous E&O' )
                AND mpd.PLCY_STAT_NAME <> 'Cancelled'
				AND polstate.[State Code] <> 'PRIC3'
 
-----
        UNION
-- 
        SELECT  CAST(REPLACE(mpd.ASSRD_CD, 'DRA', '') AS VARCHAR(50)) AccountNumber ,
                mpd.PLCY_NBR PolicyNumber ,
                LEFT(mpd.PLCY_NBR, CHARINDEX('/', mpd.PLCY_NBR, 1) - 1) DragonPolicy ,
                mpd.INSRD_LEGAL_NM DefaultCarrier ,
                mpd.PROD_CD Product ,
                attp.DR PrimaryExcess ,
                attp.SUBPRODUCTIONSEGMENTDESC ProductionSegment ,
                mpd.ASSRD_LEGAL_NM NamedInsured ,
                mpd.ASSRD_ADDR AssuredAddress ,
                mpd.ASSRD_ADDR_1 AssuredAddressLine1 ,
                CAST(REPLACE(ISNULL(mpd.ASSRD_ADDR_2, ''), 'Uncoded', '') AS VARCHAR(50)) AssuredAddressLine2 ,
                CAST(REPLACE(ISNULL(mpd.ASSRD_ADDR_3, ''), 'Uncoded', '') AS VARCHAR(50)) AssuredAddressCity ,
                mpd.ASSRD_ADDR_4 AssuredAddressLine4 ,
                mpd.ASSRD_ADDR_5 AssuredAddressLine5 ,
                mpd.ASSRD_POSTAL_CD AssuredZip ,
                polstate.[State Code] AssuredAddressState ,
                mpd.ASSRD_CTRY AssuredCountry ,
                CAST(REPLACE(mpd.ASSRD_PHONE_NBR, 'Uncoded', '') AS VARCHAR(30)) AssuredPhone ,
                CAST(REPLACE(ISNULL(naics.US_Industry, ''), 'Uncoded', '') AS VARCHAR(500)) AS AssuredIndustry ,
                polstate.[State Code] PrimaryState ,
                CAST(0 AS DECIMAL(18,0)) AS PremiumUSD,
                ISNULL(CONVERT(DECIMAL(18, 2), wrx.FRAMEWRX_FEE), 0) ServiceFee ,
                0 BrokerReferralFee ,
                mpd.INCEPT__1 PrimaryPolicyEffectiveDate ,
                mpd.EXP__1 PrimaryPolicyExpiryDate ,
                mpd.INCEPT__1 FrameWRXEffectiveDate ,
                mpd.EXP__1 FrameWRXExpiryDate ,
                ISNULL(wrx.RISK_MANAGEMENT_SERVICES, '') TypeOfService ,
                ISNULL(wrx.AWCYBER_TYPE, '') TypeOfAccount ,
                mpd.BRKR_CD BrokerCode ,
                mpd.BRKR_NAME BrokerName ,
                mpd.PLCY_STAT_NAME PolicyStatus ,
                'AWCYBER' DataSource,
				mpd.RENEW_BUS_NAME TypeOfBusiness,
				wrx.FRAMEWRX_OVERRIDE AS FrameWRXOverride,
				mpd.BOUND_DT BoundDate,
                mpd.UW_NAME UnderwriterName
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_AWCYBER wrx ON wrx.PLCY_NBR = mpd.PLCY_NBR
                                                              AND wrx.RISK_MANAGEMENT_SERVICES IS NOT NULL
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_STATE polstate ON polstate.[State Name] = mpd.ASSRD_ST
                LEFT OUTER JOIN EDW_PREPROD.dbo.NAIC_2007 naics ON naics.NAIC_Code = mpd.ASSRD_NAIC
                LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_BRKR_CONT_EDW bco ON bco.BE_ID = mpd.BRKR_CONT
                                                              AND bco.END_DATE = '12/31/9999'
        WHERE   mpd.policy_source = 'DRAGON'
                AND attp.DR = 'Primary'
                AND attp.SUBPRODUCTIONSEGMENTDESC in ( 'Tech E&O' , 'Miscellaneous E&O' )
                AND mpd.PLCY_STAT_NAME <> 'Cancelled'
				AND polstate.[State Code] <> 'PRIC3'
 
    -- update the policy GWP
    UPDATE SRC_SF_WRX.dbo.FrameWRX_Policies
       SET PremiumUSD = gwp.PremiumUSD
    FROM SRC_SF_WRX.dbo.FrameWRX_Policies pol
    INNER JOIN
    -- 
    (SELECT fp.PolicyNumber, SUM(rs.PREMIUMUSD) AS PremiumUSD
        FROM SRC_SF_WRX.dbo.FrameWRX_Policies fp -- limit to required result set
	INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
	   ON fp.PolicyNumber = mpd.PLCY_NBR
        INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs 
           ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
     GROUP BY fp.PolicyNumber) gwp
    --
    ON pol.PolicyNumber = gwp.PolicyNumber  

        
        IF EXISTS ( SELECT  *
                    FROM    SRC_SF_WRX.dbo.sysobjects
                    WHERE   name = 'FrameWRX_getLatestPolicy' )
            DROP TABLE SRC_SF_WRX.dbo.FrameWRX_getLatestPolicy;

		-- get the latest policy based upon effective date 
        SELECT  DragonPolicy dPol ,
                MAX(PrimaryPolicyEffectiveDate) MaxInception
        INTO    SRC_SF_WRX.dbo.FrameWRX_getLatestPolicy
        FROM    SRC_SF_WRX.dbo.FrameWRX_Policies
        GROUP BY DragonPolicy;

        TRUNCATE TABLE SRC_SF_WRX.dbo.Account_Load;
        
		-- remove AW Application Received
		-- remove Subjectivity
        INSERT  INTO SRC_SF_WRX.dbo.Account_Load
                ( Id ,
                  Error ,
                  --AW_Application_Received__c ,
                  BillingCity ,
                  BillingCountry ,
                  BillingGeocodeAccuracy ,
                  BillingLatitude ,
                  BillingLongitude ,
                  BillingPostalCode ,
                  BillingState ,
                  BillingStreet ,
                  Default_Carrier__c ,
                  Description ,
                  Dragon_Account_Number__c ,
                  Dragon_Policy__c ,
                  --EDW_Policy_Number__c ,
                  Industry ,
                  Name ,
                  Named_Insured__c ,
                  NumberOfEmployees ,
                  OwnerId ,
                  ParentId ,
                  Phone ,
                  Primary_Excess__c ,
                  Primary_Policy_Effective_Date__c ,
                  Primary_Policy_Expiration_Date__c ,
                  Primary_Policy_Premium__c ,
                  Primary_State__c ,
                  Product__c ,
                  Production_Segment__c ,
                  RecordTypeId ,
                  ShippingCity ,
                  ShippingCountry ,
                  ShippingGeocodeAccuracy ,
                  ShippingLatitude ,
                  ShippingLongitude ,
                  ShippingPostalCode ,
                  ShippingState ,
                  ShippingStreet ,
                  --Subjectivity__c ,
                  Type ,
                  Type_of_Account__c ,
                  Type_of_Business__c ,
                  Type_of_Service__c ,
                  Website ,
				  FrameWRX_Override__c ,
				  Dragon_Bound_Date__c ,
                  Underwriter__c
                )
                SELECT  Id = NULL ,
                        Error = NULL ,
                        --AW_Application_Received__c = NULL ,
                        AssuredCity = LEFT(AssuredAddressCity, 40) ,
                        AssuredCountry = AssuredCountry ,
                        AssuredGeocodeAccuracy = NULL ,
                        AssuredLatitude = NULL ,
                        AssuredLongitude = NULL ,
                        AssuredPostalCode = LEFT(AssuredZip, 20) ,
                        AssuredState = AssuredAddressState ,
                        AssuredStreet = LEFT(CASE WHEN AssuredAddressLine2 = ''
                                                  THEN AssuredAddressLine1
                                                  ELSE AssuredAddressLine1
                                                       + ', '
                                                       + AssuredAddressLine2
                                             END, 255) ,
                        Default_Carrier__c = LEFT(DefaultCarrier, 100) ,
                        Description = NamedInsured ,
                        Dragon_Account_Number__c = LEFT(AccountNumber, 100) ,
                        Dragon_Policy__c = DragonPolicy ,
                        --EDW_Policy_Number__c = PolicyNumber ,
                        Industry = LEFT(AssuredIndustry, 40) ,
                        Name = NamedInsured ,
                        Named_Insured__c = NamedInsured ,
                        NumberOfEmployees = NULL ,
                        OwnerId = @vs_OwnerID ,
                        ParentId = NULL ,
                        Phone = LEFT(AssuredPhone, 40) ,
                        Primary_Excess__c = PrimaryExcess ,
                        Primary_Policy_Effective_Date__c = PrimaryPolicyEffectiveDate ,
                        Primary_Policy_Expiration_Date__c = PrimaryPolicyExpiryDate ,
                        Primary_Policy_Premium__c = SUM(PremiumUSD) ,
                        Primary_State__c = LEFT(PrimaryState, 100) ,
                        Product__c = Product ,
                        Production_Segment__c = LEFT(ProductionSegment, 100) ,
                        RecordTypeId = '01261000000iq7oAAA' ,
                        ShippingCity = LEFT(AssuredAddressCity, 40) ,
                        ShippingCountry = AssuredCountry ,
                        ShippingGeocodeAccuracy = NULL ,
                        ShippingLatitude = NULL ,
                        ShippingLongitude = NULL ,
                        ShippingPostalCode = LEFT(AssuredZip, 20) ,
                        ShippingState = LEFT(AssuredAddressState, 80) ,
                        ShippingStreet = LEFT(CASE WHEN AssuredAddressLine2 = ''
                                                   THEN AssuredAddressLine1
                                                   ELSE AssuredAddressLine1
                                                        + ', '
                                                        + AssuredAddressLine2
                                              END, 255) ,
                        -- Subjectivity__c = NULL ,
                        Type = NULL ,
                        Type_of_Account__c = TypeOfAccount ,
                        Type_of_Business__c = Case WHEN TypeOfBusiness = 'New Business' THEN 'New' ELSE 'Renewal' end ,
                        Type_of_Service__c = TypeOfService ,
                        Website = NULL,
						FrameWRX_Override__c = FrameWRXOverride,
						Dragon_Bound_Date__c = BoundDate ,
                        Underwriter__c = UnderwriterName
		--INTO	SRC_SF_WRX.dbo.Account_Load_TEST
                FROM    SRC_SF_WRX.dbo.FrameWRX_Policies wrx
                        INNER JOIN SRC_SF_WRX.dbo.FrameWRX_getLatestPolicy gl ON gl.dPol = wrx.DragonPolicy
                                                              AND gl.MaxInception = wrx.PrimaryPolicyEffectiveDate
                GROUP BY AccountNumber ,
                        DragonPolicy ,
                        DefaultCarrier ,
                        Product ,
                        PrimaryExcess ,
                        ProductionSegment ,
                        NamedInsured ,
                        AssuredAddress ,
                        AssuredAddressLine1 ,
                        AssuredAddressLine2 ,
                        AssuredAddressCity ,
                        AssuredAddressLine4 ,
                        AssuredAddressLine5 ,
                        AssuredZip ,
                        AssuredAddressState ,
                        AssuredCountry ,
                        AssuredPhone ,
                        AssuredIndustry ,
                        PrimaryState ,
                        PrimaryPolicyEffectiveDate ,
                        PrimaryPolicyExpiryDate ,
                        FrameWRXEffectiveDate ,
                        FrameWRXExpiryDate ,
                        TypeOfService ,
                        TypeOfAccount ,
                        DataSource,
						TypeOfBusiness,
						FrameWRXOverride ,
						BoundDate ,
                        UnderwriterName;




-- Opportunity

		-- truncate table
        TRUNCATE TABLE SRC_SF_WRX.dbo.Opportunity_Load;

		-- Alter table to avoid truncation
       -- ALTER TABLE SRC_SF_WRX.dbo.Opportunity_Load
       -- ALTER COLUMN [AccountId] NCHAR(50)

		-- Insert data
        INSERT  INTO [dbo].[Opportunity_Load]
                ( [Id] ,
                  [Error] ,
                  [AccountId] ,
                  [Amount] ,
                  [Broker_Referal_Fee__c] ,
                  [Call_1__c] ,
                  [Call_2__c] ,
                  [Call_3__c] ,
                  [CampaignId] ,
                  [Client_Compass_Anomaly_Monitoring__c] ,
                  [Client_Compass_Anomaly_Monitoring_Date__c] ,
                  [Client_Completion_ePlace__c] ,
                  [Client_Completion_ePlace_date__c] ,
                  [Client_Completion_Onsite__c] ,
                  [Client_Completion_Onsite_Date__c] ,
                  [Client_Completion_RSM__c] ,
                  [Client_Completion_RSM_Date__c] ,
                  [Client_Completion_Table_Top__c] ,
                  [Client_Completion_Table_Top_Date__c] ,
                  [Client_Completion_Threat_Intelligence__c] ,
                  [Client_Dynetics_Self_Assessment__c] ,
                  [Client_Dynetics_Self_Assessment_Date__c] ,
                  [Client_Onboarding_RSM__c] ,
                  [Client_Threat_Intelligence_date__c] ,
                  [CloseDate] ,
                  [Description] ,
                  [EDW_Policy_Number__c] ,
                  [ePlace_Assignment__c] ,
                  [ForecastCategoryName] ,
                  [FrameWRX_Effective_Date__c] ,
                  [FrameWRX_Expiration_Date__c] ,
                  [FrameWRX_Year__c] ,
                  [Initial_Contact__c] ,
                  [LeadSource] ,
                  [Name] ,
                  [NextStep] ,
                  [Onboarding_Call_1__c] ,
                  [Onboarding_Call_1_Date__c] ,
                  [Onboarding_Call_2__c] ,
                  [Onboarding_Call_2_Date__c] ,
                  [Onboarding_Call_3__c] ,
                  [Onboarding_Call_3_Date__c] ,
                  [Onboarding_Call_4__c] ,
                  [Onboarding_Call_4_Date__c] ,
                  [Onboarding_Compass_Anomaly_Monitoring__c] ,
                  [Onboarding_Dynetics_Self_Assessment__c] ,
                  [Onboarding_ePlace__c] ,
                  [OnBoarding_Status__c] ,
                  [Onboarding_Threat_Intelligence__c] ,
                  [OwnerId] ,
                  [Pricebook2Id] ,
                  [Primary_Policy_Premium__c] ,
                  [Probability] ,
                  [RecordTypeId] ,
                  [Service_fee__c] ,
                  [StageName] ,
                  [SyncedQuoteId] ,
                  [Type]
                )
                SELECT  [Id] = NULL ,
                        [Error] = NULL ,
                        [AccountId] = 'Dragon_Policy__c:' + DragonPolicy , -- lookup
                        [Amount] = wrx.PremiumUSD ,
                        [Broker_Referal_Fee__c] = wrx.BrokerReferralFee ,
                        [Call_1__c] = NULL ,
                        [Call_2__c] = NULL ,
                        [Call_3__c] = NULL ,
                        [CampaignId] = NULL ,
                        [Client_Compass_Anomaly_Monitoring__c] = NULL ,
                        [Client_Compass_Anomaly_Monitoring_Date__c] = NULL ,
                        [Client_Completion_ePlace__c] = NULL ,
                        [Client_Completion_ePlace_date__c] = NULL ,
                        [Client_Completion_Onsite__c] = NULL ,
                        [Client_Completion_Onsite_Date__c] = NULL ,
                        [Client_Completion_RSM__c] = NULL ,
                        [Client_Completion_RSM_Date__c] = NULL ,
                        [Client_Completion_Table_Top__c] = NULL ,
                        [Client_Completion_Table_Top_Date__c] = NULL ,
                        [Client_Completion_Threat_Intelligence__c] = NULL ,
                        [Client_Dynetics_Self_Assessment__c] = NULL ,
                        [Client_Dynetics_Self_Assessment_Date__c] = NULL ,
                        [Client_Onboarding_RSM__c] = NULL ,
                        [Client_Threat_Intelligence_date__c] = NULL ,
                        [CloseDate] = PrimaryPolicyExpiryDate ,
                        [Description] = wrx.NamedInsured ,
                        [EDW_Policy_Number__c] = wrx.PolicyNumber ,
                        [ePlace_Assignment__c] = NULL ,
                        [ForecastCategoryName] = NULL ,
                        [FrameWRX_Effective_Date__c] = wrx.PrimaryPolicyEffectiveDate ,
                        [FrameWRX_Expiration_Date__c] = wrx.PrimaryPolicyExpiryDate ,
                        [FrameWRX_Year__c] = YEAR(PrimaryPolicyEffectiveDate) ,
                        [Initial_Contact__c] = NULL ,
                        [LeadSource] = NULL ,
                        [Name] = NamedInsured ,
                        [NextStep] = NULL ,
                        [Onboarding_Call_1__c] = NULL ,
                        [Onboarding_Call_1_Date__c] = NULL ,
                        [Onboarding_Call_2__c] = NULL ,
                        [Onboarding_Call_2_Date__c] = NULL ,
                        [Onboarding_Call_3__c] = NULL ,
                        [Onboarding_Call_3_Date__c] = NULL ,
                        [Onboarding_Call_4__c] = NULL ,
                        [Onboarding_Call_4_Date__c] = NULL ,
                        [Onboarding_Compass_Anomaly_Monitoring__c] = NULL ,
                        [Onboarding_Dynetics_Self_Assessment__c] = NULL ,
                        [Onboarding_ePlace__c] = NULL ,
                        [OnBoarding_Status__c] = NULL ,
                        [Onboarding_Threat_Intelligence__c] = NULL ,
                        [OwnerId] = @vs_OwnerID ,
                        [Pricebook2Id] = NULL ,
                        [Primary_Policy_Premium__c] = wrx.PremiumUSD ,
                        [Probability] = NULL ,
                        [RecordTypeId] = CASE WHEN wrx.DataSource in ('TECHEO','AWCYBER')
                                              THEN CASE WHEN TypeOfService = 'Baseline +'
                                                        THEN '01261000000key6AAA' -- baseline plus,
                                                        ELSE '01261000000SSKE' -- baseline END 
                                                   END
                                              WHEN wrx.DataSource = 'NONPRIVACY'
                                              THEN '01261000000key5AAA'
                                         END , -- TechE&O,
                        [Service_fee__c] = wrx.ServiceFee ,
                        [StageName] = 'Bound / Pre-Call' ,
                        [SyncedQuoteId] = NULL ,
                        [Type] = NULL
                FROM    SRC_SF_WRX.dbo.FrameWRX_Policies wrx;
                
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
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

        SET @vs_user_message = 'Error: Loading destination_table_name between '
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

