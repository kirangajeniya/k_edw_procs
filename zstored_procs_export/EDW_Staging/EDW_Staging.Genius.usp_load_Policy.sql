-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_Policy



--killed after 37 minutes - due to CTEs, making these temp tables reduced the run time to 23 seconds
-- temp tables have duplicates in many cases but the 
-- EXEC [EDW_Staging].[Genius].[usp_load_Policy]

CREATE   PROCEDURE  [Genius].[usp_load_Policy]
AS

/*************************************************************************************************
**		Date:		    Author:					Description:
**		----------	------------	    ---------------------------------------
**		04/29/2020	RMG				    Created the stored proc
**		05/10/2022	Sonal Pathak        SD-178311 start populating EXP_DATE_GEN_WARRANTIES column
**      12/19/2023	Robert McGonigle    Moved SD-249673 'Set Maintenance Period' change here from 
**                                      SRC_DRW_DB.SSIS.usp_DRW_Att_Plcy_Drw_Map_Policy_DRW.
**		07/01/2025	Seva Posviatenko	RPT-24 (SD-319739) Improving the policy form code population
**    07/17/2025	  Robert McGonigle    DENG-149 Prevent NULLs in POLICYSUBPRODUCT field. 
**
**************************************************************************************************/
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

    DECLARE @NumberOfdays INT
    SET @NumberOfdays = ( SELECT    control_value_int
                          FROM      EDW_PREPROD.edw2.build_control
                          WHERE     control_name = 'edw2_genius_days_to_stage'
                        );

    DECLARE @source_key TINYINT;
    SELECT  @source_key = source_key
    FROM    Insight.dbo.sources
    WHERE   source_name = 'genius';

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##Hash_Deduction') )
                DROP TABLE ##Hash_Deduction;

            --- HAS SORT - ill-defined business rules around this, AVG is a bit of a fudge
            SELECT  DDMANU ,
                    DDMASE , 
--DDDDCD, 
                    AVG(DDDDPC) AS DDDDPC
            INTO    ##Hash_Deduction
            FROM    SRC_GENIUS_DB.dbo.ZUDDDF00_Deduction DED
            WHERE   DDDDCD = '%BROK'
            GROUP BY DDMANU ,
                    DDMASE
            ORDER BY 1 ,
                    2

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##Hash_RSCBroker') )
                DROP TABLE ##Hash_RSCBroker;

            --- HAS SORT
            SELECT  NINACD ,
                    NINUCD ,
                    NIMANU ,
                    NIMASE
            INTO    ##Hash_RSCBroker
            FROM    SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement
            WHERE   NINUCD = 'RSO';

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##Hash_Reassured') )
                DROP TABLE ##Hash_Reassured;
            
            --- HAS SORT
            SELECT  NINACD ,
                    NIMANU ,
                    NIMASE ,
                    NINIMS ,
                    NINITP
            INTO    ##Hash_Reassured
            FROM    SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement
            WHERE   NINITP = '9'
                    AND NINIMS = '1';

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##Hash_PolicyEvent') )
                DROP TABLE ##Hash_PolicyEvent;

            --- HAS SORT
            SELECT  EVMANU ,
                    EVMASE ,
                    EVPEN2
            INTO    ##Hash_PolicyEvent
            FROM    SRC_GENIUS_DB.dbo.ZUEVDF00_PolicyEvent;

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##Hash_Terms') )
                DROP TABLE ##Hash_Terms;

            --- HAS SORT
            SELECT  TRMANU ,
                    TRMASE ,
                    TRTRDC ,
                    TRNOIN ,
                    TRFRCD
            INTO ##Hash_Terms
            FROM    SRC_GENIUS_DB.dbo.ZUTRDF00_Terms;

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##Hash_SectionDetail_All') )
                DROP TABLE ##Hash_SectionDetail_All;

            --- HAS SORT
            --getting multiple records per policy here
            SELECT   DISTINCT
                    SD2.SFMANU ,
                    SD2.SFMASE ,
                    SD2.SFRKRS ,
                    SD2.SFSDSQ ,
                    SFC1CD ,
                    RTRIM(LTRIM(SFC2CD)) AS SFC2CD ,
                    SFC3CD
            INTO ##Hash_SectionDetail_All
            FROM    SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail SD2
                    JOIN ( SELECT   SFMANU ,
                                    SFMASE ,
                                    MIN(SFSDSQ) AS SFSDSQ ,
                                    MIN(SFRKRS) AS SFRKRS
                           FROM     SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail SD1
                           GROUP BY SFMANU ,
                                    SFMASE
                         ) SD1 ON SD1.SFMANU = SD2.SFMANU
                                  AND SD1.SFMASE = SD2.SFMASE
                                  AND SD1.SFRKRS = SD2.SFRKRS
                                  --AND SD1.SFSDSQ = SD2.SFSDSQ
            WHERE   SD2.SFPRCO NOT IN ( 'CASTCQ', 'CASTC' )
            UNION
--for our CAST products, we want a different result
            SELECT   DISTINCT
                    SD2.SFMANU ,
                    SD2.SFMASE ,
                    SD2.SFRKRS ,
                    SD2.SFSDSQ ,
                    SFC1CD ,
                    RTRIM(LTRIM(SFC2CD)) AS SFC2CD ,
                    SFC3CD
--INTO #sd
            FROM    SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail SD2
                    JOIN ( SELECT   SFMANU ,
                                    SFMASE ,
                                    MAX(SFSDSQ) AS SFSDSQ ,
                                    MAX(SFRKRS) AS SFRKRS
                           FROM     SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail SD1
                           GROUP BY SFMANU ,
                                    SFMASE
                         ) SD1 ON SD1.SFMANU = SD2.SFMANU
                                  AND SD1.SFMASE = SD2.SFMASE
                                  AND SD1.SFRKRS = SD2.SFRKRS
                                  --AND SD1.SFSDSQ = SD2.SFSDSQ
            WHERE   SD2.SFPRCO IN ( 'CASTCQ', 'CASTC' )

/*SELECT   DISTINCT 
SFMANU, SFMASE, SFRKRS, 
(SELECT MIN(SFSDSQ) FROM ZUSFDF00_SectionDetail SD1 WHERE 
SD1.SFMANU = SD2.SFMANU AND SD1.SFMASE = SD2.SFMASE AND SD1.SFRKRS = SD2.SFRKRS
) SFSDSQ,
SFC1CD, 
rtrim(ltrim(SFC2CD)) as SFC2CD, 
SFC3CD
FROM         ZUSFDF00_SectionDetail SD2
*/

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##Hash_SectionDetail') )
                DROP TABLE ##Hash_SectionDetail;

            SELECT  SFMANU ,
                    SFMASE ,
                    SFC1CD ,
                    SFC2CD ,
                    SFC3CD
            INTO    ##Hash_SectionDetail
            FROM    ( SELECT    SFMANU ,
                                SFMASE ,
                                SFRKRS ,
                                SFSDSQ ,
                                SFC1CD ,
                                SFC2CD ,
                                SFC3CD ,
                                RANK() OVER ( PARTITION BY SFMANU, SFMASE ORDER BY SFSDSQ DESC ) AS Rank
                      FROM      ##Hash_SectionDetail_All
                    ) l
            WHERE   Rank = 1 



            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##hashADMITTED') )
                DROP TABLE ##hashADMITTED;
  
            --- HAS SORT
            --only a handful of records with multiple admitted flags - worth chasing?
            SELECT PolicyNumber ,
                   ProductCode ,
                   PolicyCode ,
                   MasterNumber ,
                   MasterSequence ,
                   CoverageCode ,
                   MAX(AdmittedFlag) AS AdmittedFlag
            INTO    ##hashADMITTED
            FROM (
            SELECT DISTINCT LTRIM(RTRIM(ZUMA.MAPORF)) AS PolicyNumber ,
                    LTRIM(RTRIM(mamapc)) AS ProductCode ,
                    LTRIM(RTRIM(ZUCE.CEMANU)) + LTRIM(RTRIM(ZUCE.CEMASE)) AS PolicyCode ,
                    LTRIM(RTRIM(ZUCE.CEMANU)) AS MasterNumber ,
                    LTRIM(RTRIM(ZUCE.CEMASE)) AS MasterSequence ,
                    LTRIM(RTRIM(ZUCE.CECTCO)) AS CoverageCode ,
                    CASE WHEN LTRIM(RTRIM(ZUMZDF00.MZCO04)) = ''
                         THEN 'Uncoded'
                         ELSE LTRIM(RTRIM(ZUMZDF00.MZCO04))
                    END AS AdmittedFlag
            FROM    SRC_GENIUS_DB.dbo.ZHAVDF00_Value
                    RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement ZUCE
                    INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section ZUSK ON ZUCE.CEMANU = ZUSK.SKMANU
                                                        AND ZUCE.CEMASE = ZUSK.SKMASE
                                                        AND ZUCE.CERKRS = ZUSK.SKRKRS
                    INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA ON ZUCE.CEMANU = ZUMA.MAMANU
                                                       AND ZUCE.CEMASE = ZUMA.MAMASE ON ZHAVDF00_Value.AVVLCD = ZUCE.CECV1L
                                                              AND ZHAVDF00_Value.AVAVCD = ZUCE.CECV1F
                    LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 ON ZUCE.CEMANU = ZUM0DF00.M0MANU
                                                AND ZUCE.CEMASE = ZUM0DF00.M0MASE
                                                AND ZUCE.CERKRS = ZUM0DF00.M0RKRS
                                                AND ZUCE.CESDSQ = ZUM0DF00.M0SDSQ
                                                AND ZUCE.CECVSQ = ZUM0DF00.M0CVSQ
                    LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHCVDF00
                    RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZUMZDF00 ON ZHCVDF00.CVV243 = ZUMZDF00.MZCO01 ON ZUM0DF00.M0EDSG = ZUMZDF00.MZEDSG
                                                              AND ZUCE.CEEDNO = ZUMZDF00.MZVENM
                    LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHKTDF00_CoverageType ZHKT ON ZHKT.KTCTCO = ZUCE.CECTCO
                    LEFT OUTER JOIN EDW_Staging.genius.Narrative ZNNRDF00 ON ZNNRDF00.NarrativeGroupCode = ZUCE.CECVNG
            WHERE   ( mamapc = 'casgu'
                      AND cectco = 'data'
                    )
                    OR ( mamapc = 'caspu'
                         AND cectco = 'OCC'
                       )
            ) l GROUP BY PolicyNumber ,
                   ProductCode ,
                   PolicyCode ,
                   MasterNumber ,
                   MasterSequence ,
                   CoverageCode

---------------------------------------------------------------------
---  START StgPolicy_00_CDC DFT


--SELECT * FROM ##res WHERE PolicyRenewalOf LIKE '%PREMIUM'

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##hrizn') )
                DROP TABLE ##hrizn;

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##hrizn2') )
                DROP TABLE ##hrizn2;
