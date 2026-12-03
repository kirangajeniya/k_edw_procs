-- Database: EDW_Staging
-- Schema: Websure
-- Procedure: usp_load_policy


--EXEC [Websure].[usp_load_policy]
--SELECT * FROM edw_staging.Websure.policy

	/****************************************************************************************
	**		Name:	[Websure].[usp_load_policy]
	**		Desc:	prepares websure policy data for EDW2 build
	**		Tables:  
	**			[Websure].[policy]
	**
	**		Date:		Author:			Description:
	**		----------	------------	-----------------------------------------------------
	**		????		????		Initial version
	**		2021-02-03      Colin Daley     Adding this header and changing delete from table to truncate
        **              2024-02-01      Brent Dej       SD-270955 Include new Scheme 692 (GM Commericial UKC)
	**		2024-07-11	Colin Daley		SD-262904 adding Cancellation Reason
        **
	****************************************************************************************/

CREATE PROCEDURE [Websure].[usp_load_policy]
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

		/*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources WITH (NOLOCK)
        WHERE   source_name = 'Websure';
        
        /*delete table before load*/
		TRUNCATE TABLE EDW_Staging.Websure.Policy;


/*
SELECT DISTINCT POLICY_SUBPRODUCT FROM	EDW_PREPROD.dbo.LOOKUP_SUBPRODUCT ORDER BY POLICY_SUBPRODUCT

SELECT * FROM	EDW_PREPROD.dbo.LOOKUP_SUBPRODUCT WHERE POLICY_SUBPRODUCT = 'Professional Indemnity'

SELECT * FROM	EDW_PREPROD.dbo.LOOKUP_SUBPRODUCT WHERE POLICY_SUBPRODUCT LIKE '%liability%'


--CSI -> C4PI
--P1DIC -> GEN
--C21PEO -> C1PL
SELECT * FROM	EDW_PREPROD.dbo.LOOKUP_SUBPRODUCT
WHERE LOB_CD IN ('GEN', 'C21PEO', 'CSI', 'GEN', 'P1DIC', 'TRSM')

SELECT * FROM	EDW_PREPROD.dbo.ATT_TRANSACTION_LOB WHERE TRANSACTION_LINE_OF_BUSIN IN ('C4PI', 'GEN', 'C1PL')
SELECT * FROM	EDW_PREPROD.dbo.ATT_PLCY_LOB WHERE PLCY_LOB_CD IN ('C4PI', 'GEN', 'C1PL')
SELECT * FROM	EDW_PREPROD.dbo.ATT_LOB WHERE LOB_CD IN ('C4PI', 'GEN', 'C1PL')

SELECT DISTINCT LineOfBusinessCode FROM websure.Policy

SELECT * FROM	DM_DataStandard.websure.PolicyLOB LOB

      */
        INSERT INTO [EDW_Staging].[Websure].[Policy]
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
                   ,[RenewalNotMatchExpiry]
                   ,[source_key]
                   ,[SIF_OIF]
                   ,[Quote_Flag]
                   ,[renewal_count])
        SELECT LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(wpolicy.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(wpolicy.PolicyCode AS VARCHAR(10)) AS PolicyCode
        , REPLACE(LTRIM(RTRIM(ISNULL(wpolicy.PolicyHolder, ''))), CHAR(9), '') AS PolicyName
        , PolicyEndorsementNumber AS PolicyEndorsementNumber
        , CAST(wpolicy.CoverFrom AS DATE) AS MasterEndorsementStartDate
        , CAST(wpolicy.CoverTo AS DATE) AS MasterEndorsementEndDate
        , CAST(wpolicy.CreationDate AS DATE) AS Kalido_TransactionDateTime
        , LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(wpolicy.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(wpolicy.PolicyCode AS  VARCHAR(10)) AS PolicyReferenceID      
        --, ISNULL(NULLIF(RenewalPolicyCode, 0), '') AS PolicyRenewalOf
        , CASE WHEN OriginalPolicyCode = wpolicy.PolicyCode THEN 'NewPolicy' ELSE LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(wpolicy.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(wpolicy.OriginalPolicyCode AS VARCHAR(10)) END AS PolicyRenewalOf
        , CAST(LastUpdatedDate AS DATE) AS LastUpdatedDate
        , ISNULL(wpolicy.ExtraNumeric7, 100) AS AWAC_Percent_Share 
        , ISNULL(CommissionPercent, 0.0) AS Commission_Percent
        , wpolicy.ExpiryReason AS ReasonCode  
        , cast(CancellationsTerms as Varchar) AS CancellationTermsCode  -- Websure value, decode into EDW value?
        , wpolicy.SchemeCode AS ProductCode  -- what will this be? A websure value? For FGEN it is a FGEN value.
        , CAST(ISNULL(PolicyTerm, -9999) AS VARCHAR) AS PolicyTermCode
        , ISNULL(ExtraInfo13, '-9999') AS PolicyFormCode

		--, 'LONDON' AS BranchCode  -- hard coded, correct? ATT_BRANCH.BRANCH_CD  -- old
    , CASE 
	    WHEN wpolicy.DepartmentCode IN ('MAN') THEN 'MANCHESTER'
	    WHEN wpolicy.DepartmentCode IN ('DUB') THEN 'DUBLIN'
	    ELSE 'LONDON'
	  END AS HNDL_BRANCH_CD  -- proposed
  
        --WIP:
        --Ideally this is Coverage Trigger field with possible value as Claims made, Risk Attaching, etc...
		--Not yet available in Websure
        , CASE wpolicy.InsuranceType
		    WHEN 'CAR' THEN 'LOD'  -- Contractors All risks
		    WHEN 'CC' THEN 'LOD'   -- Commercial Combined
			WHEN 'CLP' THEN 'LOD'  -- Combined Liability
			WHEN 'PO' THEN 'LOD'   -- Property Owners
		    ELSE 'LOD'
		  END AS PolicyCoverageTypeCode  -- decode this from Websure

        , '1' AS InwardOutwardCode -- inward = gross, outward = ceded
        , 'CCD' AS PolicyTypeCode  -- is this correct?  To be decoded from lob map based on websure section? Hardcode.
        , CASE NewOrRenewal WHEN 'N' THEN 1 WHEN 'R' THEN 2 ELSE -9999 END AS NewRenewalCode
        , 'A' AS InstallmentFrequencyCode
        , ISNULL(wpolicy.PolicyStatus, 'Uncoded') AS PolicyStatusCode  -- take raw Websure value, map to EDW value
        --, CASE ISNULL(dps.CodeValue, '-9999') WHEN 'CL' THEN 1 ELSE 2 END AS PolicyRecordTypeCode -- onrisk = policy (1), otherwise quote(2). Derive from PolicyStatus
        , 1 AS PolicyRecordTypeCode  -- hardcoded in fgen
        
        , ISNULL(dc.CodeValue, 'UK') AS CountryOfOriginCode
        --, 'UK' AS CountryOfOriginCode  -- hardcode?
        , '1' AS NoOfInstallmentsCode
        --, uw.UW_CD AS Employee_UnderwriterCode  -- Websure or Shane to provide, assume Kenny Thorpe
        , CAST(ISNULL(users.UserName, '-9999') AS VARCHAR(10)) AS Employee_UnderwriterCode
        , CAST(ISNULL(wpolicy.HandlerCode, '-9999') AS VARCHAR(10)) AS Employee_UACode -- HandlerCode
        , '-9999' AS BrokerContact_BrokerCode  -- See STG_CBE_BrokerContact INSERT at top
        , '-9999' AS BrokerContact_OrigBrokerCode
        , REPLACE((CASE WHEN wpolicy.AgentCode IS NULL THEN '-9999'
          WHEN wpolicy.AgentCode = '' THEN '-9999'
          WHEN LEN(wpolicy.AgentCode) > 7 THEN LEFT(wpolicy.AgentCode, 10)
          ELSE 'WEB' + wpolicy.AgentCode END), '*', '') AS Company_BrokerCode
        , 'AWAE' AS Company_InsuredCode  -- confirm
        , REPLACE((CASE WHEN wpolicy.ClientCode IS NULL THEN '-9999'
          WHEN wpolicy.ClientCode = '' THEN '-9999'
          WHEN LEN(wpolicy.ClientCode) > 7 THEN LEFT(wpolicy.AgentCode, 10)
          ELSE 'WEB' + wpolicy.ClientCode END), '*', '') AS Company_AssuredCode
        , '-9999' AS Company_ReAssuredCode
        , '-9999' AS Company_RSCBrokerCode
        , '-9999' AS Company_OriginatingBrokerCode
        , '-9999' AS CompanyCaptiveCode

        --This field IS NOT USED at this level (level 1 - policy), it is hardcoded to 0 in aw_stg.cognos.usp_stage_map_policy_websure_policy
        -- (which loads websure data into aw_stg.cognos.map_policy, which is in turn used to load MPD).
        --It is used at level 3 (section detail).
		    , '-9999'  AS LOBCode 
        , CAST(wpolicy.CoverFrom AS DATE) AS PolicyInceptionDate
        , CAST(wpolicy.CoverTo AS DATE) AS PolicyExpiryDate
        , CAST(wpolicy.CoverFrom AS DATE) AS PolicyWrittenDate
        , CASE WHEN DATEPART(yyyy, wpolicy.CoverFrom) = 2017 THEN 2018 ELSE DATEPART(yyyy, wpolicy.CoverFrom) END AS UnderwritingYear
        , '1' AS PolicyInternalStatusCode
        , CASE NewOrRenewal WHEN 'N' THEN 'N' WHEN 'R' THEN 'Y' ELSE '-9999' END AS PLCY_RENEW_BUS_CD  -- Derive from NewOrRenewal - renewal = y, otherwise N
        , 'D' AS PLCY_ASSMD_DIRECT_CD  -- all direct
        , NULL AS DEPT_CD  -- hardcoded. derive from lob map. All NULL in fgen...
        , '-9999' AS SKELETON_CD
        , '-9999' AS AUTH_CD
        , CAST(CreationDate AS DATE) AS DateRecieved
        , CAST(CertDate AS DATE) AS BoundDate
        , CAST(QuoteDate AS DATE) AS DateQuoted
        , '01/01/1900' AS PendingLitDate -- hardcoded
        
        --This field needs to match an entry in EDW_PREPROD.cognos.att_plcy_lob
        --This field is used (as PLCY_LOB) in aw_stg.cognos.usp_stage_map_policy_websure_policy (which loads websure data into aw_stg.cognos.map_policy, used to load MPD).
        --CDPKG should only be used at the policy level
        , 'CDPKG' AS LineOfBusinessCode
        
		    , '-9999' AS PUCCode
        , NULL AS SectionCode -- websure policy lob - SectionCode? All NULL in fgen...
        , NULL AS FET_Percent
        , NULL AS Other_Percent
        , NULL AS Tax_Percent
        , CommissionPercent	AS Comm_Percent
        , NULL AS RSC_Comm_Percent
        , NULL AS RI_Override_Percent
        , NULL AS IPT_Tax_Flat_Amount
        , '-9999' AS HQ_State
        , '-9999' AS HQ_Country
        , '-9999' AS HQ_Region
        , NULL AS LossAdjusterCode
        , 'Uncoded' AS AdmittedFlag
        , 0.85 AS ICP  -- hardcoded?
        , 'Uncoded' AS ICP_FLAG
        , 'International' AS USBusType
        , 'I' AS USBusTypeFlag
        , NULL AS CountType
        , NULL AS CountAmount
        , NULL AS ADRLevel
        , NULL AS PGM_RevenuePerPolicy
        , NULL AS PGM_PrimaryClass
        , NULL AS PGM_SecondaryClass
        , 'WEBSURE' AS PolicySource
        , 'Blended' AS PolicySubProduct  -- hardcoded
        , NULL AS [DRPrimaryExcess]
        , NULL AS [DRPublicFlag]
        , NULL AS [DRReinsuranceOnly]
        , NULL AS [DRSubDefenseIVO]
        , NULL AS [DRSource]
        , NULL AS [DRSubprogram]
        , NULL AS [DRTypeOfOrg]
        , NULL AS [DRTypeOfOrgID]
        , NULL AS [DRSideADIC]
        , NULL AS [DRASPN]
        , NULL AS [DRCoreCraft]
        , NULL AS [DRGoalGroup]
        , NULL AS [DRPlanGroup]
        , NULL AS [DRLineOfBusiness]
        , NULL AS [DRLeadGroup]
        , NULL AS [DRStatusComments]
        , NULL AS [DRSubmissionID]
        , NULL AS PGM_ProgramManager
        , NULL AS [AggregateDeductibleFlag]
        , NULL AS [AggregateAmount]
        , NULL AS [MaintenanceDeductible]
        , NULL AS [NumLawyers]
        , NULL AS [RenewalNotMatchExpiry] 
        , @source_key AS [source_key]
        , '-9999' AS [SIF_OIF]
        , 0 AS [Quote_Flag]
        , 0 AS [renewal_count]
        FROM aw_stg.websure.qryEDW_Policy wpolicy
        --get underwriter
        LEFT JOIN aw_stg.websure.qryEDW_Lookup lok
        ON wpolicy.ExtraInfo40 = lok.Code
        AND lok.ListID = 'UW'
        LEFT JOIN aw_stg.websure.qryEDW_Users users
        ON lok.Name = users.FullName
        --LEFT JOIN EDW_Staging.dbo.STG_CBE_UNDERWRITER uw
        --LEFT JOIN edw_preprod.dbo.ATT_UW uw
        --ON uw.BE_NAME = 'Kenny Thorpe'
        --AND @vdt_process_start_datetime BETWEEN uw.START_DATE AND uw.END_DATE
        --LEFT JOIN DM_DataStandard.websure.PolicyStatus dps ON wpolicy.PolicyStatus = dps.WebsureStatusCode
        LEFT JOIN DM_DataStandard.websure.Country dc ON ISNULL(wpolicy.CountryCode, 'GB') = dc.[Description]
		LEFT JOIN aw_stg.websure.tblPolicy tblpol ON wpolicy.PolicyCode = tblpol.PolicyCode
		WHERE 1 = 1
		AND wpolicy.SchemeCode IN (612, 672, 692) -- 2024-02-01 BDej  SD-270955 Include new Scheme 692 (GM Commericial UKC)
        --AND wpolicy.PolicyStatus = 'OnRisk'
		AND wpolicy.CoverFrom >= '2017-12-16' --  we only want to count 2018/01 values

		SELECT @vn_rows_processed = COUNT(*) FROM [EDW_Staging].websure.[Policy]

    IF EXISTS ( SELECT  *
		  FROM    tempdb.dbo.sysobjects
		  WHERE   id = OBJECT_ID('tempdb.dbo.#List') )
		  DROP TABLE #List;
    
    SELECT
		LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(cur.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(cur.PolicyCode AS VARCHAR(10)) AS PolicyCode,
		CASE WHEN expired.PolicyCode IS NULL THEN 'NewPolicy' ELSE LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(expired.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(expired.PolicyCode AS VARCHAR(10)) END AS ExpiredPolicyCode
    INTO #List
    FROM aw_stg.websure.qryEDW_Policy cur
    LEFT JOIN aw_stg.websure.qryEDW_Policy expired
    ON cur.PolicyCode = expired.RenewalPolicyCode
    WHERE cur.SchemeCode IN (612, 672, 692) AND cur.CoverFrom >= '2017-12-16' -- 2024-02-01 BDej  SD-270955 Include new Scheme 692 (GM Commericial UKC)
    --AND cur.PolicyStatus = 'OnRisk'
    --AND RenewalPolicyCode IS NOT NULL
    ORDER BY cur.PolicyCode DESC

    UPDATE pol
    SET PolicyRenewalOf = l.ExpiredPolicyCode
    FROM EDW_Staging.Websure.Policy pol
    JOIN #List l
    ON pol.PolicyCode = l.PolicyCode
		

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