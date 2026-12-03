-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_Coverage


--performance : 8 minutes
CREATE   PROCEDURE  [Genius].[usp_load_Coverage]
AS

/*************************************************************************************************
**		Date:		    Author:					Description:
**		----------	------------	---------------------------------------
**		04/29/2020	RMG           Created the stored proc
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

    DECLARE @source_key TINYINT;
    SELECT  @source_key = source_key
    FROM    Insight.dbo.sources
    WHERE   source_name = 'genius';

---------------------------------------------------------------------
---  START StgCoverage_1_CDC DFT
---------------------------------------------------------------------

--the original UNIONed queries were slow so were re-engineered for performance

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##Unions') )
                DROP TABLE ##Unions;

SELECT    ZUCE.CEMANU ,  -- this part of the union is slow
                                ZUCE.CEMASE ,
                                ZUCE.CERKRS ,
                                CASE WHEN ZUSK.SKSXCD <> '*BK'
                                     THEN ZUSK.SKSXCD
                                     ELSE ''
                                END AS LAYER_CD ,
                                ZUCE.CESDSQ ,
                                ZUCE.CECVSQ ,
                                ZUCE.CEEDNO ,
                                ZUCE.CECTCC ,
                                ZUCE.CECTCO ,
                                ZUCE.CESTDT ,
                                ZUCE.CEENDT ,
                                ZUCE.CEOGCU ,
                                ZUCE.CECVLA ,
                                ZUCE.CED1OC ,
                                ZUCE.CEXSAM ,
                                ZUCE.CED2OC ,
                                ZUCE.CERAAM ,
                                ZUCE.CECVPR ,
                                ZUCE.CECVA1 ,
                                ZUCE.CEEAEA ,
                                ZUCE.CEPBAM ,
                                CASE WHEN MACNCD IN ( 'NUIC', 'AWAU' )
                                     THEN ZUCE.CECVN1
                                     ELSE '-9999'
                                END AS CECVN1 ,
                                ZUCE.CECV1L ,
                                ZUCE.CECV1F ,
                                ZUCE.CECV2L ,
                                ZUCE.CECV2F ,
                                ZUCE.CECV3L ,
                                ZUCE.CECV3F ,
                                ZUMZDF00.MZENU1 ,
                                ZUMZDF00.MZENU2 ,
                                ZUMZDF00.MZENU3 ,
                                ZUMZDF00.MZENU4 ,
                                ZUMZDF00.MZENU5 ,
                                ZUMZDF00.MZENU6 ,
                                ZUMZDF00.MZCO01 ,
                                ZUMZDF00.MZCO02 ,
                                ZUMZDF00.MZEDD1 ,
                                ZUMZDF00.MZEDD2 ,
                                ZUMZDF00.MZEDD3 ,
                                ZUMZDF00.MZEDD4 ,
                                ZUMZDF00.MZEDR1 ,
                                ZUMZDF00.MZEDR2 ,
                                ZUCE.CEPRCO ,
                                ZHAVDF00_Value.AVAVDS ,
                                --ZHCVDF00.CVV235 , --old
                                --CASE WHEN ZHCVDF00.CVVG01 = 'IC'
                                --     THEN ZHCVDF00.CVV235
                                --     ELSE '-9999'
                                --END AS CVV235 ,
                                CAST('-9999' AS VARCHAR(30)) AS CVV235 ,  -- update this later for performance reasons
                                ZUMZDF00.MZEDR3 ,
                                ZUMZDF00.MZCO04 ,
                                ZUMZDF00.MZCO05 ,
                                ZUMZDF00.MZCO06 ,
                                ISNULL(ZHKT.KTCTLN, 'Uncoded') AS KTCTLN ,
                                ZNNRDF00.NarrativeText ,
                                RTRIM(CASE WHEN ZUSK.SKSXCD <> '*BK'
                                           THEN ZUCE.CEMANU + ZUCE.CEMASE
                                                + ZUCE.CERKRS + ZUSK.SKSXCD
                                                + ZUCE.CESDSQ + ZUCE.CECVSQ
                                           ELSE ZUCE.CEMANU + ZUCE.CEMASE
                                                + ZUCE.CERKRS + ZUCE.CESDSQ
                                                + ZUCE.CECVSQ
                                      END) AS CoverageCode
                      INTO ##Unions
                      FROM      SRC_GENIUS_DB.dbo.ZHAVDF00_Value
                                RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement ZUCE
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section ZUSK ON ZUCE.CEMANU = ZUSK.SKMANU
                                                              AND ZUCE.CEMASE = ZUSK.SKMASE
                                                              AND ZUCE.CERKRS = ZUSK.SKRKRS
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA ON ZUCE.CEMANU = ZUMA.MAMANU
                                                              AND ZUCE.CEMASE = ZUMA.MAMASE ON SRC_GENIUS_DB.dbo.ZHAVDF00_Value.AVVLCD = ZUCE.CECV1L
                                                              AND SRC_GENIUS_DB.dbo.ZHAVDF00_Value.AVAVCD = ZUCE.CECV1F
                                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 ON ZUCE.CEMANU = SRC_GENIUS_DB.dbo.ZUM0DF00.M0MANU
                                                              AND ZUCE.CEMASE = SRC_GENIUS_DB.dbo.ZUM0DF00.M0MASE
                                                              AND ZUCE.CERKRS = SRC_GENIUS_DB.dbo.ZUM0DF00.M0RKRS
                                                              AND ZUCE.CESDSQ = SRC_GENIUS_DB.dbo.ZUM0DF00.M0SDSQ
                                                              AND ZUCE.CECVSQ = SRC_GENIUS_DB.dbo.ZUM0DF00.M0CVSQ
                                --LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHCVDF00
                                RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZUMZDF00
                                 --ON SRC_GENIUS_DB.dbo.ZHCVDF00.CVV243 = SRC_GENIUS_DB.dbo.ZUMZDF00.MZCO01
                                  ON SRC_GENIUS_DB.dbo.ZUM0DF00.M0EDSG = SRC_GENIUS_DB.dbo.ZUMZDF00.MZEDSG
                                                              AND ZUCE.CEEDNO = SRC_GENIUS_DB.dbo.ZUMZDF00.MZVENM
                                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHKTDF00_CoverageType ZHKT ON ZHKT.KTCTCO = ZUCE.CECTCO
                                LEFT OUTER JOIN EDW_Staging.genius.Narrative ZNNRDF00 ON ZNNRDF00.NarrativeGroupCode = ZUCE.CECVNG
                      WHERE     CEMANU + CEMASE IN (
                                SELECT DISTINCT
                                        MEMANU + MEMASE
                                FROM    EDW_Staging.genius.MAP_POLICY_CDC )

UPDATE cov
SET CVV235 = CASE WHEN ZHCV.CVVG01 = 'IC' THEN ZHCV.CVV235 ELSE '-9999' END
FROM ##Unions cov
JOIN SRC_GENIUS_DB.dbo.ZHCVDF00 ZHCV
ON cov.MZCO01 = ZHCV.CVV243


--second part of UNION
            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##Union2') )
                DROP TABLE ##Union2;


                      SELECT    ZUCE.CEMANU ,
                                ZUCE.CEMASE ,
                                ZUCE.CERKRS ,
                                CASE WHEN ZUSK.SKSXCD <> '*BK'
                                     THEN ZUSK.SKSXCD
                                     ELSE ''
                                END AS LAYER_CD ,
                                ZUCE.CESDSQ ,
                                ZUCE.CECVSQ ,
                                ZUCE.CEEDNO ,
                                ZUCE.CECTCC ,
                                ZUCE.CECTCO ,
                                ZUCE.CESTDT ,
                                ZUCE.CEENDT ,
                                ZUCE.CEOGCU ,
                                ZUCE.CECVLA ,
                                ZUCE.CED1OC ,
                                ZUCE.CEXSAM ,
                                ZUCE.CED2OC ,
                                ZUCE.CERAAM ,
                                ZUCE.CECVPR ,
                                ZUCE.CECVA1 ,
                                ZUCE.CEEAEA ,
                                ZUCE.CEPBAM ,
                                CASE WHEN MACNCD IN ( 'NUIC', 'AWAU' )
                                     THEN ZUCE.CECVN1
                                     ELSE '-9999'
                                END AS CECVN1 ,
                                ZUCE.CECV1L ,
                                ZUCE.CECV1F ,
                                ZUCE.CECV2L ,
                                ZUCE.CECV2F ,
                                ZUCE.CECV3L ,
                                ZUCE.CECV3F ,
                                ZUMZDF00.MZENU1 ,
                                ZUMZDF00.MZENU2 ,
                                ZUMZDF00.MZENU3 ,
                                ZUMZDF00.MZENU4 ,
                                ZUMZDF00.MZENU5 ,
                                ZUMZDF00.MZENU6 ,
                                ZUMZDF00.MZCO01 ,
                                ZUMZDF00.MZCO02 ,
                                ZUMZDF00.MZEDD1 ,
                                ZUMZDF00.MZEDD2 ,
                                ZUMZDF00.MZEDD3 ,
                                ZUMZDF00.MZEDD4 ,
                                ZUMZDF00.MZEDR1 ,
                                ZUMZDF00.MZEDR2 ,
                                ZUCE.CEPRCO ,
                                ZHAVDF00_Value.AVAVDS ,
                                --ZHCVDF00.CVV235 , --old
                                CASE WHEN ZHCVDF00.CVVG01 = 'IC'
                                     THEN ZHCVDF00.CVV235
                                     ELSE '-9999'
                                END AS CVV235 ,
                                ZUMZDF00.MZEDR3 ,
                                ZUMZDF00.MZCO04 ,
                                ZUMZDF00.MZCO05 ,
                                ZUMZDF00.MZCO06 ,
                                ISNULL(ZHKT.KTCTLN, 'Uncoded') AS KTCTLN ,
                                ZNNRDF00.NarrativeText ,
                                RTRIM(CASE WHEN ZUSK.SKSXCD <> '*BK'
                                           THEN ZUCE.CEMANU + ZUCE.CEMASE
                                                + ZUCE.CERKRS + ZUSK.SKSXCD
                                                + ZUCE.CESDSQ + ZUCE.CECVSQ
                                           ELSE ZUCE.CEMANU + ZUCE.CEMASE
                                                + ZUCE.CERKRS + ZUCE.CESDSQ
                                                + ZUCE.CECVSQ
                                      END) AS CoverageCode
                      INTO ##Union2
                      FROM      SRC_GENIUS_DB.dbo.ZHAVDF00_Value
                                RIGHT OUTER JOIN 
                                SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement ZUCE
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section ZUSK ON ZUCE.CEMANU = ZUSK.SKMANU
                                                              AND ZUCE.CEMASE = ZUSK.SKMASE
                                                              AND ZUCE.CERKRS = ZUSK.SKRKRS
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA ON ZUCE.CEMANU = ZUMA.MAMANU
                                                              AND ZUCE.CEMASE = ZUMA.MAMASE
                                                               ON ZHAVDF00_Value.AVVLCD = ZUCE.CECV1L
                                                              AND ZHAVDF00_Value.AVAVCD = ZUCE.CECV1F
                                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 ON ZUCE.CEMANU = ZUM0DF00.M0MANU
                                                            AND ZUCE.CEMASE = ZUM0DF00.M0MASE
                                                            AND ZUCE.CERKRS = ZUM0DF00.M0RKRS
                                                            AND ZUCE.CESDSQ = ZUM0DF00.M0SDSQ
                                                            AND ZUCE.CECVSQ = ZUM0DF00.M0CVSQ
                                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHCVDF00
                                RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZUMZDF00
                                 ON ZHCVDF00.CVV243 = ZUMZDF00.MZCO01
                                 ON ZUM0DF00.M0EDSG = ZUMZDF00.MZEDSG
                                                              AND ZUCE.CEEDNO = ZUMZDF00.MZVENM
                                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHKTDF00_CoverageType ZHKT ON ZHKT.KTCTCO = ZUCE.CECTCO
                                LEFT OUTER JOIN EDW_Staging.genius.Narrative ZNNRDF00 ON ZNNRDF00.NarrativeGroupCode = ZUCE.CECVNG
                     
                     --this is the performance killer in this query
                     /* WHERE     RTRIM(CASE WHEN ZUSK.SKSXCD <> '*BK'
                                           THEN ZUCE.CEMANU + ZUCE.CEMASE
                                                + ZUCE.CERKRS + ZUSK.SKSXCD
                                                + ZUCE.CESDSQ + ZUCE.CECVSQ
                                           ELSE ZUCE.CEMANU + ZUCE.CEMASE
                                                + ZUCE.CERKRS + ZUCE.CESDSQ
                                                + ZUCE.CECVSQ
                                      END)
COLLATE SQL_Latin1_General_CP1_CI_AS NOT IN (
                                SELECT DISTINCT
                                        COV_CD
                                FROM    EDW_PREPROD.dbo.ATT_COV )
*/

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##Union3') )
                DROP TABLE ##Union3;