--;
--WITH    hrizn
--          AS (
           -- this is fast
           SELECT   mst.MAPORF AS Master_Reference ,
                        CAST(mst.MAMANU AS VARCHAR(6)) + '/'
                        + CAST(( mst.MAMASE ) AS VARCHAR(3)) AS PolicyID ,
                        --MAX(LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 14, 61)))) AS Additional_Field_Value
                        CASE WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 9, 4))) = '0022'
                             THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 14, 61)))
                             WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 13, 4))) = '0022'
                             THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 18, 61)))
                        END AS Horizon_ref ,
                        REPLACE(( LTRIM(RTRIM(CAST(( CASE WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              9, 4))) = '0010'
                                                          THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              14, 61)))
                                                          WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              13, 4))) = '0010'
                                                          THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              18, 61)))
                                                     END ) AS VARCHAR(17)))) ),
                                '/', '') AS PREMIUM_Policy_ref--need to check for /    
                        ,
                        CASE WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 9, 4))) = '0088'
                             THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 14, 61)))
                             WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 13, 4))) = '0088'
                             THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 18, 61)))
                        END AS OpenBox_ref
               INTO ##hrizn
               FROM     SRC_GENIUS_DB.dbo.ZUMADF00_Master AS mst
                        INNER JOIN SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail AS Company ON mst.MAPNSN = Company.NCNACD
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section AS sec ON mst.MAMANU = sec.SKMANU
                                                              AND mst.MAMASE = sec.SKMASE
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail AS secd ON sec.SKMANU = secd.SFMANU
                                                              AND sec.SKMASE = secd.SFMASE
                                                              AND sec.SKRKRS = secd.SFRKRS
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage AS cov ON secd.SFMANU = cov.COMANU
                                                              AND secd.SFMASE = cov.COMASE
                                                              AND secd.SFRKRS = cov.CORKRS
                                                              AND secd.SFSDSQ = cov.COSDSQ
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 AS ced ON cov.COMANU = ced.M0MANU
                                                              AND cov.COMASE = ced.M0MASE
                                                              AND cov.CORKRS = ced.M0RKRS
                                                              AND cov.COSDSQ = ced.M0SDSQ
                                                              AND cov.COCVSQ = ced.M0CVSQ
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 AS ext ON ced.M0EDSG = ext.MYEDSG
                        INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine AS nrr ON cov.COCVNG = nrr.NRNRGU
               WHERE    1 = 1
                        AND cov.COCTCO = 'AFLD'
                        AND ( LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 9, 4))) IN (
                              '0010', '0022', '0088' )
                              OR ( LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 13, 4))) IN (
                                   '0010', '0022', '0088' ) )
                            )
             --),
        --hrizn2
          --AS (
		--eliminate nulls where the policy has a horizon or premium reference
    --also fast
               SELECT   Master_Reference ,
                        PolicyID ,
                        MAX(Horizon_ref) AS Horizon_ref ,
                        MAX(PREMIUM_Policy_ref) AS PREMIUM_Policy_ref ,
                        MAX(OpenBox_ref) AS OpenBox_ref
               INTO ##hrizn2
               FROM     ##hrizn
               GROUP BY Master_Reference ,
                        PolicyID
             --)
    --
	
	DROP TABLE IF EXISTS ##PolForm

    SELECT 
			ROW_NUMBER() OVER(PARTITION BY cov.COMANU, cov.COMASE ORDER BY cov.COSDSQ ) AS RowNum,
			zume.MEMANU ,
            zume.MEMASE ,
			zume.MEPORF ,
			a.MYCO02 as PFCode
			INTO ##PolForm
    FROM      SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement zume
			LEFT JOIN SRC_GENIUS_DB.dbo.ZUCODF00_coverage cov on (zume.MEMANU = cov.COMANU) and (zume.MEMASE = cov.COMASE) AND cov.COCTCO = 'PREM' AND cov.COSDSQ = 1
			LEFT JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 b on cov.COMANU = b.M0MANU AND cov.COMASE = b.M0MASE AND cov.CORKRS = b.M0RKRS AND cov.COSDSQ = b.M0SDSQ AND cov.COCVSQ = b.M0CVSQ
			LEFT JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 a on b.M0EDSG = a.MYEDSG
    WHERE     TRIM(a.MYCO02) <> ''
			-- AND MEPORF IN ('TC33524/001') 

    --SELECT * FROM hrizn2 WHERE (PREMIUM_Policy_ref IS NOT NULL OR OpenBox_ref IS NOT NULL)

--SELECT 'NewPolicy_' + Master_Reference AS PolicyRenewalOf, COALESCE(OpenBox_ref, PREMIUM_Policy_ref) AS OldPolicyID FROM #hrizn 

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##res') )
                DROP TABLE ##res;

--performance of this is terrible...when using CTEs, temp tables much faster
SELECT  e2.TRFRCD ,
        e2.TRNOIN ,
        e2.TRTRDC ,
        T1.MEMANU ,
        T1.MEMASE ,
        a2.DDDDPC ,
        EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(b2.NINACD, '-9999') AS Company_RSCBrokerCode ,
        EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(c2.NINACD_H_Reassured,
                                                     '-9999') AS Company_ReAssuredCode ,
        EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(d2.EVPEN2, '-9999') AS ReasonCode ,
        EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(LTRIM(RTRIM(f2.SFC1CD))
                                                     + RTRIM(( LTRIM(f2.SFC2CD) )),
                                                     '-9999') AS SectionCode ,
        EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(f2.SFC3CD, '-9999') AS PUCCode ,
        CASE WHEN EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(T1.MEPRCO,
                                                              '-9999') IN (
                  'CASTCQ', 'CASTC' )
             THEN EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(f2.SFC3CD,
                                                              '-9999')
             ELSE EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(f2.SFC2CD,
                                                              '-9999')
        END AS LineOfBusinessCode ,

--EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(f2.SFC2CD,'-9999') as LineOfBusinessCode,
        CASE WHEN MEMANR = '2'
             THEN CASE WHEN MEMAI1 = 2 --quote
                            THEN CASE WHEN NULLIF(LTRIM(RTRIM(MEMARM)), '') IS NOT NULL
                                      THEN CAST(MEMARM AS VARCHAR(6)) + '/'
                                           + ( CASE WHEN ( MEMARS - 1 ) > 9
                                                    THEN '0'
                                                    ELSE '00'
                                               END )
                                           + CAST(( MEMARS - 1 ) AS VARCHAR(3))--)
                                      ELSE 'NewPolicy'
                                 END
                       ELSE
    --THEN (REPLACE(MEPORF, 'S', ''))
    --THEN --SUBSTRING(MEPORF, 2, (CHARINDEX('/', MEPORF) - 1)) +
    --CASE WHEN (SUBSTRING(MEPORF, (CHARINDEX('/', MEPORF) + 1), 3) - 1) > 9 THEN '0' ELSE '00' END
    --+ CAST( ((SUBSTRING(MEPORF, (CHARINDEX('/', MEPORF) + 1), 3) - 1)) AS VARCHAR(3))
    ----take the bit after the slash and subtract 1
    --ELSE (SUBSTRING(MEPORF, 1, (CHARINDEX('/', MEPORF))) + 
      --(CASE WHEN (MEMASE - 1) > 9 THEN '0' ELSE '00' END)
                            CAST(MEMANU AS VARCHAR(6)) + '/'
                            + ( CASE WHEN ( MEMASE - 1 ) > 9 THEN '0'
                                     ELSE '00'
                                END ) + CAST(( MEMASE - 1 ) AS VARCHAR(3))--)
                  END
             ELSE CASE WHEN h2.PolicyID IS NULL THEN 'NewPolicy'
                       ELSE ( 'NewPolicy_' + h2.PolicyID )
                  END
        END AS PolicyRenewalOf ,
        EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(g2.AdmittedFlag,
                                                     'Uncoded') AS AdmittedFlag ,
        T1.MEEDNO ,
        T1.MEMATI ,
        T1.MEPORF ,
        T1.MESRPC ,
        T1.MEDTLU ,
        T1.MEMANR ,
        T1.MEICDT ,
        T1.MEEKDT ,
        T1.MEMAWD ,
        T1.MEPNSN ,
        T1.MEBRNC ,
        EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(T1.MEDPCD, '-9999') AS Employee_UnderwriterCode ,
        T1.MECNCD ,
        T1.MEMALU ,
        T1.Expr1 ,
        T1.MESSCD ,
        T1.MEPRCO ,
        T1.MEMAI1 ,
        T1.MEMJCD ,
        T1.MEMABN ,
        T1.MECYOR ,
        T1.MEMA2W ,
        T1.MEMA2V ,
        T1.MEMAIO ,
        T1.MEMNCD ,
        T1.MEMADS ,
        T1.MEMADE ,
        T1.MEMAA2 ,
        T1.MEUWYR ,
        T1.MEMA1W ,
        T1.MEMA1V ,
        T1.MEMA3W ,
        T1.MEMA3V ,
        T1.MEMASK ,
        T1.MEMAAU ,
        T1.MEMAC1 ,
        T1.MEMAI2 ,
        T1.MEMAA1 ,
        T1.MEMAA3 ,
        EDW_Staging.dbo.udfOconv(T1.MEMADS) AS MasterEndorsementStartDate ,
        EDW_Staging.dbo.udfOconv(T1.MEMADE) AS MasterEndorsementEndDate ,
        EDW_Staging.dbo.udfOconv(T1.MEDTLU) AS LastUpdatedDate ,
        EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(T1.MEMALU, '-9999') AS Employee_UACode ,
        EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(T1.MEBRNC, '-9999') AS Company_BrokerCode ,
        EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(T1.MECNCD, '-9999') AS Company_InsuredCode ,
        EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(T1.MEPNSN, '-9999') AS Company_AssuredCode ,
        EDW_Staging.dbo.udfOconv(T1.MEICDT) AS PolicyInceptionDate ,
        EDW_Staging.dbo.udfOconv(T1.MEEKDT) AS PolicyExpiryDate ,
        EDW_Staging.dbo.udfOconv(T1.MEMAWD) AS PolicyWrittenDate ,
        EDW_Staging.dbo.udfOconv(T1.MEMADS) + ' ' + '00:' + RIGHT(T1.MEEDNO, 2)
        + ':00' AS Kalido_TransactionDateTime ,
        '20' + RIGHT(T1.MEUWYR, 2) AS UnderwritingYear ,
        EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(T1.MEMA3V, '-9999') AS PLCY_RENEW_BUS_CD ,  -- UPDATE this as the end of the table load?
        EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(T1.MEMA1V, '-9999') AS PLCY_ASSMD_DIRECT_CD ,
        EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(T1.MEMASK, '-9999') AS SKELETON_CD ,
        EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(T1.MEMAAU, '-9999') AS AUTH_CD ,
        EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(T1.MEMAC1, '-9999') AS DEPT_CD ,
        EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(T1.MEMAA3, '-9999') AS HQ_State ,
        EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(T1.MEMAA2, '-9999') AS HQ_Country ,
        EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(T1.MEMAA1, '-9999') AS HQ_Region ,
        EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(DATEDIFF(MONTH,
                                                              SUBSTRING(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), T1.MEICDT),
                                                              2, 6))), 4), 1,
                                                              2) + '/'
                                                              + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), T1.MEICDT),
                                                              2, 6))), 2)
                                                              + '/20'
                                                              + SUBSTRING(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), T1.MEICDT),
                                                              2, 6))), 1, 2),
                                                              SUBSTRING(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), T1.MEEKDT),
                                                              2, 6))), 4), 1,
                                                              2) + '/'
                                                              + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), T1.MEEKDT),
                                                              2, 6))), 2)
                                                              + '/20'
                                                              + SUBSTRING(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), T1.MEEKDT),
                                                              2, 6))), 1, 2)),
                                                     '-9999') AS PolicyTermCode,
		PFCode
