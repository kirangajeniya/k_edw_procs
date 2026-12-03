-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_STG_CBE_POLICY_premium_HK


CREATE PROCEDURE dbo.usp_load_STG_CBE_POLICY_premium_HK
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

        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#current_endorsement') )
            DROP TABLE #current_endorsement;

        ( SELECT    LTRIM(RTRIM(policy)) AS policy ,
                    rencnt ,
                    MAX(endcnt) AS endcnt ,
                    SUM(prem_r) AS Prem_Risk ,
                    ABS(SUM(com1_r + com2_r + com3_r + com4_r)) AS Comm_Risk
          INTO      #current_endorsement
          FROM      AW_SRC.premium_hongkong.uwm120
		  WHERE		ISNULL(deleted_flag, 0) != 1
					and policy NOT IN (Select policy from AW_SRC.premium_hongkong.excluded_policies)
          GROUP BY  policy ,
                    rencnt
        );

		/*----Create dataset to list the facultative and treaty policies in uwm200 ----*/
        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#ri_policies') )
            DROP  TABLE #ri_policies;
                    
        SELECT  DISTINCT
                a.policy ,
                a.rencnt ,
                a.PolicyCodeType
        INTO    #ri_policies
        FROM    ( SELECT    ri.policy ,
                            ri.rencnt ,
                            CASE WHEN csftq IN ( 'C', 'D', 'F', '' )
                                 THEN 'FNP'
                                 ELSE 'TTY'
                            END AS PolicyCodeType ,
                            RANK() OVER ( PARTITION BY ri.policy, ri.rencnt ORDER BY ri.endcnt DESC ) AS is_current
                  FROM      AW_SRC.premium_hongkong.uwm200 ri
                            INNER JOIN AW_SRC.premium_hongkong.uwm100 p ON p.policy = ri.policy
                                                              AND p.rencnt = ri.rencnt
                                                              AND p.endcnt = ri.endcnt
                  WHERE     p.branch IN ('BR','SU')
							AND ISNULL(ri.deleted_flag, 0) != 1
							AND ISNULL(p.deleted_flag, 0) != 1
                ) AS a
        WHERE   a.is_current = 1;

		/*---- Set Source key ----*/

        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'PREMIUM HONG KONG';
        
        DELETE  EDW_Staging.dbo.STG_CBE_Policy_premium
        WHERE   source_key = @source_key; 

		/*--Delta load - Number of days to stage--*/
        DECLARE @days_tostage INT;
        SELECT  @days_tostage = control_value_int
        FROM    EDW_PREPROD.edw2.build_control
        WHERE   control_name = 'premium_days_to_stage';

        INSERT  INTO EDW_Staging..STG_CBE_Policy_premium
                ( PolicyCode ,
                  PolicyName ,
                  PolicyEndorsementNumber ,
                  MasterEndorsementStartDate ,
                  MasterEndorsementEndDate ,
                  Kalido_TransactionDateTime ,
                  PolicyReferenceID ,
                  PolicyRenewalOf ,
                  LastUpdatedDate ,
                  AWAC_Percent_Share ,
                  Commission_Percent ,
                  ReasonCode ,
                  CancellationTermsCode ,
                  ProductCode ,
                  PolicyTermCode ,
                  PolicyFormCode ,
                  BranchCode ,
                  PolicyCoverageTypeCode ,
                  InwardOutwardCode ,
                  PolicyTypeCode ,
                  NewRenewalCode ,
                  InstallmentFrequencyCode ,
                  PolicyStatusCode ,
                  PolicyRecordTypeCode ,
                  CountryOfOriginCode ,
                  NoOfInstallmentsCode ,
                  Employee_UnderwriterCode ,
                  Employee_UACode ,
                  BrokerContact_BrokerCode ,
                  BrokerContact_OrigBrokerCode ,
                  Company_BrokerCode ,
                  Company_InsuredCode ,
                  Company_ReAssuredCode ,
                  Company_AssuredCode ,
                  Company_RSCBrokerCode ,
                  Company_OriginatingBrokerCode ,
                  CompanyCaptiveCode ,
                  LOBCode ,
                  PolicyInceptionDate ,
                  PolicyExpiryDate ,
                  PolicyWrittenDate ,
                  UnderwritingYear ,
                  PolicyInternalStatusCode ,
                  PLCY_RENEW_BUS_CD ,
                  PLCY_ASSMD_DIRECT_CD ,
                  DEPT_CD ,
                  SKELETON_CD ,
                  AUTH_CD ,
                  DateRecieved ,
                  BoundDate ,
                  DateQuoted ,
                  PendingLitDate ,
                  LineOfBusinessCode ,
                  PUCCode ,
                  SectionCode ,
                  FET_Percent ,
                  Other_Percent ,
                  Tax_Percent ,
                  Comm_Percent ,
                  RSC_Comm_Percent ,
                  RI_Override_Percent ,
                  IPT_Tax_Flat_Amount ,
                  HQ_State ,
                  HQ_Country ,
                  HQ_Region ,
                  AdmittedFlag ,
                  ICP ,
                  ICP_FLAG ,
                  USBusType ,
                  USBusTypeFlag ,
                  PolicySource ,
                  PolicySubProduct ,
				  SIF_OIF ,
				  Quote_flag ,
                  source_key
                )
                SELECT  PolicyCode ,
                        PolicyName ,
                        PolicyEndorsementNumber ,
                        MasterEndorsementStartDate ,
                        MasterEndorsementEndDate ,
                        Kalido_TransactionDatetime ,
                        PolicyReferenceID ,
                        PolicyRenewalOf ,
                        LastUpdatedDate ,
                        AWAC_Percent_Share ,
                        Commission_Percent ,
                        ReasonCode ,
                        CancellationTermsCode ,
                        ProductCode ,
                        PolicyTermCode ,
                        PolicyFormCode ,
                        BranchCode ,
                        PolicyCoverageTypeCode ,
                        InwardOutwardCode ,
                        PolicyTypeCode ,
                        NewRenewalCode ,
                        InstallmentFrequencyCode ,
                        PolicyStatusCode ,
                        PolicyRecordTypeCode ,
                        CountryOfOriginCode ,
                        NoOfInstallmentsCode ,
                        Employee_UnderwriterCode ,
                        Employee_UACode ,
                        BrokerContact_BrokerCode ,
                        BrokerContact_OrigBrokerCode ,
                        Company_BrokerCode ,
                        Company_InsuredCode ,
                        Company_ReAssuredCode ,
                        Company_AssuredCode ,
                        Company_RSCBrokerCode ,
                        Company_OriginatingBrokerCode ,
                        CompanyCaptiveCode ,
                        LOBCode ,
                        PolicyInceptionDate ,
                        PolicyExpiryDate ,
                        PolicyWrittenDate ,
                        UnderwritingYear ,
                        PolicyInternalStatusCode ,
                        PLCY_RENEW_BUS_CD ,
                        PLCY_ASSMD_DIRECT_CD ,
                        DEPT_CD ,
                        SKELETON_CD ,
                        AUTH_CD ,
                        DateRecieved ,
                        BoundDate ,
                        DateQuoted ,
                        PendingLitDate ,
                        LineOfBusinessCode ,
                        PUCCode ,
                        SectionCode ,
                        FET_Percent ,
                        Other_Percent ,
                        Tax_Percent ,
                        Comm_Percent ,
                        RSC_Comm_Percent ,
                        RI_Override_Percent ,
                        IPT_Tax_Flat_Amount ,
                        HQ_State ,
                        HQ_Country ,
                        HQ_Region ,
                        AdmittedFlag ,
                        ICP ,
                        ICP_FLAG ,
                        USBusType ,
						USBusTypeFlag ,
                        PolicySource ,
                        PolicySubProduct ,
						SIF_OIF ,
						Quote_flag ,
                        @source_key
                FROM    ( SELECT    LTRIM(RTRIM(p.policy)) + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    CONCAT(p.poltyp, '_', p.name1) AS PolicyName ,
                                    p.endcnt AS PolicyEndorsementNumber ,
                                    CAST(ISNULL(p.enddat, p.trndat) AS DATE) AS MasterEndorsementStartDate ,
                                    CASE WHEN p.poltyp IN ( 'CCA', 'CCC',
                                                            'CCG', 'CCS' )
                                              AND ISNULL(p.expdat, '') = ''
                                         THEN DATEADD(MONTH, 12,
                                                      CAST(p.trndat AS DATE))
                                         ELSE CAST(p.expdat AS DATE)
                                    END AS MasterEndorsementEndDate ,
                                    p.trndat AS Kalido_TransactionDatetime ,
                                    CASE WHEN p.rencnt = 0 THEN p.policy
                                         ELSE p.policy + '_'
                                              + CAST(p.rencnt AS VARCHAR(3))
                                    END AS PolicyReferenceID ,
                                    p.prvpol AS PolicyRenewalOf ,
                                    p.trndat AS LastUpdatedDate ,
                                    CASE WHEN p.dir_ri = '1' THEN 100.00
                                         ELSE 100.00 - p.co_per
                                    END AS AWAC_Percent_Share ,
                                    CASE WHEN bus_c.Prem_risk = 0 THEN 0
                                         ELSE ( ( bus_c.Comm_Risk
                                                  / bus_c.Prem_risk ) * 100 )
                                    END AS [Commission_Percent] ,
                                    '-9999' AS ReasonCode ,
                                    '-9999' AS CancellationTermsCode ,
                                    map_lob.EDWSectionCode AS ProductCode ,
                                    CASE WHEN p.poltyp IN ( 'CCA', 'CCC',
                                                            'CCG', 'CCS' )
                                              AND p.comdat IS NULL
                                              AND p.expdat IS NULL THEN 12
                                         WHEN p.poltyp IN ( 'CCA', 'CCC',
                                                            'CCG', 'CCS' )
                                              AND p.comdat IS NOT NULL
                                              AND p.expdat IS NULL
                                         THEN DATEDIFF(MONTH,
                                                       CAST(p.comdat AS DATE),
                                                       CAST(p.trndat AS DATE))
                                         ELSE DATEDIFF(MONTH,
                                                       CAST(p.comdat AS DATE),
                                                       CAST(p.expdat AS DATE))
                                    END AS PolicyTermCode ,
                                    '-9999' AS PolicyFormCode ,
                                    CASE WHEN p.branch = 'BR' OR p.branch = 'SU' THEN 'HNGKAST'
                                         ELSE '-9999'
                                    END AS BranchCode ,
                                    '-9999' AS PolicyCoverageTypeCode ,
                                    '1' AS InwardOutwardCode ,
                                    map_lob.ProductGroupCode AS PolicyTypeCode ,
                                    CASE WHEN p.rencnt = 0 THEN 1
                                         WHEN p.rencnt > 0 THEN 2
                                         ELSE -9999
                                    END AS NewRenewalCode ,
                                    CASE WHEN p.poltyp IN ( 'CCA', 'CCC',
                                                            'CCG', 'CCS' )
                                         THEN '01'
                                         ELSE '02'
                                    END AS InstallmentFrequencyCode ,
                                    ISNULL(psta.PolicyStatusCode,'-9999') AS PolicyStatusCode ,
                                    1 AS PolicyRecordTypeCode ,
                                    corig.CountryCode AS CountryOfOriginCode ,
                                    p.instot AS NoOfInstallmentsCode ,
                                    ISNULL(u.login_id, '-9999') AS Employee_UnderwriterCode ,
                                    ISNULL(u.login_id, '-9999') AS Employee_UACode ,
                                    '-9999' AS BrokerContact_BrokerCode ,
                                    '-9999' AS BrokerContact_OrigBrokerCode ,
                                    ( 'PHK' + p.agent ) AS Company_BrokerCode ,
                                    'AWAS' AS Company_InsuredCode ,
                                    CASE WHEN p.dir_ri = '0'
                                         THEN ( 'PHK' + p.cedco )
                                         ELSE '-9999'
                                    END AS Company_ReAssuredCode ,
									CASE WHEN p.insref='' AND p.name1= '' THEN '-9999' ELSE	
                                    ( 'PHK' + ltrim(rtrim(p.insref)) + '_' + rtrim(ltrim(p.name1)) ) END  AS Company_AssuredCode ,
                                    '-9999' AS Company_RSCBrokerCode ,
                                    '-9999' AS Company_OriginatingBrokerCode ,
                                    '-9999' AS CompanyCaptiveCode ,
                                    '-9999' AS LOBCode ,
                                    p.comdat AS PolicyInceptionDate ,
                                    CAST(ISNULL(p.expdat, p.trndat) AS DATE) AS PolicyExpiryDate ,
                                    CAST(p.trndat AS DATE) AS PolicyWrittenDate ,
                                    p.undyr AS UnderwritingYear ,
                                    CASE WHEN p.rencnt = 0 THEN '1'
                                         WHEN p.rencnt > 0 THEN '2'
                                         ELSE '-9999'
                                    END AS PolicyInternalStatusCode ,
                                    CASE WHEN p.rencnt = 0 THEN 'N'
                                         WHEN p.rencnt > 0 THEN 'Y'
                                         ELSE '-9999'
                                    END AS PLCY_RENEW_BUS_CD ,
                                    CASE WHEN p.dir_ri = 0 THEN 'A'
                                         WHEN p.dir_ri = 1 THEN 'D'
                                         ELSE '-9999'
                                    END AS PLCY_ASSMD_DIRECT_CD ,
                                    p.dept AS DEPT_CD ,
                                    '-9999' AS SKELETON_CD ,
                                    '-9999' AS AUTH_CD ,
                                    CAST('1900-01-01' AS DATE) AS DateRecieved ,
                                    CAST('1900-01-01' AS DATE) AS BoundDate ,
                                    CAST('1900-01-01' AS DATE) AS DateQuoted ,
                                    CAST('1900-01-01' AS DATE) AS PendingLitDate ,
                                    map_lob.EDWSectionCode AS LineOfBusinessCode ,
                                    '-9999' AS PUCCode ,
                                    '-9999' AS SectionCode ,
                                    '-9999' AS FET_Percent ,
                                    '-9999' AS Other_Percent ,
                                    '-9999' AS Tax_Percent ,
                                    '-9999' AS Comm_Percent ,
                                    '-9999' AS RSC_Comm_Percent ,
                                    '-9999' AS RI_Override_Percent ,
                                    '-9999' AS IPT_Tax_Flat_Amount ,
                                    '-9999' AS HQ_State ,
                                    '-9999' AS HQ_Country ,
                                    '-9999' AS HQ_Region ,
                                    'Uncoded' AS AdmittedFlag ,
                                    0 AS ICP ,
                                    'Uncoded' AS ICP_FLAG ,
                                    'International' AS USBusType ,
                                    'I' AS USBusTypeFlag ,
                                    'PREMIUM' AS PolicySource ,
                                    ISNULL(map_lob.ProductDepartmentName,'-9999') AS PolicySubProduct ,
									'-9999' AS SIF_OIF ,
									CASE WHEN p.releas = 1 THEN 0 ELSE 1 END as Quote_flag ,
                                    RANK() OVER ( PARTITION BY p.policy,
                                                  p.rencnt ORDER BY p.endcnt DESC ) AS rnk
                          FROM      AW_SRC.premium_hongkong.uwm100 p
                                    LEFT JOIN #current_endorsement bus_c ON bus_c.policy = p.policy
                                                              AND bus_c.rencnt = p.rencnt
                                    LEFT JOIN DM_DataStandard.premium.PolicyStatusMap psta ON psta.PremiumPolicyStatusCode = p.polsta
                                    LEFT JOIN DM_DataStandard.premium.CountryMap corig ON corig.PremiumCountryCode = p.cntry
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON p.usrid = u.premium_user_id
									LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB map_lob ON map_lob.SectionCode = p.poltyp AND map_lob.source_key = @source_key
                          WHERE     1 = 1
                                    AND p.policy NOT IN (SELECT policy FROM AW_SRC.premium_hongkong.excluded_policies)
									AND ISNULL(p.deleted_flag, 0) != 1
									AND (p.releas = 1 OR (p.releas= 0 AND p.endcnt=0))
									AND --post acquisition--
									(dbo.IsNullOrBlank(p.comdat,p.trndat) >= '2015-04-01' OR 
									 p.trndat >= '2015-04-01' OR 
									 p.expdat >= '2015-04-01' OR 
									 EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.clm100 c 
									 WHERE c.entdat >= '2015-04-01' AND p.policy = c.policy AND c.rencnt = p.rencnt))
									 AND (p.trndat >= DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat >= DATEADD(day,-@days_tostage, GETDATE()))
                        ) AS a
                WHERE   rnk = 1
				
				UNION ALL

				/*--Facultative RI policy Code--*/
				
				SELECT  PolicyCode ,
                        PolicyName ,
                        PolicyEndorsementNumber ,
                        MasterEndorsementStartDate ,
                        MasterEndorsementEndDate ,
                        Kalido_TransactionDatetime ,
                        PolicyReferenceID ,
                        PolicyRenewalOf ,
                        LastUpdatedDate ,
                        AWAC_Percent_Share ,
                        Commission_Percent ,
                        ReasonCode ,
                        CancellationTermsCode ,
                        ProductCode ,
                        PolicyTermCode ,
                        PolicyFormCode ,
                        BranchCode ,
                        PolicyCoverageTypeCode ,
                        InwardOutwardCode ,
                        PolicyTypeCode ,
                        NewRenewalCode ,
                        InstallmentFrequencyCode ,
                        PolicyStatusCode ,
                        PolicyRecordTypeCode ,
                        CountryOfOriginCode ,
                        NoOfInstallmentsCode ,
                        Employee_UnderwriterCode ,
                        Employee_UACode ,
                        BrokerContact_BrokerCode ,
                        BrokerContact_OrigBrokerCode ,
                        Company_BrokerCode ,
                        Company_InsuredCode ,
                        Company_ReAssuredCode ,
                        Company_AssuredCode ,
                        Company_RSCBrokerCode ,
                        Company_OriginatingBrokerCode ,
                        CompanyCaptiveCode ,
                        LOBCode ,
                        PolicyInceptionDate ,
                        PolicyExpiryDate ,
                        PolicyWrittenDate ,
                        UnderwritingYear ,
                        PolicyInternalStatusCode ,
                        PLCY_RENEW_BUS_CD ,
                        PLCY_ASSMD_DIRECT_CD ,
                        DEPT_CD ,
                        SKELETON_CD ,
                        AUTH_CD ,
                        DateRecieved ,
                        BoundDate ,
                        DateQuoted ,
                        PendingLitDate ,
                        LineOfBusinessCode ,
                        PUCCode ,
                        SectionCode ,
                        FET_Percent ,
                        Other_Percent ,
                        Tax_Percent ,
                        Comm_Percent ,
                        RSC_Comm_Percent ,
                        RI_Override_Percent ,
                        IPT_Tax_Flat_Amount ,
                        HQ_State ,
                        HQ_Country ,
                        HQ_Region ,
                        AdmittedFlag ,
                        ICP ,
                        ICP_FLAG ,
                        USBusType ,
						USBusTypeFlag ,
                        PolicySource ,
                        PolicySubProduct ,
						SIF_OIF ,
						Quote_flag ,
                        @source_key
                FROM    ( SELECT    'RI_' + LTRIM(RTRIM(p.policy)) + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    'RI_' + CONCAT(p.poltyp, '_', p.name1) AS PolicyName ,
                                    p.endcnt AS PolicyEndorsementNumber ,
                                    CAST(ISNULL(p.enddat, p.trndat) AS DATE) AS MasterEndorsementStartDate ,
                                    CASE WHEN p.poltyp IN ( 'CCA', 'CCC',
                                                            'CCG', 'CCS' )
                                              AND ISNULL(p.expdat, '') = ''
                                         THEN DATEADD(MONTH, 12,
                                                      CAST(p.trndat AS DATE))
                                         ELSE CAST(p.expdat AS DATE)
                                    END AS MasterEndorsementEndDate ,
                                    p.trndat AS Kalido_TransactionDatetime ,
                                    'RI_' + (CASE WHEN p.rencnt = 0 THEN p.policy
                                    ELSE p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) END) AS PolicyReferenceID ,
                                    p.prvpol AS PolicyRenewalOf ,
                                    p.trndat AS LastUpdatedDate ,
                                    CASE WHEN p.dir_ri = '1' THEN 100.00
                                         ELSE 100.00 - p.co_per
                                    END AS AWAC_Percent_Share ,
                                    CASE WHEN bus_c.Prem_risk = 0 THEN 0
                                         ELSE ( ( bus_c.Comm_Risk
                                                  / bus_c.Prem_risk ) * 100 )
                                    END AS [Commission_Percent] ,
                                    '-9999' AS ReasonCode ,
                                    '-9999' AS CancellationTermsCode ,
                                    map_lob.EDWSectionCode AS ProductCode ,
                                    CASE WHEN p.poltyp IN ( 'CCA', 'CCC',
                                                            'CCG', 'CCS' )
                                              AND p.comdat IS NULL
                                              AND p.expdat IS NULL THEN 12
                                         WHEN p.poltyp IN ( 'CCA', 'CCC',
                                                            'CCG', 'CCS' )
                                              AND p.comdat IS NOT NULL
                                              AND p.expdat IS NULL
                                         THEN DATEDIFF(MONTH,
                                                       CAST(p.comdat AS DATE),
                                                       CAST(p.trndat AS DATE))
                                         ELSE DATEDIFF(MONTH,
                                                       CAST(p.comdat AS DATE),
                                                       CAST(p.expdat AS DATE))
                                    END AS PolicyTermCode ,
                                    '-9999' AS PolicyFormCode ,
                                    CASE WHEN p.branch = 'BR' OR p.branch = 'SU' THEN 'HNGKAST'
                                         ELSE '-9999'
                                    END AS BranchCode ,
                                    'OCC' AS PolicyCoverageTypeCode ,
                                    '2' AS InwardOutwardCode ,
                                    'FNP' AS PolicyTypeCode ,
                                    CASE WHEN p.rencnt = 0 THEN 1
                                         WHEN p.rencnt > 0 THEN 2
                                         ELSE -9999
                                    END AS NewRenewalCode ,
                                    CASE WHEN p.poltyp IN ( 'CCA', 'CCC',
                                                            'CCG', 'CCS' )
                                         THEN '01'
                                         ELSE '02'
                                    END AS InstallmentFrequencyCode ,
                                    ISNULL(psta.PolicyStatusCode,'-9999') AS PolicyStatusCode ,
                                    1 AS PolicyRecordTypeCode ,
                                    corig.CountryCode AS CountryOfOriginCode ,
                                    p.instot AS NoOfInstallmentsCode ,
                                    ISNULL(u.login_id, '-9999') AS Employee_UnderwriterCode ,
                                    ISNULL(u.login_id, '-9999') AS Employee_UACode ,
                                    '-9999' AS BrokerContact_BrokerCode ,
                                    '-9999' AS BrokerContact_OrigBrokerCode ,
                                    ( 'PHK' + p.agent ) AS Company_BrokerCode ,
                                    'AWAS' AS Company_InsuredCode ,
                                    CASE WHEN p.dir_ri = '0'
                                         THEN ( 'PHK' + p.cedco )
                                         ELSE '-9999'
                                    END AS Company_ReAssuredCode ,
                                    CASE WHEN p.insref='' AND p.name1= '' THEN '-9999' ELSE	
                                    ( 'PHK' + ltrim(rtrim(p.insref)) + '_' + rtrim(ltrim(p.name1)) ) END AS Company_AssuredCode ,
                                    '-9999' AS Company_RSCBrokerCode ,
                                    '-9999' AS Company_OriginatingBrokerCode ,
                                    '-9999' AS CompanyCaptiveCode ,
                                    '-9999' AS LOBCode ,
                                    p.comdat AS PolicyInceptionDate ,
                                    CAST(ISNULL(p.expdat, p.trndat) AS DATE) AS PolicyExpiryDate ,
                                    CAST(p.trndat AS DATE) AS PolicyWrittenDate ,
                                    p.undyr AS UnderwritingYear ,
                                    CASE WHEN p.rencnt = 0 THEN '1'
                                         WHEN p.rencnt > 0 THEN '2'
                                         ELSE '-9999'
                                    END AS PolicyInternalStatusCode ,
                                    CASE WHEN p.rencnt = 0 THEN 'N'
                                         WHEN p.rencnt > 0 THEN 'Y'
                                         ELSE '-9999'
                                    END AS PLCY_RENEW_BUS_CD ,
                                    CASE WHEN p.dir_ri = 0 THEN 'A'
                                         WHEN p.dir_ri = 1 THEN 'D'
                                         ELSE '-9999'
                                    END AS PLCY_ASSMD_DIRECT_CD ,
                                    p.dept AS DEPT_CD ,
                                    '-9999' AS SKELETON_CD ,
                                    '-9999' AS AUTH_CD ,
                                    CAST('1900-01-01' AS DATE) AS DateRecieved ,
                                    CAST('1900-01-01' AS DATE) AS BoundDate ,
                                    CAST('1900-01-01' AS DATE) AS DateQuoted ,
                                    CAST('1900-01-01' AS DATE) AS PendingLitDate ,
                                    map_lob.EDWSectionCode AS LineOfBusinessCode ,
                                    '-9999' AS PUCCode ,
                                    '-9999' AS SectionCode ,
                                    '-9999' AS FET_Percent ,
                                    '-9999' AS Other_Percent ,
                                    '-9999' AS Tax_Percent ,
                                    '-9999' AS Comm_Percent ,
                                    '-9999' AS RSC_Comm_Percent ,
                                    '-9999' AS RI_Override_Percent ,
                                    '-9999' AS IPT_Tax_Flat_Amount ,
                                    '-9999' AS HQ_State ,
                                    '-9999' AS HQ_Country ,
                                    '-9999' AS HQ_Region ,
                                    'Uncoded' AS AdmittedFlag ,
                                    0 AS ICP ,
                                    'Uncoded' AS ICP_FLAG ,
                                    'International' AS USBusType ,
                                    'I' AS USBusTypeFlag ,
                                    'PREMIUM' AS PolicySource ,
                                    ISNULL(map_lob.ProductDepartmentName,'-9999') AS PolicySubProduct ,
									'-9999' AS SIF_OIF ,
									CASE WHEN releas = 1 THEN 0 ELSE 1 END as Quote_flag ,
                                    RANK() OVER ( PARTITION BY p.policy,
                                                  p.rencnt ORDER BY p.endcnt DESC ) AS rnk
                          FROM      AW_SRC.premium_hongkong.uwm100 p
									INNER JOIN #ri_policies ri ON ri.policy = p.policy
																  AND ri.rencnt = p.rencnt
                                    LEFT JOIN #current_endorsement bus_c ON bus_c.policy = p.policy
																			AND bus_c.rencnt = p.rencnt
                                    LEFT JOIN DM_DataStandard.premium.PolicyStatusMap psta ON psta.PremiumPolicyStatusCode = p.polsta
                                    LEFT JOIN DM_DataStandard.premium.CountryMap corig ON corig.PremiumCountryCode = p.cntry
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON p.usrid = u.premium_user_id
									LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB map_lob ON map_lob.SectionCode = p.poltyp AND map_lob.source_key = @source_key
                          WHERE     1 = 1
									AND ri.PolicyCodeType = 'FNP'
                                    AND p.policy NOT IN (SELECT  policy FROM AW_SRC.premium_hongkong.excluded_policies )
									AND ISNULL(p.deleted_flag, 0) != 1
									AND (p.releas = 1 OR (p.releas= 0 AND p.endcnt=0))
									AND --post acquisition--
									(dbo.IsNullOrBlank(p.comdat,p.trndat) >= '2015-04-01' OR 
									 p.trndat >= '2015-04-01' OR 
									 p.expdat >= '2015-04-01' OR 
									 EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.clm100 c 
									 WHERE c.entdat >= '2015-04-01' AND p.policy = c.policy AND c.rencnt = p.rencnt))
									 AND (p.trndat >= DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat >= DATEADD(day,-@days_tostage, GETDATE()))
                        ) AS a
                WHERE   rnk = 1

				UNION ALL
				
				/*--Treaty RI policy Code--*/

				SELECT  PolicyCode ,
                        PolicyName ,
                        PolicyEndorsementNumber ,
                        MasterEndorsementStartDate ,
                        MasterEndorsementEndDate ,
                        Kalido_TransactionDatetime ,
                        PolicyReferenceID ,
                        PolicyRenewalOf ,
                        LastUpdatedDate ,
                        AWAC_Percent_Share ,
                        Commission_Percent ,
                        ReasonCode ,
                        CancellationTermsCode ,
                        ProductCode ,
                        PolicyTermCode ,
                        PolicyFormCode ,
                        BranchCode ,
                        PolicyCoverageTypeCode ,
                        InwardOutwardCode ,
                        PolicyTypeCode ,
                        NewRenewalCode ,
                        InstallmentFrequencyCode ,
                        PolicyStatusCode ,
                        PolicyRecordTypeCode ,
                        CountryOfOriginCode ,
                        NoOfInstallmentsCode ,
                        Employee_UnderwriterCode ,
                        Employee_UACode ,
                        BrokerContact_BrokerCode ,
                        BrokerContact_OrigBrokerCode ,
                        Company_BrokerCode ,
                        Company_InsuredCode ,
                        Company_ReAssuredCode ,
                        Company_AssuredCode ,
                        Company_RSCBrokerCode ,
                        Company_OriginatingBrokerCode ,
                        CompanyCaptiveCode ,
                        LOBCode ,
                        PolicyInceptionDate ,
                        PolicyExpiryDate ,
                        PolicyWrittenDate ,
                        UnderwritingYear ,
                        PolicyInternalStatusCode ,
                        PLCY_RENEW_BUS_CD ,
                        PLCY_ASSMD_DIRECT_CD ,
                        DEPT_CD ,
                        SKELETON_CD ,
                        AUTH_CD ,
                        DateRecieved ,
                        BoundDate ,
                        DateQuoted ,
                        PendingLitDate ,
                        LineOfBusinessCode ,
                        PUCCode ,
                        SectionCode ,
                        FET_Percent ,
                        Other_Percent ,
                        Tax_Percent ,
                        Comm_Percent ,
                        RSC_Comm_Percent ,
                        RI_Override_Percent ,
                        IPT_Tax_Flat_Amount ,
                        HQ_State ,
                        HQ_Country ,
                        HQ_Region ,
                        AdmittedFlag ,
                        ICP ,
                        ICP_FLAG ,
                        USBusType ,
						USBusTypeFlag ,
                        PolicySource ,
                        PolicySubProduct ,
						SIF_OIF ,
						Quote_flag ,
                        @source_key
                FROM    ( SELECT    'RI_TTY_' + LTRIM(RTRIM(p.policy)) + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    'RI_TTY_' + CONCAT(p.poltyp, '_', p.name1) AS PolicyName ,
                                    p.endcnt AS PolicyEndorsementNumber ,
                                    CAST(ISNULL(p.enddat, p.trndat) AS DATE) AS MasterEndorsementStartDate ,
                                    CASE WHEN p.poltyp IN ( 'CCA', 'CCC',
                                                            'CCG', 'CCS' )
                                              AND ISNULL(p.expdat, '') = ''
                                         THEN DATEADD(MONTH, 12,
                                                      CAST(p.trndat AS DATE))
                                         ELSE CAST(p.expdat AS DATE)
                                    END AS MasterEndorsementEndDate ,
                                    p.trndat AS Kalido_TransactionDatetime ,
                                    'RI_' + (CASE WHEN p.rencnt = 0 THEN p.policy
                                    ELSE p.policy + '_' + CAST(p.rencnt AS VARCHAR(3))
                                    END) AS PolicyReferenceID ,
                                    p.prvpol AS PolicyRenewalOf ,
                                    p.trndat AS LastUpdatedDate ,
                                    CASE WHEN p.dir_ri = '1' THEN 100.00
                                         ELSE 100.00 - p.co_per
                                    END AS AWAC_Percent_Share ,
                                    CASE WHEN bus_c.Prem_risk = 0 THEN 0
                                         ELSE ( ( bus_c.Comm_Risk
                                                  / bus_c.Prem_risk ) * 100 )
                                    END AS [Commission_Percent] ,
                                    '-9999' AS ReasonCode ,
                                    '-9999' AS CancellationTermsCode ,
                                    map_lob.EDWSectionCode AS ProductCode ,
                                    CASE WHEN p.poltyp IN ( 'CCA', 'CCC',
                                                            'CCG', 'CCS' )
                                              AND p.comdat IS NULL
                                              AND p.expdat IS NULL THEN 12
                                         WHEN p.poltyp IN ( 'CCA', 'CCC',
                                                            'CCG', 'CCS' )
                                              AND p.comdat IS NOT NULL
                                              AND p.expdat IS NULL
                                         THEN DATEDIFF(MONTH,
                                                       CAST(p.comdat AS DATE),
                                                       CAST(p.trndat AS DATE))
                                         ELSE DATEDIFF(MONTH,
                                                       CAST(p.comdat AS DATE),
                                                       CAST(p.expdat AS DATE))
                                    END AS PolicyTermCode ,
                                    '-9999' AS PolicyFormCode ,
                                    CASE WHEN p.branch = 'BR' OR p.branch = 'SU' THEN 'HNGKAST'
                                         ELSE '-9999'
                                    END AS BranchCode ,
                                    'QSH' AS PolicyCoverageTypeCode ,
                                    '2' AS InwardOutwardCode ,
                                    'TTY' AS PolicyTypeCode ,
                                    CASE WHEN p.rencnt = 0 THEN 1
                                         WHEN p.rencnt > 0 THEN 2
                                         ELSE -9999
                                    END AS NewRenewalCode ,
                                    CASE WHEN p.poltyp IN ( 'CCA', 'CCC',
                                                            'CCG', 'CCS' )
                                         THEN '01'
                                         ELSE '02'
                                    END AS InstallmentFrequencyCode ,
                                    ISNULL(psta.PolicyStatusCode,'-9999') AS PolicyStatusCode ,
                                    1 AS PolicyRecordTypeCode ,
                                    corig.CountryCode AS CountryOfOriginCode ,
                                    p.instot AS NoOfInstallmentsCode ,
                                    ISNULL(u.login_id, '-9999') AS Employee_UnderwriterCode ,
                                    ISNULL(u.login_id, '-9999') AS Employee_UACode ,
                                    '-9999' AS BrokerContact_BrokerCode ,
                                    '-9999' AS BrokerContact_OrigBrokerCode ,
                                    ( 'PHK' + p.agent ) AS Company_BrokerCode ,
                                    'AWAS' AS Company_InsuredCode ,
                                    CASE WHEN p.dir_ri = '0'
                                         THEN ( 'PHK' + p.cedco )
                                         ELSE '-9999'
                                    END AS Company_ReAssuredCode ,
                                    CASE WHEN p.insref='' AND p.name1= '' THEN '-9999' ELSE	
                                    ( 'PHK' + ltrim(rtrim(p.insref)) + '_' + rtrim(ltrim(p.name1)) ) END AS Company_AssuredCode ,
                                    '-9999' AS Company_RSCBrokerCode ,
                                    '-9999' AS Company_OriginatingBrokerCode ,
                                    '-9999' AS CompanyCaptiveCode ,
                                    '-9999' AS LOBCode ,
                                    p.comdat AS PolicyInceptionDate ,
                                    CAST(ISNULL(p.expdat, p.trndat) AS DATE) AS PolicyExpiryDate ,
                                    CAST(p.trndat AS DATE) AS PolicyWrittenDate ,
                                    p.undyr AS UnderwritingYear ,
                                    CASE WHEN p.rencnt = 0 THEN '1'
                                         WHEN p.rencnt > 0 THEN '2'
                                         ELSE '-9999'
                                    END AS PolicyInternalStatusCode ,
                                    CASE WHEN p.rencnt = 0 THEN 'N'
                                         WHEN p.rencnt > 0 THEN 'Y'
                                         ELSE '-9999'
                                    END AS PLCY_RENEW_BUS_CD ,
                                    CASE WHEN p.dir_ri = 0 THEN 'A'
                                         WHEN p.dir_ri = 1 THEN 'D'
                                         ELSE '-9999'
                                    END AS PLCY_ASSMD_DIRECT_CD ,
                                    p.dept AS DEPT_CD ,
                                    '-9999' AS SKELETON_CD ,
                                    '-9999' AS AUTH_CD ,
                                    CAST('1900-01-01' AS DATE) AS DateRecieved ,
                                    CAST('1900-01-01' AS DATE) AS BoundDate ,
                                    CAST('1900-01-01' AS DATE) AS DateQuoted ,
                                    CAST('1900-01-01' AS DATE) AS PendingLitDate ,
                                    map_lob.EDWSectionCode AS LineOfBusinessCode ,
                                    '-9999' AS PUCCode ,
                                    '-9999' AS SectionCode ,
                                    '-9999' AS FET_Percent ,
                                    '-9999' AS Other_Percent ,
                                    '-9999' AS Tax_Percent ,
                                    '-9999' AS Comm_Percent ,
                                    '-9999' AS RSC_Comm_Percent ,
                                    '-9999' AS RI_Override_Percent ,
                                    '-9999' AS IPT_Tax_Flat_Amount ,
                                    '-9999' AS HQ_State ,
                                    '-9999' AS HQ_Country ,
                                    '-9999' AS HQ_Region ,
                                    'Uncoded' AS AdmittedFlag ,
                                    0 AS ICP ,
                                    'Uncoded' AS ICP_FLAG ,
                                    'International' AS USBusType ,
                                    'I' AS USBusTypeFlag ,
                                    'PREMIUM' AS PolicySource ,
                                    ISNULL(map_lob.ProductDepartmentName,'-9999') AS PolicySubProduct ,
									'-9999' AS SIF_OIF ,
									CASE WHEN releas = 1 THEN 0 ELSE 1 END as Quote_flag ,
                                    RANK() OVER ( PARTITION BY p.policy,
                                                  p.rencnt ORDER BY p.endcnt DESC ) AS rnk
                          FROM      AW_SRC.premium_hongkong.uwm100 p
									INNER JOIN #ri_policies ri ON ri.policy = p.policy
																  AND ri.rencnt = p.rencnt
                                    LEFT JOIN #current_endorsement bus_c ON bus_c.policy = p.policy
																			AND bus_c.rencnt = p.rencnt
                                    LEFT JOIN DM_DataStandard.premium.PolicyStatusMap psta ON psta.PremiumPolicyStatusCode = p.polsta
                                    LEFT JOIN DM_DataStandard.premium.CountryMap corig ON corig.PremiumCountryCode = p.cntry
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON p.usrid = u.premium_user_id
									LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB map_lob ON map_lob.SectionCode = p.poltyp AND map_lob.source_key = @source_key
                          WHERE     1 = 1
									AND ri.PolicyCodeType = 'TTY'
                                    AND p.policy NOT IN (SELECT  policy FROM AW_SRC.premium_hongkong.excluded_policies )
									AND ISNULL(p.deleted_flag, 0) != 1
									AND (p.releas = 1 OR (p.releas= 0 AND p.endcnt=0))
									AND --post acquisition--
									(dbo.IsNullOrBlank(p.comdat,p.trndat) >= '2015-04-01' OR 
									 p.trndat >= '2015-04-01' OR 
									 p.expdat >= '2015-04-01' OR 
									 EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.clm100 c 
									 WHERE c.entdat >= '2015-04-01' AND p.policy = c.policy AND c.rencnt = p.rencnt))
									 AND (p.trndat >= DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat >= DATEADD(day,-@days_tostage, GETDATE()))
                        ) AS a
                WHERE   rnk = 1					
		
        SET @vn_rows_processed = ROWCOUNT_BIG();

        UPDATE STATISTICS EDW_Staging..STG_CBE_Policy_premium;	