--SELECT TOP 10 CoverageCode FROM ##Union2
--1 minute to this point
--performance killed by this
--1 minute for this
SELECT u2.*
--INTO ##SetOfCoveragesWhoseParentPolicyHasChanged
INTO ##Union3
FROM ##Union2 u2
LEFT JOIN (SELECT DISTINCT MEMANU + MEMASE AS PolicyCode FROM EDW_Staging.genius.MAP_POLICY_CDC) mpcdc
ON u2.CEMANU + u2.CEMASE = mpcdc.PolicyCode

--LEFT JOIN (SELECT DISTINCT COV_CD FROM EDW_PREPROD.dbo.ATT_COV) ac
--ON u2.CoverageCode COLLATE SQL_Latin1_General_CP1_CI_AS = ac.COV_CD

WHERE 1 = 1
AND mpcdc.PolicyCode IS NOT NULL
--AND ac.COV_CD IS NULL
--AND u2.CoverageCode = '00037301803001007'

/*

-----------------------------------------------------------------------------
---COMMENTING THIS BLOCK OUT FOR NOW TO REDUCE THE VOLUME OF DATA RMG 09/12/2020
-----------------------------------------------------------------------------

UNION ALL
SELECT u2.*
--INTO ##SetOfNewCoverages
FROM ##Union2 u2
LEFT JOIN (SELECT DISTINCT COV_CD FROM EDW_PREPROD.dbo.ATT_COV) ac
ON u2.CoverageCode COLLATE SQL_Latin1_General_CP1_CI_AS = ac.COV_CD
WHERE 1 = 1
AND ac.COV_CD IS NULL
--AND u2.CoverageCode = '00209201801001001'
*/

