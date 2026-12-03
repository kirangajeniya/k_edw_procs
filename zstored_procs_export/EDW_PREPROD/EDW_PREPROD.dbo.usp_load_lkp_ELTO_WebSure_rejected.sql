-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_lkp_ELTO_WebSure_rejected



CREATE PROCEDURE [dbo].[usp_load_lkp_ELTO_WebSure_rejected]

AS
/*****************************************************************************
	**		Name:	dbo.[usp_load_lkp_ELTO_WebSure_rejected
	**		Desc:	This proc loads rejected data into [dbo].[LKP_ELTO_Websure_RejectedRep] from source

******************************************************************************/

SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

SET NOCOUNT ON;

DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50);

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY

    BEGIN TRANSACTION;
    IF OBJECT_ID('tempdb..#wpolicy') IS NOT NULL
        DROP TABLE #wpolicy;
    SELECT *
    INTO #wpolicy
    FROM
    (
        SELECT DISTINCT
               tblpolicy.IPTCode,
               wSub.LocationID,
               wSub.LineNumber,
			   --Policy Reference and Broker Reference Number Logic changed on 7/29/2024 by Jitarth Soni
               CAST(wpolicy.CertificateNumber AS VARCHAR(20)) 'PolicyReference',
               (LTRIM(RTRIM((CAST(ISNULL((NULLIF(wpolicy.CertificateNumber, '')), '-9999') AS VARCHAR(15)) + '/'
                             + CAST(wpolicy.PolicyCode AS VARCHAR(10))
                            )
                           )
                     )
               ) AS 'Broker_Reference_Number',
               '' AS PolicyName,
               wpolicy.CoverFrom AS 'Cover_StartDate',
               wpolicy.CoverTo 'Cover_EndDate',
               CASE
                   WHEN wSub.LineNumber <> 0 THEN
                       'C'
                   ELSE
                       'P'
               END AS PolicyType,
               REPLACE(REPLACE(REPLACE(wpolicy.PolicyHolder, CHAR(10), ''), CHAR(13), ''), CHAR(9), '') AS PolicyHolder,
               CASE
                   WHEN wSub.LineNumber = 0 THEN
                       REPLACE(REPLACE(REPLACE(wsub.PolicyHolder, CHAR(10), ''), CHAR(13), ''), CHAR(9), '') 
               END AS assuredname,
               CASE
                   WHEN wSub.LineNumber <> 0 THEN
                         REPLACE(REPLACE(REPLACE(wsub.PolicyHolder, CHAR(10), ''), CHAR(13), ''), CHAR(9), '') 
               END AS subname,
               CASE
                   WHEN
                   (
                       ISNULL(wpolicy.ExtraInfo10, '') = ''
                       OR LTRIM(RTRIM((UPPER(wpolicy.ExtraInfo10)))) LIKE '%EXEMPT%'
                   ) THEN
                       'Y'
                   ELSE
                       'N'
               END AS 'Assured_ERNExempt',
               --wpolicy.ExtraInfo10,
               CAST(LTRIM(RTRIM(ISNULL(wpolicy.ExtraInfo10, ''))) AS VARCHAR(25)) AS 'Assured_EmployeeNumber',
               wSub.PolicyHolder AS SubsidiaryName,
               CASE
                   WHEN
                   (
                       ISNULL(wSub.ERNExemptFlag, '') = ''
                       OR LTRIM(RTRIM((UPPER(wSub.ERNExemptFlag)))) LIKE '%EXEMPT%'
                   ) THEN
                       'Y'
                   ELSE
                       'N'
               END AS 'Subsidiary_ERNExempt',
               wSub.EmployerRefNo AS Subsidiary_EmployeeNumber,

               --    ISNULL(wSub.AddressLine1, '') + ',' + ISNULL(wSub.AddressLine1, '') + ','
               --    + ISNULL(wSub.AddressLine3, '') + ',' + ISNULL(wSub.AddressLine4, '') + ','
               --    + ISNULL(wSub.PostCode, '')
               ISNULL(REPLACE(   CASE
                                     WHEN LTRIM(RTRIM(ISNULL(wSub.AddressLine1, ''))) = '' THEN
                                         ''
                                     ELSE
                                         LTRIM(RTRIM(wSub.AddressLine1)) + ', '
                                 END + CASE
                                           WHEN LTRIM(RTRIM(ISNULL(wSub.AddressLine2, ''))) = '' THEN
                                               ''
                                           ELSE
                                               LTRIM(RTRIM(wSub.AddressLine2)) + ', '
                                       END + CASE
                                                 WHEN LTRIM(RTRIM(ISNULL(wSub.AddressLine3, ''))) = '' THEN
                                                     ''
                                                 ELSE
                                                     LTRIM(RTRIM(wSub.AddressLine3)) + ', '
                                             END + CASE
                                                       WHEN LTRIM(RTRIM(ISNULL(wSub.AddressLine4, ''))) = '' THEN
                                                           ''
                                                       ELSE
                                                           LTRIM(RTRIM(wSub.AddressLine4)) + ', '
                                                   END + CASE
                                                             WHEN LTRIM(RTRIM(ISNULL(wSub.PostCode, ''))) = '' THEN
                                                                 ''
                                                             ELSE
                                                                 LTRIM(RTRIM(wSub.PostCode))
                                                         END,
                                 ', ,',
                                 ', '
                             ),
                      ''
                     ) AS SubsidiaryAddress,
               --        ISNULL(acc.Address1, '') + ',' + ISNULL(acc.Address2, '') + ',' + ISNULL(acc.Address3, '') + ','
               --+ ISNULL(acc.Address4, '') + ',' + ISNULL(acc.PostCode, '') + ',' + ISNULL(acc.AddressCountryCode, '') 'AssuredAddress',
               ISNULL(
                         REPLACE(
                                    CASE
                                        WHEN LTRIM(RTRIM(ISNULL(acc.Address1, ''))) = '' THEN
                                            ''
                                        ELSE
                                            LTRIM(RTRIM(acc.Address1)) + ', '
                                    END + CASE
                                              WHEN LTRIM(RTRIM(ISNULL(acc.Address2, ''))) = '' THEN
                                                  ''
                                              ELSE
                                                  LTRIM(RTRIM(acc.Address2)) + ', '
                                          END + CASE
                                                    WHEN LTRIM(RTRIM(ISNULL(acc.Address3, ''))) = '' THEN
                                                        ''
                                                    ELSE
                                                        LTRIM(RTRIM(acc.Address3)) + ', '
                                                END + CASE
                                                          WHEN LTRIM(RTRIM(ISNULL(acc.Address4, ''))) = '' THEN
                                                              ''
                                                          ELSE
                                                              LTRIM(RTRIM(acc.Address4)) + ', '
                                                      END + CASE
                                                                WHEN LTRIM(RTRIM(ISNULL(acc.PostCode, ''))) = '' THEN
                                                                    ''
                                                                ELSE
                                                                    LTRIM(RTRIM(acc.PostCode)) + ', '
                                                            END
                                    + CASE
                                          WHEN LTRIM(RTRIM(ISNULL(acc.AddressCountryCode, ''))) = '' THEN
                                              ''
                                          ELSE
                                              LTRIM(RTRIM(acc.AddressCountryCode))
                                      END,
                                    ', ,',
                                    ', '
                                ),
                         ''
                     ) AS AssuredAddress,
               wpolicy.ExtraInfo29 AS 'LOB',
               lkpPT.Name AS AgreementType,
               '' AS Primary_Excess,
               '' AS Lead_Follow,
               '' AS Reinsurance,
               ISNULL(txsl.Amount, 0) AS Attachment,
               wpolicy.PolicyStatus AS status,
               wpolicy.CancDate CancellationDate,
               wpolicy.PolicySource,
               wSub.CoverStart AS SCoverStartDate,
               wSub.CoverEnd AS SCoverEndDate
        FROM AW_STG.websure.qryEDW_Policy wpolicy
            JOIN AW_STG.[websure].[tblPolicy] tblpolicy
                ON tblpolicy.PolicyCode = wpolicy.PolicyCode
            LEFT JOIN AW_STG.websure.qryEDW_Account acc
                ON acc.AccountCode = wpolicy.ClientCode
            LEFT JOIN AW_STG.websure.tblPolicyXSLimit txsl
                ON wpolicy.PolicyCode = txsl.PolicyID
                   AND txsl.ParentKey = '08'
            LEFT JOIN AW_STG.websure.tblExtraInfo level1
                ON wpolicy.PolicyCode = level1.RecordID
                   AND level1.TabName = 'Binding Authority'
            LEFT JOIN AW_STG.websure.qryEDW_Lookup lkpPT
                ON level1.ExtraInfo1 = lkpPT.Code
                   AND lkpPT.ListID = 'PolicyType'
            LEFT JOIN AW_STG.websure.tblAdditionalAssured wSub
                ON wpolicy.PolicyCode = wSub.PolicyID
        --AND wSub.PolicyType = 'C'
        --AND wSub.LineNumber <> 0
        WHERE wpolicy.PolicyStatus IN ( 'OnRisk', 'Renewed' )
              --AND tblpolicy.IPTCode = 'GB'
              AND wpolicy.ExtraInfo29 = 'Y'
        UNION ALL
        SELECT DISTINCT
               tblpolicy.IPTCode,
               wSub.LocationID,
               wSub.LineNumber,
               CAST(wTransdata.CertificateNumber AS VARCHAR(20)) 'PolicyReference',
               wTransdata.BrokerRef 'Broker_Reference_Number',
               '' AS PolicyName,
               Policy_InceptionDate AS 'Cover_StartDate',
               Policy_ExpiryDate 'Cover_EndDate',
               CASE
                   WHEN wSub.PolicyType = 'C' THEN
                       'C'
                   ELSE
                       'P'
               END AS PolicyType,
                  REPLACE(REPLACE(REPLACE(wTransdata.PolicyHolder, CHAR(10), ''), CHAR(13), ''), CHAR(9), '')  AS PolicyHolder,
               CASE
                   WHEN wSub.LineNumber = 0 THEN
                        REPLACE(REPLACE(REPLACE(wsub.PolicyHolder, CHAR(10), ''), CHAR(13), ''), CHAR(9), '') 
               END AS assuredname,
               CASE
                   WHEN wSub.LineNumber <> 0 THEN
                         REPLACE(REPLACE(REPLACE(wsub.PolicyHolder, CHAR(10), ''), CHAR(13), ''), CHAR(9), '') 
               END AS subname,
               CASE
                   WHEN
                   (
                       ISNULL(wTransdata.ExtraInfo10, '') = ''
                       OR LTRIM(RTRIM((UPPER(wTransdata.ExtraInfo10)))) LIKE '%EXEMPT%'
                   ) THEN
                       'Y'
                   ELSE
                       'N'
               END AS 'Assured_ERNExempt',
               --wpolicy.ExtraInfo10,
               Assured_EmployeeNumber AS 'Assured_EmployeeNumber',
               wSub.PolicyHolder AS SubsidiaryName,
               CASE
                   WHEN
                   (
                       ISNULL(wSub.ERNExemptFlag, '') = ''
                       OR LTRIM(RTRIM((UPPER(wSub.ERNExemptFlag)))) LIKE '%EXEMPT%'
                   ) THEN
                       'Y'
                   ELSE
                       'N'
               END AS 'Subsidiary_ERNExempt',
               wSub.EmployerRefNo AS Subsidiary_EmployeeNumber,
               --ISNULL(wSub.AddressLine1, '') + ',' + ISNULL(wSub.AddressLine1, '') + ',' + ISNULL(wSub.AddressLine3, '')
               --+ ',' + ISNULL(wSub.AddressLine4, '') + ',' + ISNULL(wSub.PostCode, '') AS SubsidiaryAddress,
               ISNULL(REPLACE(   CASE
                                     WHEN LTRIM(RTRIM(ISNULL(wSub.AddressLine1, ''))) = '' THEN
                                         ''
                                     ELSE
                                         LTRIM(RTRIM(wSub.AddressLine1)) + ', '
                                 END + CASE
                                           WHEN LTRIM(RTRIM(ISNULL(wSub.AddressLine2, ''))) = '' THEN
                                               ''
                                           ELSE
                                               LTRIM(RTRIM(wSub.AddressLine2)) + ', '
                                       END + CASE
                                                 WHEN LTRIM(RTRIM(ISNULL(wSub.AddressLine3, ''))) = '' THEN
                                                     ''
                                                 ELSE
                                                     LTRIM(RTRIM(wSub.AddressLine3)) + ', '
                                             END + CASE
                                                       WHEN LTRIM(RTRIM(ISNULL(wSub.AddressLine4, ''))) = '' THEN
                                                           ''
                                                       ELSE
                                                           LTRIM(RTRIM(wSub.AddressLine4)) + ', '
                                                   END + CASE
                                                             WHEN LTRIM(RTRIM(ISNULL(wSub.PostCode, ''))) = '' THEN
                                                                 ''
                                                             ELSE
                                                                 LTRIM(RTRIM(wSub.PostCode))
                                                         END,
                                 ', ,',
                                 ', '
                             ),
                      ''
                     ) AS SubsidiaryAddress,
               AssuredAddress 'AssuredAddress',
               ELPolicies AS 'LOB',
               lkpPT.Name AS AgreementType,
               '' AS Primary_Excess,
               '' AS Lead_Follow,
               '' AS Reinsurance,
               ISNULL(txsl.Amount, 0) AS Attachment,
               wTransdata.PolicyStatus AS status,
               wTransdata.CancDate AS CancellationDate,
               wTransdata.PolicySource,
               wSub.CoverStart AS SCoverStartDate,
               wSub.CoverEnd AS SCoverEndDate
        FROM
        (
            SELECT DISTINCT
                   wpolicy.CertificateNumber,
                   wpolicy.SchemeCode,                                      --wtrans.TransID,--wtrans.TransDate,wtrans.DueDate,
                   wpolicy.PolicyCode,
                   ISNULL(SUM(wtrans.PremiumSCY), 0) AS settlementcurrency, --wtrans.PaymentRef, --,sum(wtrans.IPTCNCY) AS IPTCNCY,,sum(wtrans.IPTSCY) AS IPTSCY,SUM(wtrans.PremiumCNCY) AS contractcurrency,
                   (LTRIM(RTRIM((CAST(ISNULL((NULLIF(wpolicy.CertificateNumber, '')), '-9999') AS VARCHAR(15)) + '/'
                                 + CAST(wpolicy.PolicyCode AS VARCHAR(10))
                                )
                               )
                         )
                   ) AS BrokerRef,
                   wpolicy.CoverFrom AS Policy_InceptionDate,
                   wpolicy.CoverTo AS Policy_ExpiryDate,
                   PolicyHolder,
                   wpolicy.ExtraInfo10,
                   CAST(LTRIM(RTRIM(ISNULL(wpolicy.ExtraInfo10, ''))) AS VARCHAR(25)) AS Assured_EmployeeNumber,
                                                                            --ISNULL(acc.Address1, '') + ',' + ISNULL(acc.Address2, '') + ',' + ISNULL(acc.Address3, '') + ','
                                                                            --+ ISNULL(acc.Address4, '') + ',' + ISNULL(acc.PostCode, '') + ',' + ISNULL(acc.AddressCountryCode, '') 'AssuredAddress',
                   ISNULL(
                             REPLACE(
                                        CASE
                                            WHEN LTRIM(RTRIM(ISNULL(acc.Address1, ''))) = '' THEN
                                                ''
                                            ELSE
                                                LTRIM(RTRIM(acc.Address1)) + ', '
                                        END + CASE
                                                  WHEN LTRIM(RTRIM(ISNULL(acc.Address2, ''))) = '' THEN
                                                      ''
                                                  ELSE
                                                      LTRIM(RTRIM(acc.Address2)) + ', '
                                              END + CASE
                                                        WHEN LTRIM(RTRIM(ISNULL(acc.Address3, ''))) = '' THEN
                                                            ''
                                                        ELSE
                                                            LTRIM(RTRIM(acc.Address3)) + ', '
                                                    END + CASE
                                                              WHEN LTRIM(RTRIM(ISNULL(acc.Address4, ''))) = '' THEN
                                                                  ''
                                                              ELSE
                                                                  LTRIM(RTRIM(acc.Address4)) + ', '
                                                          END + CASE
                                                                    WHEN LTRIM(RTRIM(ISNULL(acc.PostCode, ''))) = '' THEN
                                                                        ''
                                                                    ELSE
                                                                        LTRIM(RTRIM(acc.PostCode)) + ', '
                                                                END
                                        + CASE
                                              WHEN LTRIM(RTRIM(ISNULL(acc.AddressCountryCode, ''))) = '' THEN
                                                  ''
                                              ELSE
                                                  LTRIM(RTRIM(acc.AddressCountryCode))
                                          END,
                                        ', ,',
                                        ', '
                                    ),
                             ''
                         ) AS AssuredAddress,
                   wpolicy.ExtraInfo29 AS 'ELPolicies',
                   wpolicy.PolicyStatus,
                   wpolicy.PolicySource,
                   wpolicy.CancDate
            --		'WEBSURE' AS PolicySource
            FROM AW_STG.websure.qryEDW_Policy wpolicy
                JOIN AW_STG.websure.qryEDW_PremiumTransactions wtrans
                    ON wpolicy.PolicyCode = wtrans.PolicyCode
                LEFT JOIN AW_STG.websure.qryEDW_Account acc
                    ON acc.AccountCode = wpolicy.ClientCode
            WHERE PolicyStatus IN ( 'InComplete', 'Lapsed', 'NTU', 'Referred', 'Quote', 'Submitted', 'VRI', 'Cancelled' )
                  AND
                  (
                      wtrans.PaymentRef IS NOT NULL
                      AND wtrans.PaymentRef <> ''
                  )
            GROUP BY wpolicy.SchemeCode,
                     CertificateNumber,
                     -- TransID,PaymentRef, -- Principal amount needs to be verfied on policy level.
                     wpolicy.PolicyCode,
                     wpolicy.CoverFrom,
                     wpolicy.CoverTo,
                     wpolicy.PolicyHolder,
                     wpolicy.ExtraInfo10,
                     ExtraInfo29,
                     wpolicy.PolicyStatus,
                     wpolicy.PolicySource,
                     acc.Address1,
                     acc.Address2,
                     acc.Address3,
                     acc.Address4,
                     acc.PostCode,
                     acc.AddressCountryCode,
                     wpolicy.CancDate
        ) wTransdata
            JOIN AW_STG.[websure].[tblPolicy] tblpolicy
                ON tblpolicy.PolicyCode = wTransdata.PolicyCode
            LEFT JOIN AW_STG.websure.tblPolicyXSLimit txsl
                ON wTransdata.PolicyCode = txsl.PolicyID
                   AND txsl.ParentKey = '08'
            LEFT JOIN AW_STG.websure.tblExtraInfo level1
                ON wTransdata.PolicyCode = level1.RecordID
                   AND level1.TabName = 'Binding Authority'
            LEFT JOIN AW_STG.websure.qryEDW_Lookup lkpPT
                ON level1.ExtraInfo1 = lkpPT.Code
                   AND lkpPT.ListID = 'PolicyType'
            LEFT JOIN AW_STG.websure.tblAdditionalAssured wSub
                ON wTransdata.PolicyCode = wSub.PolicyID
        --AND wSub.PolicyType = 'C'
        --AND wSub.LineNumber <> 0
        WHERE wTransdata.settlementcurrency > 1
              AND ELPolicies = 'Y'
    --AND tblpolicy.IPTCode = 'GB'
    ) weltopolicy;

    IF OBJECT_ID('tempdb..#wfinalresultset') IS NOT NULL
        DROP TABLE #wfinalresultset;
    SELECT *
    INTO #wfinalresultset
    FROM
    (
        SELECT DISTINCT
               LocationID,
               LineNumber,
               IPTCode,
               PolicyReference,
               Broker_Reference_Number,
               PolicyName,
               Cover_StartDate,
               Cover_EndDate,
               PolicyType,
               CASE
                   WHEN PolicyHolder <> COALESCE(assuredname, '') THEN
                       PolicyHolder
                   ELSE
                       PolicyHolder
               END AS PolicyHolder,
               CASE
                   WHEN PolicyHolder <> COALESCE(assuredname, '') THEN
                       PolicyHolder
                   ELSE
                       COALESCE(assuredname, '')
               END AS assuredname,
               subname,
               Assured_ERNExempt,
               Assured_EmployeeNumber,
               Subsidiary_ERNExempt,
               Subsidiary_EmployeeNumber,
               SubsidiaryAddress,
               AssuredAddress,
               LOB,
               AgreementType,
               Lead_Follow,
               Attachment,
               status,
               SCoverStartDate,
               SCoverEndDate
        FROM #wpolicy
        WHERE PolicyHolder <> assuredname --AND PolicyReference = '321343' 
        UNION ALL
        SELECT DISTINCT
               LocationID,
               LineNumber,
               IPTCode,
               PolicyReference,
               Broker_Reference_Number,
               PolicyName,
               Cover_StartDate,
               Cover_EndDate,
               PolicyType,
               CASE
                   WHEN PolicyHolder <> COALESCE(assuredname, '') THEN
                       COALESCE(assuredname, '')
                   ELSE
                       COALESCE(PolicyHolder, '')
               END AS PolicyHolder,
               CASE
                   WHEN PolicyHolder <> COALESCE(assuredname, '') THEN
                       COALESCE(assuredname, '')
                   ELSE
                       assuredname
               END AS assuredname,
               subname,
               Assured_ERNExempt,
               Assured_EmployeeNumber,
               Subsidiary_ERNExempt,
               Subsidiary_EmployeeNumber,
               SubsidiaryAddress,
               AssuredAddress,
               LOB,
               AgreementType,
               Lead_Follow,
               Attachment,
               status,
               SCoverStartDate,
               SCoverEndDate
        FROM #wpolicy
        WHERE PolicyHolder <> assuredname --AND PolicyReference = '321343'
        UNION ALL
        SELECT DISTINCT
               LocationID,
               LineNumber,
               IPTCode,
               PolicyReference,
               Broker_Reference_Number,
               PolicyName,
               Cover_StartDate,
               Cover_EndDate,
               PolicyType,
               CASE
                   WHEN PolicyHolder <> COALESCE(assuredname, '') THEN
                       PolicyHolder
                   ELSE
                       PolicyHolder
               END AS PolicyHolder,
               CASE
                   WHEN PolicyHolder <> COALESCE(assuredname, '') THEN
                       PolicyHolder
                   ELSE
                       COALESCE(assuredname, '')
               END AS assuredname,
               subname,
               Assured_ERNExempt,
               Assured_EmployeeNumber,
               Subsidiary_ERNExempt,
               Subsidiary_EmployeeNumber,
               SubsidiaryAddress,
               AssuredAddress,
               LOB,
               AgreementType,
               Lead_Follow,
               Attachment,
               status,
               SCoverStartDate,
               SCoverEndDate
        FROM #wpolicy
        WHERE (
                  (PolicyHolder = assuredname)
                  OR (assuredname IS NULL)
              ) --AND PolicyReference = '321343' --AND LineNumber IS NOT null  --AND policyreference = 227023
    ) multipleParent;

	TRuncate table [EDW_PREPROD].[dbo].[LKP_ELTO_Websure_RejectedRep];
    INSERT INTO [EDW_PREPROD].[dbo].[LKP_ELTO_Websure_RejectedRep]
    (
        [PolicyReference],
        [Broker_Reference_Number],
        PolicyName,
        Cover_StartDate,
        Cover_EndDate,
        sCover_StartDate,
        sCover_EndDate,
        PolicyType,
        AssuredName,
        Assured_ERNExempt,
        Assured_EmployeeNumber,
        SubsidiaryName,
        Subsidiary_ERNExempt,
        Subsidiary_EmployeeNumber,
        SubsidiaryAddress,
        AssuredAddress,
        LOB,
        AgreementType,
        Primary_Excess,
        Lead_Follow,
        Reinsurance,
        Attachment,
        status,
        CancellationDate,
        country,
        policysource,
        LineNumber,
        LocationID,
        vipr_cnt,
        bordereaux_period,
        upload_date,
        uploadid
    )
    SELECT finalpolicy.PolicyReference,
           finalpolicy.Broker_Reference_Number,
           '' AS PolicyName,
           finalpolicy.Cover_StartDate,
           finalpolicy.Cover_EndDate,
           finalpolicy.SCoverStartDate,
           finalpolicy.SCoverEndDate,
           finalpolicy.PolicyType,
           finalpolicy.assuredname,
           finalpolicy.Assured_ERNExempt,
           finalpolicy.Assured_EmployeeNumber,
           finalpolicy.subname AS SubsidiaryName,
           finalpolicy.Subsidiary_ERNExempt,
           finalpolicy.Subsidiary_EmployeeNumber,
           finalpolicy.SubsidiaryAddress,
           finalpolicy.AssuredAddress,
           LOB,
           finalpolicy.AgreementType,
           '' AS Primary_Excess,
           finalpolicy.Lead_Follow,
           '' AS Reinsurance,
           finalpolicy.Attachment,
           finalpolicy.status,
           '1900-01-01' AS CancellationDate,
           finalpolicy.IPTCode AS country,
           'Websure' AS policysource,
           finalpolicy.LineNumber,
           finalpolicy.LocationID,
           '0' AS vipr_cnt,
          '1900-01-01' as bordereaux_period,
          '1900-01-01' as upload_date,
           0 AS uploadid
    FROM
    (
        SELECT *
        FROM
        (
            SELECT ROW_NUMBER() OVER (PARTITION BY PolicyReference,
												   Broker_Reference_Number,
                                                   LineNumber,
                                                   PolicyHolder
                                      ORDER BY PolicyReference,
									           Broker_Reference_Number,
                                               LineNumber,
                                               PolicyHolder,
                                               LocationID
                                     ) rn,
                   *
            FROM #wfinalresultset
        ) finalpolicy
        WHERE finalpolicy.LineNumber = 0
              AND rn = 1
        UNION ALL
        SELECT *
        FROM
        (
            SELECT ROW_NUMBER() OVER (PARTITION BY PolicyReference,
												   Broker_Reference_Number,
                                                   LineNumber,
                                                   PolicyHolder
                                      ORDER BY PolicyReference,
									           Broker_Reference_Number,
                                               LineNumber,
                                               PolicyHolder,
                                               LocationID
                                     ) rn,
                   *
            FROM #wfinalresultset
        ) finalpolicy
        WHERE finalpolicy.LineNumber > 0
        --AND  finalpolicy.Cover_StartDate
        --     BETWEEN finalpolicy.Cover_StartDate AND finalpolicy.SCoverStartDate
        --    AND finalpolicy.Cover_EndDate
        --    BETWEEN finalpolicy.Cover_EndDate AND finalpolicy.SCoverEndDate
        UNION ALL
        SELECT *
        FROM
        (
            SELECT ROW_NUMBER() OVER (PARTITION BY PolicyReference,
			                                       Broker_Reference_Number,
                                                   LineNumber,
                                                   PolicyHolder
                                      ORDER BY PolicyReference,
											   Broker_Reference_Number,
                                               LineNumber,
                                               PolicyHolder,
                                               LocationID
                                     ) rn,
                   *
            FROM #wfinalresultset
        ) finalpolicy
        WHERE finalpolicy.LineNumber IS NULL
              AND rn = 1
    ) finalpolicy
    ORDER BY finalpolicy.PolicyReference,
             finalpolicy.LocationID,
             finalpolicy.LineNumber,
             finalpolicy.PolicyHolder DESC;

    /*Gather info for etl_controller*/

    SET @vn_rows_processed = ROWCOUNT_BIG();
    SET @vn_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

    SELECT @vdt_data_datetime =
    (
        SELECT sql_date FROM ETL.dbo.day WHERE today = 1
    );

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = NULL,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    COMMIT TRANSACTION;

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
    BEGIN
        ROLLBACK TRANSACTION;
    END;

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

    SET @vs_user_message
        = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
          + CAST(@vn_max_event_id AS VARCHAR) + '.';

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = @vs_user_message,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    /*Log error in error_log table */

    EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
                                  @object_name = @vs_object_name,
                                  @user_message = @vs_user_message,
                                  @status = 0,
                                  @remedy = 'Contact EDW team';

    /*Raise error to SQL Agent*/

    SET @vs_user_message = ERROR_MESSAGE();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();

    RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

END CATCH;