INTO ##res
FROM    ( SELECT DISTINCT
                    MEMANU ,
                    MEMASE ,
                    MEEDNO ,
                    CASE WHEN RTRIM(MEMATI) = '' THEN 'Uncoded'
                         ELSE MEMATI
                    END MEMATI ,
                    MEPORF ,
                    MESRPC ,
                    MEDTLU ,
                    MEMANR ,
                    MEICDT ,
                    MEEKDT ,
                    MEMAWD ,
                    MEPNSN ,
                    MEBRNC ,
                    MEDPCD ,
                    MECNCD ,
                    MEMALU ,
                    Expr1 ,
                    MESSCD ,
                    MEPRCO ,
                    MEMAI1 ,
                    MEMJCD ,
                    ISNULL(map.SUNBranch, ' ') AS MEMABN ,
                    MECYOR ,
                    MEMA2W ,
                    MEMA2V ,
                    MEMAIO ,
                    MEMNCD ,
                    MEMADS ,
                    MEMADE ,
                    MEMAA2 ,
                    MEUWYR ,
                    MEMA1W ,
                    MEMA1V ,
                    MEMA3W ,
                    MEMA3V ,
                    MEMASK ,
                    MEMAAU ,
                    MEMAC1 ,
                    MEMAI2 ,
                    MEMAA1 ,
                    MEMAA3 ,
                    MEMARM ,
                    MEMARS ,
					PFCode
          FROM      ( SELECT    zume.MEMANU ,
                                zume.MEMASE ,
                                zume.MEEDNO ,
                                zume.MEMATI ,
                                zume.MEPORF ,
                                zume.MESRPC ,
                                zume.MEDTLU ,
                                zume.MEMANR ,
                                zume.MEICDT ,
                                zume.MEEKDT ,
                                zume.MEMAWD ,
                                zume.MEPNSN ,
                                zume.MEBRNC ,
                                zume.MEDPCD ,
                                zume.MECNCD ,
                                CASE WHEN zuni.NINACD IS NULL THEN zume.MEMALU
                                     ELSE zuni.NINACD
                                END MEMALU ,
                                DATEDIFF(MONTH,
                                         LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), zume.MEICDT),
                                                              2, 6))), 4), 2)
                                         + '/'
                                         + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), zume.MEICDT),
                                                              2, 6))), 2)
                                         + '/20'
                                         + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), zume.MEICDT),
                                                              2, 6))), 2),
                                         LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), zume.MEEKDT),
                                                              2, 6))), 4), 2)
                                         + '/'
                                         + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), zume.MEEKDT),
                                                              2, 6))), 2)
                                         + '/20'
                                         + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), zume.MEEKDT),
                                                              2, 6))), 2)) AS Expr1 ,
                                zume.MESSCD ,
                                zume.MEPRCO ,
                                zume.MEMAI1 ,
                                zume.MEMJCD ,
                                MEMABN ,
                                zume.MECYOR ,
                                zume.MEMA2W ,
                                zume.MEMA2V ,
                                zume.MEMAIO ,
                                zume.MEMNCD ,
                                zume.MEMADS ,
                                zume.MEMADE ,
                                zume.MEMAA2 ,
                                zume.MEUWYR ,
                                zume.MEMA1W ,
                                zume.MEMA1V ,
                                zume.MEMA3W ,
                                zume.MEMA3V ,
                                zume.MEMASK ,
                                zume.MEMAAU ,
                                zume.MEMAC1 ,
                                zume.MEMAI2 ,
                                zume.MEMAA1 ,
                                zume.MEMAA3 ,
                                zume.MEMARM ,
                                zume.MEMARS ,
								pf.PFCode
                      FROM      SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement zume
								LEFT JOIN ##PolForm pf ON pf.MEPORF = zume.MEPORF AND zume.MEMANU = pf.MEMANU and zume.MEMASE = pf.MEMASE AND pf.RowNum = 1
                                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement zuni ON zume.MEMANU = zuni.NIMANU
                                                              AND zume.MEMASE = zuni.NIMASE
                                                              AND zuni.NINUCD = 'UWA'
                      WHERE     zume.MEPORF IN (
                                SELECT DISTINCT
                                        MEPORF
                                FROM    EDW_Staging.genius.MAP_POLICY_CDC )
                    ) a1
                    LEFT OUTER JOIN EDW_Staging.dbo._USBranchMappings map ON MEMABN = map.Branch
        ) T1
        LEFT OUTER   JOIN ( SELECT DISTINCT
                                    DDDDPC ,
                                    DDMANU ,
                                    DDMASE
                            FROM    ##Hash_Deduction
                          ) a2 ON T1.MEMANU = a2.DDMANU
                                  AND T1.MEMASE = a2.DDMASE
        LEFT OUTER JOIN ( SELECT    *
                          FROM      ##Hash_RSCBroker
                        ) b2 ON T1.MEMANU = b2.NIMANU
                                AND T1.MEMASE = b2.NIMASE
        LEFT OUTER JOIN ( SELECT    NIMANU ,
                                    NIMASE ,
                                    NINACD AS NINACD_H_Reassured
                          FROM      ##Hash_Reassured
                        ) c2 ON T1.MEMANU = c2.NIMANU
                                AND T1.MEMASE = c2.NIMASE
        LEFT OUTER JOIN ( SELECT DISTINCT
                                    *
                          FROM      ##Hash_PolicyEvent
                        ) d2 ON T1.MEMANU = d2.EVMANU
                                AND T1.MEMASE = d2.EVMASE
        LEFT OUTER JOIN ( SELECT DISTINCT
                                    *
                          FROM      ##Hash_Terms
                        ) e2 ON T1.MEMANU = e2.TRMANU
                                AND T1.MEMASE = e2.TRMASE
        LEFT OUTER JOIN ( SELECT DISTINCT
                                    *
                          FROM      ##Hash_SectionDetail
                        ) f2 ON T1.MEMANU = f2.SFMANU
                                AND T1.MEMASE = f2.SFMASE
        LEFT OUTER JOIN ( SELECT    *
                          FROM      ##hashADMITTED
                        ) g2 ON T1.MEMANU = g2.MasterNumber
                                AND T1.MEMASE = g2.MasterSequence
        LEFT OUTER JOIN ( SELECT    *
                          FROM      ##hrizn2
                          WHERE     ( PREMIUM_Policy_ref IS NOT NULL
                                      OR OpenBox_ref IS NOT NULL
                                    )
                        ) h2 ON T1.MEPORF = h2.Master_Reference









----------------------------------------------------------------------------------------------------------
--- LOOKUP PolicyRenewalOf -> PolicyRenewalOfLK

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##Lkup') )
                DROP TABLE ##Lkup;

;
            WITH    hrizn
                      AS ( SELECT   mst.MAPORF AS Master_Reference ,
                                    CAST(mst.MAMANU AS VARCHAR(6)) + '/'
                                    + CAST(( mst.MAMASE ) AS VARCHAR(3)) AS PolicyID ,
                        --MAX(LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 14, 61)))) AS Additional_Field_Value
                                    CASE WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              9, 4))) = '0022'
                                         THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              14, 61)))
                                         WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              13, 4))) = '0022'
                                         THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              18, 61)))
                                    END AS Horizon_ref ,
                                    REPLACE(( LTRIM(RTRIM(CAST(( CASE
                                                              WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              9, 4))) = '0010'
                                                              THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              14, 61)))
                                                              WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              13, 4))) = '0010'
                                                              THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              18, 61)))
                                                              END ) AS VARCHAR(17)))) ),
                                            '/', '') AS PREMIUM_Policy_ref--need to check for /    
                                    ,
                                    CASE WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              9, 4))) = '0088'
                                         THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              14, 61)))
                                         WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              13, 4))) = '0088'
                                         THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              18, 61)))
                                    END AS OpenBox_ref
                           FROM     SRC_GENIUS_DB.dbo.ZUMADF00_Master AS mst
                                    INNER JOIN SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail
                                    AS Company ON mst.MAPNSN = Company.NCNACD
                                    INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section
                                    AS sec ON mst.MAMANU = sec.SKMANU
                                              AND mst.MAMASE = sec.SKMASE
                                    INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail
                                    AS secd ON sec.SKMANU = secd.SFMANU
                                               AND sec.SKMASE = secd.SFMASE
                                               AND sec.SKRKRS = secd.SFRKRS
                                    INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage
                                    AS cov ON secd.SFMANU = cov.COMANU
                                              AND secd.SFMASE = cov.COMASE
                                              AND secd.SFRKRS = cov.CORKRS
                                              AND secd.SFSDSQ = cov.COSDSQ
                                    INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 AS ced ON cov.COMANU = ced.M0MANU
                                                              AND cov.COMASE = ced.M0MASE
                                                              AND cov.CORKRS = ced.M0RKRS
                                                              AND cov.COSDSQ = ced.M0SDSQ
                                                              AND cov.COCVSQ = ced.M0CVSQ
                                    INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 AS ext ON ced.M0EDSG = ext.MYEDSG
                                    INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine
                                    AS nrr ON cov.COCVNG = nrr.NRNRGU
                           WHERE    1 = 1
                                    AND cov.COCTCO = 'AFLD'
                                    AND ( LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 9,
                                                              4))) IN ( '0010',
                                                              '0022', '0088' )
                                          OR ( LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                                              13, 4))) IN (
                                               '0010', '0022', '0088' ) )
                                        )
                         ),
                    hrizn2
                      AS (
		--eliminate nulls where the policy has a horizon or premium reference
                           SELECT   Master_Reference ,
                                    PolicyID ,
                                    MAX(Horizon_ref) AS Horizon_ref ,
                                    MAX(PREMIUM_Policy_ref) AS PREMIUM_Policy_ref ,
                                    MAX(OpenBox_ref) AS OpenBox_ref
                           FROM     hrizn
                           GROUP BY Master_Reference ,
                                    PolicyID
                         )

                SELECT  MAPORF AS PolicyRenewalOf ,
                        CAST(MAMANU AS VARCHAR(6)) + '/'
                        + CAST(( MAMASE ) AS VARCHAR(3)) AS OldPolicyID
--, 1 AS LookupPriority
                INTO    ##Lkup
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master
--WHERE CAST(MAMANU AS VARCHAR(6)) + '/' + CAST((MAMASE) AS VARCHAR(3)) = '694152/003'
--694152/004
--WHERE MAPORF = 'C047583/001'
                UNION
                SELECT  CAST(( COALESCE(OpenBox_ref, PREMIUM_Policy_ref) ) AS VARCHAR(15)) AS PolicyRenewalOf ,
                        'NewPolicy_' + PolicyID AS OldPolicyID
--, 2 AS LookupPriority
                FROM    hrizn2
                WHERE   COALESCE(OpenBox_ref, PREMIUM_Policy_ref) IS NOT NULL
                        AND LTRIM(RTRIM(COALESCE(OpenBox_ref,
                                                 PREMIUM_Policy_ref))) != ''--  ORDER BY COALESCE(OpenBox_ref, PREMIUM_Policy_ref)
                UNION
                SELECT  'NewPolicy' AS PolicyRenewalOf ,
                        'NewPolicy' AS OldPolicyID--, 3 AS LookupPriority

--if we have the above in a table, we can then remove any 'duplicates'
/*
SELECT TOP 10 * FROM ##Lkup
WHERE OldPolicyID =  '694152/003'

SELECT TOP 10 * FROM ##Lkup
WHERE OldPolicyID =  '678048/002'

SELECT TOP 10 * FROM ##Lkup WHERE LookupPriority = 2

SELECT OldPolicyID, COUNT(*) AS RecordCount INTO #dupes FROM ##Lkup GROUP BY OldPolicyID HAVING COUNT(*) > 1 ORDER BY OldPolicyID
--WHERE OldPolicyID =  '694152/003'

DELETE FROM ##Lkup
WHERE OldPolicyID IN (SELECT OldPolicyID FROM #dupes)
AND LookupPriority != 1

*/


--SELECT TOP 10 * FROM ##Lkup
/*
SELECT TOP 10 * FROM ##Lkup
WHERE PolicyRenewalOf = 'NewPolicy_767659/001'

SELECT TOP 10 * FROM ##Lkup
WHERE OldPolicyID = 'NewPolicy_767659/001'
*/
--SELECT * FROM ##res

UPDATE ##res
SET PolicyRenewalOf = lk.PolicyRenewalOf
FROM ##res r
JOIN ##Lkup lk
ON r.PolicyRenewalOf = lk.OldPolicyID




--- END LOOKUP


---  END DFT 
------------------------------------------------------------------------




------------------------------------------------------------------------
--- START LOAD OF Policy table

        BEGIN TRANSACTION; 

        TRUNCATE TABLE EDW_Staging.genius.Policy
--SELECT * FROM information_schema.columns WHERE table_name = 'stg_cbe_policy' ORDER BY COLUMN_NAME