--##SetOfCoveragesWhoseParentPolicyHasChanged
--##SetOfNewCoverages

/*
DELETE FROM ##Union2
WHERE CEMANU + CEMASE NOT IN (
                                SELECT DISTINCT
                                        MEMANU + MEMASE
                                FROM    EDW_Staging.genius.MAP_POLICY_CDC )
AND CoverageCode COLLATE SQL_Latin1_General_CP1_CI_AS NOT IN (
                                SELECT DISTINCT
                                        COV_CD
                                FROM    EDW_PREPROD.dbo.ATT_COV )
*/

/*
DELETE FROM ##Union2
WHERE CEMANU + CEMASE NOT IN (
                                SELECT DISTINCT
                                        MEMANU + MEMASE
                                FROM    EDW_Staging.genius.MAP_POLICY_CDC )

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##Union3') )
                DROP TABLE ##Union3;
--551,656
--we can't just remove all coverages that are already in edw_preprod
--the pattern is to reload all coverages if the policy has changed (as determined by the first part of the union query)
--
SELECT u2.*
INTO ##union3
FROM ##Union2 u2
LEFT JOIN EDW_PREPROD.dbo.ATT_COV ac
ON u2.CoverageCode COLLATE SQL_Latin1_General_CP1_CI_AS = ac.COV_CD
WHERE ac.COV_CD IS NULL
AND u2.CEMANU + u2.CEMASE NOT IN (
                                SELECT DISTINCT
                                        MEMANU + MEMASE
                                FROM    EDW_Staging.genius.MAP_POLICY_CDC )

--SELECT COUNT(*) FROM ##Union3

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##Union2') )
                DROP TABLE ##Union2;
*/
--1 minutes to this point

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##UnSet') )
                DROP TABLE ##UnSet;

