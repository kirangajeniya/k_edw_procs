-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_lkp_ELTO_OB_rejected



CREATE PROCEDURE [dbo].[usp_load_lkp_ELTO_OB_rejected]

AS

/*****************************************************************************
	**		Name:	dbo.usp_load_lkp_ELTO_OB_rejected
	**		Desc:	This proc loads rejected data into [LKP_ELTO_OB_RejectedRep] from source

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

    --Temp table will load all the details required for filters such as Lead/Follow, Agreement type etc
    IF OBJECT_ID('tempdb..#filterpolicy') IS NOT NULL
        DROP TABLE #filterpolicy;
    SELECT *
    INTO #filterpolicy
    FROM
    (
        SELECT PO.sPolicyReference,
               assrd.sCompanyName,
               PA.bOurLead,
               ts.sCode AS LOB,
               tmp.sTypeOfMasterPolicy,
               -- add status
               ESM.sEntityStateMember
        FROM SRC_LLOYDS_DB.dbo.PolicyFolder PF
            INNER JOIN SRC_LLOYDS_DB.dbo.Policy PO
                ON PF.lPolicyFolderKey = PO.lPolicyFolderKey
            INNER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA
                ON PO.lActivePolicyActivityKey = PA.lPolicyActivityKey
            INNER JOIN
            (
                SELECT lPolicySectionKey,
                       lPolicyActivityKey,
                       lTypeOfSectionKey,
                       lPSTypeOfPeriodKey AS lTypeOfPeriodKey,
                       lTypeOfCoverageKey,
                       PSh.ltypeofMasterPolicyKey
                FROM SRC_LLOYDS_DB.dbo.PolicySection PSh
            ) PS
                ON PA.lPolicyActivityKey = PS.lPolicyActivityKey
            LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfMasterPolicy tmp
                ON tmp.lTypeOfMasterPolicyKey = PF.lTypeOfMasterPolicyKey
            INNER JOIN SRC_LLOYDS_DB.dbo.TypeOfSection ts
                ON ts.lTypeOfSectionKey = PS.lTypeOfSectionKey
            --AND ts.scode = 'C1T'
            INNER JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS
                ON EIS.lInstanceKey = PO.lActivePolicyActivityKey
            INNER JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM
                ON ESM.lEntityStateMemberKey = EIS.lEntityStateMemberKey
            LEFT JOIN SRC_LLOYDS_DB.dbo.Contact Leader1
                ON PA.lLeaderContactKey = Leader1.lContactKey
            LEFT JOIN SRC_LLOYDS_DB.dbo.Contact Leader2
                ON PA.lLeader2ContactKey = Leader2.lContactKey
            LEFT JOIN SRC_LLOYDS_DB.dbo.Contact assrd
                ON PA.lOriginalInsuredContactKey = assrd.lContactKey
        WHERE EIS.lEntityKey = 611
    ) aa;


    TRUNCATE TABLE [EDW_PREPROD].[dbo].[LKP_ELTO_OB_RejectedRep];

    INSERT INTO [EDW_PREPROD].[dbo].[LKP_ELTO_OB_RejectedRep]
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
    --Fetch the Assured information 
    SELECT DISTINCT
           LEFT(ps.sSectionReference, LEN(ps.sSectionReference) - 1) AS PolicyReference,
           ps.sUMR AS 'Broker_Reference_Number',
           '' AS PolicyName,
           CONVERT(DATE, pol.dtPeriodFrom) Cover_StartDate,
           CONVERT(DATE, pol.dtPeriodTo) Cover_EndDate,
           '1900-01-01' AS sCover_StartDate,
           '1900-01-01' AS sCover_EndDate,
           'P' AS PolicyType,
           pss.sLegalName assuredName,
           pss.sERNExempt Assured_ERNExempt,
           pss.sEmploymentNumber Assured_EmployeeNumber,
           '' SubsidiaryName,
           '' Subsidiary_ERNExempt,
           '' Subsidiary_EmployeeNumber,
           '' AS SubsidiaryAddress,
           ISNULL(REPLACE(   CASE
                                 WHEN LTRIM(RTRIM(ISNULL(pss.sAddressLine1, ''))) = '' THEN
                                     ''
                                 ELSE
                                     LTRIM(RTRIM(pss.sAddressLine1)) + ', '
                             END + CASE
                                       WHEN LTRIM(RTRIM(ISNULL(pss.sAddressLine2, ''))) = '' THEN
                                           ''
                                       ELSE
                                           LTRIM(RTRIM(pss.sAddressLine2)) + ', '
                                   END + CASE
                                             WHEN LTRIM(RTRIM(ISNULL(pss.sTownCity, ''))) = '' THEN
                                                 ''
                                             ELSE
                                                 LTRIM(RTRIM(pss.sTownCity)) + ', '
                                         END + CASE
                                                   WHEN LTRIM(RTRIM(ISNULL(pss.sCountry, ''))) = '' THEN
                                                       ''
                                                   ELSE
                                                       LTRIM(RTRIM(pss.sCountry)) + ', '
                                               END + CASE
                                                         WHEN LTRIM(RTRIM(ISNULL(pss.sZip, ''))) = '' THEN
                                                             ''
                                                         ELSE
                                                             LTRIM(RTRIM(pss.sZip))
                                                     END,
                             ', ,',
                             ', '
                         ),
                  ''
                 ) AS AssuredAddress,
           --CONCAT(pss.sAddressLine1, ' ,', pss.sAddressLine2, ' ,', pss.sTownCity, ' ,', pss.sCountry, ' ,', pss.sZip) AS AssuredAddress,
           TRC.sCode AS LOB,
           CASE
               WHEN (pol.lTypeofMasterPolicyKey IS NULL)
                    AND (ps.ltypeofMasterPolicyKey = 1) THEN
                   'OPEN MARKET'
               ELSE
                   pssfil.sTypeOfMasterPolicy
           END AS AgreementType,
           '' AS Primary_Excess,
           CASE
               WHEN pssfil.bOurLead = '-1' THEN
                   'Lead'
               WHEN pssfil.bOurLead = '0' THEN
                   'Follow'
               ELSE
                   ''
           END AS 'Lead_Follow',
           mop.sClientMOP AS Reinsurance,
           dExcessOf AS Attachment,
           sEntityStateMember AS 'status',
           pol.dtCancel AS CancellationDate,
           --zctry.sCountry AS country,
		     pmdrel.sCountry AS country,
           'OpenBox' AS policysource,
           '' AS LineNumber,
           '' AS LocationID,
           0 AS vipr_cnt,
           '1900-01-01' AS bordereaux_period,
           '1900-01-01' AS upload_date,
           0 AS uploadid
    --assrd.sTypeOfMasterPolicy
    FROM SRC_LLOYDS_DB.dbo.PolicySection ps
        INNER JOIN SRC_LLOYDS_DB.dbo.Policy pol
            ON ps.lPolicyKey = pol.lPolicyKey
               AND ps.lPolicyActivityKey = pol.lActivePolicyActivityKey -- current versio
        JOIN SRC_LLOYDS_DB.dbo.PolicySectionSubsidiary pss
            ON pss.lPolicySectionKey = ps.lPolicySectionKey
        JOIN SRC_LLOYDS_DB.dbo.ZoneCountry zctry
            ON ps.lTypeOfGeographicAreaKey = zctry.lCountryKey
				left	JOIN SRC_LLOYDS_DB.dbo.PMDRel pmdrel ON ps.lRiskExposureLocationKey = pmdrel.lPMDRelKey
        LEFT OUTER JOIN #filterpolicy pssfil
            ON pssfil.sPolicyReference = LEFT(ps.sSectionReference, LEN(ps.sSectionReference) - 1)
        LEFT JOIN SRC_LLOYDS_DB.dbo.PolicySectionRCCSplit Rcc
            ON Rcc.lPolicySectionKey = ps.lPolicySectionKey
        LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfRiskCode TRC
            ON Rcc.lTypeOfRCCKey = TRC.lTypeOfRiskCodeKey
        LEFT JOIN SRC_LLOYDS_DB.dbo.ClientMOP mop
            ON mop.lClientMOPKey = ps.lTypeOfPlacementKey
    WHERE --TRC.sCode = 'W3'
        pss.sAssuredSubsidiary = 'Assured' --riskcode
    UNION
    --Fetch the Subsidiary information
    SELECT DISTINCT
           LEFT(ps.sSectionReference, LEN(ps.sSectionReference) - 1) AS PolicyReference,
           ps.sUMR AS 'Broker_Reference_Number',
           '' AS PolicyName,
           CONVERT(DATE, pol.dtPeriodFrom) Cover_StartDate,
           CONVERT(DATE, pol.dtPeriodTo) Cover_EndDate,
           '1900-01-01' AS sCover_StartDate,
           '1900-01-01' AS sCover_EndDate,
           'P' AS PolicyType,
           '' assuredName,
           '' Assured_ERNExempt,
           '' Assured_EmployeeNumber,
           pss.sLegalName SubsidiaryName,
           pss.sERNExempt Subsidiary_ERNExempt,
           pss.sEmploymentNumber Subsidiary_EmployeeNumber,
           --  CONCAT(pss.sAddressLine1, ' ,', pss.sAddressLine2, ' ,', pss.sTownCity, ' ,', pss.sCountry, ' ,', pss.sZip) AS SubsidiaryAddress,
           ISNULL(REPLACE(   CASE
                                 WHEN LTRIM(RTRIM(ISNULL(pss.sAddressLine1, ''))) = '' THEN
                                     ''
                                 ELSE
                                     LTRIM(RTRIM(pss.sAddressLine1)) + ', '
                             END + CASE
                                       WHEN LTRIM(RTRIM(ISNULL(pss.sAddressLine2, ''))) = '' THEN
                                           ''
                                       ELSE
                                           LTRIM(RTRIM(pss.sAddressLine2)) + ', '
                                   END + CASE
                                             WHEN LTRIM(RTRIM(ISNULL(pss.sTownCity, ''))) = '' THEN
                                                 ''
                                             ELSE
                                                 LTRIM(RTRIM(pss.sTownCity)) + ', '
                                         END + CASE
                                                   WHEN LTRIM(RTRIM(ISNULL(pss.sCountry, ''))) = '' THEN
                                                       ''
                                                   ELSE
                                                       LTRIM(RTRIM(pss.sCountry)) + ', '
                                               END + CASE
                                                         WHEN LTRIM(RTRIM(ISNULL(pss.sZip, ''))) = '' THEN
                                                             ''
                                                         ELSE
                                                             LTRIM(RTRIM(pss.sZip))
                                                     END,
                             ', ,',
                             ', '
                         ),
                  ''
                 ) AS SubsidiaryAddress,
           '' AS AssuredAddress,
           TRC.sCode AS LOB,
           CASE
               WHEN (pol.lTypeofMasterPolicyKey IS NULL)
                    AND (ps.ltypeofMasterPolicyKey = 1) THEN
                   'OPEN MARKET'
               ELSE
                   pssfil.sTypeOfMasterPolicy
           END AS AgreementType,
           '' AS Primary_Excess,
           CASE
               WHEN pssfil.bOurLead = '-1' THEN
                   'Lead'
               WHEN pssfil.bOurLead = '0' THEN
                   'Follow'
               ELSE
                   ''
           END AS 'Lead_Follow',
           mop.sClientMOP AS Reinsurance,
           dExcessOf AS Attachment,
           sEntityStateMember AS 'status',
           pol.dtCancel AS CancellationDate,
           --zctry.sCountry AS country,
		    pmdrel.sCountry AS country,
           'OpenBox' AS policysource,
           '' AS LineNumber,
           '' AS LocationID,
           0 AS vipr_cnt,
           '1900-01-01' AS bordereaux_period,
           '1900-01-01' AS upload_date,
           0 AS uploadid
    --assrd.sTypeOfMasterPolicy
    FROM SRC_LLOYDS_DB.dbo.PolicySection ps
        INNER JOIN SRC_LLOYDS_DB.dbo.Policy pol
            ON ps.lPolicyKey = pol.lPolicyKey
               AND ps.lPolicyActivityKey = pol.lActivePolicyActivityKey -- current versio
        JOIN SRC_LLOYDS_DB.dbo.PolicySectionSubsidiary pss
            ON pss.lPolicySectionKey = ps.lPolicySectionKey
        JOIN SRC_LLOYDS_DB.dbo.ZoneCountry zctry
            ON ps.lTypeOfGeographicAreaKey = zctry.lCountryKey
				left	JOIN SRC_LLOYDS_DB.dbo.PMDRel pmdrel ON ps.lRiskExposureLocationKey = pmdrel.lPMDRelKey
        LEFT OUTER JOIN #filterpolicy pssfil
            ON pssfil.sPolicyReference = LEFT(ps.sSectionReference, LEN(ps.sSectionReference) - 1)
        LEFT JOIN SRC_LLOYDS_DB.dbo.PolicySectionRCCSplit Rcc
            ON Rcc.lPolicySectionKey = ps.lPolicySectionKey
        LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfRiskCode TRC
            ON Rcc.lTypeOfRCCKey = TRC.lTypeOfRiskCodeKey
        LEFT JOIN SRC_LLOYDS_DB.dbo.ClientMOP mop
            ON mop.lClientMOPKey = ps.lTypeOfPlacementKey
    WHERE --TRC.sCode = 'W3'
        pss.sAssuredSubsidiary = 'Subsidiary'
    UNION
    --Fetch the policies which doesn't have assured or subsidiary information
    SELECT DISTINCT
           LEFT(ps.sSectionReference, LEN(ps.sSectionReference) - 1) AS PolicyReference,
           ps.sUMR AS 'Broker_Reference_Number',
           '' AS PolicyName,
           CONVERT(DATE, pol.dtPeriodFrom) Cover_StartDate,
           CONVERT(DATE, pol.dtPeriodTo) Cover_EndDate,
           '1900-01-01' AS sCover_StartDate,
           '1900-01-01' AS sCover_EndDate,
           'P' AS PolicyType,
           '' assuredName,
           '' Assured_ERNExempt,
           '' Assured_EmployeeNumber,
           '' SubsidiaryName,
           '' Subsidiary_ERNExempt,
           '' Subsidiary_EmployeeNumber,
           '' AS SubsidiaryAddress,
           '' AS AssuredAddress,
           TRC.sCode AS LOB,
           CASE
               WHEN (pol.lTypeofMasterPolicyKey IS NULL)
                    AND (ps.ltypeofMasterPolicyKey = 1) THEN
                   'OPEN MARKET'
               ELSE
                   pssfil.sTypeOfMasterPolicy
           END AS AgreementType,
           '' AS Primary_Excess,
           CASE
               WHEN pssfil.bOurLead = '-1' THEN
                   'Lead'
               WHEN pssfil.bOurLead = '0' THEN
                   'Follow'
               ELSE
                   ''
           END AS 'Lead_Follow',
           mop.sClientMOP AS Reinsurance,
           dExcessOf AS Attachment,
           sEntityStateMember AS 'status',
           pol.dtCancel AS CancellationDate,
           --zctry.sCountry AS country,
		    pmdrel.sCountry AS country,
           'OpenBox' AS policysource,
           '' AS LineNumber,
           '' AS LocationID,
           0 AS vipr_cnt,
           '1900-01-01' AS bordereaux_period,
           '1900-01-01' AS upload_date,
           0 AS uploadid
    --assrd.sTypeOfMasterPolicy
    FROM SRC_LLOYDS_DB.dbo.PolicySection ps
        INNER JOIN SRC_LLOYDS_DB.dbo.Policy pol
            ON ps.lPolicyKey = pol.lPolicyKey
               AND ps.lPolicyActivityKey = pol.lActivePolicyActivityKey -- current versio
        LEFT JOIN SRC_LLOYDS_DB.dbo.PolicySectionSubsidiary pss
            ON pss.lPolicySectionKey = ps.lPolicySectionKey
        JOIN SRC_LLOYDS_DB.dbo.ZoneCountry zctry
            ON ps.lTypeOfGeographicAreaKey = zctry.lCountryKey
				left	JOIN SRC_LLOYDS_DB.dbo.PMDRel pmdrel ON ps.lRiskExposureLocationKey = pmdrel.lPMDRelKey
        LEFT OUTER JOIN #filterpolicy pssfil
            ON pssfil.sPolicyReference = LEFT(ps.sSectionReference, LEN(ps.sSectionReference) - 1)
        LEFT JOIN SRC_LLOYDS_DB.dbo.PolicySectionRCCSplit Rcc
            ON Rcc.lPolicySectionKey = ps.lPolicySectionKey
        LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfRiskCode TRC
            ON Rcc.lTypeOfRCCKey = TRC.lTypeOfRiskCodeKey
        LEFT JOIN SRC_LLOYDS_DB.dbo.ClientMOP mop
            ON mop.lClientMOPKey = ps.lTypeOfPlacementKey
    WHERE -- TRC.sCode = 'W3'

        (
            pss.sAssuredSubsidiary IS NULL
            OR pss.sAssuredSubsidiary = ''
        );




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
