-- Database: EDW_Staging
-- Schema: premium_lb
-- Procedure: usp_load_policy



CREATE PROCEDURE [premium_lb].[usp_load_policy]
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
        FROM    Insight.dbo.sources
        WHERE   source_name = 'PREMIUM LABUAN';
        
        DELETE  EDW_Staging.premium_lb.policy
        WHERE   source_key = @source_key; 
		
		/*--Create dataset to list the facultative and treaty policies in uwm200 --*/
        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#ri_policies') )
            DROP  TABLE #ri_policies;
                    
        SELECT  DISTINCT
                a.policy ,
                a.rencnt ,
                a.PolicyCodeType ,
                rico = CASE WHEN PolicyCodeType = 'FNP' THEN NULL
                            ELSE a.rico
                       END
        INTO    #ri_policies
        FROM    ( SELECT    ri.policy ,
                            ri.rencnt ,
                            CASE WHEN tty.treaty IS NULL
                                 THEN 'FNP'
                                 ELSE 'TTY'
                            END AS PolicyCodeType ,
                            ri.rico ,
                            RANK() OVER ( PARTITION BY ri.policy, ri.rencnt ORDER BY ri.endcnt DESC ) AS is_current
                  FROM      AW_SRC.premium_labuan.uwm200 ri
                            INNER JOIN AW_SRC.premium_labuan.uwm100 p ON p.policy = ri.policy
                                                              AND p.rencnt = ri.rencnt
                                                              AND p.endcnt = ri.endcnt
							LEFT JOIN AW_SRC.premium_labuan.xmm025 tty ON tty.treaty = ri.rico
                  WHERE     p.branch = 'LB'
                            AND ISNULL(ri.deleted_flag, 0) != 1
                            AND ISNULL(p.deleted_flag, 0) != 1
                ) AS a
        WHERE   a.is_current = 1
                AND rico IS NOT NULL;
		
        INSERT  INTO EDW_Staging.premium_lb.policy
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
                  Quote_Flag ,
                  MaintenancePeriod ,
                  TestingPeriod ,
                  source_key
                )
                SELECT  REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        PolicyName ,
                        PolicyEndorsementNumber ,
                        MasterEndorsementStartDate ,
                        MasterEndorsementEndDate ,
                        Kalido_TransactionDatetime ,
                        REPLACE(PolicyReferenceID, ' ', '') AS PolicyReferenceID ,
                        REPLACE(PolicyRenewalOf, ' ', '') AS PolicyRenewalOf ,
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
                        MaintenancePeriod ,
                        TestingPeriod ,
                        @source_key
                FROM    ( SELECT    p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    CONCAT(p.poltyp, '_', p.name1) AS PolicyName ,
                                    p.endcnt AS PolicyEndorsementNumber ,
                                    CAST(ISNULL(p.enddat, p.trndat) AS DATE) AS MasterEndorsementStartDate ,
                                    CASE WHEN p.poltyp = 'CSV'
                                         THEN DATEADD(MONTH, 3,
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
                                    CASE WHEN bus_c.Prem_Risk = 0 THEN 0
                                         ELSE ( ( bus_c.Comm_Risk
                                                  / bus_c.Prem_Risk ) * 100 )
                                    END AS [Commission_Percent] ,
                                    '-9999' AS ReasonCode ,
                                    '-9999' AS CancellationTermsCode ,
                                    ISNULL(map_lob.EDWSectionCode, '-9999') AS ProductCode ,
                                    DATEDIFF(MONTH, p.comdat, p.expdat) AS PolicyTermCode ,
                                    '-9999' AS PolicyFormCode ,
                                    CASE WHEN p.branch = 'LB' THEN 'LABUAN'
                                         ELSE '-9999'
                                    END AS BranchCode ,
                                    '-9999' AS PolicyCoverageTypeCode ,
                                    '1' AS InwardOutwardCode ,
                                    map_lob.ProductGroupCode AS PolicyTypeCode ,
                                    CASE WHEN p.rencnt = 0 THEN 1
                                         WHEN p.rencnt > 0 THEN 2
                                         ELSE -9999
                                    END AS NewRenewalCode ,
                                    CASE WHEN p.poltyp = 'CSV' THEN '01'
                                         ELSE '02'
                                    END AS InstallmentFrequencyCode ,
                                    psta.PolicyStatusCode AS PolicyStatusCode ,
                                    1 AS PolicyRecordTypeCode ,
                                    ISNULL(corig.CountryCode, '-9999') AS CountryOfOriginCode ,
                                    p.instot AS NoOfInstallmentsCode ,
                                    ISNULL(u.login_id, '-9999') AS Employee_UnderwriterCode ,
                                    ISNULL(u.login_id, '-9999') AS Employee_UACode ,
                                    '-9999' AS BrokerContact_BrokerCode ,
                                    '-9999' AS BrokerContact_OrigBrokerCode ,
                                    CASE WHEN ISNULL(p.agent, '') = ''
                                         THEN '-9999'
                                         ELSE ( 'PLB' + p.agent )
                                    END AS Company_BrokerCode ,
                                    'AWLB' AS Company_InsuredCode ,
                                    CASE WHEN p.dir_ri = '0'
                                         THEN ( 'PLB' + p.cedco )
                                         ELSE '-9999'
                                    END AS Company_ReAssuredCode ,
                                    CASE WHEN p.insref IS NULL
                                              OR p.insref = '' THEN '-9999'
                                         ELSE ( 'PLB' + LTRIM(RTRIM(p.insref))
                                                + '_' + RTRIM(LTRIM(p.name1)) )
                                    END AS Company_AssuredCode ,
                                    '-9999' AS Company_RSCBrokerCode ,
                                    '-9999' AS Company_OriginatingBrokerCode ,
                                    '-9999' AS CompanyCaptiveCode ,
                                    '-9999' AS LOBCode ,
                                    p.comdat AS PolicyInceptionDate ,
                                    CASE WHEN p.poltyp = 'CSV' THEN p.expdat
                                         ELSE CAST(ISNULL(p.expdat, p.trndat) AS DATE)
                                    END AS PolicyExpiryDate ,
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
                                    ISNULL(map_lob.EDWSectionCode,'-9999') AS LineOfBusinessCode ,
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
                                    ISNULL(map_lob.ProductDepartmentName,
                                           '-9999') AS PolicySubProduct ,
                                    CASE WHEN p.cntry = 'M' THEN 'SIF'
                                         ELSE 'OIF'
                                    END AS SIF_OIF ,
                                    CASE WHEN releas = 1 THEN 0
                                         ELSE 1
                                    END AS Quote_flag ,
                                    p.maint AS MaintenancePeriod ,
                                    p.test_p AS TestingPeriod ,
                                    RANK() OVER ( PARTITION BY p.policy,
                                                  p.rencnt ORDER BY p.endcnt DESC ) AS rnk
                          FROM      AW_SRC.premium_labuan.uwm100 p
                                    LEFT JOIN ( SELECT  policy ,
                                                        rencnt ,
                                                        SUM(prem_r) AS Prem_Risk ,
                                                        MAX(endcnt) AS endcnt ,
                                                        ABS(SUM(com1_r
                                                              + com2_r
                                                              + com3_r
                                                              + com4_r)) AS Comm_Risk
                                                FROM    AW_SRC.premium_labuan.uwm120
                                                WHERE   ISNULL(deleted_flag, 0) != 1
                                                GROUP BY policy ,
                                                        rencnt
                                              ) bus_c ON bus_c.policy = p.policy
                                                         AND bus_c.rencnt = p.rencnt
                                    LEFT JOIN AW_SRC.premium_labuan.xmm031 pc ON pc.poltyp = p.poltyp
                                    LEFT JOIN DM_DataStandard.premium.PolicyStatusMap psta ON psta.PremiumPolicyStatusCode = p.polsta
                                    LEFT JOIN DM_DataStandard.premium.CountryMap corig ON corig.PremiumCountryCode = p.cntry
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON p.usrid = u.premium_user_id
                                    LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB map_lob ON map_lob.SectionCode = p.poltyp
                                                              AND map_lob.source_key = @source_key
                          WHERE     1 = 1
                                    AND p.branch = 'LB'
                                    AND ISNULL(p.deleted_flag, 0) != 1
                                    AND ( p.releas = 1
                                          OR ( p.releas = 0
                                               AND p.endcnt = 0
                                             )
                                        )
                        ) AS a
                WHERE   rnk = 1
                UNION ALL
				
				/*--  RI Policy Code for Treaty Policies --*/
                SELECT	DISTINCT
                        REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        PolicyName ,
                        PolicyEndorsementNumber ,
                        MasterEndorsementStartDate ,
                        MasterEndorsementEndDate ,
                        Kalido_TransactionDatetime ,
                        REPLACE(PolicyReferenceID, ' ', '') AS PolicyReferenceID ,
                        REPLACE(PolicyRenewalOf, ' ', '') AS PolicyRenewalOf ,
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
                        MaintenancePeriod ,
                        TestingPeriod ,
                        @source_key
                FROM    ( SELECT    'PLB' + UPPER(CAST(c.rico AS VARCHAR(20))) AS PolicyCode ,
                                    tty.trdes AS PolicyName ,
                                    0 AS PolicyEndorsementNumber ,
                                    tty.comdat AS MasterEndorsementStartDate ,
                                    tty.terdat AS MasterEndorsementEndDate ,
                                    tty.comdat AS Kalido_TransactionDatetime ,
                                    c.rico AS PolicyReferenceID ,
                                    'NewPolicy' AS PolicyRenewalOf ,
                                    tty.comdat AS LastUpdatedDate ,
                                    '0.00' AS AWAC_Percent_Share ,
                                    '0.00' AS [Commission_Percent] ,
                                    '-9999' AS ReasonCode ,
                                    '-9999' AS CancellationTermsCode ,
                                    'RI' AS ProductCode ,
                                    DATEDIFF(MONTH, tty.comdat, tty.terdat) AS PolicyTermCode ,
                                    '-9999' AS PolicyFormCode ,
                                    CASE WHEN p.branch = 'LB' THEN 'LABUAN'
                                         ELSE '-9999'
                                    END AS BranchCode ,
                                    'QSH' AS PolicyCoverageTypeCode ,
                                    '2' AS InwardOutwardCode ,
                                    'TTY' AS PolicyTypeCode ,
                                    '-9999' AS NewRenewalCode ,
                                    '01' AS InstallmentFrequencyCode ,
                                    '-9999' AS PolicyStatusCode ,
                                    1 AS PolicyRecordTypeCode ,
                                    --corig.CountryCode AS CountryOfOriginCode ,
                                    CASE WHEN tty.locfor = 'L' THEN 'MALAY'
                                         ELSE 'WWUSA'
                                    END AS CountryOfOriginCode ,
                                    '-9999' AS NoOfInstallmentsCode ,
                                    '-9999' AS Employee_UnderwriterCode ,
                                    '-9999' AS Employee_UACode ,
                                    '-9999' AS BrokerContact_BrokerCode ,
                                    '-9999' AS BrokerContact_OrigBrokerCode ,
                                    '-9999' AS Company_BrokerCode ,
                                    'AWLB' AS Company_InsuredCode ,
                                    --( 'PLB' + tty.acno ) 
									'-9999' AS Company_ReAssuredCode ,
                                    -- CASE WHEN ISNULL(tty.acno, '') = ''
                                         -- THEN 'PA_ALL_01'
                                         -- ELSE ( 'PLB' + LTRIM(RTRIM(ac.acno))
                                                -- + '_' + RTRIM(LTRIM(ac.name)) )
                                    -- END 
									'AWLB' AS Company_AssuredCode ,
                                    '-9999' AS Company_RSCBrokerCode ,
                                    '-9999' AS Company_OriginatingBrokerCode ,
                                    '-9999' AS CompanyCaptiveCode ,
                                    '-9999' AS LOBCode ,
                                    tty.comdat AS PolicyInceptionDate ,
                                    tty.terdat AS PolicyExpiryDate ,
                                    tty.comdat AS PolicyWrittenDate ,
                                    tty.tryear AS UnderwritingYear ,
                                    '1' AS PolicyInternalStatusCode ,
                                    '-9999' AS PLCY_RENEW_BUS_CD ,
                                    CASE WHEN p.dir_ri = 0 THEN 'A'
                                         WHEN p.dir_ri = 1 THEN 'D'
                                         ELSE '-9999'
                                    END AS PLCY_ASSMD_DIRECT_CD ,
                                    tty.dept AS DEPT_CD ,
                                    '-9999' AS SKELETON_CD ,
                                    '-9999' AS AUTH_CD ,
                                    CAST('1900-01-01' AS DATE) AS DateRecieved ,
                                    CAST('1900-01-01' AS DATE) AS BoundDate ,
                                    CAST('1900-01-01' AS DATE) AS DateQuoted ,
                                    CAST('1900-01-01' AS DATE) AS PendingLitDate ,
                                    '-9999' AS LineOfBusinessCode ,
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
                                    'Treaty' AS PolicySubProduct ,
                                    CASE WHEN tty.locfor = 'L' THEN 'SIF'
                                         ELSE 'OIF'
                                    END AS SIF_OIF ,
                                    CASE WHEN releas = 1 THEN 0
                                         ELSE 1
                                    END AS Quote_flag ,
                                    0.00 AS MaintenancePeriod ,
                                    0 AS TestingPeriod ,
                                    RANK() OVER ( PARTITION BY p.policy,
                                                  p.rencnt ORDER BY p.endcnt DESC ) AS rnk
                          FROM      #ri_policies c
                                    INNER JOIN AW_SRC.premium_labuan.uwm100 p ON ( p.policy = c.policy
                                                              AND p.rencnt = c.rencnt
                                                              )
                                    INNER JOIN AW_SRC.premium_labuan.xmm025 tty ON c.rico = tty.treaty
                                    INNER JOIN AW_SRC.premium_labuan.xmm600 ac ON ac.acno = tty.acno
                          WHERE     1 = 1
                                    AND p.branch = 'LB'
                                    AND c.PolicyCodeType = 'TTY'
                                    AND ISNULL(p.deleted_flag, 0) != 1
                                    AND ( p.releas = 1
                                          OR ( p.releas = 0
                                               AND p.endcnt = 0
                                             )
                                        )
                        ) AS a
                WHERE   rnk = 1
                UNION ALL

				/*--  RI Policy Code for Facultative Policies --*/
                SELECT  DISTINCT
                        REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        PolicyName ,
                        PolicyEndorsementNumber ,
                        MasterEndorsementStartDate ,
                        MasterEndorsementEndDate ,
                        Kalido_TransactionDatetime ,
                        REPLACE(PolicyReferenceID, ' ', '') AS PolicyReferenceID ,
                        REPLACE(PolicyRenewalOf, ' ', '') AS PolicyRenewalOf ,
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
                        MaintenancePeriod ,
                        TestingPeriod ,
                        @source_key
                FROM    ( SELECT    'RI_' + p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    'RI_' + p.poltyp + '_' + p.name1 AS PolicyName ,
                                    p.endcnt AS PolicyEndorsementNumber ,
                                    CAST(ISNULL(p.enddat, p.trndat) AS DATE) AS MasterEndorsementStartDate ,
                                    CASE WHEN p.poltyp = 'CSV'
                                         THEN DATEADD(MONTH, 3,
                                                      CAST(p.trndat AS DATE))
                                         ELSE CAST(p.expdat AS DATE)
                                    END AS MasterEndorsementEndDate ,
                                    p.trndat AS Kalido_TransactionDatetime ,
                                    'RI_'
                                    + ( CASE WHEN p.rencnt = 0 THEN p.policy
                                             ELSE p.policy + '_'
                                                  + CAST(p.rencnt AS VARCHAR(3))
                                        END ) AS PolicyReferenceID ,
                                    p.prvpol AS PolicyRenewalOf ,
                                    p.trndat AS LastUpdatedDate ,
                                    CASE WHEN p.dir_ri = '1' THEN 100.00
                                         ELSE 100.00 - p.co_per
                                    END AS AWAC_Percent_Share ,
                                    CASE WHEN bus_c.Prem_Risk = 0 THEN 0
                                         ELSE ( ( bus_c.Comm_Risk
                                                  / bus_c.Prem_Risk ) * 100 )
                                    END AS [Commission_Percent] ,
                                    '-9999' AS ReasonCode ,
                                    '-9999' AS CancellationTermsCode ,
                                    ISNULL(map_lob.EDWSectionCode, '-9999') AS ProductCode ,
                                    DATEDIFF(MONTH, p.comdat, p.expdat) AS PolicyTermCode ,
                                    '-9999' AS PolicyFormCode ,
                                    CASE WHEN p.branch = 'LB' THEN 'LABUAN'
                                         ELSE '-9999'
                                    END AS BranchCode ,
                                    'OCC' AS PolicyCoverageTypeCode ,
                                    '2' AS InwardOutwardCode ,
                                    'FNP' AS PolicyTypeCode ,
                                    CASE WHEN p.rencnt = 0 THEN 1
                                         WHEN p.rencnt > 0 THEN 2
                                         ELSE -9999
                                    END AS NewRenewalCode ,
                                    CASE WHEN p.poltyp = 'CSV' THEN '01'
                                         ELSE '02'
                                    END AS InstallmentFrequencyCode ,
                                    psta.PolicyStatusCode AS PolicyStatusCode ,
                                    1 AS PolicyRecordTypeCode ,
                                    corig.CountryCode AS CountryOfOriginCode ,
                                    p.instot AS NoOfInstallmentsCode ,
                                    ISNULL(u.login_id, '-9999') AS Employee_UnderwriterCode ,
                                    ISNULL(u.login_id, '-9999') AS Employee_UACode ,
                                    '-9999' AS BrokerContact_BrokerCode ,
                                    '-9999' AS BrokerContact_OrigBrokerCode ,
                                    CASE WHEN p.agent IS NULL
                                              OR p.agent = '' THEN '-9999'
                                         ELSE ( 'PLB' + p.agent )
                                    END AS Company_BrokerCode ,
                                    'AWLB' AS Company_InsuredCode ,
                                    -- CASE WHEN p.dir_ri = '0'
                                         -- THEN ( 'PLB' + p.cedco )
                                         -- ELSE '-9999'
                                    -- END 
									'-9999' AS Company_ReAssuredCode ,
                                    'AWLB' AS Company_AssuredCode ,
                                    '-9999' AS Company_RSCBrokerCode ,
                                    '-9999' AS Company_OriginatingBrokerCode ,
                                    '-9999' AS CompanyCaptiveCode ,
                                    '-9999' AS LOBCode ,
                                    p.comdat AS PolicyInceptionDate ,
                                    CASE WHEN p.poltyp = 'CSV' THEN p.expdat
                                         ELSE CAST(ISNULL(p.expdat, p.trndat) AS DATE)
                                    END AS PolicyExpiryDate ,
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
                                    ISNULL(map_lob.EDWSectionCode,'-9999') AS LineOfBusinessCode ,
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
                                    ISNULL(map_lob.ProductDepartmentName,
                                           '-9999') AS PolicySubProduct ,
                                    CASE WHEN p.cntry = 'M' THEN 'SIF'
                                         ELSE 'OIF'
                                    END AS SIF_OIF ,
                                    CASE WHEN releas = 1 THEN 0
                                         ELSE 1
                                    END AS Quote_flag ,
                                    p.maint AS MaintenancePeriod ,
                                    p.test_p AS TestingPeriod ,
                                    RANK() OVER ( PARTITION BY p.policy,
                                                  p.rencnt ORDER BY p.endcnt DESC ) AS rnk
                          FROM      #ri_policies ri
                                    INNER JOIN AW_SRC.premium_labuan.uwm100 p ON p.policy = ri.policy
                                                              AND p.rencnt = ri.rencnt
                                    LEFT JOIN ( SELECT  policy ,
                                                        rencnt ,
                                                        SUM(ripr) AS Prem_Risk ,
                                                        MAX(endcnt) AS endcnt ,
                                                        ABS(SUM(ric1 + ric2)) AS Comm_Risk
                                                FROM    AW_SRC.premium_labuan.uwd200 ri
														LEFT JOIN AW_SRC.premium_labuan.xmm025 t ON t.treaty=ri.rico
                                                WHERE   t.treaty IS null
                                                        AND ISNULL(deleted_flag,0) != 1
                                                GROUP BY policy ,
                                                        rencnt
                                              ) bus_c ON bus_c.policy = p.policy
                                                         AND bus_c.rencnt = p.rencnt
                                    LEFT JOIN DM_DataStandard.premium.PolicyStatusMap psta ON psta.PremiumPolicyStatusCode = p.polsta COLLATE DATABASE_DEFAULT
                                    LEFT JOIN DM_DataStandard.premium.CountryMap corig ON corig.PremiumCountryCode = p.cntry COLLATE DATABASE_DEFAULT
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON p.usrid = u.premium_user_id
                                    LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB map_lob ON map_lob.SectionCode = p.poltyp
                                                              AND map_lob.source_key = @source_key
                          WHERE     1 = 1
                                    AND p.branch = 'LB'
                                    AND ri.PolicyCodeType = 'FNP'
                                    AND ISNULL(p.deleted_flag, 0) != 1
                                    AND ( p.releas = 1
                                          OR ( p.releas = 0
                                               AND p.endcnt = 0
                                             )
                                        )
                        ) a
                WHERE   a.rnk = 1;
				
        SET @vn_rows_processed = ROWCOUNT_BIG();


        COMMIT TRANSACTION;
        BEGIN TRANSACTION; 
        UPDATE STATISTICS EDW_Staging.premium_lb.policy;	

/*INCEPTION DATE-CSV POLTYP*/

        UPDATE  A
        SET     PolicyInceptionDate = B.INCEPTIONDATE ,
                A.PolicyTermCode = '3'
        FROM    premium_lb.policy A
                INNER JOIN ( SELECT policy + '_' + CAST(rencnt AS VARCHAR(3)) AS POLICYCODE ,
                                    MIN(CAST(trndat AS DATE)) AS INCEPTIONDATE
                             FROM   AW_SRC.premium_labuan.uwm100
                             WHERE  ISNULL(comdat, '') = ''
                                    AND poltyp = 'CSV'
                                    AND ISNULL(deleted_flag, 0) != 1
                             GROUP BY policy + '_'
                                    + CAST(rencnt AS VARCHAR(3))
                           ) B ON A.PolicyCode = B.POLICYCODE
        WHERE   A.ProductCode = 'CSV'
                AND A.PolicyInceptionDate IS NULL
                AND source_key = @source_key;

        UPDATE  A
        SET     PolicyInceptionDate = B.INCEPTIONDATE ,
                A.PolicyTermCode = '3'
        FROM    premium_lb.policy A
                INNER JOIN ( SELECT ri.policy + '_'
                                    + CAST(ri.rencnt AS VARCHAR(3)) AS POLICYCODE ,
                                    MIN(CAST(p.trndat AS DATE)) AS INCEPTIONDATE
                             FROM   AW_SRC.premium_labuan.uwm100 p
                                    INNER JOIN AW_SRC.premium_labuan.uwm200 ri ON ri.policy = p.policy
                                                              AND ri.rencnt = p.rencnt
                                                              AND ri.endcnt = p.endcnt
                             WHERE  ISNULL(p.comdat, '') = ''
                                    AND p.poltyp = 'CSV'
                                    AND ISNULL(p.deleted_flag, 0) != 1
                                    AND ISNULL(ri.deleted_flag, 0) != 1
                             GROUP BY ri.policy + '_'
                                    + CAST(ri.rencnt AS VARCHAR(3))
                           ) B ON ( 'RI_' + B.POLICYCODE = A.PolicyCode
                                    OR 'RI_TTY_' + B.POLICYCODE = A.PolicyCode
                                  )
        WHERE   A.ProductCode = 'CSV'
                AND A.PolicyInceptionDate IS NULL
                AND source_key = @source_key;
				
/*EXPIRY DATE-CSV POLTYP*/

        UPDATE  A
        SET     PolicyExpiryDate = B.EXPIRYDATE
        FROM    premium_lb.policy A
                INNER JOIN ( SELECT policy + '_' + CAST(rencnt AS VARCHAR(3)) AS POLICYCODE ,
                                    DATEADD(MONTH, 3,
                                            CAST(MIN(trndat) AS DATE)) AS EXPIRYDATE
                             FROM   AW_SRC.premium_labuan.uwm100
                             WHERE  ISNULL(expdat, '') = ''
                                    AND poltyp = 'CSV'
                                    AND ISNULL(deleted_flag, 0) != 1
                             GROUP BY policy + '_'
                                    + CAST(rencnt AS VARCHAR(3))
                           ) B ON A.PolicyCode = B.POLICYCODE
        WHERE   A.ProductCode = 'CSV'
                AND A.PolicyExpiryDate IS NULL
                AND source_key = @source_key;
		
        UPDATE  A
        SET     PolicyExpiryDate = B.EXPIRYDATE
        FROM    premium_lb.policy A
                INNER JOIN ( SELECT ri.policy + '_'
                                    + CAST(ri.rencnt AS VARCHAR(3)) AS POLICYCODE ,
                                    DATEADD(MONTH, 3,
                                            CAST(MIN(p.trndat) AS DATE)) AS EXPIRYDATE
                             FROM   AW_SRC.premium_labuan.uwm100 p
                                    INNER JOIN AW_SRC.premium_labuan.uwm200 ri ON ri.policy = p.policy
                                                              AND ri.rencnt = p.rencnt
                                                              AND ri.endcnt = p.endcnt
                             WHERE  ISNULL(expdat, '') = ''
                                    AND poltyp = 'CSV'
                                    AND ISNULL(p.deleted_flag, 0) != 1
                                    AND ISNULL(ri.deleted_flag, 0) != 1
                             GROUP BY ri.policy + '_'
                                    + CAST(ri.rencnt AS VARCHAR(3))
                           ) B ON ( 'RI_' + B.POLICYCODE = A.PolicyCode
                                    OR 'RI_TTY_' + B.POLICYCODE = A.PolicyCode
                                  )
        WHERE   A.ProductCode = 'CSV'
                AND A.PolicyExpiryDate IS NULL
                AND source_key = @source_key;

/*POLICYTYPE CODE-DIRECT AND RIINWARDS POLICIES*/
      --  IF EXISTS ( SELECT  *
      --              FROM    tempdb.dbo.sysobjects
      --              WHERE   id = OBJECT_ID('TEMPDB.DBO.#RIIN') )
      --      DROP TABLE #RIIN;

      --  SELECT	DISTINCT
      --          policycode ,
      --          class ,
      --          ProductGroupCode
      --  INTO    #RIIN
      --  FROM    ( SELECT    policy + '_' + CAST(rencnt AS VARCHAR(3)) AS policycode ,
      --                      class ,
      --                      map.ProductGroupCode ,
      --                      RANK() OVER ( PARTITION BY policy, rencnt ORDER BY endcnt DESC ) AS current_endcnt
      --            FROM      AW_SRC.premium_labuan.uwm120 cls
      --                      INNER JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB map ON map.SectionCode = cls.class

				  --WHERE    ISNULL(cls.deleted_flag, 0) != 1
      --          ) AS a
      --  WHERE   current_endcnt = 1;


      --  UPDATE  stg
      --  SET     stg.PolicyTypeCode = ISNULL(t.ProductGroupCode, 'OCC')
      --  FROM    premium_lb.policy stg
      --          JOIN #RIIN t ON stg.PolicyCode = t.policycode
      --  WHERE   stg.InwardOutwardCode = 1 --Direct Policies
      --          AND stg.source_key = @source_key;
	
		/*ICP & Remaining Unknown Policy Type Code update*/

        UPDATE  p
        SET     ICP = CASE WHEN p.Company_InsuredCode IN ( 'AWLB' ) THEN 0.00	-- Labuan
                           WHEN Company_InsuredCode IN ( 'AWAS', 'AWLL',
                                                         'AWAL' ) THEN 0.00		-- Hongkong
                           WHEN Company_InsuredCode = 'AWLB'					-- Singapore
                                THEN CASE WHEN CAST(p.PolicyInceptionDate AS DATETIME) >= '2015-04-01'
                                          THEN 0.85
                                          ELSE 0.00
                                     END
                      END ,
                PolicyTypeCode = ISNULL(p.PolicyTypeCode, '-9999')
        FROM    EDW_Staging.premium_lb.policy p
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
