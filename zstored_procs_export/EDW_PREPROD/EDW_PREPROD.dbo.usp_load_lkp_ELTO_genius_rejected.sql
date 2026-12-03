-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_lkp_ELTO_genius_rejected



CREATE PROCEDURE [dbo].[usp_load_lkp_ELTO_genius_rejected]

AS


/*****************************************************************************
	**		Name:	dbo.usp_load_lkp_ELTO_genius_rejected
	**		Desc:	This proc loads rejected data into EDW_PREPROD.dbo.LKP_ELTO_Genius_RejectedRep from source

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

    -- FINAL Table 
    TRUNCATE TABLE [EDW_PREPROD].[dbo].[LKP_ELTO_Genius_RejectedRep];

    INSERT INTO [EDW_PREPROD].[dbo].[LKP_ELTO_Genius_RejectedRep]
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
    SELECT DISTINCT
           LTRIM(RTRIM(MAPORF))COLLATE Latin1_General_CI_AI AS PolicyReference,
           CASE
               WHEN TRIM(zuma.MAMAPC) IN ( 'CASTCQ', 'CASTC', 'CASTCM', 'CEARSB', 'CEAR', 'MARISB', 'MARI' ) THEN
                   zuMY_BK.MYEDR1
               ELSE
                   zuMY_BK.MYEDR3
           END AS Broker_Reference_Number,
           MAMATI AS PolicyName,
           --MAICDT AS 'Cover Start Date',
           CONVERT(VARCHAR(10), CONVERT(DATETIME, CONVERT(VARCHAR(8), MAICDT + 19000000)), 101) AS 'Cover_StartDate',
           CONVERT(VARCHAR(10), CONVERT(DATETIME, CONVERT(VARCHAR(8), MAEKDT + 19000000)), 101) AS 'Cover_EndDate',
           '1900-01-01' AS 'sCover_StartDate',
           '1900-01-01' AS 'sCover_EndDate',
           CASE
               WHEN zuni.NINACD IS NOT NULL THEN
                   'C'
               ELSE
                   'P'
           END AS PolicyType,
           asdnc.NCLHNM AS AssuredName,
           CASE SUBSTRING(asdnarr.NRNRNR, 5, 1)
               WHEN 'Y' THEN
                   'Y'
               ELSE
                   'N'
           END AS Assured_ERNExempt,
           CASE
               WHEN SUBSTRING(asdnarr.NRNRNR, 5, 1) = 'N' THEN
                   CONVERT(VARCHAR(25), SUBSTRING(asdnarr.NRNRNR, 7, 25))
               ELSE
                   CONVERT(VARCHAR(25), '')
           END AS Assured_EmployeeNumber,
           subnc.NCLHNM AS SubsidiaryName,
           CASE SUBSTRING(subnarr.NRNRNR, 5, 1)
               WHEN 'Y' THEN
                   'Yes'
               ELSE
                   'No'
           END AS Subsidiary_ERNExempt,
           CASE
               WHEN SUBSTRING(subnarr.NRNRNR, 5, 1) = 'N' THEN
                   CONVERT(VARCHAR(25), SUBSTRING(subnarr.NRNRNR, 7, 25))
               ELSE
                   CONVERT(VARCHAR(25), '')
           END AS Subsidiary_EmployeeNumber,
           ISNULL(REPLACE(   CASE
                                 WHEN LTRIM(RTRIM(znad.ADADL1)) = '' THEN
                                     ''
                                 ELSE
                                     LTRIM(RTRIM(znad.ADADL1)) + ', '
                             END + CASE
                                       WHEN LTRIM(RTRIM(znad.ADADL2)) = '' THEN
                                           ''
                                       ELSE
                                           LTRIM(RTRIM(znad.ADADL2)) + ', '
                                   END + CASE
                                             WHEN LTRIM(RTRIM(znad.ADADL3)) = '' THEN
                                                 ''
                                             ELSE
                                                 LTRIM(RTRIM(znad.ADADL3)) + ', '
                                         END + CASE
                                                   WHEN LTRIM(RTRIM(znad.ADADL4)) = '' THEN
                                                       ''
                                                   ELSE
                                                       LTRIM(RTRIM(znad.ADADL4)) + ', '
                                               END + CASE
                                                         WHEN LTRIM(RTRIM(znad.ADADL5)) = '' THEN
                                                             ''
                                                         ELSE
                                                             LTRIM(RTRIM(znad.ADADL5)) + ', '
                                                     END + CASE
                                                               WHEN LTRIM(RTRIM(znad.ADQIAZ)) = '' THEN
                                                                   ''
                                                               ELSE
                                                                   LTRIM(RTRIM(znad.ADQIAZ))
                                                           END + CASE
                                                                     WHEN LTRIM(RTRIM(subarea.AAAADS)) = '' THEN
                                                                         ''
                                                                     ELSE
                                                                         ', ' + LTRIM(RTRIM(subarea.AAAADS))
                                                                 END,
                             ', ,',
                             ', '
                         ),
                  ''
                 ) AS SubsidiaryAddress,
           ISNULL(REPLACE(   CASE
                                 WHEN LTRIM(RTRIM(znadasd.ADADL1)) = '' THEN
                                     ''
                                 ELSE
                                     LTRIM(RTRIM(znadasd.ADADL1)) + ', '
                             END + CASE
                                       WHEN LTRIM(RTRIM(znadasd.ADADL2)) = '' THEN
                                           ''
                                       ELSE
                                           LTRIM(RTRIM(znadasd.ADADL2)) + ', '
                                   END + CASE
                                             WHEN LTRIM(RTRIM(znadasd.ADADL3)) = '' THEN
                                                 ''
                                             ELSE
                                                 LTRIM(RTRIM(znadasd.ADADL3)) + ', '
                                         END + CASE
                                                   WHEN LTRIM(RTRIM(znadasd.ADADL4)) = '' THEN
                                                       ''
                                                   ELSE
                                                       LTRIM(RTRIM(znadasd.ADADL4)) + ', '
                                               END + CASE
                                                         WHEN LTRIM(RTRIM(znadasd.ADADL5)) = '' THEN
                                                             ''
                                                         ELSE
                                                             LTRIM(RTRIM(znadasd.ADADL5)) + ', '
                                                     END + CASE
                                                               WHEN LTRIM(RTRIM(znadasd.ADQIAZ)) = '' THEN
                                                                   ''
                                                               ELSE
                                                                   LTRIM(RTRIM(znadasd.ADQIAZ))
                                                           END + CASE
                                                                     WHEN LTRIM(RTRIM(asdarea.AAAADS)) = '' THEN
                                                                         ''
                                                                     ELSE
                                                                         ', ' + LTRIM(RTRIM(asdarea.AAAADS))
                                                                 END,
                             ', ,',
                             ', '
                         ),
                  ''
                 ) AS AssuredAddress,
           zhc2.C2C2DS AS LOB,
           zhcv.CVV235 AS 'AgreementType',
           CASE
               WHEN TRIM(zuSF.SFSFV1) = 'E' THEN
                   'Excess'
               WHEN TRIM(zuSF.SFSFV1) = 'P' THEN
                   'Primary'
               ELSE
                   ''
           END AS Primary_Excess,
           zumy_afd.MYCO01 AS Lead_Follow,
           CASE
               WHEN TRIM(zuma.MAMA1V) = 'D' THEN
                   'Direct'
               ELSE
                   'Assumed'
           END AS 'Reinsurance',
           zuco_occ.CORAAM AS Attachment,
           TRIM(MstSts.RTSSDS) AS Status,
           '' AS CancellationDate,
          -- area.AAAASD AS country,
		  zusf.SFA2CD AS country,
           'Genius' AS policysource,
           '' AS LineNumber,
           '' AS LocationID,
           0 AS vipr_cnt,
           '1900-01-01' AS bordereaux_period,
           '1900-01-01' AS upload_date,
           0 AS uploadid
    FROM SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
        JOIN SRC_GENIUS_DB.dbo.ZHAADF00_Area area
            ON zuma.MACYOR = area.AAAACD
        LEFT JOIN SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail BrokerNm
            ON zuma.MABRNC = BrokerNm.NCNACD
        JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail AS zuSF
            ON zuma.MAMANU = zuSF.SFMANU
               AND zuma.MAMASE = zuSF.SFMASE
        LEFT JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco_occ
            ON (zuSF.SFMANU = zuco_occ.COMANU)
               AND (zuSF.SFMASE = zuco_occ.COMASE)
               AND (zuco_occ.COCTCO = 'OCC')
               AND (zuSF.SFSDSQ = zuco_occ.COSDSQ)
        LEFT JOIN SRC_GENIUS_DB.dbo.ZHC2DF00_Class2 zhc2
            ON (zuSF.SFC2CD = zhc2.C2C2CD)
        --------------------------------------------------------------------------------
        LEFT JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage AS zuCO_BK
            ON zuSF.SFMANU = zuCO_BK.COMANU
               AND zuSF.SFMASE = zuCO_BK.COMASE
               AND zuSF.SFRKRS = zuCO_BK.CORKRS
               AND zuSF.SFSDSQ = zuCO_BK.COSDSQ
               AND zuCO_BK.COCTCO = CASE
                                        WHEN TRIM(zuma.MAMAPC) IN ( 'CASG', 'CASGQ', 'CASTC', 'CASTCQ', 'CASTCM',
                                                                    'CASHL', 'CASHLQ', 'CEAR', 'CEARSB', 'MARI',
                                                                    'MARISB', 'PROPG'
                                                                  ) THEN
                                            'DATA'
                                        ELSE
                                            'OCC'
                                    END
        LEFT JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zuMO_BK
            ON zuCO_BK.COMANU = zuMO_BK.M0MANU
               AND zuCO_BK.COMASE = zuMO_BK.M0MASE
               AND zuCO_BK.CORKRS = zuMO_BK.M0RKRS
               AND zuCO_BK.COSDSQ = zuMO_BK.M0SDSQ
               AND zuCO_BK.COCVSQ = zuMO_BK.M0CVSQ
        LEFT JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zuMY_BK
            ON zuMO_BK.M0EDSG = zuMY_BK.MYEDSG
        --------------------------------------------------------------------------------
        LEFT JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco
            ON (zuSF.SFMANU = zuco.COMANU)
               AND (zuSF.SFMASE = zuco.COMASE)
               AND (zuco.COCTCO = 'BNDR')
        LEFT JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zuMO
            ON zuco.COMANU = zuMO.M0MANU
               AND zuco.COMASE = zuMO.M0MASE
               AND zuco.CORKRS = zuMO.M0RKRS
               AND zuco.COSDSQ = zuMO.M0SDSQ
               AND zuco.COCVSQ = zuMO.M0CVSQ
        LEFT JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zuMY
            ON zuMO.M0EDSG = zuMY.MYEDSG
        LEFT JOIN SRC_GENIUS_DB.dbo.ZHCVDF00 zhcv
            ON (zuMY.MYCO01 = zhcv.CVV243)
               AND (zhcv.CVVG01 = 'BD') -- Policy_Type_Desc
        --------------------------------------------------
        LEFT JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco_afd
            ON (zuSF.SFMANU = zuco_afd.COMANU)
               AND (zuSF.SFMASE = zuco_afd.COMASE)
               AND (zuco_afd.COCTCO = 'AFLD')
        LEFT JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0_afd
            ON (zuco_afd.COMANU = zum0_afd.M0MANU)
               AND (zuco_afd.COMASE = zum0_afd.M0MASE)
               AND (zuco_afd.CORKRS = zum0_afd.M0RKRS)
               AND (zuco_afd.COSDSQ = zum0_afd.M0SDSQ)
               AND (zuco_afd.COCVSQ = zum0_afd.M0CVSQ)
        --changed inner to left while testing
        LEFT JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy_afd
            ON (zum0_afd.M0EDSG = zumy_afd.MYEDSG)
        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name asdname
            ON zuma.MAPNSN = asdname.NANACD
        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNQDF00 asdnq
            ON asdnq.NQNACD = asdname.NANACD
        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail asdnc
            ON asdnc.NCNACD = asdnq.NQNACD
               AND asdnc.NCNQSQ = asdnq.NQNQSQ
        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement zuni
            ON zuni.NIMANU = MAMANU
               AND zuni.NIMASE = MAMASE
               AND zuni.NINUCD = 'sub'
        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name subname
            ON NINACD = subname.NANACD
        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNQDF00 subnq
            ON subnq.NQNACD = subname.NANACD
        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail subnc
            ON subnc.NCNACD = subnq.NQNACD
               AND subnc.NCNQSQ = subnq.NQNQSQ
        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNZDF00_NametoAddress subname2
            ON subname2.NZNACD = subname.NANACD
        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNAQDF00_AddressHeader subname3
            ON subname3.AQADCD = subname2.NZADCD
        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHAADF00_Area subarea
            ON subarea.AAAACD = subname3.AQA2CD
        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine subnarr
            ON subname.NANRGU = subnarr.NRNRGU
        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNADDF00_PostalAddress znad
            ON znad.ADADCD = AQADCD
        --asd
        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine asdnarr
            ON asdname.NANRGU = asdnarr.NRNRGU
        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNZDF00_NametoAddress asdname2
            ON asdname2.NZNACD = asdname.NANACD
        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNAQDF00_AddressHeader asdname3
            ON asdname3.AQADCD = asdname2.NZADCD
        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHAADF00_Area asdarea
            ON asdarea.AAAACD = asdname3.AQA2CD
        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNADDF00_PostalAddress znadasd
            ON znadasd.ADADCD = asdname3.AQADCD
        INNER JOIN SRC_GENIUS_DB.dbo.ZHRTDF00_MasterStatus AS MstSts
            ON zuma.MASSCD = MstSts.RTSSCD
    WHERE -- zuSF.SFC2CD = 'C1T' --lob 
        --AND zhcv.CVV243 IN ( '1', '7' ) --AgreementType
        zuma.MAMAI1 = '1'; --Policy data
    -- AND zuMY_afd.MYCO01 is NULL -- Lead/Follow
    --AND area.AAAASD IN ('ATLANTIC','Cleveland','EUROPE','MICRO FED','MIDWEST','Misc/Incidental','N CENTRAL','N EUROPE','NORTH ISLAND -','Please Change','UK & IRELAND','WEST','WW EX EUR & USA','WW EX USA',
    --'WW INC USA',
    --'WWIDE MARINE') --country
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