SELECT    CEMANU ,
                                CEMASE ,
                                CERKRS ,
                                LAYER_CD ,
                                CESDSQ ,
                                CECVSQ ,
                                CEEDNO ,
                                CECTCC ,
                                CECTCO ,
                                CESTDT ,
                                CEENDT ,
                                CEOGCU ,
                                CECVLA ,
                                CED1OC ,
                                CEXSAM ,
                                CED2OC ,
                                CERAAM ,
                                CECVPR ,
                                CECVA1 ,
                                CEEAEA ,
                                CEPBAM ,
                                CECVN1 ,
                                CECV1L ,
                                CECV1F ,
                                CECV2L ,
                                CECV2F ,
                                CECV3L ,
                                CECV3F ,
                                MZENU1 ,
                                MZENU2 ,
                                MZENU3 ,
                                MZENU4 ,
                                MZENU5 ,
                                MZENU6 ,
                                MZCO01 ,
                                MZCO02 ,
                                MZEDD1 ,
                                MZEDD2 ,
                                MZEDD3 ,
                                MZEDD4 ,
                                MZEDR1 ,
                                MZEDR2 ,
                                CEPRCO ,
                                AVAVDS ,
                                CVV235 ,
                                MZEDR3 ,
                                MZCO04 ,
                                MZCO05 ,
                                MZCO06 ,
                                KTCTLN ,
                                NarrativeText ,
                                CoverageCode
                      INTO ##UnSet
                      FROM ##Unions
                      UNION ALL
                      SELECT    CEMANU ,
                                CEMASE ,
                                CERKRS ,
                                LAYER_CD ,
                                CESDSQ ,
                                CECVSQ ,
                                CEEDNO ,
                                CECTCC ,
                                CECTCO ,
                                CESTDT ,
                                CEENDT ,
                                CEOGCU ,
                                CECVLA ,
                                CED1OC ,
                                CEXSAM ,
                                CED2OC ,
                                CERAAM ,
                                CECVPR ,
                                CECVA1 ,
                                CEEAEA ,
                                CEPBAM ,
                                CECVN1 ,
                                CECV1L ,
                                CECV1F ,
                                CECV2L ,
                                CECV2F ,
                                CECV3L ,
                                CECV3F ,
                                MZENU1 ,
                                MZENU2 ,
                                MZENU3 ,
                                MZENU4 ,
                                MZENU5 ,
                                MZENU6 ,
                                MZCO01 ,
                                MZCO02 ,
                                MZEDD1 ,
                                MZEDD2 ,
                                MZEDD3 ,
                                MZEDD4 ,
                                MZEDR1 ,
                                MZEDR2 ,
                                CEPRCO ,
                                AVAVDS ,
                                CVV235 ,
                                MZEDR3 ,
                                MZCO04 ,
                                MZCO05 ,
                                MZCO06 ,
                                KTCTLN ,
                                NarrativeText ,
                                CoverageCode
                      FROM ##union3