INSERT INTO EDW_Staging.genius.Policy (AdmittedFlag
, ADRLevel
, AggregateAmount
, AggregateDeductibleFlag
, AUTH_CD
, AWAC_Percent_Share
, BoundDate
, BranchCode
, BrokerContact_BrokerCode
, BrokerContact_OrigBrokerCode
, CancellationTermsCode
, Comm_Percent
, Commission_Percent
, Company_AssuredCode
, Company_BrokerCode
, Company_InsuredCode
, Company_OriginatingBrokerCode
, Company_ReAssuredCode
, Company_RSCBrokerCode
, CompanyCaptiveCode
, CountAmount
, CountryOfOriginCode
, CountType
, DateQuoted
, DateRecieved
, DEPT_CD
, DRASPN
, DRCoreCraft
, DRGoalGroup
, DRLeadGroup
, DRLineOfBusiness
, DRPlanGroup
, DRPrimaryExcess
, DRPublicFlag
, DRReinsuranceOnly
, DRSideADIC
, DRSource
, DRStatusComments
, DRSubDefenseIVO
, DRSubmissionID
, DRSubprogram
, DRTypeOfOrg
, DRTypeOfOrgID
, Employee_UACode
, Employee_UnderwriterCode
, FET_Percent
, HQ_Country
, HQ_Region
, HQ_State
, ICP
, ICP_FLAG
, InstallmentFrequencyCode
, InwardOutwardCode
, IPT_Tax_Flat_Amount
, Kalido_TransactionDateTime
, LastUpdatedDate
, LineOfBusinessCode
, LOBCode
, LossAdjusterCode
, MaintenanceDeductible
, MasterEndorsementEndDate
, MasterEndorsementStartDate
, NewRenewalCode
, NoOfInstallmentsCode
, NumLawyers
, Other_Percent
, PendingLitDate
, PGM_PrimaryClass
, PGM_ProgramManager
, PGM_RevenuePerPolicy
, PGM_SecondaryClass
, PLCY_ASSMD_DIRECT_CD
, PLCY_RENEW_BUS_CD
, PolicyCode
, PolicyCoverageTypeCode
, PolicyEndorsementNumber
, PolicyExpiryDate
, PolicyFormCode
, PolicyInceptionDate
, PolicyInternalStatusCode
, PolicyName
, PolicyRecordTypeCode
, PolicyReferenceID
, PolicyRenewalOf
, PolicySource
, PolicyStatusCode
, PolicySubProduct
, PolicyTermCode
, PolicyTypeCode
, PolicyWrittenDate
, ProductCode
, PUCCode
, ReasonCode
, RenewalNotMatchExpiry
, RI_Override_Percent
, RSC_Comm_Percent
, SectionCode
, SKELETON_CD
, Tax_Percent
, UnderwritingYear
, USBusType
, USBusTypeFlag
, source_key)


SELECT --DISTINCT 
AdmittedFlag
, NULL AS ADRLevel
, NULL AS AggregateAmount
, NULL AS AggregateDeductibleFlag
, CAST(AUTH_CD AS VARCHAR(20)) AS AUTH_CD
--, CAST((ISNULL(MESRPC) || TRIM((DT_WSTR,40)MESRPC) == "" ? "0" : (DT_WSTR,40)MESRPC) AS varchar(40)) AS AWAC_Percent_Share
, CASE WHEN MESRPC IS NULL OR TRIM(CAST(MESRPC AS varchar(40))) = '' THEN '0.0000000' ELSE TRIM(CAST(MESRPC AS varchar(40))) END AS AWAC_Percent_Share
, CAST('01/01/1900' AS varchar(40)) AS BoundDate
, CASE WHEN MEMABN IS NULL OR TRIM(CAST(MEMABN AS varchar(50))) = '' THEN '-9999' ELSE TRIM(CAST(MEMABN AS varchar(50))) END AS BranchCode
, CAST('-9999' AS varchar(50)) AS BrokerContact_BrokerCode
, CAST('-9999' AS varchar(50)) AS BrokerContact_OrigBrokerCode
, CASE WHEN TRTRDC IS NULL OR TRIM(CAST(TRTRDC AS varchar(50))) = '' THEN '-9999' ELSE TRIM(CAST(TRTRDC AS varchar(50))) END AS CancellationTermsCode
, NULL AS Comm_Percent
, CASE WHEN DDDDPC IS NULL OR TRIM(CAST(DDDDPC AS varchar(40))) = '' THEN '0.0000000' ELSE TRIM(CAST(DDDDPC AS varchar(40))) END AS Commission_Percent
, Company_AssuredCode
, Company_BrokerCode
, Company_InsuredCode
, CAST('-9999' AS varchar(50)) AS Company_OriginatingBrokerCode
, Company_ReAssuredCode
, Company_RSCBrokerCode
, CAST('-9999' AS varchar(50)) AS CompanyCaptiveCode
, NULL AS CountAmount
, CASE WHEN MECYOR IS NULL OR TRIM(CAST(MECYOR AS varchar(50))) = '' THEN '-9999' ELSE TRIM(CAST(MECYOR AS varchar(50))) END AS CountryOfOriginCode
, NULL AS CountType
, CAST('01/01/1900' AS varchar(40)) AS DateQuoted
, CAST('01/01/1900' AS varchar(40)) AS DateRecieved
, CAST(DEPT_CD AS VARCHAR(20)) AS DEPT_CD
, NULL AS DRASPN
, NULL AS DRCoreCraft
, NULL AS DRGoalGroup
, NULL AS DRLeadGroup
, NULL AS DRLineOfBusiness
, NULL AS DRPlanGroup
, NULL AS DRPrimaryExcess
, NULL AS DRPublicFlag
, NULL AS DRReinsuranceOnly
, NULL AS DRSideADIC
, NULL AS DRSource
, NULL AS DRStatusComments
, NULL AS DRSubDefenseIVO
, NULL AS DRSubmissionID
, NULL AS DRSubprogram
, NULL AS DRTypeOfOrg
, NULL AS DRTypeOfOrgID
, Employee_UACode
, CAST(Employee_UnderwriterCode AS VARCHAR(20)) AS Employee_UnderwriterCode
, NULL AS FET_Percent
, CAST(HQ_Country AS VARCHAR(5)) AS HQ_Country
, CAST(HQ_Region AS VARCHAR(5)) AS HQ_Region
, CAST(HQ_State AS VARCHAR(5)) AS HQ_State
, 0.00 AS ICP
, 'Uncoded' AS ICP_FLAG
, CASE WHEN TRFRCD IS NULL OR TRIM(CAST(TRFRCD AS varchar(20))) = '' THEN '-9999' ELSE REPLACE((CAST(TRFRCD AS varchar(20))),'  ',' ') END AS InstallmentFrequencyCode
, CASE WHEN MEMAIO IS NULL OR TRIM(CAST(MEMAIO AS varchar(50))) = '' THEN '-9999' ELSE TRIM(CAST(MEMAIO AS varchar(50))) END AS InwardOutwardCode
, NULL AS IPT_Tax_Flat_Amount
, Kalido_TransactionDateTime
, LastUpdatedDate
, CAST(LineOfBusinessCode AS VARCHAR(40)) AS LineOfBusinessCode
, NULL AS LOBCode
, CAST('' AS varchar(50)) AS LossAdjusterCode
, NULL AS MaintenanceDeductible
, MasterEndorsementEndDate
, MasterEndorsementStartDate
, CASE WHEN MEMANR IS NULL OR TRIM(CAST(MEMANR AS varchar(20))) = '' THEN '-9999' ELSE TRIM(CAST(MEMANR AS varchar(20))) END AS NewRenewalCode
, CASE WHEN TRNOIN IS NULL OR TRIM(CAST(TRNOIN AS varchar(20))) = '' THEN '-9999' ELSE REPLACE((CAST(TRNOIN AS varchar(20))),'  ',' ') END AS NoOfInstallmentsCode
, NULL AS NumLawyers
, NULL AS Other_Percent
, CAST('01/01/1900' AS varchar(40)) AS PendingLitDate
, NULL AS PGM_PrimaryClass
, NULL AS PGM_ProgramManager
, NULL AS PGM_RevenuePerPolicy
, NULL AS PGM_SecondaryClass
, CAST(PLCY_ASSMD_DIRECT_CD AS VARCHAR(20)) AS PLCY_ASSMD_DIRECT_CD
, CAST(PLCY_RENEW_BUS_CD AS VARCHAR(20)) AS PLCY_RENEW_BUS_CD
, CAST(MEMANU + MEMASE AS VARCHAR(20)) AS PolicyCode
, CASE WHEN MEMNCD IS NULL OR TRIM(CAST(MEMNCD AS varchar(20))) = '' THEN '-9999' ELSE TRIM(CAST(MEMNCD AS varchar(20))) END AS PolicyCoverageTypeCode
, CAST(MEEDNO AS VARCHAR(3)) AS PolicyEndorsementNumber
, PolicyExpiryDate
, CASE
	WHEN TRIM(PFCode) = '' THEN '-9999'
	WHEN PFCode IS NULL THEN (CASE WHEN (MEMA2W + MEMA2V) IS NULL OR TRIM(CAST((MEMA2W + MEMA2V) AS varchar(20))) = '' THEN '-9999' ELSE REPLACE((CAST((MEMA2W + MEMA2V) AS varchar(20))),'  ',' ') END)
	ELSE ('PF' + PFCode )
  END AS PolicyFormCode
, PolicyInceptionDate
, CASE WHEN MEMAI2 IS NULL OR TRIM(CAST(MEMAI2 AS varchar(20))) = '' THEN '-9999' ELSE TRIM(CAST(MEMAI2 AS varchar(20))) END AS PolicyInternalStatusCode
, REPLACE(REPLACE((CAST(MEMATI AS varchar(30))),' ',' '), ',', ' ') AS PolicyName
, CASE WHEN MEMAI1 IS NULL OR TRIM(CAST(MEMAI1 AS varchar(20))) = '' THEN '-9999' ELSE TRIM(CAST(MEMAI1 AS varchar(20))) END AS PolicyRecordTypeCode
, TRIM(CAST(MEPORF AS varchar(50))) AS PolicyReferenceID
, PolicyRenewalOf
, NULL AS PolicySource
, CASE WHEN MESSCD IS NULL OR TRIM(CAST(MESSCD AS varchar(20))) = '' THEN '-9999' ELSE TRIM(CAST(MESSCD AS varchar(20))) END AS PolicyStatusCode
, NULL AS PolicySubProduct
, PolicyTermCode
, CASE WHEN MEMJCD IS NULL OR TRIM(CAST(MEMJCD AS varchar(20))) = '' THEN '-9999' ELSE TRIM(CAST(MEMJCD AS varchar(20))) END AS PolicyTypeCode
, PolicyWrittenDate
, CASE WHEN MEPRCO IS NULL OR TRIM(CAST(MEPRCO AS varchar(6))) = '' THEN '-9999' ELSE REPLACE((CAST(MEPRCO AS varchar(6))),'  ',' ') END AS ProductCode
, CAST(PUCCode AS VARCHAR(40)) AS PUCCode
, ReasonCode
, NULL AS RenewalNotMatchExpiry
, NULL AS RI_Override_Percent
, NULL AS RSC_Comm_Percent
, CAST(SectionCode AS VARCHAR(40)) AS SectionCode
, CAST(SKELETON_CD AS VARCHAR(20)) AS SKELETON_CD
, NULL AS Tax_Percent
, UnderwritingYear
, NULL AS USBusType
, NULL AS USBusTypeFlag
, @source_key AS source_key
FROM ##res
ORDER BY CASE WHEN MEMABN IS NULL OR TRIM(CAST(MEMABN AS varchar(50))) = '' THEN '-9999' ELSE TRIM(CAST(MEMABN AS varchar(50))) END
, CASE WHEN TRTRDC IS NULL OR TRIM(CAST(TRTRDC AS varchar(50))) = '' THEN '-9999' ELSE TRIM(CAST(TRTRDC AS varchar(50))) END

--- END LOAD OF Policy table
------------------------------------------------------------------------


UPDATE EDW_Staging.genius.Policy
SET NewRenewalCode = 1, PLCY_RENEW_BUS_CD = 'N'
WHERE PolicyRenewalOf = 'NewPolicy'

UPDATE EDW_Staging.genius.Policy
SET NewRenewalCode = 2, PLCY_RENEW_BUS_CD = 'Y'
WHERE PolicyRenewalOf != 'NewPolicy'


