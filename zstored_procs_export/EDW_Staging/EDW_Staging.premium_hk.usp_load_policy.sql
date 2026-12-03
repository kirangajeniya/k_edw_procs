-- Database: EDW_Staging
-- Schema: premium_hk
-- Procedure: usp_load_policy


CREATE PROCEDURE premium_hk.usp_load_policy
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



		/*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'PREMIUM HONG KONG';

		-- Identify MIP Novation policies 
        IF OBJECT_ID('tempdb.dbo.#novation_data') IS NOT NULL  
           DROP TABLE #novation_data;  
		
		SELECT DISTINCT policy,'MMI_ARCH_HK' AS novation_poltyp 
		INTO #novation_data
		FROM EDW_PREPROD..LOOKUP_PREMIUM_HK_BANK_MORTGAGE_INSURANCE
		WHERE Novated_Policy_Flag = 'Novated'

	   TRUNCATE TABLE EDW_Staging.premium_hk.policy;

        BEGIN TRANSACTION;
		
        INSERT  INTO EDW_Staging.premium_hk.policy (PolicyCode,
                            PolicyName,
                            PolicyEndorsementNumber,
                            MasterEndorsementStartDate,
                            MasterEndorsementEndDate,
                            Kalido_TransactionDateTime,
                            PolicyReferenceID,
                            PolicyRenewalOf,
                            LastUpdatedDate,
                            AWAC_Percent_Share,
                            Commission_Percent,
                            ReasonCode,
                            CancellationTermsCode,
                            ProductCode,
                            PolicyTermCode,
                            PolicyFormCode,
                            BranchCode,
                            PolicyCoverageTypeCode,
                            InwardOutwardCode,
                            PolicyTypeCode,
                            NewRenewalCode,
                            InstallmentFrequencyCode,
                            PolicyStatusCode,
                            PolicyRecordTypeCode,
                            CountryOfOriginCode,
                            NoOfInstallmentsCode,
                            Employee_UnderwriterCode,
                            Employee_UACode,
                            BrokerContact_BrokerCode,
                            BrokerContact_OrigBrokerCode,
                            Company_BrokerCode,
                            Company_InsuredCode,
                            Company_AssuredCode,
                            Company_ReAssuredCode,
                            Company_RSCBrokerCode,
                            Company_OriginatingBrokerCode,
                            CompanyCaptiveCode,
                            LOBCode,
                            PolicyInceptionDate,
                            PolicyExpiryDate,
                            PolicyWrittenDate,
                            UnderwritingYear,
                            PolicyInternalStatusCode,
                            PLCY_RENEW_BUS_CD,
                            PLCY_ASSMD_DIRECT_CD,
                            DEPT_CD,
                            SKELETON_CD,
                            AUTH_CD,
                            DateRecieved,
                            BoundDate,
                            DateQuoted,
                            PendingLitDate,
                            LineOfBusinessCode,
                            PUCCode,
                            SectionCode,
                            FET_Percent,
                            Other_Percent,
                            Tax_Percent,
                            Comm_Percent,
                            RSC_Comm_Percent,
                            RI_Override_Percent,
                            IPT_Tax_Flat_Amount,
                            HQ_State,
                            HQ_Country,
                            HQ_Region,
                            LossAdjusterCode,
                            AdmittedFlag,
                            ICP,
                            ICP_FLAG,
                            USBusType,
                            USBusTypeFlag,
                            PolicySource,
                            PolicySubProduct,
							source_key,
                            SIF_OIF,
                            Quote_Flag,
							TestingPeriod,
							MaintenancePeriod
							)/***Direct Policies*/
							SELECT
									LTRIM(RTRIM(p.policy)) + '_'+ CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    CONCAT(p.poltyp, '_', p.name1) AS PolicyName ,
                                    p.endcnt AS PolicyEndorsementNumber ,
                                    CAST(ISNULL(p.enddat, p.trndat) AS DATE) AS MasterEndorsementStartDate ,---CAST(ISNULL(p.enddat, pa.min_comdat) AS DATE)  AS MasterEndorsementStartDate,
                                    CASE WHEN p.poltyp IN ( 'CCA', 'CCC','CCG', 'CCS' ) AND ISNULL(p.expdat, '') = ''
                                         THEN DATEADD(MONTH, 12,CAST(p.trndat AS DATE))
                                         ELSE CAST(p.expdat AS DATE)
                                    END AS MasterEndorsementEndDate ,
                                    p.trndat AS Kalido_TransactionDatetime ,
                                    CASE WHEN p.rencnt = 0 THEN p.policy
                                         ELSE p.policy + '_'+ CAST(p.rencnt AS VARCHAR(3))
                                    END AS PolicyReferenceID ,
                                    ISNULL(NULLIF(p.prvpol,''),'-9999') AS PolicyRenewalOf ,
                                    p.trndat AS LastUpdatedDate ,
                                    CASE WHEN p.dir_ri = '1' THEN 100.00
                                         ELSE 100.00 - p.co_per
                                    END AS AWAC_Percent_Share ,
                                    CASE WHEN ISNULL(bus_c.Prem_Risk,0) = 0 THEN 0
                                         ELSE ( ( bus_c.Comm_Risk
                                                  / bus_c.Prem_Risk ) * 100 )
                                    END AS [Commission_Percent] ,
                                    '-9999' AS ReasonCode ,
                                    '-9999' AS CancellationTermsCode ,
                                    ISNULL(map_lob.EDWSectionCode, '-9999') AS ProductCode ,
                                    CASE WHEN p.poltyp IN ( 'CCA', 'CCC','CCG', 'CCS' )
                                            AND p.comdat IS NULL
                                            AND p.expdat IS NULL THEN 12
                                        WHEN p.poltyp IN ( 'CCA', 'CCC','CCG', 'CCS' )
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
                                    'HNGKAST' AS BranchCode ,
                                    '-9999' AS PolicyCoverageTypeCode ,
                                    '1' AS InwardOutwardCode ,
                                    map_lob.ProductGroupCode AS PolicyTypeCode ,
                                    CASE WHEN p.rencnt = 0 THEN 1
                                         WHEN p.rencnt > 0 THEN 2
                                         ELSE -9999
                                    END AS NewRenewalCode ,
                                    CASE WHEN p.poltyp in ( 'CCA', 'CCC', 'CCG', 'CCS' ) THEN '01'
                                         ELSE '02'
                                    END AS InstallmentFrequencyCode ,
                                    ISNULL(psta.PolicyStatusCode,'-9999') AS PolicyStatusCode ,
                                    1 AS PolicyRecordTypeCode ,
                                    ISNULL(corig.CountryCode,'-9999') AS CountryOfOriginCode ,
                                    p.instot AS NoOfInstallmentsCode ,
									IIF(ISNULL(p.uwriter,'') IN ('','N/A'), '-9999',p.uwriter) AS Employee_UnderwriterCode ,
									p.usrid AS Employee_UACode ,
                                    ISNULL('PHK'+p.acnohdl,'-9999') AS BrokerContact_BrokerCode ,
                                    '-9999' AS BrokerContact_OrigBrokerCode ,
                                    CASE WHEN p.agent IS NULL
                                              OR p.agent = '' THEN '-9999'
                                         ELSE ( 'PHK' + p.agent )
                                    END AS Company_BrokerCode ,
                                    'AWAS' AS Company_InsuredCode ,--TBC  'AWAS', 'AWLL','AWAL'
                                   	CASE WHEN ISNULL(p.insref,'')='' AND p.name1= '' THEN '-9999' ELSE
                                    ( 'PHK' + ltrim(rtrim(ISNULL(p.insref,''))) + '_' + rtrim(ltrim(p.name1)) ) END  AS Company_AssuredCode ,
									CASE WHEN p.dir_ri = '0'
                                         THEN ( 'PHK' + p.cedco )
                                         ELSE '-9999'
                                    END AS Company_ReAssuredCode ,
                                    '-9999' AS Company_RSCBrokerCode ,
                                    '-9999' AS Company_OriginatingBrokerCode ,
                                    '-9999' AS CompanyCaptiveCode ,
                                    '-9999' AS LOBCode ,
                                    pa.min_comdat AS PolicyInceptionDate ,
									CASE WHEN p.expdat IS NOT NULL THEN p.expdat
									     WHEN p.poltyp IN ( 'CCA', 'CCC', 'CCG', 'CCS' )  AND  ISNULL(p.expdat, '') = ''  THEN DATEADD(MONTH, 12,pa.min_comdat)
                                         ELSE p.trndat
                                    END AS PolicyExpiryDate,
                                      CAST(pa.trndat AS DATE) AS PolicyWrittenDate ,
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
									'-9999' AS LossAdjusterCode,
                                    'Uncoded' AS AdmittedFlag ,
                                    0 AS ICP ,
                                    'Uncoded' AS ICP_FLAG ,
                                    'International' AS USBusType ,
                                    'I' AS USBusTypeFlag ,
                                    'PREMIUM' AS PolicySource ,
                                    ISNULL(map_lob.ProductDepartmentName,'-9999') AS PolicySubProduct,
									@source_key,
									'-9999' AS SIF_OIF ,
									CASE WHEN (p.releas= 0 AND p.endcnt=0) THEN 1 ELSE 0 END as Quote_flag ,
									ISNULL(((DATEDIFF(DD,testfrdat,testtodat)+1)/30),0.0) AS TestingPeriod,
									ISNULL(p.maint,0.0) AS MaintenancePeriod
                          FROM      AW_SRC.premium_hongkong.uwm100_delta AS p
						  INNER JOIN EDW_Staging.premium_hk.policy_postacquisition pa ON pa.policy = p.policy AND pa.rencnt = p.rencnt AND pa.endcnt_latest = p.endcnt
									LEFT JOIN ( SELECT  policy ,
                                                        rencnt ,
                                                        SUM(prem_r) AS Prem_Risk ,
                                                        MAX(endcnt) AS endcnt ,
                                                        ABS(SUM(com1_r
                                                              + com2_r
                                                              + com3_r
                                                              + com4_r)) AS Comm_Risk
                                                FROM    AW_SRC.premium_hongkong.uwm120_delta AS ud
												WHERE  archived = 0
                                                GROUP BY policy ,
                                                        rencnt
                                              ) bus_c ON bus_c.policy = p.policy
                                                         AND bus_c.rencnt = p.rencnt
                                    LEFT JOIN DM_DataStandard.premium.PolicyStatusMap psta ON psta.PremiumPolicyStatusCode = p.polsta COLLATE DATABASE_DEFAULT
                                    LEFT JOIN DM_DataStandard.premium.CountryMap corig ON corig.PremiumCountryCode = RTRIM(LTRIM(p.cntry)) COLLATE DATABASE_DEFAULT
                                    LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB map_lob ON map_lob.SectionCode = p.poltyp AND map_lob.source_key = @source_key
						WHERE  p.archived = 0
						AND p.policy NOT IN (SELECT policy COLLATE DATABASE_DEFAULT FROM #novation_data) -- Exclude policy endorsements, additions, etc for MIP novated policies (Project Gold)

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
						Company_AssuredCode ,
                        Company_ReAssuredCode ,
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
						LossAdjusterCode,
						AdmittedFlag ,
                        ICP ,
                        ICP_FLAG ,
                        USBusType ,
                        USBusTypeFlag ,
                        PolicySource ,
                        PolicySubProduct ,
                        @source_key,
						SIF_OIF ,
						Quote_flag ,
						0 as TestingPeriod,
	                    0 as MaintenancePeriod
                FROM    ( SELECT    'RI_' + p.policy + '_'+ CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    'RI_' + p.poltyp + '_' + p.name1 AS PolicyName ,
                                    p.endcnt AS PolicyEndorsementNumber ,
                                    CAST(ISNULL(p.enddat, p.trndat) AS DATE) AS MasterEndorsementStartDate ,
                                    CASE WHEN p.poltyp = 'CSV'
                                         THEN DATEADD(MONTH, 3,
                                                      CAST(p.trndat AS DATE))
                                         ELSE CAST(p.expdat AS DATE)
                                    END AS MasterEndorsementEndDate ,
                                    p.trndat AS Kalido_TransactionDatetime ,
                                    'RI_' + CASE WHEN p.rencnt = 0 THEN p.policy
                                         ELSE p.policy + '_'
                                              + CAST(p.rencnt AS VARCHAR(3))
                                    END AS PolicyReferenceID ,
                                    ISNULL(NULLIF(p.prvpol,''),'-9999') AS PolicyRenewalOf ,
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
                                   'HNGKAST'AS BranchCode ,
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
                                     ISNULL(corig.CountryCode,'-9999') AS CountryOfOriginCode ,
                                    p.instot AS NoOfInstallmentsCode ,
                                 	 IIF(ISNULL(p.uwriter,'') IN ('','N/A'), '-9999',p.uwriter) AS Employee_UnderwriterCode ,
									p.usrid AS Employee_UACode ,
                                    ISNULL('PHK'+p.acnohdl,'-9999') AS BrokerContact_BrokerCode ,
                                    '-9999' AS BrokerContact_OrigBrokerCode ,
                                   CASE WHEN p.agent IS NULL
                                              OR p.agent = '' THEN '-9999'
                                         ELSE ( 'PHK' + p.agent )
                                    END AS Company_BrokerCode ,
                                    'AWAS' AS Company_InsuredCode ,
									'-9999' AS Company_ReAssuredCode ,
									'AWAS' AS Company_AssuredCode ,
                                    '-9999' AS Company_RSCBrokerCode ,
                                    '-9999' AS Company_OriginatingBrokerCode ,
                                    '-9999' AS CompanyCaptiveCode ,
                                    '-9999' AS LOBCode ,
                                    pa.min_comdat AS PolicyInceptionDate ,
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
									'-9999' AS LossAdjusterCode,
                                    'Uncoded' AS AdmittedFlag ,
                                    0 AS ICP ,
                                    'Uncoded' AS ICP_FLAG ,
                                    'International' AS USBusType ,
                                    'I' AS USBusTypeFlag ,
                                    'PREMIUM' AS PolicySource ,
                                    ISNULL(map_lob.ProductDepartmentName,'-9999') AS PolicySubProduct,
									'-9999' AS SIF_OIF ,
									CASE WHEN (p.releas= 0 AND p.endcnt=0) THEN 1 ELSE 0 END as Quote_flag
						  FROM      AW_SRC.premium_hongkong.uwm100_delta AS p
						            INNER JOIN EDW_Staging.premium_hk.policy_postacquisition pa ON pa.policy = p.policy AND pa.rencnt = p.rencnt AND pa.endcnt_latest = p.endcnt
									LEFT JOIN ( SELECT  policy ,
                                                        rencnt ,
                                                        SUM(ripr) AS Prem_Risk ,
                                                        MAX(endcnt) AS endcnt ,
                                                        ABS(SUM(ric1 + ric2)) AS Comm_Risk
                                                 FROM    AW_SRC.premium_hongkong.uwd200_delta AS ud2
												 WHERE csftq IN ( 'C', 'D','F', '' )
												 AND   archived = 0
                                                GROUP BY policy ,
                                                        rencnt
                                              ) bus_c ON bus_c.policy = p.policy
                                                         AND bus_c.rencnt = p.rencnt
                                    LEFT JOIN DM_DataStandard.premium.PolicyStatusMap psta ON psta.PremiumPolicyStatusCode = p.polsta COLLATE DATABASE_DEFAULT
                                    LEFT JOIN DM_DataStandard.premium.CountryMap corig ON corig.PremiumCountryCode = RTRIM(LTRIM(p.cntry)) COLLATE DATABASE_DEFAULT
                                    LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB map_lob ON map_lob.SectionCode = p.poltyp AND map_lob.source_key = @source_key
						WHERE  p.archived = 0
						AND pa.policyCodeType = 'FNP'
                        ) a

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
                Company_AssuredCode ,
                Company_ReAssuredCode ,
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
				LossAdjusterCode,
                AdmittedFlag ,
                ICP ,
                ICP_FLAG ,
                USBusType ,
                USBusTypeFlag ,
                PolicySource ,
                PolicySubProduct ,
				@source_key,
				SIF_OIF ,
				Quote_flag ,
				TestingPeriod ,
				MaintenancePeriod
        FROM    ( SELECT    DISTINCT
							'PHK' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) AS PolicyCode ,
                            tty.TreatyName AS PolicyName ,
                            0 AS PolicyEndorsementNumber ,
                            tty.comdat AS MasterEndorsementStartDate ,
                            tty.terdat AS MasterEndorsementEndDate ,
                            tty.comdat AS Kalido_TransactionDatetime ,
                            tty.TreatyCode AS PolicyReferenceID ,
                            'NewPolicy' AS PolicyRenewalOf ,
                            tty.comdat AS LastUpdatedDate ,
                            '0.00' AS AWAC_Percent_Share ,
                            '0.00' AS [Commission_Percent] ,
                            '-9999' AS ReasonCode ,
                            '-9999' AS CancellationTermsCode ,
                            'RI' AS ProductCode ,
                           DATEDIFF(MONTH, tty.comdat, tty.terdat) AS PolicyTermCode ,
                            '-9999' AS PolicyFormCode ,
                            'HNGKAST' AS BranchCode ,
                            'QSH' AS PolicyCoverageTypeCode ,
                            '2' AS InwardOutwardCode ,
                            'TTY' AS PolicyTypeCode ,
                            -9999 AS NewRenewalCode ,
                            '01' AS InstallmentFrequencyCode ,
                            '-9999' AS PolicyStatusCode ,
                            1 AS PolicyRecordTypeCode ,
							'HKONG' AS CountryOfOriginCode ,
                            '-9999' AS NoOfInstallmentsCode ,
                            '-9999' AS Employee_UnderwriterCode ,
                            '-9999' AS Employee_UACode ,
                            '-9999' AS BrokerContact_BrokerCode ,
                            '-9999' AS BrokerContact_OrigBrokerCode ,
                            '-9999' AS Company_BrokerCode ,
                            'AWAS' AS Company_InsuredCode ,
                            '-9999' AS Company_ReAssuredCode ,
                            'AWAS' AS Company_AssuredCode ,
                            '-9999' AS Company_RSCBrokerCode ,
                            '-9999' AS Company_OriginatingBrokerCode ,
                            '-9999' AS CompanyCaptiveCode ,
                            '-9999' AS LOBCode ,
                            tty.comdat AS PolicyInceptionDate ,
                            tty.terdat AS PolicyExpiryDate ,
                            tty.comdat AS PolicyWrittenDate ,
                            YEAR(tty.comdat) AS UnderwritingYear ,
                            '1' AS PolicyInternalStatusCode ,
                            '-9999' AS PLCY_RENEW_BUS_CD ,
							'-9999' AS PLCY_ASSMD_DIRECT_CD ,
                            '-9999' AS DEPT_CD ,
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
							'-9999' AS LossAdjusterCode,
                            'Uncoded' AS AdmittedFlag ,
                            0 AS ICP ,
                            'Uncoded' AS ICP_FLAG ,
                            'International' AS USBusType ,
                            'I' AS USBusTypeFlag ,
                            'PREMIUM' AS PolicySource ,
                            'Treaty' AS PolicySubProduct ,
							'-9999'  AS SIF_OIF ,
                            0 AS  Quote_flag ,
                            0 AS TestingPeriod,
							0.00 AS MaintenancePeriod
                   FROM   DM_DataStandard.premium.TreatyParticipantMapStatic AS tty
			 		LEFT JOIN AW_SRC.Premium_hongkong.uwm200_delta AS ri  ON tty.TreatyCode = ri.rico  AND ri.archived = 0
					LEFT JOIN EDW_Staging.premium_hk.policy_postacquisition AS pp ON ri.policy = pp.policy  AND ri.rencnt = pp.rencnt AND pp.endcnt_latest = ri.endcnt
					WHERE  tty.source_key = @source_key
		        ) AS a
				;


		--update Employee_UnderwriterCode from AD users
		UPDATE p
				SET Employee_UnderwriterCode = ISNULL((ISNULL(lau.NetworkID,lau_reverse.NetworkID)),'-9999')
		FROM EDW_Staging.premium_hk.policy p
				LEFT JOIN  EDW_PREPROD.dbo.LOOKUP_AD_USERS AS lau
						ON REPLACE(REPLACE(CONCAT(lau.GivenName,lau.Surname),',',''),' ','') = REPLACE(REPLACE(Employee_UnderwriterCode,' ',''),',','') COLLATE DATABASE_DEFAULT
				LEFT JOIN  EDW_PREPROD.dbo.LOOKUP_AD_USERS AS lau_reverse
						ON REPLACE(REPLACE(CONCAT(lau_reverse.Surname,lau_reverse.GivenName),',',''),' ','') = REPLACE(REPLACE(Employee_UnderwriterCode,' ',''),',','') COLLATE DATABASE_DEFAULT
		WHERE   source_key = @source_key;

		-- Update MIP novation and new business LOBs (Project Gold)
		UPDATE p
		SET LineOfBusinessCode = ISNULL(nov.novation_poltyp, 'MMI_HK')
		FROM EDW_Staging.premium_hk.policy p
		LEFT JOIN #novation_data nov ON nov.policy COLLATE DATABASE_DEFAULT = CASE WHEN CHARINDEX('_', p.PolicyCode) > 0 THEN SUBSTRING(p.PolicyCode,0, CHARINDEX('_', p.PolicyCode)) ELSE p.PolicyCode END
		WHERE p.LineOfBusinessCode = 'CMI_HK'

        SET @vn_rows_processed = ROWCOUNT_BIG();

        UPDATE STATISTICS EDW_Staging.premium_hk.policy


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