--1.5 minutes to here

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##resCov') )
                DROP TABLE ##resCov;

SELECT  s1.CEMANU ,
        s1.CEMASE ,
        s1.CERKRS ,
        s1.LAYER_CD ,
        s1.CESDSQ ,
        s1.CECVSQ ,
        s1.CEEDNO ,
        s1.CECTCC ,
        s1.CECTCO ,
        s1.COV_POLL_CD ,
        s1.COV_IND_CLASS ,
        s1.CoverageEndorsementStartDate ,
        s1.Kalido_TransactionDateTime ,
        s1.CoverageEndorsementEndDate ,
        s1.CEOGCU ,
        s1.CECVLA ,
        s1.CED1OC ,
        s1.CEXSAM ,
        s1.CED2OC ,
        s1.CERAAM ,
        s1.CECVPR ,
        s1.CECVA1 ,
        s1.CEEAEA ,
        s1.CEPBAM ,
        s1.COV_NBR_1 ,
        s1.CECV1L ,
        s1.COV_FLG_1 ,
        s1.CECV2L ,
        s1.COV_FLG_2 ,
        s1.CECV3L ,
        s1.COV_FLG_3 ,
        CASE WHEN LEFT(COV_EXT_NBR_1, 2) = '0.'
             THEN SUBSTRING(COV_EXT_NBR_1, 2, LEN(COV_EXT_NBR_1))
             ELSE COV_EXT_NBR_1
        END AS COV_EXT_NBR_1 ,
        CASE WHEN LEFT(COV_EXT_NBR_2, 2) = '0.'
             THEN SUBSTRING(COV_EXT_NBR_2, 2, LEN(COV_EXT_NBR_2))
             ELSE COV_EXT_NBR_2
        END AS COV_EXT_NBR_2 ,
        CASE WHEN LEFT(COV_EXT_NBR_3, 2) = '0.'
             THEN SUBSTRING(COV_EXT_NBR_3, 2, LEN(COV_EXT_NBR_3))
             ELSE COV_EXT_NBR_3
        END AS COV_EXT_NBR_3 ,
        CASE WHEN LEFT(COV_EXT_NBR_4, 2) = '0.'
             THEN SUBSTRING(COV_EXT_NBR_4, 2, LEN(COV_EXT_NBR_4))
             ELSE COV_EXT_NBR_4
        END AS COV_EXT_NBR_4 ,
        CASE WHEN LEFT(COV_EXT_NBR_5, 2) = '0.'
             THEN SUBSTRING(COV_EXT_NBR_5, 2, LEN(COV_EXT_NBR_5))
             ELSE COV_EXT_NBR_5
        END AS COV_EXT_NBR_5 ,
        CASE WHEN LEFT(COV_EXT_NBR_6, 2) = '0.'
             THEN SUBSTRING(COV_EXT_NBR_6, 2, LEN(COV_EXT_NBR_6))
             ELSE COV_EXT_NBR_6
        END AS COV_EXT_NBR_6 ,
        s1.MZCO01 ,
        s1.COV_EXT_CD_1 ,
        s1.MZCO02 ,
        s1.COV_EXT_CD_2 ,
        s1.COV_EXT_DT_1 ,
        s1.COV_EXT_DT_2 ,
        s1.COV_EXT_DT_3 ,
        s1.COV_EXT_DT_4 ,
        s1.COV_EXT_REF_1 ,
        s1.COV_EXT_REF_2 ,
        s1.COV_ProductCode ,
        s1.AVAVDS ,
        s1.CVV235 ,
        s1.MZENU6 ,
        s1.MZEDR3 ,
        s1.MZCO04 ,
        s1.MZCO05 ,
        s1.MZCO06 ,
        s1.KTCTLN ,
        s1.CoverageCode ,
        CAST (s1.NarrativeText AS VARCHAR(1200)) AS NarrativeText