/*INCEPTION DATE-CCA,CCC,CCG,CCS POLTYP*/

        UPDATE  A
        SET     PolicyInceptionDate = B.INCEPTIONDATE
        FROM    dbo.STG_CBE_Policy_premium A
                INNER JOIN ( SELECT LTRIM(RTRIM(policy)) + '_' + CAST(rencnt AS VARCHAR(3)) AS POLICYCODE ,
                                    MIN(CAST(trndat AS DATE)) AS INCEPTIONDATE
                             FROM   AW_SRC.premium_hongkong.uwm100
                             WHERE  ISNULL(comdat, '') = ''
                                    AND poltyp IN ( 'CCA', 'CCC', 'CCG', 'CCS' )
									AND ISNULL(deleted_flag, 0) != 1
                             GROUP BY LTRIM(RTRIM(policy)) + '_'
                                    + CAST(rencnt AS VARCHAR(3))
                           ) B ON A.PolicyCode = B.POLICYCODE
        WHERE   A.ProductCode IN ( 'CCA', 'CCC', 'CCG', 'CCS' )
                AND ISNULL(A.PolicyInceptionDate, '') = ''
				AND A.source_key = @source_key
				AND A.InwardOutwardCode = '1'

        UPDATE  A
        SET     PolicyInceptionDate = B.INCEPTIONDATE
        FROM    dbo.STG_CBE_Policy_premium A
                INNER JOIN ( SELECT LTRIM(RTRIM(policy)) + '_' + CAST(rencnt AS VARCHAR(3)) AS POLICYCODE ,
                                    MIN(CAST(trndat AS DATE)) AS INCEPTIONDATE
                             FROM   AW_SRC.premium_hongkong.uwm100
                             WHERE  ISNULL(comdat, '') = ''
                                    AND poltyp IN ( 'CCA', 'CCC', 'CCG', 'CCS' )
									AND ISNULL(deleted_flag, 0) != 1
                             GROUP BY LTRIM(RTRIM(policy)) + '_'
                                    + CAST(rencnt AS VARCHAR(3))
                           ) B ON (A.PolicyCode = 'RI_' + B.POLICYCODE) OR (A.PolicyCode = 'RI_TTY_' + B.POLICYCODE)
        WHERE   A.ProductCode IN ( 'CCA', 'CCC', 'CCG', 'CCS' )
                AND ISNULL(A.PolicyInceptionDate, '') = ''
				AND A.source_key = @source_key
				AND A.InwardOutwardCode = 2;