------------------------------------------------------------------------------------
--- START code from edw_staging.dbo.usp_STG_CBE_Policy_Final_CDC
------------------------------------------------------------------------------------


				DECLARE @ATTPol TABLE 
				(plcy_cd VARCHAR (255)COLLATE SQL_Latin1_General_CP1_CI_AS PRIMARY KEY)

				INSERT @ATTPol (plcy_cd)
					SELECT distinct plcy_cd 
          --from edw_preprod.dbo.att_plcy
					from edw_preprod.cognos.att_plcy WHERE source_key = 2
          AND end_date = '9999-12-31 00:00:00.000'

				DECLARE @ZUME TABLE
				(MasterNumber CHAR(6)
				, MasterSequence CHAR(3)
				,MasterEndorsementNumberZume CHAR(3)
				,NumSeq CHAR(9)PRIMARY KEY)

				INSERT INTO @ZUME
					SELECT     ZUME.MEMANU AS MasterNumber
								, ZUME.MEMASE AS MasterSequence
								, MAX(ZUME.MEEDNO) AS MasterEndorsementNumber
								,rtrim(ZUME.MEMANU+ZUME.MEMASE)AS NumSeq
					FROM         SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ZUME 
					GROUP BY ZUME.MEMANU
							, ZUME.MEMASE


            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##MAP_POLICY_FINAL_CDC_STAGE') )
                DROP TABLE ##MAP_POLICY_FINAL_CDC_STAGE;
                          								
					Select  distinct
					MasterNumber 
					,MasterSequence 
					,MasterNumber+MasterSequence as PolicyCode
					,MasterEndorsementNumberZUME as PolicyEndorsementNumber
					,MasterEndorsementNumberZUMA 
					,PolicyStatusCode 
					,PolicyRecordTypeCode 
					,PolicyInternalStatusCode
					,AUTH_CD
					,NewRenewalFlag --as NewRenewalCode
          INTO ##MAP_POLICY_FINAL_CDC_STAGE
					FROM (
							SELECT DISTINCT MasterNumber
											,MasterSequence
											,NumSeq
											,MasterEndorsementNumberZUME
											, ZUMA.MAMAEO AS MasterEndorsementNumberZUMA
										, ZUMA.MASSCD AS PolicyStatusCode
										, ZUMA.MAMAI1 AS PolicyRecordTypeCode
										, ZUMA.MAMAI2 AS PolicyInternalStatusCode
										, ZUMA.MAMAAU as AUTH_CD
										, ZUMA.MAMANR as NewRenewalFlag
								FROM @ZUME Z	
									INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 	 ON Z.MasterNumber=ZUMA.MAMANU
									AND Z.MasterSequence=ZUMA.MAMASE
								WHERE Z.NumSeq NOT IN (SELECT plcy_cd FROM @ATTPol)
						
						
						
								UNION ALL

								SELECT Distinct    ZUME.MEMANU AS MasterNumber, ZUME.MEMASE AS MasterSequence, ZUME.MEMANU +ZUME.MEMASE , MAX(ZUME.MEEDNO) AS MasterEndorsementNumberZUME, 
													  ZUMA.MAMAEO AS MasterEndorsementNumberZUMA, ZUMA.MASSCD AS PolicyStatusCode, ZUMA.MAMAI1 AS PolicyRecordTypeCode, 
													  ZUMA.MAMAI2 AS PolicyInternalStatusCode, ZUMA.MAMAAU as AUTH_CD, ZUMA.MAMANR as NewRenewalFlag

								FROM         SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ZUME INNER JOIN
													  SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA ON ZUME.MEMANU = ZUMA.MAMANU AND ZUME.MEMASE = ZUMA.MAMASE INNER JOIN
													  SRC_GENIUS_DB.dbo.ZWE9DF00 ZWE9 ON ZUME.MEMANU + ZUME.MEMASE = ZWE9.E9EDFK
								WHERE     (ZWE9.E9EDFN = 'POLICY') AND (CONVERT(datetime, SUBSTRING(CONVERT(varchar(7), ZWE9.E9EDDT), 4, 2) + '/' + RIGHT(CONVERT(varchar(7), 
													  ZWE9.E9EDDT), 2) + '/20' + SUBSTRING(CONVERT(varchar(7), ZWE9.E9EDDT), 2, 2)) >= CONVERT(datetime,
														  (DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@NumberOfDays,GETDATE())), 0))))
								GROUP BY ZUME.MEMANU, ZUME.MEMASE, ZUMA.MASSCD, ZUMA.MAMAI1, ZUMA.MAMAI2, ZUMA.MAMAEO,ZUMA.MAMAAU, ZUMA.MAMANR 		
											)tmp		


				update EDW_STAGING.genius.POLICY
				set PolicyStatusCode = fin.PolicyStatusCode
					, PolicyRecordTypeCode = fin.PolicyRecordTypeCode
					, PolicyInternalStatusCode = fin.PolicyInternalStatusCode 
					, AUTH_CD = fin.AUTH_CD
					--, NewRenewalCode = fin.NewRenewalCode  -- RMG commented this update out as it was setting the flag incorrectly. EDW-3546
				from EDW_STAGING.genius.POLICY pol
						inner join ##MAP_POLICY_FINAL_CDC_STAGE fin
							on 	pol.PolicyCode = fin.PolicyCode 
								 AND pol.PolicyEndorsementNumber = fin.PolicyEndorsementNumber 
								 
				
------------------------------------------------------------------------------------
--- END code from edw_staging.dbo.usp_STG_CBE_Policy_Final_CDC
------------------------------------------------------------------------------------


------------------------------------------------------------------------------------
--- START code from edw_staging.dbo.usp_Policy_DatesUpdate
------------------------------------------------------------------------------------

-- drop tables
                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_ZUM0ZUMZ' )
                    BEGIN
                        DROP TABLE ##TEMP_ZUM0ZUMZ;
                    END;

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_Coverage_3' )
                    BEGIN
                        DROP TABLE ##TEMP_Coverage_3;
                    END;

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_DateReceived' )
                    BEGIN
                        DROP TABLE ##TEMP_DateReceived;
                    END;

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_BoundDate' )
                    BEGIN
                        DROP TABLE ##TEMP_BoundDate;
                    END;

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_DateQuoted' )
                    BEGIN
                        DROP TABLE ##TEMP_DateQuoted;
                    END;

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_PendingLitDate' )
                    BEGIN
                        DROP TABLE ##TEMP_PendingLitDate;
                    END;

-- create tables
                DECLARE @Coverage_2 TABLE
                    (
                      [MasterNum] [CHAR](6) NOT NULL ,
                      [MasterSeq] [CHAR](3) NOT NULL ,
                      [SectionSeq] [CHAR](2) NOT NULL ,
                      [SectionDetailSeq] [CHAR](3) NULL ,
                      [CovSeq] [CHAR](3) NOT NULL ,
                      [CovType] [CHAR](4) NOT NULL ,
                      [Cov2_PK_ID] [INT] IDENTITY(1, 1)
                                         PRIMARY KEY
                    );
	
                INSERT  INTO @Coverage_2
                        ( [MasterNum] ,
                          [MasterSeq] ,
                          [SectionSeq] ,
                          [SectionDetailSeq] ,
                          [CovSeq] ,
                          [CovType] 
	                    )
                        SELECT DISTINCT
                                C.CEMANU AS MasterNum ,
                                C.CEMASE AS MasterSeq ,
                                C.CERKRS AS SectionSeq ,
                                SectionDetailSeq ,
                                C.CECVSQ AS CovSeq ,
                                C.CECTCO AS CovType
                        FROM    SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement C
                                INNER JOIN ( SELECT MIN(CESDSQ) AS SectionDetailSeq ,
                                                    CEMANU ,
                                                    CEMASE ,
                                                    CERKRS
                                             FROM   SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement
                                             GROUP BY CEMANU ,
                                                    CEMASE ,
                                                    CERKRS
                                           ) Ed ON C.CEMANU = Ed.CEMANU
                                                   AND C.CEMASE = Ed.CEMASE
                                                   AND C.CERKRS = Ed.CERKRS;

                SELECT     DISTINCT
                        ZUM0DF00.M0MANU AS MasterNum ,
                        ZUM0DF00.M0MASE AS MasterSeq ,
                        ZUM0DF00.M0RKRS AS SectionSeq ,
                        ZUM0DF00.M0SDSQ AS SectionDetailSeq ,
                        ZUM0DF00.M0CVSQ AS CovSeq ,
                        ZUMZDF00.MZEDD1 AS DateRecieved ,
                        ZUMZDF00.MZEDD2 AS BoundDate ,
                        ZUMZDF00.MZEDD3 AS DateQuoted ,
                        ZUMZDF00.MZEDD4 AS PendingLitDate
                INTO    ##TEMP_ZUM0ZUMZ
                FROM    SRC_GENIUS_DB.dbo.ZUM0DF00
                        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUMZDF00 ON ZUM0DF00.M0EDSG = ZUMZDF00.MZEDSG
                WHERE   ZUMZDF00.MZEDD1 + ZUMZDF00.MZEDD2 + ZUMZDF00.MZEDD3
                        + ZUMZDF00.MZEDD4 <> '0000';


                SELECT  C.MasterNum ,
                        C.MasterSeq ,
                        C.SectionSeq ,
                        C.SectionDetailSeq ,
                        C.CovSeq ,
                        C.CovType ,
                        Z.DateRecieved ,
                        Z.BoundDate ,
                        Z.DateQuoted ,
                        Z.PendingLitDate ,
                        C.MasterNum + C.SectionSeq AS MasterNum_MasterSeq
                INTO    ##TEMP_Coverage_3
                FROM    @Coverage_2 C
                        LEFT OUTER JOIN ##TEMP_ZUM0ZUMZ Z ON C.MasterNum = Z.MasterNum
                                                             AND C.MasterSeq = Z.MasterSeq
                                                             AND C.SectionSeq = Z.SectionSeq
                                                             AND C.SectionDetailSeq = Z.SectionDetailSeq
                                                             AND C.CovSeq = Z.CovSeq
                WHERE   C.CovType IN ( 'OCC', 'DATA' ) AND C.SectionDetailSeq = '001';
		

-- ##TEMP_DateReceived	
                SELECT DISTINCT
                        C.MasterNum + C.MasterSeq PolCode ,
                        C.DateRecieved
                INTO    ##TEMP_DateReceived
                FROM    ##TEMP_Coverage_3 C
                WHERE   C.DateRecieved IS NOT NULL
                        AND LEN(C.DateRecieved) = 7; 

-- ##TEMP_BoundDate	
                SELECT DISTINCT
                        (C.MasterNum + C.MasterSeq) PolCode ,
                        MAX(C.BoundDate) AS BoundDate
                INTO    ##TEMP_BoundDate
                FROM    ##TEMP_Coverage_3 C
                WHERE   C.BoundDate IS NOT NULL
                        AND LEN(C.BoundDate) = 7
                GROUP BY (C.MasterNum + C.MasterSeq) 

-- ##TEMP_DateQuoted	
                SELECT DISTINCT
                        C.MasterNum + C.MasterSeq PolCode ,
                        C.DateQuoted
                INTO    ##TEMP_DateQuoted
                FROM    ##TEMP_Coverage_3 C
                WHERE   C.DateQuoted IS NOT NULL
                        AND LEN(C.DateQuoted) = 7; 

-- ##TEMP_PendingLitDate	
                SELECT DISTINCT
                        (C.MasterNum + C.MasterSeq) PolCode ,
                        MAX(C.PendingLitDate) AS PendingLitDate
                INTO    ##TEMP_PendingLitDate
                FROM    ##TEMP_Coverage_3 C
                WHERE   C.PendingLitDate IS NOT NULL
                        AND LEN(C.PendingLitDate) = 7
                GROUP BY (C.MasterNum + C.MasterSeq)

--SELECT * FROM ##TEMP_PendingLitDate WHERE PolCode = '658309001'


--SELECT PolCode, COUNT(DISTINCT PendingLitDate) FROM ##TEMP_PendingLitDate GROUP BY PolCode HAVING COUNT(DISTINCT PendingLitDate) > 1 ORDER BY COUNT(DISTINCT PendingLitDate) DESC