INTO ##resCov
FROM    ( SELECT DISTINCT
                    CEMANU ,
                    CEMASE ,
                    CERKRS ,
                    LAYER_CD ,
                    CESDSQ ,
                    CECVSQ ,
                    CEEDNO ,
                    CECTCC ,
                    CECTCO ,
                    CASE WHEN ( CECTCO = 'DATA' )
                         THEN EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(AVAVDS,
                                                              '-9999')
                         ELSE '-9999'
                    END AS COV_POLL_CD ,
                    CASE WHEN ( CECTCO = 'DATA' )
                         THEN EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(CVV235,
                                                              '-9999')
                         ELSE '-9999'
                    END AS COV_IND_CLASS ,
                    EDW_Staging.dbo.udfOconv(CESTDT) AS CoverageEndorsementStartDate ,
                    CAST (EDW_Staging.dbo.udfOconv(CESTDT) AS VARCHAR(20)) AS Kalido_TransactionDateTime ,
                    EDW_Staging.dbo.udfOconv(CEENDT) AS CoverageEndorsementEndDate ,
                    CEOGCU ,
                    CECVLA ,
                    CED1OC ,
                    CEXSAM ,
                    CED2OC ,
                    CERAAM ,
                    CECVPR ,
                    CECVA1 ,
                    CEEAEA ,
                    CEPBAM ,
                    EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(CECVN1,
                                                              '-9999') AS COV_NBR_1 ,
                    CECV1L ,
                    EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(CECV1F, '') AS COV_FLG_1 ,
                    CECV2L ,
                    EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(CECV2F, '') AS COV_FLG_2 ,
                    CECV3L ,
                    EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(CECV3F, '') AS COV_FLG_3 ,
                    EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(MZENU1,
                                                              '-9999') AS COV_EXT_NBR_1 ,
                    EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(MZENU2,
                                                              '-9999') AS COV_EXT_NBR_2 ,
                    EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(MZENU3,
                                                              '-9999') AS COV_EXT_NBR_3 ,
                    EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(MZENU4,
                                                              '-9999') AS COV_EXT_NBR_4 ,
                    EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(MZENU5,
                                                              '-9999') AS COV_EXT_NBR_5 ,
                    MZENU6 ,
                    EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(MZENU6,
                                                              '-9999') AS COV_EXT_NBR_6 ,
                    MZCO01 ,
                    EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(MZCO01,
                                                              'Uncoded') AS COV_EXT_CD_1 ,
                    MZCO02 ,
                    EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(MZCO02,
                                                              'Uncoded') AS COV_EXT_CD_2 ,
                    CASE WHEN ( LEN(MZEDD1) <> 7
                                OR MZEDD1 IS NULL
                              ) THEN '01/01/1900'
                         ELSE EDW_Staging.dbo.udfOconv(MZEDD1)
                    END AS COV_EXT_DT_1 ,
                    CASE WHEN ( LEN(MZEDD2) <> 7
                                OR MZEDD2 IS NULL
                              ) THEN '01/01/1900'
                         ELSE EDW_Staging.dbo.udfOconv(MZEDD2)
                    END AS COV_EXT_DT_2 ,
                    CASE WHEN ( LEN(MZEDD3) <> 7
                                OR MZEDD3 IS NULL
                              ) THEN '01/01/1900'
                         ELSE EDW_Staging.dbo.udfOconv(MZEDD3)
                    END AS COV_EXT_DT_3 ,
                    CASE WHEN ( LEN(MZEDD4) <> 7
                                OR MZEDD4 IS NULL
                              ) THEN '01/01/1900'
                         ELSE EDW_Staging.dbo.udfOconv(MZEDD4)
                    END AS COV_EXT_DT_4 ,
                    EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(MZEDR1,
                                                              'Uncoded') AS COV_EXT_REF_1 ,
                    EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(MZEDR2,
                                                              'Uncoded') AS COV_EXT_REF_2 ,
                    EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(CEPRCO,
                                                              '-9999') AS COV_ProductCode ,
                    AVAVDS ,
                    CVV235 ,
                    MZEDR3 ,
                    MZCO04 ,
                    MZCO05 ,
                    MZCO06 ,
                    KTCTLN ,
                    NarrativeText ,
                    CoverageCode ,
                    CAST(CAST(( CECVA1 * CEEAEA ) AS MONEY) AS FLOAT) AS PremiumUSD ,
                    CAST(( CECVLA * CEEAEA ) AS DECIMAL(38, 3)) AS LimitAmountUSD ,
                    CAST(CAST(( CEXSAM * CEEAEA ) AS MONEY) AS FLOAT) AS Deductible1USD ,
                    CAST(CAST(( CERAAM * CEEAEA ) AS MONEY) AS FLOAT) AS Deductible2USD
          FROM      ( SELECT    CEMANU ,
                                CEMASE ,
                                CERKRS ,
                                LAYER_CD ,
                                CESDSQ ,
                                CECVSQ ,
                                CEEDNO ,
                                CECTCC ,
                                CECTCO ,
                                CESTDT ,
                                CEENDT ,
                                CEOGCU ,
                                CECVLA ,
                                CED1OC ,
                                CEXSAM ,
                                CED2OC ,
                                CERAAM ,
                                CECVPR ,
                                CECVA1 ,
                                CEEAEA ,
                                CEPBAM ,
                                CECVN1 ,
                                CECV1L ,
                                CECV1F ,
                                CECV2L ,
                                CECV2F ,
                                CECV3L ,
                                CECV3F ,
                                MZENU1 ,
                                MZENU2 ,
                                MZENU3 ,
                                MZENU4 ,
                                MZENU5 ,
                                MZENU6 ,
                                MZCO01 ,
                                MZCO02 ,
                                MZEDD1 ,
                                MZEDD2 ,
                                MZEDD3 ,
                                MZEDD4 ,
                                MZEDR1 ,
                                MZEDR2 ,
                                CEPRCO ,
                                AVAVDS ,
                                CVV235 ,
                                MZEDR3 ,
                                MZCO04 ,
                                MZCO05 ,
                                MZCO06 ,
                                KTCTLN ,
                                NarrativeText ,
                                CoverageCode
                      FROM ##UnSet
                    ) T1
        ) s1