/*EXPIRY DATE-CCA,CCC,CCG,CCS POLTYP*/

        UPDATE  A
        SET     PolicyExpiryDate = B.EXPIRYDATE
        FROM    dbo.STG_CBE_Policy_premium A
                INNER JOIN ( SELECT LTRIM(RTRIM(policy)) + '_' + CAST(rencnt AS VARCHAR(3)) AS POLICYCODE ,
                                    DATEADD(MONTH, 12,
                                            CAST(MIN(trndat) AS DATE)) AS EXPIRYDATE
                             FROM   AW_SRC.premium_hongkong.uwm100
                             WHERE  ISNULL(expdat, '') = ''
                                    AND poltyp IN ( 'CCA', 'CCC', 'CCG', 'CCS' )
									AND ISNULL(deleted_flag, 0) != 1
                             GROUP BY LTRIM(RTRIM(policy)) + '_'
                                    + CAST(rencnt AS VARCHAR(3))
                           ) B ON A.PolicyCode = B.POLICYCODE
        WHERE   A.ProductCode IN ( 'CCA', 'CCC', 'CCG', 'CCS' )
                AND ISNULL(A.PolicyExpiryDate, '') = ''
				AND A.source_key = @source_key
				AND A.InwardOutwardCode = 1

        UPDATE  A
        SET     PolicyExpiryDate = B.EXPIRYDATE
        FROM    dbo.STG_CBE_Policy_premium A
                INNER JOIN ( SELECT LTRIM(RTRIM(policy)) + '_' + CAST(rencnt AS VARCHAR(3)) AS POLICYCODE ,
                                    DATEADD(MONTH, 12,
                                            CAST(MIN(trndat) AS DATE)) AS EXPIRYDATE
                             FROM   AW_SRC.premium_hongkong.uwm100
                             WHERE  ISNULL(expdat, '') = ''
                                    AND poltyp IN ( 'CCA', 'CCC', 'CCG', 'CCS' )
									AND ISNULL(deleted_flag, 0) != 1
                             GROUP BY LTRIM(RTRIM(policy)) + '_'
                                    + CAST(rencnt AS VARCHAR(3))
                           ) B ON (A.PolicyCode = 'RI_' + B.POLICYCODE) OR (A.PolicyCode = 'RI_TTY_' + B.POLICYCODE)
        WHERE   A.ProductCode IN ( 'CCA', 'CCC', 'CCG', 'CCS' )
                AND ISNULL(A.PolicyExpiryDate, '') = ''
				AND A.source_key = @source_key
				AND A.InwardOutwardCode = 2		


