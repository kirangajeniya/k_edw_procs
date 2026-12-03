-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_SectionDetail


-- EXEC EDW_Staging.[Genius].[usp_load_SectionDetail]

CREATE PROCEDURE [Genius].[usp_load_SectionDetail]
AS
/*************************************************************************************************
**		Date:		    Author:					Description:
**		----------	------------	---------------------------------------
**		04/29/2020	RMG           Created the stored proc
**		28/10/2021  Punna Reddy   SD-106774 Pick Correct Primary/Excess for CEAR & MArine						
**		03/10/2022  Sonal Pathak  SD-136140 Start populating Account_Description field from source system
**    2022-05-12  ststeedman    SD-177548 EDW Primary / Excess Flag Issues.  MARI, CASG & CASHL
**    2022-05-18  ststeedman    SD-177548 Redeploy after UAT refresh
**    2023-09-29  ststeedman    SD-240288 Fill account_description from first sectiondetail if null
**              2024-04-05      Brent Dej      SD-278719 Allow LOB at Section Level for Australia Commercial Division Tactical Solution
**    2025-06-18  RMG           SD-349236 EDW Replace Hard-Coded Australia Branch Logic With Generic Logic
**    2025-08-12  Vsevolod Posviatenko           DENG-108 Comment LOBCode update that matches of the parent policy
**************************************************************************************************/
BEGIN

    SET NOCOUNT ON;

    DECLARE @vs_process_name            VARCHAR(100),
            @vn_last_processed_event_id BIGINT,
            @vn_max_event_id            BIGINT,
            @vdt_process_start_datetime DATETIME,
            @vdt_process_end_datetime   DATETIME,
            @vn_rows_processed          BIGINT,
            @vdt_data_datetime          DATETIME,
            @vs_user_message            VARCHAR(8000),
            @vn_error                   INT,
            @vn_error_severity          INT,
            @vn_error_state             INT,
            @vs_object_name             VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY

        DECLARE @source_key TINYINT;

        SELECT @source_key = source_key
          FROM Insight.dbo.sources
         WHERE source_name = 'genius';

        ---------------------------------------------------------------------
        ---  START StgSectionDetail_CDC DFT
        ---------------------------------------------------------------------
        IF EXISTS (   SELECT *
                        FROM tempdb.dbo.sysobjects
                       WHERE id = OBJECT_ID('tempdb.dbo.##resSD'))
            DROP TABLE ##resSD;

        SELECT --d2.AVAVDS4 ,  -- the join for this column is very slow
               CAST(NULL AS VARCHAR(30)) AS AVAVDS4, -- the join for this column is very slow
               --d1.AVAVDS3 ,
               CAST(NULL AS VARCHAR(30)) AS AVAVDS3,
               d1.AVAVDS2,
               d1.AVAVDS1,
               d1.SectionDetailCode,
               d1.ENMANU,
               d1.ENMASE,
               d1.ENRKRS,
               d1.LAYER_CD,
               d1.ENSDSQ,
               d1.ENEDNO,
               EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(d1.ENSFTL, 'Uncoded') AS SectionDetailName,
               d1.ENC2CD,
               EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(d1.ENC2CD, '-9999') AS LOBCode,
               d1.ENC3CD,
               d1.ENC1CD,
               EDW_Staging.dbo.udfOconv(d1.ENSTDT) AS SectionDetailEndorsementStartDate,
               EDW_Staging.dbo.udfOconv(d1.ENSTDT) + ' ' + '00:' + RIGHT(ENEDNO, 2) + ':00' AS Kalido_TransactionDateTime,
               EDW_Staging.dbo.udfOconv(d1.ENENDT) AS SectionDetailEndorsementEndDate,
               EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(d1.ENC4CD, '-9999') AS PLCY_SD_GEO_CLASS_CD,
               EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(d1.ENT1CD, '-9999') AS PLCY_SD_CONST_CD,
               EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(d1.ENA1CD, '-9999') AS PLCY_SD_RSK_LOC_CD,
               EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(d1.ENA2CD, '-9999') AS PLCY_SD_AREA_2_CD,
               EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(d1.ENA3CD, '-9999') AS PLCY_SD_AREA_3_CD,
               d1.ENSFL1,
               d1.ENSFV1,
               d1.ENSFL2,
               d1.ENSFV2,
               d1.ENSFL3,
               d1.ENSFV3,
               d1.ENSFL4,
               d1.ENSFV4,
               EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(d1.ENPRCO, '-9999') AS ProductCode,
               d1.ENSFL5,
               d1.ENSFV5,
               d1.ENSFL6,
               d1.ENSFV6,
               EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(d1.ENG1Cd, '-9999') AS NYFTZ,
               CONVERT(VARCHAR(500), NULL) AS Account_Description
          INTO ##resSD
          FROM (   SELECT --c2.AVAVDS3 ,  -- the JOIN for this field is slow
                          NULL AS AVAVDS3, -- the JOIN for this field is slow
                          c1.AVAVDS2,
                          c1.AVAVDS1,
                          c1.SectionDetailCode,
                          c1.ENMANU,
                          c1.ENMASE,
                          c1.ENRKRS,
                          c1.LAYER_CD,
                          c1.ENSDSQ,
                          c1.ENEDNO,
                          c1.ENSFTL,
                          c1.ENC2CD,
                          c1.ENC3CD,
                          c1.ENC1CD,
                          c1.ENSTDT,
                          c1.ENENDT,
                          c1.ENC4CD,
                          c1.ENT1CD,
                          c1.ENA1CD,
                          c1.ENA2CD,
                          c1.ENA3CD,
                          c1.ENSFL1,
                          c1.ENSFV1,
                          c1.ENSFL2,
                          c1.ENSFV2,
                          c1.ENSFL3,
                          c1.ENSFV3,
                          c1.ENSFL4,
                          c1.ENSFV4,
                          c1.ENPRCO,
                          c1.ENSFL5,
                          c1.ENSFV5,
                          c1.ENSFL6,
                          c1.ENSFV6,
                          c1.ENG1CD
                     FROM (   SELECT            b2.AVAVDS2,
                                                b1.AVAVDS1,
                                                b1.SectionDetailCode,
                                                b1.ENMANU,
                                                b1.ENMASE,
                                                b1.ENRKRS,
                                                b1.LAYER_CD,
                                                b1.ENSDSQ,
                                                b1.ENEDNO,
                                                b1.ENSFTL,
                                                b1.ENC2CD,
                                                b1.ENC3CD,
                                                b1.ENC1CD,
                                                b1.ENSTDT,
                                                b1.ENENDT,
                                                b1.ENC4CD,
                                                b1.ENT1CD,
                                                b1.ENA1CD,
                                                b1.ENA2CD,
                                                b1.ENA3CD,
                                                b1.ENSFL1,
                                                b1.ENSFV1,
                                                b1.ENSFL2,
                                                b1.ENSFV2,
                                                b1.ENSFL3,
                                                b1.ENSFV3,
                                                b1.ENSFL4,
                                                b1.ENSFV4,
                                                b1.ENPRCO,
                                                b1.ENSFL5,
                                                b1.ENSFV5,
                                                b1.ENSFL6,
                                                b1.ENSFV6,
                                                b1.ENG1CD
                                FROM            (   SELECT            a2.AVAVDS1, --this select is fast
                                                                      a1.SectionDetailCode,
                                                                      a1.ENMANU,
                                                                      a1.ENMASE,
                                                                      a1.ENRKRS,
                                                                      a1.LAYER_CD,
                                                                      a1.ENSDSQ,
                                                                      a1.ENEDNO,
                                                                      a1.ENSFTL,
                                                                      a1.ENC2CD,
                                                                      a1.ENC3CD,
                                                                      a1.ENC1CD,
                                                                      a1.ENSTDT,
                                                                      a1.ENENDT,
                                                                      a1.ENC4CD,
                                                                      a1.ENT1CD,
                                                                      a1.ENA1CD,
                                                                      a1.ENA2CD,
                                                                      a1.ENA3CD,
                                                                      a1.ENSFL1,
                                                                      a1.ENSFV1,
                                                                      a1.ENSFL2,
                                                                      a1.ENSFV2,
                                                                      a1.ENSFL3,
                                                                      a1.ENSFV3,
                                                                      a1.ENSFL4,
                                                                      a1.ENSFV4,
                                                                      a1.ENPRCO,
                                                                      a1.ENSFL5,
                                                                      a1.ENSFV5,
                                                                      a1.ENSFL6,
                                                                      a1.ENSFV6,
                                                                      a1.ENG1CD
                                                      FROM            (   SELECT DISTINCT --t1  -- this is fast
                                                                                 SectionDetailCode,
                                                                                 ENMANU ,
                                                                                 ENMASE ,
                                                                                 ENRKRS ,
                                                                                 LAYER_CD,
                                                                                 ENSDSQ ,
                                                                                 ENEDNO ,
                                                                                 ENSFTL ,
                                                                                 ENC2CD ,
                                                                                 ENC3CD ,
                                                                                 ENC1CD ,
                                                                                 ENSTDT ,
                                                                                 ENENDT ,
                                                                                 ENC4CD ,
                                                                                 ENT1CD ,
                                                                                 ENA1CD ,
                                                                                 ENA2CD ,
                                                                                 ENA3CD ,
                                                                                 ENSFL1 ,
                                                                                 ENSFV1 ,
                                                                                 ENSFL2 ,
                                                                                 ENSFV2 ,
                                                                                 ENSFL3 ,
                                                                                 ENSFV3 ,
                                                                                 ENSFL4 ,
                                                                                 ENSFV4 ,
                                                                                 ENPRCO ,
                                                                                 ENSFL5 ,
                                                                                 ENSFV5 ,
                                                                                 ENSFL6 ,
                                                                                 ENSFV6 ,
                                                                                 CASE
                                                                                      WHEN ENPRCO IN ( 'CASGU', 'CASGQU', 'CASPU', 'CASPQU' )
                                                                                       AND ENG1CD <> ''
                                                                                       AND ENG1CD <> 'NONE' THEN ENG1CD
                                                                                      ELSE '-9999' END AS ENG1CD
                                                                            FROM (   SELECT -- this bit of the union is fast
                                                                                                 RTRIM(
                                                                                                     CASE
                                                                                                          WHEN ZUSK.SKSXCD <> '*BK' THEN
                                                                                                              ZUEN.ENMANU + ZUEN.ENMASE + ZUEN.ENRKRS
                                                                                                              + ZUSK.SKSXCD + ZUEN.ENSDSQ
                                                                                                          ELSE
                                                                                                              ZUEN.ENMANU + ZUEN.ENMASE + ZUEN.ENRKRS
                                                                                                              + ZUEN.ENSDSQ END) AS SectionDetailCode,
                                                                                                 ZUEN.ENMANU,
                                                                                                 ZUEN.ENMASE,
                                                                                                 ZUEN.ENRKRS,
                                                                                                 CASE
                                                                                                      WHEN ZUSK.SKSXCD <> '*BK' THEN ZUSK.SKSXCD
                                                                                                      ELSE '' END AS LAYER_CD,
                                                                                                 ZUEN.ENSDSQ,
                                                                                                 ZUEN.ENEDNO,
                                                                                                 ZUEN.ENSFTL,
                                                                                                 ZUEN.ENC2CD,
                                                                                                 ZUEN.ENC3CD,
                                                                                                 ZUEN.ENC1CD,
                                                                                                 ZUEN.ENSTDT,
                                                                                                 ZUEN.ENENDT,
                                                                                                 ZUEN.ENC4CD,
                                                                                                 ZUEN.ENT1CD,
                                                                                                 ZUEN.ENA1CD,
                                                                                                 ZUEN.ENA2CD,
                                                                                                 ZUEN.ENA3CD,
                                                                                                 ZUEN.ENSFL1,
                                                                                                 ZUEN.ENSFV1,
                                                                                                 ZUEN.ENSFL2,
                                                                                                 ZUEN.ENSFV2,
                                                                                                 ZUEN.ENSFL3,
                                                                                                 ZUEN.ENSFV3,
                                                                                                 ZUEN.ENSFL4,
                                                                                                 ZUEN.ENSFV4,
                                                                                                 ZUEN.ENPRCO,
                                                                                                 ZUEN.ENSFL5,
                                                                                                 ZUEN.ENSFV5,
                                                                                                 ZUEN.ENSFL6,
                                                                                                 ZUEN.ENSFV6,
                                                                                                 ZUEN.ENG1CD
                                                                                       FROM      SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement ZUEN
                                                                                      INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section ZUSK
                                                                                         ON ZUEN.ENMANU = ZUSK.SKMANU
                                                                                        AND ZUEN.ENMASE = ZUSK.SKMASE
                                                                                        AND ZUEN.ENRKRS = ZUSK.SKRKRS
                                                                                      WHERE      ENMANU + ENMASE IN ( SELECT MEMANU + MEMASE FROM EDW_Staging.genius.MAP_POLICY_CDC )
                                                                                     UNION ALL
                                                                                     SELECT      DISTINCT -- this bit also fast
                                                                                                 RTRIM(
                                                                                                     CASE
                                                                                                          WHEN ZUSK.SKSXCD <> '*BK' THEN
                                                                                                              ZUEN.ENMANU + ZUEN.ENMASE + ZUEN.ENRKRS
                                                                                                              + ZUSK.SKSXCD + ZUEN.ENSDSQ
                                                                                                          ELSE
                                                                                                              ZUEN.ENMANU + ZUEN.ENMASE + ZUEN.ENRKRS
                                                                                                              + ZUEN.ENSDSQ END) AS SectionDetailCode,
                                                                                                 ZUEN.ENMANU,
                                                                                                 ZUEN.ENMASE,
                                                                                                 ZUEN.ENRKRS,
                                                                                                 CASE
                                                                                                      WHEN ZUSK.SKSXCD <> '*BK' THEN ZUSK.SKSXCD
                                                                                                      ELSE '' END AS LAYER_CD,
                                                                                                 ZUEN.ENSDSQ,
                                                                                                 ZUEN.ENEDNO,
                                                                                                 ZUEN.ENSFTL,
                                                                                                 ZUEN.ENC2CD,
                                                                                                 ZUEN.ENC3CD,
                                                                                                 ZUEN.ENC1CD,
                                                                                                 ZUEN.ENSTDT,
                                                                                                 ZUEN.ENENDT,
                                                                                                 ZUEN.ENC4CD,
                                                                                                 ZUEN.ENT1CD,
                                                                                                 ZUEN.ENA1CD,
                                                                                                 ZUEN.ENA2CD,
                                                                                                 ZUEN.ENA3CD,
                                                                                                 ZUEN.ENSFL1,
                                                                                                 ZUEN.ENSFV1,
                                                                                                 ZUEN.ENSFL2,
                                                                                                 ZUEN.ENSFV2,
                                                                                                 ZUEN.ENSFL3,
                                                                                                 ZUEN.ENSFV3,
                                                                                                 ZUEN.ENSFL4,
                                                                                                 ZUEN.ENSFV4,
                                                                                                 ZUEN.ENPRCO,
                                                                                                 ZUEN.ENSFL5,
                                                                                                 ZUEN.ENSFV5,
                                                                                                 ZUEN.ENSFL6,
                                                                                                 ZUEN.ENSFV6,
                                                                                                 ZUEN.ENG1CD
                                                                                       FROM      SRC_GENIUS_DB.dbo.ZUENDF00_SectionDetEndorsement ZUEN
                                                                                      INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section ZUSK
                                                                                         ON ZUEN.ENMANU = ZUSK.SKMANU
                                                                                        AND ZUEN.ENMASE = ZUSK.SKMASE
                                                                                        AND ZUEN.ENRKRS = ZUSK.SKRKRS
                                                                                      WHERE      RTRIM(
                                                                                                     CASE
                                                                                                          WHEN ZUSK.SKSXCD <> '*BK' THEN
                                                                                                              ZUEN.ENMANU + ZUEN.ENMASE
                                                                                                              + ZUEN.ENRKRS + ZUSK.SKSXCD
                                                                                                              + ZUEN.ENSDSQ
                                                                                                          ELSE
                                                                                                              ZUEN.ENMANU + ZUEN.ENMASE
                                                                                                              + ZUEN.ENRKRS + ZUEN.ENSDSQ END)COLLATE SQL_Latin1_General_CP1_CI_AS NOT IN (   SELECT DISTINCT PLCY_SECT_DET_CD
                                                                                                                                                                                                FROM
                                                                                                                                                                                                  --EDW_PREPROD.dbo.ATT_PLCY_SECT_DET )
                                                                                                                                                                                                     EDW_PREPROD.cognos.ATT_PLCY_SECT_DET
                                                                                                                                                                                               WHERE source_key = 2
                                                                                                                                                                                                 AND end_date   = '9999-12-31 00:00:00.000' )) t1 ) a1
                                                      LEFT OUTER JOIN (   SELECT ZHAVDF00_Value.AVVLCD AS AVVLCD,
                                                                                 ZHAVDF00_Value.AVAVCD AS AVAVCD,
                                                                                 ZHAVDF00_Value.AVAVDS AS AVAVDS1
                                                                            FROM SRC_GENIUS_DB.dbo.ZHAVDF00_Value) a2
                                                        ON a2.AVVLCD = a1.ENSFL1
                                                       AND a2.AVAVCD = a1.ENSFV1) b1
                                LEFT OUTER JOIN (   SELECT ZHAVDF00_Value.AVVLCD,
                                                           ZHAVDF00_Value.AVAVCD,
                                                           ZHAVDF00_Value.AVAVDS AS AVAVDS2
                                                      FROM SRC_GENIUS_DB.dbo.ZHAVDF00_Value) b2
                                  ON b2.AVVLCD = b1.ENSFL4
                                 AND b2.AVAVCD = b1.ENSFV4) c1 -- 
          -- slow down starts here with this JOIN
          --LEFT OUTER JOIN ( SELECT    ZHAVDF00_Value.AVVLCD ,
          --                            ZHAVDF00_Value.AVAVCD ,
          --                            ZHAVDF00_Value.AVAVDS AS AVAVDS3
          --                  FROM      SRC_GENIUS_DB.dbo.ZHAVDF00_Value
          --                ) c2 ON c2.AVVLCD = c1.ENSFL5
          --                        AND c2.AVAVCD = c1.ENSFV5
          ) d1
        -- this also a major slow down
        --LEFT OUTER JOIN ( SELECT    ZHAVDF00_Value.AVVLCD ,
        --                            ZHAVDF00_Value.AVAVCD ,
        --                            ZHAVDF00_Value.AVAVDS AS AVAVDS4
        --                  FROM      SRC_GENIUS_DB.dbo.ZHAVDF00_Value
        --                ) d2 ON d2.AVVLCD = d1.ENSFL6
        --                        AND d2.AVAVCD = d1.ENSFV6

        IF EXISTS (   SELECT *
                        FROM tempdb.dbo.sysobjects
                       WHERE id = OBJECT_ID('tempdb.dbo.##ZHAV'))
            DROP TABLE ##ZHAV;

        SELECT ZHAVDF00_Value.AVVLCD,
               ZHAVDF00_Value.AVAVCD,
               ZHAVDF00_Value.AVAVDS AS AVAVDS3, -- c2
               ZHAVDF00_Value.AVAVDS AS AVAVDS4
          -- d2
          INTO ##ZHAV
          FROM SRC_GENIUS_DB.dbo.ZHAVDF00_Value

        --SELECT * FROM ##ZHAV

        UPDATE res
           SET AVAVDS3 = c2.AVAVDS3
          FROM ##resSD res
          JOIN ##ZHAV c2
            ON res.ENSFL5 = c2.AVVLCD
           AND res.ENSFV5 = c2.AVAVCD


        UPDATE res
           SET AVAVDS4 = d2.AVAVDS4
          FROM ##resSD res
          JOIN ##ZHAV d2
            ON res.ENSFL6 = d2.AVVLCD
           AND res.ENSFV6 = d2.AVAVCD
        /**************SD-106774  Pick correct Primary/Excess for CEAR and Marine Cargo Products ******************************/
        UPDATE      rs
           SET      rs.AVAVDS1 = t.Primary_Excess
          FROM      ##resSD AS rs
         INNER JOIN (   SELECT      mst.MAPORF,
                                    mst.MAMAPC,
                                    cov.COCTCO,
                                    edv.AVAVDS AS Primary_Excess,
                                    edv.AVAVCD,
                                    CAST(SFMANU + SFMASE AS VARCHAR(50)) AS PolicyCode,
                                    RTRIM(CASE
                                               WHEN Sec.SKSXCD <> '*BK' THEN SFMANU + SFMASE + SFRKRS + Sec.SKSXCD + SFSDSQ
                                               ELSE SFMANU + SFMASE + SFRKRS + SFSDSQ END) AS SectionDetailCode
                          FROM      SRC_GENIUS_DB.dbo.ZUMADF00_Master mst
                         INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section AS Sec
                            ON (mst.MAMANU = Sec.SKMANU)
                           AND (mst.MAMASE = Sec.SKMASE
                            --AND   Sec.SKSKMS = 1 -- SD-177548 ststeedman Removed
                            )
                         INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail secd
                            ON Sec.SKMANU  = secd.SFMANU
                           AND Sec.SKMASE  = secd.SFMASE
                           AND Sec.SKRKRS  = secd.SFRKRS
                           AND secd.SFSDSQ = '001'
                         INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage cov
                            ON secd.SFMANU = cov.COMANU
                           AND secd.SFMASE = cov.COMASE
                           AND secd.SFRKRS = cov.CORKRS
                           AND secd.SFSDSQ = cov.COSDSQ
                         INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 b
                            ON cov.COMANU  = b.M0MANU
                           AND cov.COMASE  = b.M0MASE
                           AND cov.CORKRS  = b.M0RKRS
                           AND cov.COSDSQ  = b.M0SDSQ
                           AND cov.COCVSQ  = b.M0CVSQ
                         INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 a
                            ON b.M0EDSG    = a.MYEDSG
                         INNER JOIN SRC_GENIUS_DB.dbo.ZHAVDF00_Value edv
                            ON a.MYCO01    = edv.AVAVCD
                           AND edv.AVVLCD  = 'PB'
                         WHERE      mst.MAMAPC IN ( 'CEAR', 'MARI' )) t
            ON t.PolicyCode = CAST(rs.ENMANU + rs.ENMASE AS VARCHAR(50))
         --AND t.SectionDetailCode = rs.SectionDetailCode
         WHERE      rs.ProductCode IN ( 'CEAR', 'MARI' );
        ----End of FIX

        ------------------------------------------------------------------------
        -- SD-177548 ststeedman Added fix for CASHL
        ------------------------------------------------------------------------
        WITH cte_src
          AS (
             -------------------------------------------------------------------
             SELECT CAST(SFMANU + SFMASE AS VARCHAR(50)) AS PolicyCode,
                    edv.AVAVDS AS Primary_Excess
               -----------------------------------------------------------------
               FROM SRC_GENIUS_DB.dbo.ZUMADF00_Master AS mst
               -----------------------------------------------------------------
               JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section AS Sec
                 ON mst.MAMANU  = Sec.SKMANU
                AND mst.MAMASE  = Sec.SKMASE
                AND mst.MAMAPC  = 'CASHL'
               -----------------------------------------------------------------
               JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail AS secd
                 ON Sec.SKMANU  = secd.SFMANU
                AND Sec.SKMASE  = secd.SFMASE
                AND Sec.SKRKRS  = secd.SFRKRS
                AND secd.SFSDSQ = '001'
               -----------------------------------------------------------------
               JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage AS cov
                 ON secd.SFMANU = cov.COMANU
                AND secd.SFMASE = cov.COMASE
                AND secd.SFRKRS = cov.CORKRS
                AND secd.SFSDSQ = cov.COSDSQ
                AND cov.COCTCO  = 'DATA'
               -----------------------------------------------------------------
               JOIN SRC_GENIUS_DB.dbo.ZHAVDF00_Value AS edv
                 -- Value from Cover row
                 ON cov.COCV1F  = edv.AVAVCD
                AND cov.COCV1L  = edv.AVVLCD
        ------------------------------------------------------------------------
        )
        ------------------------------------------------------------------------
        UPDATE rs
           SET rs.AVAVDS1 = t.Primary_Excess
          FROM ##resSD AS rs
          JOIN cte_src AS t
            ON t.PolicyCode = CAST(rs.ENMANU + rs.ENMASE AS VARCHAR(50))
         WHERE rs.ProductCode = 'CASHL';
        ------------------------------------------------------------------------

        ------------------------------------------------------------------------
        -- SD-177548 ststeedman Added fix for CASG
        ------------------------------------------------------------------------
        WITH cte_src
          AS (
             -------------------------------------------------------------------
             SELECT CAST(SFMANU + SFMASE AS VARCHAR(50)) AS PolicyCode,
                    edv.AVAVDS AS Primary_Excess
               -----------------------------------------------------------------
               FROM SRC_GENIUS_DB.dbo.ZUMADF00_Master AS mst
               -----------------------------------------------------------------
               JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section AS Sec
                 ON mst.MAMANU  = Sec.SKMANU
                AND mst.MAMASE  = Sec.SKMASE
                AND mst.MAMAPC  = 'CASG'
               -----------------------------------------------------------------
               JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail AS secd
                 ON Sec.SKMANU  = secd.SFMANU
                AND Sec.SKMASE  = secd.SFMASE
                AND Sec.SKRKRS  = secd.SFRKRS
                AND secd.SFSDSQ = '001' -- Needed as stored on this row only
               -----------------------------------------------------------------
               JOIN SRC_GENIUS_DB.dbo.ZHAVDF00_Value AS edv
                 -- Value from first Section Detail row
                 ON secd.SFSFV1 = edv.AVAVCD
                AND secd.SFSFL1 = edv.AVVLCD
        ------------------------------------------------------------------------
        )
        ------------------------------------------------------------------------
        UPDATE rs
           SET rs.AVAVDS1 = t.Primary_Excess
          FROM ##resSD AS rs
          JOIN cte_src AS t
            ON t.PolicyCode = CAST(rs.ENMANU + rs.ENMASE AS VARCHAR(50))
         WHERE rs.ProductCode = 'CASG';
        ------------------------------------------------------------------------

        --ENSURE NO RI SECTION DETAILS ARE INCLUDED!!
        DELETE FROM ##resSD
         WHERE ENMANU + ENMASE IN (   SELECT DISTINCT ZUMA.MAMANU + ZUMA.MAMASE COLLATE DATABASE_DEFAULT PLCY_CD
                                        FROM SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA
                                        JOIN SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ZUME
                                          ON ZUMA.MAMANU = ZUME.MEMANU
                                         AND ZUMA.MAMASE = ZUME.MEMASE
                                       WHERE ZUME.MEMAIO != 1 -- InwardOutwardCode - 1 is direct - we don't want RI records
            )

        /**************SD-136140 Pull Account_Description field from source system ******************************/
        /*Since cardinality below is different from the base query for ##resSD above, we will update the field after the fact*/
        UPDATE      rs
           SET      rs.Account_Description = t.Account_Description
          FROM      ##resSD AS rs
         INNER JOIN (
                        --do a concat since the field value can be spread over multiple records for the same sectiondetailcode
                        SELECT      RTRIM(CASE
                                               WHEN sec.SKSXCD <> '*BK' THEN SFMANU + SFMASE + SFRKRS + sec.SKSXCD + SFSDSQ
                                               ELSE SFMANU + SFMASE + SFRKRS + SFSDSQ END) AS SectionDetailCode,
                                    LEFT(STRING_AGG(nrr.NRNRNR, '')WITHIN GROUP(ORDER BY nrr.NRNRSQ), 500) AS Account_Description
                          FROM      SRC_GENIUS_DB.dbo.ZUMADF00_Master mst
                         INNER JOIN SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail Company
                            ON mst.MAPNSN  = Company.NCNACD
                         INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section sec
                            ON mst.MAMANU  = sec.SKMANU
                           AND mst.MAMASE  = sec.SKMASE
                         INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail secd
                            ON sec.SKMANU  = secd.SFMANU
                           AND sec.SKMASE  = secd.SFMASE
                           AND sec.SKRKRS  = secd.SFRKRS
                         INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage cov
                            ON secd.SFMANU = cov.COMANU
                           AND secd.SFMASE = cov.COMASE
                           AND secd.SFRKRS = cov.CORKRS
                           AND secd.SFSDSQ = cov.COSDSQ
                         INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine nrr
                            ON cov.COCVNG  = nrr.NRNRGU
                         WHERE      cov.COCTCO = 'TIV'
                           AND      LEN(nrr.NRNRNR) > 0
                         GROUP BY RTRIM(
                                      CASE
                                           WHEN sec.SKSXCD <> '*BK' THEN SFMANU + SFMASE + SFRKRS + sec.SKSXCD + SFSDSQ
                                           ELSE SFMANU + SFMASE + SFRKRS + SFSDSQ END)) t
            ON t.SectionDetailCode = rs.SectionDetailCode;

        /**************SD-240288 ststeedman Get narrative from row 001 if it is null ******************************/
        /*Since cardinality below is different from the base query for ##resSD above, we will update the field after the fact*/
        UPDATE      rs
           SET      rs.Account_Description = t.Account_Description
          FROM      ##resSD AS rs
         INNER JOIN (
                        --do a concat since the field value can be spread over multiple records for the same sectiondetailcode
                        SELECT      RTRIM(CASE
                                               WHEN sec.SKSXCD <> '*BK' THEN SFMANU + SFMASE + SFRKRS + sec.SKSXCD + SFSDSQ
                                               ELSE SFMANU + SFMASE + SFRKRS + SFSDSQ END) AS SectionDetailCode,
                                    LEFT(STRING_AGG(nrr.NRNRNR, '')WITHIN GROUP(ORDER BY nrr.NRNRSQ), 500) AS Account_Description
                          FROM      SRC_GENIUS_DB.dbo.ZUMADF00_Master mst
                         INNER JOIN SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail Company
                            ON mst.MAPNSN  = Company.NCNACD
                         INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section sec
                            ON mst.MAMANU  = sec.SKMANU
                           AND mst.MAMASE  = sec.SKMASE
                         INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail secd
                            ON sec.SKMANU  = secd.SFMANU
                           AND sec.SKMASE  = secd.SFMASE
                           AND sec.SKRKRS  = secd.SFRKRS
                         INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage cov
                            ON secd.SFMANU = cov.COMANU
                           AND secd.SFMASE = cov.COMASE
                           AND secd.SFRKRS = cov.CORKRS
                           AND '001' = cov.COSDSQ -- SD-240288 ststeedman
                         INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine nrr
                            ON cov.COCVNG  = nrr.NRNRGU
                         WHERE      cov.COCTCO = 'TIV'
                           AND      LEN(nrr.NRNRNR) > 0
                         GROUP BY RTRIM(
                                      CASE
                                           WHEN sec.SKSXCD <> '*BK' THEN SFMANU + SFMASE + SFRKRS + sec.SKSXCD + SFSDSQ
                                           ELSE SFMANU + SFMASE + SFRKRS + SFSDSQ END)) t
            ON t.SectionDetailCode = rs.SectionDetailCode
            WHERE rs.Account_Description IS NULL; -- SD-240288 ststeedman

        ------------------------------------------------------------------------
        ---  END StgSectionDetail_CDC DFT
        ------------------------------------------------------------------------

        ------------------------------------------------------------------------
        --- START LOAD OF SectionDetail table

        BEGIN TRANSACTION;

        TRUNCATE TABLE EDW_Staging.genius.SectionDetail
        --SELECT * FROM information_schema.columns WHERE table_name = 'stg_cbe_SectionDetail' ORDER BY COLUMN_NAME
        --SELECT * FROM information_schema.columns WHERE table_name = 'SectionDetail' AND TABLE_SCHEMA = 'Genius' ORDER BY COLUMN_NAME

        INSERT INTO EDW_Staging.genius.SectionDetail (AAL,
                                                      Account_Description,
                                                      Acct_Values_Orig,
                                                      AGG_Limits_per_Location_Project,
                                                      AGG_Retention,
                                                      AGG_SUB_Limits_per_Location_Project,
                                                      Aggregare_Liability_Descript_02,
                                                      Aggregate_Liability_Attach,
                                                      Aggregate_Liability_Defense_InOut,
                                                      Aggregate_Liability_Descript_01,
                                                      Aggregate_Liability_ExchangeRate,
                                                      Aggregate_Liability_Limit,
                                                      Aggregate_Liability_PartOf,
                                                      Aggregate_Retention,
                                                      Aggregate_Sublimit_Amount,
                                                      Aggregate_Sublimit_Attachment,
                                                      Aggregate_Sublimit_Defense_InOut,
                                                      Aggregate_Sublimit_ExchangeRate,
                                                      Aggregate_Sublimit_Part_of,
                                                      Alt_Exp_ROW,
                                                      Alt_Exp_US,
                                                      Alt_Exposure_base_units,
                                                      AOP__ExchangeRate,
                                                      AOP_Aggregate_Limit,
                                                      AOP_BI,
                                                      AOP_Deduct_Type,
                                                      AOP_Deductible,
                                                      AOP_Max_Deductible,
                                                      AOP_Min_Deductible,
                                                      AOP_PD,
                                                      AOP_PER_ded,
                                                      AOP_Sublimit,
                                                      AOP_Zone,
                                                      Average_Rates,
                                                      AWAC_layer_ALAE,
                                                      AWAC_non_Terrorism_Premium,
                                                      AWAC_PART_LYR,
                                                      AWAC_PER,
                                                      AWAC_Per_Total,
                                                      AWAC_Terr_Prem,
                                                      BI_VAL,
                                                      BI_VAL_USD,
                                                      BII_ExchangeRate,
                                                      BII_Limit,
                                                      BII_Max,
                                                      BII_Min,
                                                      Blended_Other_Description,
                                                      Buildings_ExchangeRate,
                                                      Buildings_Limit,
                                                      Buildings_Max,
                                                      Buildings_Min,
                                                      CA_EQ_Acct_Values_Orig,
                                                      CA_EQ_FLG,
                                                      CAEQ_VAL,
                                                      CAEQ_VAL_USD,
                                                      CNTNT_VAL,
                                                      CNTNT_VAL_USD,
                                                      Contents_ExchangeRate,
                                                      Contents_Limit,
                                                      Contents_Max,
                                                      Contents_Min,
                                                      Coverage,
                                                      DAYS_TIL_PREM_DUE,
                                                      Deductible_ExchangeRate,
                                                      Deductible_Limit,
                                                      Deductible_Max,
                                                      Deductible_Min,
                                                      DIC,
                                                      DIC_FLG,
                                                      DO_PER,
                                                      Earthquake,
                                                      Eff_Rate_Chg,
                                                      EO_PER,
                                                      EQ_FLG,
                                                      EXT_RPTNG_PRD,
                                                      ExtraExpense,
                                                      ExtraExpense_ExchangeRate,
                                                      FF_ANN_AGG,
                                                      FF_COMP_NM,
                                                      FF_EFF_DT,
                                                      FF_EXP_DT,
                                                      FF_PER_CLM_AMT,
                                                      FF_PLCY_FORM,
                                                      FF_PLCY_NBR,
                                                      FF_PREM,
                                                      FL_TX_Acct_Values_Orig,
                                                      FL_TX_ExchangeRate,
                                                      FL_TX_WIND_VAL,
                                                      FL_TX_WIND_VAL_USD,
                                                      Flood,
                                                      Flood_Agg_Limit,
                                                      Flood_BI,
                                                      Flood_Deductible,
                                                      Flood_ExchangeRate,
                                                      FLOOD_FLG,
                                                      Flood_Min_Deductible,
                                                      Flood_Occ_Limit,
                                                      Flood_PD,
                                                      Flood_PER_ded,
                                                      Flood_Zone,
                                                      Flooe_Max_Deductible,
                                                      Gross_Limit_USD,
                                                      Industry_Class,
                                                      Informational,
                                                      Informational_ExchangeRate,
                                                      Kalido_TransactionDateTime,
                                                      Layer_Number,
                                                      LOBCode,
                                                      Loss_Record_5_year,
                                                      Machinery_Breakdown_Aggregate_Limit,
                                                      Machinery_Breakdown_BI,
                                                      Machinery_Breakdown_Deduct_Type,
                                                      Machinery_Breakdown_Deductible,
                                                      Machinery_Breakdown_ExchangeRate,
                                                      Machinery_Breakdown_Max_Deductible,
                                                      Machinery_Breakdown_Min_Deductible,
                                                      Machinery_Breakdown_PD,
                                                      Machinery_Breakdown_PER_ded,
                                                      Machinery_Breakdown_Sublimit,
                                                      Machinery_Breakdown_Zone,
                                                      MB,
                                                      MB_FLG,
                                                      NET_ONLY_FLG,
                                                      Non_pay_Cancel,
                                                      Non_Terrorism_Premium_100,
                                                      NYFTZ,
                                                      OCC_Limits_per_Location_Project,
                                                      OCC_Retention,
                                                      Occurrence_Attachment,
                                                      Occurrence_Defense_InOut,
                                                      Occurrence_Descript_01,
                                                      Occurrence_Descript_02,
                                                      Occurrence_ExchangeRate,
                                                      Occurrence_Layer_Number,
                                                      Occurrence_Limit,
                                                      Occurrence_PartOf,
                                                      OriginalCurrency,
                                                      Other_Coverage,
                                                      Other_PER,
                                                      Per_Occurrence_Retention,
                                                      PLCY_SD_AREA_2_CD,
                                                      PLCY_SD_AREA_3_CD,
                                                      PLCY_SD_CAPT,
                                                      PLCY_SD_CONST_CD,
                                                      PLCY_SD_FLG_5,
                                                      PLCY_SD_FLG_6,
                                                      PLCY_SD_GEO_CLASS_CD,
                                                      PLCY_SD_RECUR_FLG,
                                                      PLCY_SD_RSK_LOC_CD,
                                                      PolicyCode,
                                                      Pollution_Code,
                                                      Prem_Adjustment_Frequency,
                                                      Premium_100_PER,
                                                      ProductCode,
                                                      ProductGroup_SectionCode,
                                                      Property_Damage_Acct_Values_Orig,
                                                      Property_Damage_ExchangeRate,
                                                      PUCCode,
                                                      Quake_Agg_Limit,
                                                      Quake_BI,
                                                      Quake_Deductible,
                                                      Quake_ExchangeRate,
                                                      Quake_Max_Deductible,
                                                      Quake_Min_Deductible,
                                                      Quake_Occ_Limit,
                                                      Quake_PD,
                                                      Quake_PER_ded,
                                                      Quake_Zone,
                                                      Rate_Change,
                                                      Reason_I_exposed_AWAC_capital,
                                                      Reinstatement_Number,
                                                      Reinstatement_Type,
                                                      Reinsurance_Deductible,
                                                      Reinsurance_ExchangeRate,
                                                      Reinsurance_Limit,
                                                      RET_Limits_per_Location_Project,
                                                      Retention_Defense_InOut,
                                                      Retention_ExchangeRate,
                                                      SectionCode,
                                                      SectionDetailCode,
                                                      SectionDetailEndorsementEndDate,
                                                      SectionDetailEndorsementNumber,
                                                      SectionDetailEndorsementStartDate,
                                                      SectionDetailName,
                                                      SelfInsuredRetention_Limit,
                                                      SIR_Descript_01,
                                                      SIR_Descript_02,
                                                      SIR_ExchangeRate,
                                                      SIR_layer_ALAE,
                                                      SIR_Trigger,
                                                      Terr_ExchangeRate,
                                                      Terr_Prem_100,
                                                      TIV,
                                                      TIV_ExchangeRate,
                                                      Total_100_prem,
                                                      Total_100_Prem_USD,
                                                      Total_AWAC_G_Lim,
                                                      Total_AWAC_Prem_Orig,
                                                      Total_AWAC_Prem_USD,
                                                      Total_No_of_layers,
                                                      Type_of_Count,
                                                      UL_layer_ALAE,
                                                      Wind_Agg_Limit,
                                                      Wind_BI,
                                                      Wind_Deductible,
                                                      Wind_ExchangeRate,
                                                      Wind_Max_Deductible,
                                                      Wind_Min_Deductible,
                                                      Wind_Occ_Limit,
                                                      Wind_PD,
                                                      Wind_Per_ded,
                                                      Wind_Zone,
                                                      source_key)
        SELECT NULL AS AAL,
               Account_Description,
               NULL AS Acct_Values_Orig,
               NULL AS AGG_Limits_per_Location_Project,
               NULL AS AGG_Retention,
               NULL AS AGG_SUB_Limits_per_Location_Project,
               NULL AS Aggregare_Liability_Descript_02,
               NULL AS Aggregate_Liability_Attach,
               NULL AS Aggregate_Liability_Defense_InOut,
               NULL AS Aggregate_Liability_Descript_01,
               NULL AS Aggregate_Liability_ExchangeRate,
               NULL AS Aggregate_Liability_Limit,
               NULL AS Aggregate_Liability_PartOf,
               NULL AS Aggregate_Retention,
               NULL AS Aggregate_Sublimit_Amount,
               NULL AS Aggregate_Sublimit_Attachment,
               NULL AS Aggregate_Sublimit_Defense_InOut,
               NULL AS Aggregate_Sublimit_ExchangeRate,
               NULL AS Aggregate_Sublimit_Part_of,
               NULL AS Alt_Exp_ROW,
               NULL AS Alt_Exp_US,
               NULL AS Alt_Exposure_base_units,
               NULL AS AOP__ExchangeRate,
               NULL AS AOP_Aggregate_Limit,
               NULL AS AOP_BI,
               NULL AS AOP_Deduct_Type,
               NULL AS AOP_Deductible,
               NULL AS AOP_Max_Deductible,
               NULL AS AOP_Min_Deductible,
               NULL AS AOP_PD,
               NULL AS AOP_PER_ded,
               NULL AS AOP_Sublimit,
               NULL AS AOP_Zone,
               NULL AS Average_Rates,
               NULL AS AWAC_layer_ALAE,
               NULL AS AWAC_non_Terrorism_Premium,
               NULL AS AWAC_PART_LYR,
               NULL AS AWAC_PER,
               NULL AS AWAC_Per_Total,
               NULL AS AWAC_Terr_Prem,
               NULL AS BI_VAL,
               NULL AS BI_VAL_USD,
               NULL AS BII_ExchangeRate,
               NULL AS BII_Limit,
               NULL AS BII_Max,
               NULL AS BII_Min,
               NULL AS Blended_Other_Description,
               NULL AS Buildings_ExchangeRate,
               NULL AS Buildings_Limit,
               NULL AS Buildings_Max,
               NULL AS Buildings_Min,
               NULL AS CA_EQ_Acct_Values_Orig,
               NULL AS CA_EQ_FLG,
               NULL AS CAEQ_VAL,
               NULL AS CAEQ_VAL_USD,
               NULL AS CNTNT_VAL,
               NULL AS CNTNT_VAL_USD,
               NULL AS Contents_ExchangeRate,
               NULL AS Contents_Limit,
               NULL AS Contents_Max,
               NULL AS Contents_Min,
               NULL AS Coverage,
               NULL AS DAYS_TIL_PREM_DUE,
               NULL AS Deductible_ExchangeRate,
               NULL AS Deductible_Limit,
               NULL AS Deductible_Max,
               NULL AS Deductible_Min,
               NULL AS DIC,
               NULL AS DIC_FLG,
               NULL AS DO_PER,
               NULL AS Earthquake,
               NULL AS Eff_Rate_Chg,
               NULL AS EO_PER,
               NULL AS EQ_FLG,
               NULL AS EXT_RPTNG_PRD,
               NULL AS ExtraExpense,
               NULL AS ExtraExpense_ExchangeRate,
               NULL AS FF_ANN_AGG,
               NULL AS FF_COMP_NM,
               NULL AS FF_EFF_DT,
               NULL AS FF_EXP_DT,
               NULL AS FF_PER_CLM_AMT,
               NULL AS FF_PLCY_FORM,
               NULL AS FF_PLCY_NBR,
               NULL AS FF_PREM,
               NULL AS FL_TX_Acct_Values_Orig,
               NULL AS FL_TX_ExchangeRate,
               NULL AS FL_TX_WIND_VAL,
               NULL AS FL_TX_WIND_VAL_USD,
               NULL AS Flood,
               NULL AS Flood_Agg_Limit,
               NULL AS Flood_BI,
               NULL AS Flood_Deductible,
               NULL AS Flood_ExchangeRate,
               NULL AS FLOOD_FLG,
               NULL AS Flood_Min_Deductible,
               NULL AS Flood_Occ_Limit,
               NULL AS Flood_PD,
               NULL AS Flood_PER_ded,
               NULL AS Flood_Zone,
               NULL AS Flooe_Max_Deductible,
               NULL AS Gross_Limit_USD,
               NULL AS Industry_Class,
               NULL AS Informational,
               NULL AS Informational_ExchangeRate,
               Kalido_TransactionDateTime,
               NULL AS Layer_Number,
               LOBCode,
               NULL AS Loss_Record_5_year,
               NULL AS Machinery_Breakdown_Aggregate_Limit,
               NULL AS Machinery_Breakdown_BI,
               NULL AS Machinery_Breakdown_Deduct_Type,
               NULL AS Machinery_Breakdown_Deductible,
               NULL AS Machinery_Breakdown_ExchangeRate,
               NULL AS Machinery_Breakdown_Max_Deductible,
               NULL AS Machinery_Breakdown_Min_Deductible,
               NULL AS Machinery_Breakdown_PD,
               NULL AS Machinery_Breakdown_PER_ded,
               NULL AS Machinery_Breakdown_Sublimit,
               NULL AS Machinery_Breakdown_Zone,
               NULL AS MB,
               NULL AS MB_FLG,
               NULL AS NET_ONLY_FLG,
               NULL AS Non_pay_Cancel,
               NULL AS Non_Terrorism_Premium_100,
               CAST(NYFTZ AS VARCHAR(20)) AS NYFTZ,
               NULL AS OCC_Limits_per_Location_Project,
               NULL AS OCC_Retention,
               NULL AS Occurrence_Attachment,
               NULL AS Occurrence_Defense_InOut,
               NULL AS Occurrence_Descript_01,
               NULL AS Occurrence_Descript_02,
               NULL AS Occurrence_ExchangeRate,
               NULL AS Occurrence_Layer_Number,
               NULL AS Occurrence_Limit,
               NULL AS Occurrence_PartOf,
               NULL AS OriginalCurrency,
               NULL AS Other_Coverage,
               NULL AS Other_PER,
               NULL AS Per_Occurrence_Retention,
               CAST(PLCY_SD_AREA_2_CD AS VARCHAR(20)) AS PLCY_SD_AREA_2_CD,
               CAST(PLCY_SD_AREA_3_CD AS VARCHAR(20)) AS PLCY_SD_AREA_3_CD,
               TRIM(REPLACE((CAST(AVAVDS1 AS VARCHAR(50))), '  ', ' ')) AS PLCY_SD_CAPT,
               CAST(PLCY_SD_CONST_CD AS VARCHAR(20)) AS PLCY_SD_CONST_CD,
               TRIM(REPLACE((CAST(AVAVDS3 AS VARCHAR(20))), '  ', ' ')) AS PLCY_SD_FLG_5,
               TRIM(REPLACE((CAST(AVAVDS4 AS VARCHAR(20))), '  ', ' ')) AS PLCY_SD_FLG_6,
               CAST(PLCY_SD_GEO_CLASS_CD AS VARCHAR(20)) AS PLCY_SD_GEO_CLASS_CD,
               TRIM(REPLACE((CAST(AVAVDS2 AS VARCHAR(20))), '  ', ' ')) AS PLCY_SD_RECUR_FLG,
               CAST(PLCY_SD_RSK_LOC_CD AS VARCHAR(20)) AS PLCY_SD_RSK_LOC_CD,
               CAST(ENMANU + ENMASE AS VARCHAR(50)) AS PolicyCode,
               NULL AS Pollution_Code,
               NULL AS Prem_Adjustment_Frequency,
               NULL AS Premium_100_PER,
               CAST(ProductCode AS VARCHAR(20)) AS ProductCode,
               CAST(TRIM(REPLACE(ENC1CD, '  ', ' ')) + TRIM(REPLACE(ENC2CD, '  ', ' ')) AS VARCHAR(50)) AS ProductGroup_SectionCode,
               NULL AS Property_Damage_Acct_Values_Orig,
               NULL AS Property_Damage_ExchangeRate,
               CASE
                    WHEN ENC3CD IS NULL
                      OR TRIM(CAST(ENC3CD AS VARCHAR(50))) = '' THEN '-9999'
                    ELSE REPLACE((CAST(ENC3CD AS VARCHAR(50))), '  ', ' ')END AS PUCCode,
               NULL AS Quake_Agg_Limit,
               NULL AS Quake_BI,
               NULL AS Quake_Deductible,
               NULL AS Quake_ExchangeRate,
               NULL AS Quake_Max_Deductible,
               NULL AS Quake_Min_Deductible,
               NULL AS Quake_Occ_Limit,
               NULL AS Quake_PD,
               NULL AS Quake_PER_ded,
               NULL AS Quake_Zone,
               NULL AS Rate_Change,
               NULL AS Reason_I_exposed_AWAC_capital,
               NULL AS Reinstatement_Number,
               NULL AS Reinstatement_Type,
               NULL AS Reinsurance_Deductible,
               NULL AS Reinsurance_ExchangeRate,
               NULL AS Reinsurance_Limit,
               NULL AS RET_Limits_per_Location_Project,
               NULL AS Retention_Defense_InOut,
               NULL AS Retention_ExchangeRate,
               CAST(ENMANU + ENMASE + ENRKRS + TRIM(REPLACE(LAYER_CD, '  ', ' ')) AS VARCHAR(50)) AS SectionCode,
               CAST(ENMANU + ENMASE + ENRKRS + TRIM(REPLACE(LAYER_CD, '  ', ' ')) + ENSDSQ AS VARCHAR(50)) AS SectionDetailCode,
               SectionDetailEndorsementEndDate,
               CAST(ENEDNO AS VARCHAR(20)) AS SectionDetailEndorsementNumber,
               SectionDetailEndorsementStartDate,
               SectionDetailName,
               NULL AS SelfInsuredRetention_Limit,
               NULL AS SIR_Descript_01,
               NULL AS SIR_Descript_02,
               NULL AS SIR_ExchangeRate,
               NULL AS SIR_layer_ALAE,
               NULL AS SIR_Trigger,
               NULL AS Terr_ExchangeRate,
               NULL AS Terr_Prem_100,
               NULL AS TIV,
               NULL AS TIV_ExchangeRate,
               NULL AS Total_100_prem,
               NULL AS Total_100_Prem_USD,
               NULL AS Total_AWAC_G_Lim,
               NULL AS Total_AWAC_Prem_Orig,
               NULL AS Total_AWAC_Prem_USD,
               NULL AS Total_No_of_layers,
               NULL AS Type_of_Count,
               NULL AS UL_layer_ALAE,
               NULL AS Wind_Agg_Limit,
               NULL AS Wind_BI,
               NULL AS Wind_Deductible,
               NULL AS Wind_ExchangeRate,
               NULL AS Wind_Max_Deductible,
               NULL AS Wind_Min_Deductible,
               NULL AS Wind_Occ_Limit,
               NULL AS Wind_PD,
               NULL AS Wind_Per_ded,
               NULL AS Wind_Zone,
               @source_key AS source_key
          FROM ##resSD

        --We want to ensure LOBCode matches that of the parent policy LineOfBusinessCode 
        UPDATE sd
           SET sd.LOBCode = pol.LineOfBusinessCode
          FROM edw_staging.genius.policy pol
          JOIN edw_staging.genius.SectionDetail sd
            ON pol.PolicyCode = sd.PolicyCode
         WHERE sd.LOBCode = '-9999' AND pol.LineOfBusinessCode != sd.LOBCode
           --AND NOT (LEFT(sd.ProductGroup_SectionCode,2) = 'CD' AND pol.BranchCode IN (SELECT SUNBranch FROM EDW_STAGING.dbo._USBranchMappings WHERE SUNInsurer = 'AOZ'))

        --this causes us trouble in that it ensures everything we load in edw_staging gets a new hash value
        --don't use it
        --UPDATE EDW_Staging.genius.SectionDetail
        --	SET Kalido_Transactiondatetime = (convert(VARCHAR(15),getdate(),101) + ' 00:' + right(SectionDetailEndorsementNumber,2) + ':00')
        --WHERE kalido_transactiondatetime <= getdate() 

        ------------------------------------------------------------------------------------------		
        --DELETE FROM [genius].SectionDetail WHERE PolicyCode != 804123001  -- DEBUG

        SELECT @vn_rows_processed = COUNT(*)
          FROM [genius].SectionDetail

        /*Gather info for etl_controller*/

        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

        SELECT @vdt_data_datetime = (SELECT sql_date FROM ETL.dbo.day WHERE today = 1);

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

END;