ORDER BY s1.CoverageCode

-- above takes 4 minutes

------------------------------------------------------------------------
---  END StgCoverage_1_CDC DFT
------------------------------------------------------------------------

------------------------------------------------------------------------
--- START LOAD OF Coverage table

        BEGIN TRANSACTION; 

        TRUNCATE TABLE EDW_Staging.genius.Coverage
--SELECT * FROM information_schema.columns WHERE table_name = 'stg_cbe_Coverage' ORDER BY COLUMN_NAME
--SELECT * FROM information_schema.columns WHERE table_name = 'Coverage' AND TABLE_SCHEMA = 'Genius' ORDER BY COLUMN_NAME

INSERT INTO EDW_Staging.genius.Coverage (ADMITTED
, AUDITABLE
, COV_EXT_CD_1
, COV_EXT_CD_2
, COV_EXT_DT_1
, COV_EXT_DT_2
, COV_EXT_DT_3
, COV_EXT_DT_4
, COV_EXT_NBR_1
, COV_EXT_NBR_2
, COV_EXT_NBR_3
, COV_EXT_NBR_4
, COV_EXT_NBR_5
, COV_EXT_NBR_6
, COV_EXT_REF_1
, COV_EXT_REF_2
, COV_FLG_1
, COV_FLG_2
, COV_FLG_3
, COV_IND_CLASS
, COV_NARTVE
, COV_NBR_1
, COV_POLL_CD
, COV_ProductCode
, CoverageCategory
, CoverageCode
, CoverageEndorsementEndDate
, CoverageEndorsementNumber
, CoverageEndorsementStartDate
, CoverageName
, CoverageOrigCurrency
, CoverageType
, Deductible1
, Deductible1Currency
, Deductible1USD
, Deductible2
, Deductible2Currency
, Deductible2USD
, ExchangeRate
, EXEMPT
, Kalido_TransactionDateTime
, LimitAmount
, LimitAmountUSD
, NJ_SURPLUS
, PolicyCode
, Premium
, PremiumRate
, PremiumUSD
, RatingBasisAmount
, SectionCode
, SectionDetailCode
, SUB_PROD_COMM_PCT
, source_key
)