/*policytype code-direct and riinwards policies*/
        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#riin') )
            DROP TABLE #riin;

  --      SELECT  policycode ,
  --              class ,
  --              ProductGroupCode
  --      INTO    #riin
  --      FROM    ( SELECT	DISTINCT
  --                          policycode ,
  --                          class ,
  --                          ProductGroupCode
  --                FROM      ( SELECT    policy + '_'
  --                                      + CAST(rencnt AS VARCHAR(3)) AS policycode ,
  --                                      class ,
  --                                      map.ProductGroupCode ,
  --                                      RANK() OVER ( PARTITION BY policy,rencnt ORDER BY endcnt DESC ) AS current_endcnt
  --                            FROM      AW_SRC.premium_hongkong.uwm120 cls
  --                                      INNER JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB map ON map.SectionCode = cls.class AND map.source_key = @source_key
		--					  WHERE		ISNULL(cls.deleted_flag, 0) != 1
  --                          ) AS a
  --                WHERE     current_endcnt = 1
  --              ) x;

		--CREATE INDEX temp ON #riin (policycode);

        --UPDATE  stg
        --SET     stg.PolicyTypeCode = ISNULL(t.ProductGroupCode,'-9999')
        --FROM    dbo.STG_CBE_Policy_premium stg
        --        JOIN #riin t ON stg.PolicyCode = t.policycode
        --WHERE   stg.source_key = @source_key
        --        AND stg.InwardOutwardCode = 1
		
		/*ICP update*/

        UPDATE  p
        SET     ICP = CASE WHEN p.Company_InsuredCode IN ( 'AWLB' ) THEN 0.00 -- labuan
                           WHEN Company_InsuredCode IN ( 'AWAS', 'AWLL',
                                                         'AWAL' ) THEN 0.00 -- hk
                           WHEN Company_InsuredCode = 'AWSP'
                           THEN	-- singapore
                                CASE WHEN CAST(p.PolicyInceptionDate AS DATETIME) >= '2015-04-01'
                                     THEN 0.85
                                     ELSE 0.00
                                END
                      END
        FROM    EDW_Staging..STG_CBE_Policy_premium p
        WHERE   source_key = @source_key;	
		
		/*----End of code----*/
			
				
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