-----------------------------------------------------------------------------------------------------------------------------------------------------------
-- RUN UPDATES

                UPDATE  EDW_Staging.genius.Policy
                SET     DateRecieved = CASE WHEN C.DateRecieved = '0'
                                            THEN '1/1/1900'
                                            ELSE EDW_Staging.dbo.udfOconv(C.DateRecieved)
                                       END
                FROM    ##TEMP_DateReceived C
                WHERE   PolicyCode = C.PolCode; 


                UPDATE  EDW_Staging.genius.Policy
                SET     BoundDate = CASE WHEN C.BoundDate = '0'
                                         THEN '1/1/1900'
                                         ELSE EDW_Staging.dbo.udfOconv(C.BoundDate)
                                    END
                FROM    ##TEMP_BoundDate C
                WHERE   PolicyCode = C.PolCode; 

                UPDATE  EDW_Staging.genius.Policy
                SET     DateQuoted = CASE WHEN C.DateQuoted = '0'
                                          THEN '1/1/1900'
                                          ELSE EDW_Staging.dbo.udfOconv(C.DateQuoted)
                                     END
                FROM    ##TEMP_DateQuoted C
                WHERE   PolicyCode = C.PolCode; 

                UPDATE  EDW_Staging.genius.Policy
                SET     PendingLitDate = CASE WHEN C.PendingLitDate = '0'
                                              THEN '1/1/1900'
                                              ELSE EDW_Staging.dbo.udfOconv(C.PendingLitDate)
                                         END
                FROM    ##TEMP_PendingLitDate C
                WHERE   PolicyCode = C.PolCode; 

-- CLEANUP

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_ZUM0ZUMZ' )
                    BEGIN
                        DROP TABLE ##TEMP_ZUM0ZUMZ;
                    END;

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_Coverage_3' )
                    BEGIN
                        DROP TABLE ##TEMP_Coverage_3;
                    END;

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_DateReceived' )
                    BEGIN
                        DROP TABLE ##TEMP_DateReceived;
                    END;

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_BoundDate' )
                    BEGIN
                        DROP TABLE ##TEMP_BoundDate;
                    END;

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_DateQuoted' )
                    BEGIN
                        DROP TABLE ##TEMP_DateQuoted;
                    END;

                IF EXISTS ( SELECT  *
                            FROM    tempdb.INFORMATION_SCHEMA.TABLES
                            WHERE   TABLE_NAME = '##TEMP_PendingLitDate' )
                    BEGIN
                        DROP TABLE ##TEMP_PendingLitDate;
                    END;

------------------------------------------------------------------------------------
--- END code from edw_staging.dbo.usp_Policy_DatesUpdate
------------------------------------------------------------------------------------

------------------------------------------------------------------------------------
--- START code from edw_staging.dbo.usp_MAP_BROKER_CONTACT_POLICIES
------------------------------------------------------------------------------------

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##MAP_BROKER_CONTACT_POLICIES') )
                DROP TABLE ##MAP_BROKER_CONTACT_POLICIES;
	
		SELECT DISTINCT LTRIM(RTRIM(ZUNI.NIMANU)) AS MasterNumber ,
						 LTRIM(RTRIM(ZUNI.NIMASE)) AS MasterSequence ,
						 LTRIM(RTRIM(ZUNI.NIMANU)) + LTRIM(RTRIM(ZUNI.NIMASE)) AS PolicyCode ,
						 LTRIM(RTRIM(ZNNA.NANACD)) AS ContactNameCode ,
						 LTRIM(RTRIM(ZNNA.NANANM)) AS ContactName ,
						 LTRIM(RTRIM(ZUMA.MAPORF)) AS PolicyNumber ,
						 LTRIM(RTRIM(ZUMA.MABRNC)) AS BrokerNameCode ,
						 LTRIM(RTRIM(ZUMA.MAMABN)) AS BranchName ,
						 LTRIM(RTRIM(ZNNP.NPNPN1)) AS ContactLastName ,
						 LTRIM(RTRIM(ZNNP.NPTINM)) AS ContactTitle ,
						 LTRIM(RTRIM(ZNNP.NPNPN2)) AS ContactFirstName ,
						 LTRIM(RTRIM(ZNNP.NPTEAZ)) AS Phone ,
						 LTRIM(RTRIM(ZNNP.NPMLAZ)) AS Email ,
						 LTRIM(RTRIM(ZNNA_Broker.NANANM)) AS BrokerName
    INTO ##MAP_BROKER_CONTACT_POLICIES
		FROM    SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement ZUNI
					INNER JOIN SRC_GENIUS_DB.dbo.ZHNKDF00_NameUsageType ZHNK 
						ON ZUNI.NINUCD = ZHNK.NKNUCD
					INNER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name ZNNA 
						ON ZUNI.NINACD = ZNNA.NANACD
					INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 
						ON ZUNI.NIMANU = ZUMA.MAMANU
                            AND ZUNI.NIMASE = ZUMA.MAMASE
					INNER JOIN SRC_GENIUS_DB.dbo.ZNNPDF00_PersonDetail ZNNP 
						ON ZNNA.NANACD = ZNNP.NPNACD
					INNER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name ZNNA_Broker 
						ON ZUMA.MABRNC = ZNNA_Broker.NANACD
		WHERE   ( ZUNI.NINUCD = 'BCO' )

    --same issue as some of the other policy fields, we get multiple possible values for a field
    --just using MAX as the field is probably unimportant