SELECT CAST(MZCO04 AS VARCHAR(50)) AS ADMITTED
, CAST(MZCO06 AS VARCHAR(50)) AS AUDITABLE
, CAST(COV_EXT_CD_1 AS VARCHAR(20)) AS COV_EXT_CD_1
, CAST(COV_EXT_CD_2 AS VARCHAR(20)) AS COV_EXT_CD_2
, CAST(COV_EXT_DT_1 AS VARCHAR(20)) AS COV_EXT_CD_1
, CAST(COV_EXT_DT_2 AS VARCHAR(20)) AS COV_EXT_DT_2
, CAST(COV_EXT_DT_3 AS VARCHAR(20)) AS COV_EXT_DT_3
, CAST(COV_EXT_DT_4 AS VARCHAR(20)) AS COV_EXT_DT_4
, CAST(COV_EXT_NBR_1 AS VARCHAR(50)) AS COV_EXT_NBR_1
, CAST(COV_EXT_NBR_2 AS VARCHAR(50)) AS COV_EXT_NBR_2
, CAST(COV_EXT_NBR_3 AS VARCHAR(50)) AS COV_EXT_NBR_3
, CAST(COV_EXT_NBR_4 AS VARCHAR(50)) AS COV_EXT_NBR_4
, CAST(COV_EXT_NBR_5 AS VARCHAR(50)) AS COV_EXT_NBR_5
, CAST(COV_EXT_NBR_6 AS VARCHAR(50)) AS COV_EXT_NBR_6
, CAST(COV_EXT_REF_1 AS VARCHAR(20)) AS COV_EXT_REF_1
, CAST(COV_EXT_REF_2 AS VARCHAR(20)) AS COV_EXT_REF_2
, CAST(COV_FLG_1 AS VARCHAR(20)) AS COV_FLG_1
, CAST(COV_FLG_2 AS VARCHAR(20)) AS COV_FLG_2
, CAST(COV_FLG_3 AS VARCHAR(20)) AS COV_FLG_3
, CAST(COV_IND_CLASS AS VARCHAR(50)) AS COV_IND_CLASS
, CAST(NarrativeText AS VARCHAR(1200)) AS COV_NARTVE
, CAST(COV_NBR_1 AS VARCHAR(200)) AS COV_NBR_1
, CAST(COV_POLL_CD AS VARCHAR(50)) AS COV_POLL_CD
, CAST(COV_ProductCode AS VARCHAR(20)) AS COV_ProductCode
, CAST(CECTCC AS VARCHAR(200)) AS CoverageCategory
, CAST(CoverageCode AS VARCHAR(200)) AS CoverageCode
, CoverageEndorsementEndDate
, CAST(CEEDNO AS VARCHAR(200)) AS CoverageEndorsementNumber
, CoverageEndorsementStartDate
, CAST(CEMANU + CEMASE + CERKRS + CESDSQ + CECTCO AS VARCHAR(200)) AS CoverageName
, CASE WHEN CEOGCU IS NULL OR TRIM(CAST(CEOGCU AS varchar(200))) = '' THEN '-9999' ELSE TRIM(CAST(CEOGCU AS varchar(200))) END AS CoverageOrigCurrency
, CAST(KTCTLN AS VARCHAR(200)) AS CoverageType
, CAST(CEXSAM AS VARCHAR(200)) AS Deductible1
, CAST(CED1OC AS VARCHAR(200)) AS Deductible1Currency
--, CAST((CEXSAM * CEEAEA) AS VARCHAR(200)) AS Deductible1USD
, CAST((CAST(CEXSAM * CEEAEA AS DECIMAL(18,2))) AS VARCHAR(200)) AS Deductible1USD
, CAST(CERAAM AS VARCHAR(200)) AS Deductible2
, CAST(CED2OC AS VARCHAR(200)) AS Deductible2Currency
--, CAST((CERAAM * CEEAEA) AS VARCHAR(200)) AS Deductible2USD
, CAST((CAST(CERAAM * CEEAEA AS DECIMAL(18,2))) AS VARCHAR(200)) AS Deductible2USD
, CAST(CEEAEA AS VARCHAR(20)) AS ExchangeRate
, CAST(MZCO05 AS VARCHAR(50)) AS EXEMPT
, CAST((Kalido_TransactionDateTime + ' ' + '00:' + RIGHT(CEEDNO,2) + ':00') AS VARCHAR(200)) AS Kalido_TransactionDateTime
, CAST(CECVLA AS VARCHAR(200)) AS LimitAmount
--, CAST((CECVLA * CEEAEA) AS VARCHAR(200)) AS LimitAmountUSD
, CAST((CAST(CECVLA * CEEAEA AS DECIMAL(18,2))) AS VARCHAR(200)) AS LimitAmountUSD
, CAST(MZEDR3 AS VARCHAR(50)) AS NJ_SURPLUS
, CAST(CEMANU + CEMASE AS VARCHAR(200)) AS PolicyCode
, CAST(CECVA1 AS VARCHAR(200)) AS Premium
, CAST(CECVPR AS VARCHAR(200)) AS PremiumRate
--, CAST((CECVA1 * CEEAEA) AS VARCHAR(200)) AS PremiumUSD
, CAST((CAST(CECVA1 * CEEAEA AS DECIMAL(18,2))) AS VARCHAR(200)) AS PremiumUSD
, CAST(CEPBAM AS VARCHAR(200)) AS RatingBasisAmount
, CAST((CEMANU + CEMASE + CERKRS) AS VARCHAR(20)) AS SectionCode
, CAST((CEMANU + CEMASE + CERKRS + TRIM(LAYER_CD) + CESDSQ) AS VARCHAR(200)) AS SectionDetailCode
, CAST(MZENU6 AS VARCHAR(50)) AS SUB_PROD_COMM_PCT
, @source_key AS source_key
FROM ##resCov

--this causes us trouble in that it ensures everything we load in edw_staging gets a new hash value
--don't use it
					--UPDATE edw_staging.genius.Coverage
					--SET Kalido_Transactiondatetime = (convert(VARCHAR(15),getdate(),101) + ' 00:' + right(CoverageEndorsementNumber,2) + ':00')
					--WHERE  kalido_transactiondatetime <= getdate()

/*
ALTER TABLE [Genius].[Coverage] ADD  CONSTRAINT [PK_Coverage] PRIMARY KEY CLUSTERED 
(
	[CoverageCode] ASC,
	[CoverageEndorsementNumber] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 90) ON [PRIMARY]

SELECT CoverageCode, CEEDNO, COUNT(*) FROM ##resCov GROUP BY 
CoverageCode, CEEDNO
HAVING COUNT(*) > 1
ORDER BY COUNT(*) DESC

SELECT * FROM ##resCov WHERE CoverageCode = '00029701901001003' AND CEEDNO = '000'

SELECT * FROM ##resCov WHERE CoverageCode = '78456500101001003' AND CEEDNO = '000'

sELECT * FROM ##unions WHERE CoverageCode = '78456500101001003' AND CEEDNO = '000'
SELECT * FROM ##union3 WHERE CoverageCode = '78456500101001003' AND CEEDNO = '000'
*/	
------------------------------------------------------------------------------------------		
    --DELETE FROM [genius].Coverage WHERE PolicyCode != 804123001  -- DEBUG
        
		SELECT @vn_rows_processed = COUNT(*) FROM [genius].Coverage
	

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
	