UPDATE  EDW_STAGING.genius.Policy
SET     BrokerContact_BrokerCode = MAP.ContactNameCode
FROM    (SELECT PolicyCode, MAX(ContactNameCode) AS ContactNameCode FROM ##MAP_BROKER_CONTACT_POLICIES GROUP BY PolicyCode) MAP
			INNER JOIN EDW_STAGING.genius.Policy POL 
				ON MAP.PolicyCode = POL.PolicyCode


------------------------------------------------------------------------------------
--- END code from edw_staging.dbo.usp_MAP_BROKER_CONTACT_POLICIES
------------------------------------------------------------------------------------


------------------------------------------------------------------------------------
--- START code from edw_staging.dbo.usp_Policy_DateUpdate
------------------------------------------------------------------------------------
--this causes us trouble in that it ensures everything we load in edw_staging gets a new hash value
--don't use this
--UPDATE EDW_Staging.genius.Policy
--	SET Kalido_Transactiondatetime = (convert(VARCHAR(15),getdate(),101) + ' 00:' + right(PolicyEndorsementNumber,2) + ':00')
--WHERE kalido_transactiondatetime <= getdate() 

--0 rows affected
UPDATE EDW_Staging.genius.Policy
	SET Kalido_Transactiondatetime = substring(Kalido_Transactiondatetime, 1, 11) + '00:59:0' + cast(cast(right(PolicyEndorsementNumber,1) as int) + 1 as char(1))
WHERE [PolicyEndorsementNumber] between '060' and '068' 

--0 rows affected
UPDATE EDW_Staging.genius.Policy
	SET Kalido_Transactiondatetime = substring(Kalido_Transactiondatetime, 1, 11) + '00:59:' + cast(cast(PolicyEndorsementNumber as int) - 59 as char(2))
WHERE [PolicyEndorsementNumber] between '069' and '118' 

------------------------------------------------------------------------------------
--- END code from edw_staging.dbo.usp_Policy_DateUpdate
------------------------------------------------------------------------------------

------------------------------------------------------------------------------------
--- START code from edw_staging.dbo.usp_STG_CBE_Policy_AdditionalColumns
------------------------------------------------------------------------------------


                       

--TRUNCATE table EDW_STAGING.dbo.MAP_POLICY_COUNT_AMOUNTS
--TRUNCATE table EDW_Staging.dbo.MAP_POLICY_ADR
--TRUNCATE table EDW_STAGING.dbo.MAP_POLICY_PGM_PrimarySecondaryCodes
--TRUNCATE table EDW_STAGING.dbo.MAP_POLICY_RevPerPolicy_PROGRAM
--TRUNCATE table EDW_Staging.dbo.MAP_PGM_MGR
--TRUNCATE table EDW_STAGING.dbo.MAP_POLICY_NumLawyers
--TRUNCATE table EDW_STAGING.dbo.MAP_POLICY_RenewalNotMatchExpiry
--TRUNCATE table EDW_Staging.dbo.MAP_AGG_DEDUCTIBLE

-- ************************************************************* Healthcare count columns

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##MAP_POLICY_COUNT_AMOUNTS') )
                DROP TABLE ##MAP_POLICY_COUNT_AMOUNTS;

--INSERT INTO [EDW_Staging].[dbo].[MAP_POLICY_COUNT_AMOUNTS]
--           ([PolicyNumber]
--           ,[PolicyCode]
--           ,[Count Type Indicator]
--           ,[Count Type]
--           ,[Count Number of Units]
--           ,[mamabn]
--           ,[maicdt]
--           ,[maekdt])
			SELECT ltrim(rtrim(maporf)) as [PolicyNumber]
			, mamanu+mamase as PolicyCode
			,AVAVCD as [Count Type Indicator]
			,ltrim(rtrim(AVAVDS)) as [Count Type]
			,COCVN1 as [Count Number of Units]
			,mamabn
			,maicdt
			,maekdt
      INTO ##MAP_POLICY_COUNT_AMOUNTS
			FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 
				INNER JOIN   SRC_GENIUS_DB.dbo.ZUSKDF00_Section ZUSK 
						ON ZUMA.MAMANU = ZUSK.SKMANU 
							AND ZUMA.MAMASE = ZUSK.SKMASE 
				INNER JOIN  SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail ZUSF 
						ON ZUSK.SKMANU = ZUSF.SFMANU 
							AND ZUSK.SKMASE = ZUSF.SFMASE 
							AND ZUSK.SKRKRS = ZUSF.SFRKRS 
				INNER JOIN  SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ZUCO 
						ON ZUSF.SFMANU = ZUCO.COMANU 
							AND ZUSF.SFMASE = ZUCO.COMASE 
							AND ZUSF.SFRKRS = ZUCO.CORKRS 
							AND ZUSF.SFSDSQ = ZUCO.COSDSQ 
				LEFT OUTER JOIN	  SRC_GENIUS_DB.dbo.ZHAVDF00_Value ZHAV 
						ON ZUCO.COCV1L = ZHAV.AVVLCD 
						AND ZUCO.COCV1F = ZHAV.AVAVCD
			WHERE     (ZUCO.COCV1L = 'CN') and COCTCO= 'DATA' 
					and AVAVCD is not null 

update EDW_Staging.genius.Policy
	set CountType=amt.[Count Type]
		,CountAmount=amt.[Count Number of Units]
FROM EDW_Staging.genius.Policy pol
	inner join ##MAP_POLICY_COUNT_AMOUNTS amt 
		on amt.PolicyNumber = pol.PolicyReferenceID

-- ************************************************************* PL ADR Column / CASG Hazard Group

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##MAP_POLICY_ADR') )
                DROP TABLE ##MAP_POLICY_ADR;

--INSERT INTO [EDW_Staging].[dbo].[MAP_POLICY_ADR]
--           ([PolicyNumber]
--           ,[ADRLevel])
	SELECT DISTINCT   ZUMA.MAPORF AS PolicyNumber
			, ltrim(rtrim(ZHAV.AVAVDS)) as ADRLevel
  INTO ##MAP_POLICY_ADR
	FROM         SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 
					INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section ZUSK 
						ON ZUMA.MAMANU = ZUSK.SKMANU 
							AND ZUMA.MAMASE = ZUSK.SKMASE 
                    INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail ZUSF 
						ON ZUSK.SKMANU = ZUSF.SFMANU 
							AND ZUSK.SKMASE = ZUSF.SFMASE 
							AND ZUSK.SKRKRS = ZUSF.SFRKRS 
                    INNER JOIN  SRC_GENIUS_DB.dbo.ZHAVDF00_Value ZHAV 
						ON ZUSF.SFSFL5 = ZHAV.AVVLCD 
							AND ZUSF.SFSFV5 = ZHAV.AVAVCD
	WHERE     ZUMA.MAMAPC in ('CASP', 'CASPQ', 'CASGU', 'CASG', 'CASGQU', 'CASGQ')


--it has the same issue of multiple values per policy
UPDATE EDW_Staging.genius.Policy
	SET ADRLevel=adr.ADRLevel
from EDW_Staging.genius.Policy pol
		--inner join ##MAP_POLICY_ADR adr
    inner join (SELECT policynumber, MAX(ADRLevel) AS ADRLevel FROM ##MAP_POLICY_ADR GROUP BY policynumber) adr
			on adr.policynumber=pol.policyreferenceid

--SELECT PolicyNumber, COUNT(*) FROM ##MAP_POLICY_ADR GROUP BY policynumber HAVING COUNT(*) > 1 ORDER BY COUNT(*) DESC


-- ************************************************************* PROGRAM Primary and Secondary Class
--MZCO07 = Primary Code
-- MZCO08 = Secondary Code

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##MAP_POLICY_PGM_PrimarySecondaryCodes') )
                DROP TABLE ##MAP_POLICY_PGM_PrimarySecondaryCodes;

--INSERT INTO [EDW_Staging].[dbo].[MAP_POLICY_PGM_PrimarySecondaryCodes]
--           ([PolicyNumber]
--           ,[PGM_PrimaryCode]
--           ,[PGM_SecondaryCode])
SELECT   ltrim(rtrim(MAPORF)) as PolicyNumber
		,ltrim(rtrim(MZCO07)) as PGM_PrimaryCode
		,ltrim(rtrim(MZCO08)) as PGM_SecondaryCode
INTO ##MAP_POLICY_PGM_PrimarySecondaryCodes
FROM SRC_GENIUS_DB.dbo.ZHAVDF00_Value ZHAV 
	RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement ZUCE 
    INNER JOIN  SRC_GENIUS_DB.dbo.ZUSKDF00_Section ZUSK 
		ON ZUCE.CEMANU = ZUSK.SKMANU 
			AND ZUCE.CEMASE = ZUSK.SKMASE 
			AND ZUCE.CERKRS = ZUSK.SKRKRS 
	INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 
		ON ZUCE.CEMANU = ZUMA.MAMANU 
			AND ZUCE.CEMASE = ZUMA.MAMASE 
		ON ZHAV.AVVLCD = ZUCE.CECV1L 
			AND ZHAV.AVAVCD = ZUCE.CECV1F 
    LEFT OUTER JOIN  SRC_GENIUS_DB.dbo.ZUM0DF00 ZUM0 
		ON ZUCE.CEMANU = ZUM0.M0MANU 
			AND ZUCE.CEMASE = ZUM0.M0MASE 
			AND ZUCE.CERKRS = ZUM0.M0RKRS 
			AND ZUCE.CESDSQ = ZUM0.M0SDSQ 
			AND ZUCE.CECVSQ = ZUM0.M0CVSQ 
	LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHCVDF00 ZHCV 
    RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZUMZDF00 ZUMZ 
		ON ZHCV.CVV243 = ZUMZ.MZCO01 
		ON ZUM0.M0EDSG = ZUMZ.MZEDSG 
			AND ZUCE.CEEDNO = ZUMZ.MZVENM 
    LEFT OUTER JOIN  SRC_GENIUS_DB.dbo.ZHKTDF00_CoverageType ZHKT 
		ON ZHKT.KTCTCO = ZUCE.CECTCO 
	LEFT OUTER JOIN  EDW_Staging.dbo.STG_CBE_Narrative ZNNRDF00 
		ON ZNNRDF00.NarrativeGroupCode = ZUCE.CECVNG
WHERE     CECTCO='OCC' 
		and mamapc = 'CASPP'
		and ltrim(rtrim(ZUMZ.MZCO07)) <> ''
--and ZUMA.MAPORF = 'SG01001/001' 
--MZCO07 = Primary Code
-- MZCO08 = Secondary Code

update EDW_Staging.genius.Policy 
	set PGM_PrimaryClass = ps.PGM_PrimaryCode
		, PGM_SecondaryClass = ps.PGM_SecondaryCode
from EDW_Staging.genius.Policy pol
	inner join ##MAP_POLICY_PGM_PrimarySecondaryCodes ps
		on ps.PolicyNumber=pol.PolicyReferenceID

-- ************************************************************* PROGRAM Rev per policy

-- Al Fantuzzi has asked me to advise how the revenue figures supplied by SGI can be picked up from Genius.  
-- The point to note is that revenues are stored against the policy for SGI, not the assured.
 
-- This SQL extracts the revenue per policy:

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##MAP_POLICY_RevPerPolicy_PROGRAM') )
                DROP TABLE ##MAP_POLICY_RevPerPolicy_PROGRAM;

--INSERT INTO [EDW_Staging].[dbo].[MAP_POLICY_RevPerPolicy_PROGRAM]
--           ([PolicyNumber]
--           ,[RevenuePerPolicy])
           
           SELECT     LTRIM(RTRIM(SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAPORF)) AS PolicyNumber
						, SRC_GENIUS_DB.dbo.ZUMYDF00.MYENU5 AS RevenuePerPolicy
      INTO ##MAP_POLICY_RevPerPolicy_PROGRAM
			FROM         SRC_GENIUS_DB.dbo.ZUMADF00_Master 
							INNER JOIN  SRC_GENIUS_DB.dbo.ZUCODF00_Coverage 
								ON  SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMANU = SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMANU 
									AND SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMASE = SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMASE 
							INNER JOIN   SRC_GENIUS_DB.dbo.ZUM0DF00 
								ON SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMANU = SRC_GENIUS_DB.dbo.ZUM0DF00.M0MANU 
									AND  SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMASE = SRC_GENIUS_DB.dbo.ZUM0DF00.M0MASE 
									AND  SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COCVSQ = SRC_GENIUS_DB.dbo.ZUM0DF00.M0CVSQ 
							INNER JOIN  SRC_GENIUS_DB.dbo.ZUMYDF00 
								ON SRC_GENIUS_DB.dbo.ZUM0DF00.M0EDSG = SRC_GENIUS_DB.dbo.ZUMYDF00.MYEDSG
			WHERE     (SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMAPC = 'CASPP') 
					AND (SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COCTCO = 'OCC')
	

update EDW_Staging.genius.Policy 
	set PGM_RevenuePerPolicy = rp.RevenuePerPolicy
from EDW_Staging.genius.Policy pol
	inner join ##MAP_POLICY_RevPerPolicy_PROGRAM rp
		on rp.PolicyNumber=pol.PolicyReferenceID

-- status catch code
update EDW_Staging.genius.Policy 
	set PolicyStatusCode = '-9999'
where PolicyStatusCode = ' '

-- Program Manager


            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##MAP_PGM_MGR') )
                DROP TABLE ##MAP_PGM_MGR;

--INSERT INTO [EDW_Staging].[dbo].[MAP_PGM_MGR]
--           ([PolicyNumber]
--           ,[PolicyCode]
--           ,[PGM_ProgramManager])
           
	select ltrim(rtrim(maporf)) as PolicyNumber
			,ltrim(rtrim(mamanu)) + ltrim(rtrim(mamase)) as PolicyCode
			,ltrim(rtrim(avavds)) as PGM_ProgramManager
    INTO ##MAP_PGM_MGR
		from src_genius_db.dbo.zumadf00_master zuma
			inner join src_genius_db.dbo.ZHAVDF00_Value zhav 
				on zhav.avavcd = zuma.mama2v
		where mama2w = 'PM'
			and avvlcd = 'PM'


Update EDW_Staging.genius.Policy
	set PGM_ProgramManager = pgm.PGM_ProgramManager
from EDW_Staging.genius.Policy pol
	inner join ##MAP_PGM_MGR pgm
		on pgm.PolicyNumber = pol.PolicyReferenceID

-- policy source
Update EDW_Staging.genius.Policy
set PolicySource = 'GENIUS'

-- Property Aggregate Deductible fields
-- AggregateDeductibleFlag, AggregateAmount and MaintenanceDeductible
-- ALTER TABLE dbo.STG_CBE_Policy ADD
--	AggregateDeductibleFlag varchar(10) NULL,
--	AggregateAmount varchar(50) NULL,
--	MaintenanceDeductible varchar(50) NULL
-- GO


            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##MAP_AGG_DEDUCTIBLE') )
                DROP TABLE ##MAP_AGG_DEDUCTIBLE;

--INSERT INTO [EDW_Staging].[dbo].[MAP_AGG_DEDUCTIBLE]
--           ([PolicyNumber]
--           ,[PolicyCode]
--           ,[ProductCode]
--           ,[AggregateDeductibleFlag]
--           ,[AggregateAmount]
--           ,[MaintenanceDeductible])
SELECT ltrim(rtrim(maporf)) as PolicyNumber
		, ltrim(rtrim(mamanu)) + ltrim(rtrim(mamase)) as PolicyCode
		,ltrim(rtrim(mamapc)) as ProductCode
		, ltrim(rtrim(myco14)) as AggregateDeductibleFlag
		, ltrim(rtrim(myenu9)) as AggregateAmount
		, ltrim(rtrim(myenu0)) as MaintenanceDeductible
	INTO ##MAP_AGG_DEDUCTIBLE
	FROM         SRC_GENIUS_DB.dbo.ZUMADF00_Master INNER JOIN
                      SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ON 
                      SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMANU = SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMANU AND 
                      SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMASE = SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMASE INNER JOIN
                      SRC_GENIUS_DB.dbo.ZUM0DF00 ON SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMANU = SRC_GENIUS_DB.dbo.ZUM0DF00.M0MANU AND 
                      SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMASE = SRC_GENIUS_DB.dbo.ZUM0DF00.M0MASE AND 
                      SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COCVSQ = SRC_GENIUS_DB.dbo.ZUM0DF00.M0CVSQ INNER JOIN
                      SRC_GENIUS_DB.dbo.ZUMYDF00 ON SRC_GENIUS_DB.dbo.ZUM0DF00.M0EDSG = SRC_GENIUS_DB.dbo.ZUMYDF00.MYEDSG
	WHERE     (SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMAPC IN ('PROP', 'PROPSB', 'PROPU', 'PROPQU')) 
				AND  (SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COCTCO = 'OCC') 
				AND (SRC_GENIUS_DB.dbo.ZUMYDF00.MYCO14 = 'Y')
		 

Update EDW_Staging.genius.Policy
set AggregateDeductibleFlag = agg.AggregateDeductibleFlag
	,AggregateAmount = agg.AggregateAmount
	,MaintenanceDeductible = agg.MaintenanceDeductible
from EDW_Staging.genius.Policy pol
	inner join ##MAP_AGG_DEDUCTIBLE agg
		on agg.PolicyCode = pol.PolicyCode

-- update sub product
--EDW_Staging.dbo.MAP_LOB is loaded in SRC_GENIUS_DB.dbo.usp_DataCleanup
--it has the same issue of multiple values per policy
update EDW_Staging.genius.Policy
	set PolicySubProduct = lob.region_subproduct
from EDW_Staging.genius.Policy pol
		--inner join EDW_STAGING.dbo.MAP_LOB lob
    inner join (SELECT PolicyCode, MAX(region_subproduct) AS region_subproduct FROM EDW_STAGING.dbo.MAP_LOB GROUP BY PolicyCode) lob
			on pol.policycode= lob.policycode

--DENG-149 We don't want NULLs in this field
UPDATE  edw_staging.genius.Policy
SET     POLICYSUBPRODUCT = 'Other'
WHERE   POLICYSUBPRODUCT IS NULL


-- number of lawyers

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##MAP_POLICY_NumLawyers') )
                DROP TABLE ##MAP_POLICY_NumLawyers;

-- If product is CASP or CASPQ, then If Coverage type = Occurrence (OCC) then set Number_of_Lawyers (new field) = MZENU5
--INSERT INTO [EDW_Staging].[dbo].[MAP_POLICY_NumLawyers]
--           ([PolicyNumber]
--           ,[NumberOfLawyers])
--Ratable Head Count in Genius is per Risk Layer and not at the Policy Level
--The code here will work for the high majority of cases,
--but the NumberOfLawyers field should eventually be moved to the section detail tables instead of policy
	SELECT ltrim(rtrim(maporf)) as PolicyNumber
			,myenu5 as NumberOfLawyers  -- soon to be myenu5      
  INTO ##MAP_POLICY_NumLawyers        
	FROM         SRC_GENIUS_DB.dbo.ZUMADF00_Master INNER JOIN
                      SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ON 
                      SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMANU = SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMANU AND 
                      SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMASE = SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMASE INNER JOIN
                      SRC_GENIUS_DB.dbo.ZUM0DF00 ON SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMANU = SRC_GENIUS_DB.dbo.ZUM0DF00.M0MANU AND 
                      SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMASE = SRC_GENIUS_DB.dbo.ZUM0DF00.M0MASE AND 
                      SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COCVSQ = SRC_GENIUS_DB.dbo.ZUM0DF00.M0CVSQ INNER JOIN
                      SRC_GENIUS_DB.dbo.ZUMYDF00 ON SRC_GENIUS_DB.dbo.ZUM0DF00.M0EDSG = SRC_GENIUS_DB.dbo.ZUMYDF00.MYEDSG
	WHERE     (SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMAPC IN ('CASP', 'CASPQ')) 
				AND (SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COCTCO = 'OCC') 
				AND (SRC_GENIUS_DB.dbo.ZUMYDF00.MYENU5 <> 0)


update EDW_Staging.genius.Policy
	set NumLawyers = nl.NumberOfLawyers
from EDW_Staging.genius.Policy pol
	inner join ##MAP_POLICY_NumLawyers  nl
		on pol.policyreferenceid= nl.PolicyNumber

-- Renewal not match expiry
            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##MAP_POLICY_RenewalNotMatchExpiry') )
                DROP TABLE ##MAP_POLICY_RenewalNotMatchExpiry;

--INSERT INTO [EDW_Staging].[dbo].[MAP_POLICY_RenewalNotMatchExpiry]
--           ([PolicyNumber]
--           ,[RenewalNotMatchExpiry])
	SELECT ltrim(rtrim(maporf)) as PolicyNumber
			, ltrim(rtrim(myco13)) as RenewalNotMatchExpiry
  INTO ##MAP_POLICY_RenewalNotMatchExpiry
  FROM         SRC_GENIUS_DB.dbo.ZUMADF00_Master INNER JOIN
                      SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ON 
                      SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMANU = SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMANU AND 
                      SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMASE = SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMASE INNER JOIN
                      SRC_GENIUS_DB.dbo.ZUM0DF00 ON SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMANU = SRC_GENIUS_DB.dbo.ZUM0DF00.M0MANU AND 
                      SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMASE = SRC_GENIUS_DB.dbo.ZUM0DF00.M0MASE AND 
                      SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COCVSQ = SRC_GENIUS_DB.dbo.ZUM0DF00.M0CVSQ INNER JOIN
                      SRC_GENIUS_DB.dbo.ZUMYDF00 ON SRC_GENIUS_DB.dbo.ZUM0DF00.M0EDSG = SRC_GENIUS_DB.dbo.ZUMYDF00.MYEDSG
WHERE     (SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMAPC IN ('CASP', 'CASPQ')) 
				AND (SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COCTCO = 'OCC') 
				AND (LTRIM(RTRIM(SRC_GENIUS_DB.dbo.ZUMYDF00.MYCO13)) <> '')
      

update EDW_Staging.genius.Policy
	set RenewalNotMatchExpiry = nl.RenewalNotMatchExpiry
from EDW_Staging.genius.Policy pol
	inner join ##MAP_POLICY_RenewalNotMatchExpiry  nl
		on pol.policyreferenceid= nl.PolicyNumber

------------------------------------------------------------------------------------
--- END code from edw_staging.dbo.usp_STG_CBE_Policy_AdditionalColumns
------------------------------------------------------------------------------------

-- ************************************************************* Exp_Date_Gen_Warranties update

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##Exp_Date_Gen_Warranties') )
                DROP TABLE ##Exp_Date_Gen_Warranties;

			SELECT LTRIM(RTRIM(MAPORF)) AS [PolicyNumber],
				   EDW_Staging.dbo.udfOconv(MYEDD1) AS EXP_DATE_GEN_WARRANTIES
			INTO ##Exp_Date_Gen_Warranties
			FROM SRC_GENIUS_DB.dbo.ZUMADF00_Master mst
				LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section sec
					ON mst.MAMANU = sec.SKMANU
					   AND mst.MAMASE = sec.SKMASE
				LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail secd
					ON sec.SKMANU = secd.SFMANU
					   AND sec.SKMASE = secd.SFMASE
					   AND sec.SKRKRS = secd.SFRKRS
				LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage cov
					ON secd.SFMANU = cov.COMANU
					   AND secd.SFMASE = cov.COMASE
					   AND secd.SFRKRS = cov.CORKRS
					   AND secd.SFSDSQ = cov.COSDSQ
				LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 ced
					ON cov.COMANU = ced.M0MANU
					   AND cov.COMASE = ced.M0MASE
					   AND cov.CORKRS = ced.M0RKRS
					   AND cov.COSDSQ = ced.M0SDSQ
					   AND cov.COCVSQ = ced.M0CVSQ
				LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 ext
					ON ced.M0EDSG = ext.MYEDSG
			WHERE (
					  cov.COCTCO = 'AGL'
					  AND MAMAPC = 'casp'
					  AND SFC2CD IN ( 'C41', 'C4K' )
					  AND MYEDD1 <> '0'
				  )
				  OR
				  (
					  cov.COCTCO = 'CONT'
					  AND MAMAPC = 'CEAR'
					  AND MYEDD1 <> '0'
				  );

		UPDATE EDW_Staging.Genius.Policy
		SET Exp_Date_Gen_Warranties = gen.EXP_DATE_GEN_WARRANTIES
		FROM EDW_Staging.Genius.Policy pol
			INNER JOIN ##Exp_Date_Gen_Warranties gen
				ON gen.PolicyNumber = pol.PolicyReferenceID;

------------------------------------------------------------------------------------
--- START code from edw_staging.dbo.usp_NoCommas_MaxEndorsement_Policy
------------------------------------------------------------------------------------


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
	FROM         EDW_Staging.genius.Policy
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
		  FROM EDW_Staging.genius.Policy
		  WHERE  PolicyCode + PolicyEndorsementNumber in (select PolCode_EndorsNum  from @STG_CBE_Policy_TMP)
  
  
  
TRUNCATE table EDW_Staging.genius.Policy


INSERT INTO EDW_Staging.genius.Policy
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
           , source_key)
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
        , @source_key AS source_key
		  FROM @STG_CBE_PolicyMax

------------------------------------------------------------------------------------
--- END code from edw_staging.dbo.usp_NoCommas_MaxEndorsement_Policy
------------------------------------------------------------------------------------
/*
--add uncoded record from usp_PostETLInsertUncoded_Policy
insert into edw_staging.genius.Policy
                      (PolicyCode, PolicyName, PolicyEndorsementNumber, MasterEndorsementStartDate, MasterEndorsementEndDate, Kalido_TransactionDateTime, 
                      PolicyReferenceID, PolicyRenewalOf, LastUpdatedDate, AWAC_Percent_Share, Commission_Percent, ReasonCode, CancellationTermsCode, 
                      ProductCode, PolicyTermCode, PolicyFormCode, BranchCode, PolicyCoverageTypeCode, InwardOutwardCode, PolicyTypeCode, NewRenewalCode, 
                      InstallmentFrequencyCode, PolicyStatusCode, PolicyRecordTypeCode, CountryOfOriginCode, NoOfInstallmentsCode, Employee_UnderwriterCode, 
                      Employee_UACode, BrokerContact_BrokerCode, BrokerContact_OrigBrokerCode, Company_BrokerCode, Company_InsuredCode, 
                      Company_AssuredCode, Company_ReAssuredCode, Company_RSCBrokerCode, Company_OriginatingBrokerCode, CompanyCaptiveCode, 
			PolicyInceptionDate, PolicyExpiryDate, PolicyWrittenDate, UnderwritingYear, PolicyInternalStatusCode,PLCY_RENEW_BUS_CD,PLCY_ASSMD_DIRECT_CD,SKELETON_CD,AUTH_CD,DEPT_CD,DateRecieved,BoundDate,DateQuoted,PendingLitDate,LineOfBusinessCode,PUCCode,SectionCode,
			HQ_State, HQ_Country, HQ_Region, source_key
 )
VALUES     ('-9999', 'Uncoded', '000', '01/01/1900', '01/01/1900', '01/01/2001 00:00:00', 'Uncoded', 'Uncoded', '01/01/1900', '0', '0', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', 
                      '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', 
                      '-9999', '-9999', '01/01/1900', '01/01/1900', '01/01/1900', '1900', '-9999','-9999','-9999','-9999','-9999','-9999','01/01/1900','01/01/1900','01/01/1900','01/01/1900','-9999','-9999','-9999','-9999','-9999','-9999', @source_key)
*/

--update from edw_staging.dbo.usp_BrokerageSpecialtyFlag                                                	
			UPDATE edw_staging.genius.policy 
				SET USBusType = bs.USBusinessType
					, USBusTypeFlag = bs.USBusinessFlag 
			FROM edw_staging.genius.policy pol
				INNER JOIN edw_staging.dbo._US_Brokerage_Specialty bs  -- current thinking is that this table is not manitained
					ON pol.policycode = bs.policycode
					
			UPDATE edw_staging.genius.policy 
			set PolicyTypeCode = 'CAS'
			where dept_cd like 'C8%' and PolicyTypeCode = 'PRO'
			UPDATE edw_staging.genius.policy 
			set PolicyTypeCode = 'PRO'
			where dept_cd in ('CB','PET') and PolicyTypeCode = 'CAS'


		--SD-249673.  set MaintenancePeriod
			UPDATE attp
			--As Source MYENU1 is of type DECIMAL(21,8) and considering its all values -it can fit into destinaion field of Decimal(6,2) 
			--TO make sure it doesn't give arithmatic overflow - needs converting to and from varchar 
			SET MaintenancePeriod = CASE WHEN mst.MAMAPC = 'CEAR' THEN CAST(LEFT(CAST(ext.MYENU1 AS VARCHAR(25)),7) AS DECIMAL(6,2)) ELSE 0 END 
			FROM edw_staging.genius.policy attp
			JOIN --on attp.PolicyReferenceID = MAPORF collate Latin1_General_CI_AI 

			src_genius_db.dbo.ZUMADF00_master mst
			ON (mst.MAMANU + mst.MAMASE) = attp.PolicyCode
			AND mst.MAMAPC IN ('CEAR', 'CASP')

			JOIN src_genius_db.dbo.ZUSKDF00_Section sec
			ON mst.MAMANU = sec.SKMANU AND mst.MAMASE = sec.SKMASE  -- policy level
			
			--section detail
			JOIN src_genius_db.dbo.ZUSFDF00_SectionDetail secd
			ON sec.SKMANU = secd.SFMANU AND sec.SKMASE = secd.SFMASE   -- policy level
			AND sec.SKRKRS = secd.SFRKRS  -- section level

			--coverage
			JOIN src_genius_db.dbo.ZUCODF00_Coverage cov
			ON secd.SFMANU = cov.COMANU AND secd.SFMASE = cov.COMASE  -- policy level
			AND secd.SFRKRS = cov.CORKRS -- section level
			AND secd.SFSDSQ = cov.COSDSQ  -- section detail
			AND cov.COCTCO IN ('AGL', 'CONT')
			
			JOIN src_genius_db.dbo.ZUM0DF00 ced ON cov.COMANU = ced.M0MANU AND cov.COMASE = ced.M0MASE
			AND cov.CORKRS = ced.M0RKRS
			AND cov.COSDSQ = ced.M0SDSQ
			AND cov.COCVSQ = ced.M0CVSQ
			
			JOIN src_genius_db.dbo.ZUMYDF00 ext ON ced.M0EDSG = ext.MYEDSG
 
		-- SD-249673 Maintenance Period Update - Code End 

------------------------------------------------------------------------------------------		
		--DELETE FROM [genius].policy WHERE PolicyCode != 804123001  -- DEBUG
        
		SELECT @vn_rows_processed = COUNT(*) FROM [genius].policy
	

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
	

