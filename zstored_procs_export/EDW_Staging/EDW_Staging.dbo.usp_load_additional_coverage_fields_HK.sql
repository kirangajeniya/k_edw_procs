-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_additional_coverage_fields_HK


CREATE PROCEDURE dbo.usp_load_additional_coverage_fields_HK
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

        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'PREMIUM HONG KONG';
        
        DELETE  EDW_Staging.dbo.additional_coverage_fields
        WHERE   source_key = @source_key; 

		/*--Create dataset to retrieve the distinct riskgp,riskno,itemno for a Policy--*/
			
        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#current_endorsement') )
            DROP TABLE #current_endorsement;
			
        SELECT  DISTINCT
                a.policy ,
                a.rencnt ,
                a.endcnt ,
                a.class ,
                a.riskgp ,
                a.riskno ,
                a.premium ,
                a.sicurr ,
                a.siexch ,
                a.max_endcnt
        INTO    #current_endorsement
        FROM    ( SELECT    p.policy ,
                            p.rencnt ,
                            p.endcnt ,
                            bus_c.class ,
                            bus_c.riskgp ,
                            bus_c.riskno ,
                            bus_c.sicurr ,
                            bus_c.siexch ,
                            MAX(p.endcnt) OVER ( PARTITION BY p.policy,
                                                 p.rencnt ) AS max_endcnt ,
                            SUM(ISNULL(bus_c.prem_r, 0)) OVER ( PARTITION BY bus_c.policy,
                                                              bus_c.rencnt,
                                                              bus_c.class,
                                                              bus_c.riskgp,
                                                              bus_c.riskno ) AS premium ,
                            RANK() OVER ( PARTITION BY p.policy, bus_c.rencnt,
                                          bus_c.class, bus_c.riskgp,
                                          bus_c.riskno ORDER BY bus_c.endcnt DESC ) AS is_current
                  FROM      AW_SRC.premium_hongkong.uwm100 p
                            LEFT JOIN AW_SRC.premium_hongkong.uwm120 bus_c ON bus_c.endcnt = p.endcnt
                                                              AND bus_c.policy = p.policy
                                                              AND bus_c.rencnt = p.rencnt
                            LEFT JOIN AW_SRC.premium_hongkong.uwm130 risk ON p.policy = risk.policy
                                                              AND p.endcnt = risk.endcnt
                                                              AND p.rencnt = risk.rencnt
                                                              AND bus_c.riskgp = risk.riskgp
                                                              AND bus_c.riskno = risk.riskno
                  WHERE     p.policy NOT IN (
                            SELECT  policy
                            FROM    AW_SRC.premium_hongkong.excluded_policies )
                ) AS a
        WHERE   is_current = 1;

        CREATE INDEX temp ON #current_endorsement (policy,rencnt,endcnt);
		
			/* Create dataset to list the facultative and treaty policies from uwm200 
			FNP = Facultative Non Propotional
			TTY = Treaty */
        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#ri_policies') )
            DROP  TABLE #ri_policies;
					
        SELECT  DISTINCT
                ri.policy ,
                ri.rencnt ,
                CASE WHEN rp.csftq IN ( 'C', 'D', 'F', '' ) THEN 'FNP'
                     ELSE 'TTY'
                END AS PolicyCodeType
        INTO    #ri_policies
        FROM    AW_SRC.premium_hongkong.uwm200 ri
                INNER JOIN AW_SRC.premium_hongkong.uwm100 p ON p.policy = ri.policy
                                                              AND p.rencnt = ri.rencnt
                                                              AND p.endcnt = ri.endcnt
                INNER JOIN AW_SRC.premium_hongkong.uwd200 rp ON rp.policy = ri.policy
                                                              AND rp.rencnt = ri.rencnt
                                                              AND rp.endcnt = ri.endcnt
        WHERE   p.branch IN ( 'BR', 'SU' )
                AND ( rp.ripr != 0
                      OR ( rp.ric1 + rp.ric2 ) != 0
                    );
			
        INSERT  INTO EDW_Staging.dbo.additional_coverage_fields
                ( POLICYCODE ,
                  SECTIONCODE ,
                  SECTIONDETAILCODE ,
                  COVERAGECODE ,
                  BUILDINGCONTENTCL ,
                  CATASTROPHE ,
                  FIREDECLARATION ,
                  BUSINESSSECTORS ,
                  HAZARDLEVELHK ,
                  ALARMTYPE ,
                  ECCLASSIFICATION ,
                  source_key
                )
                SELECT  DISTINCT
                        REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        REPLACE(SectionCode, ' ', '') AS SectionCode ,
                        REPLACE(SectionDetailCode, ' ', '') AS SectionDetailCode ,
                        REPLACE(CoverageCode, ' ', '') AS CoverageCode ,
                        BUILDINGCONTENTCL ,
                        CATASTROPHE ,
                        FIREDECLARATION ,
                        BUSINESSSECTORS ,
                        HAZARDLEVELHK ,
                        ALARMTYPE ,
                        ECCLASSIFICATION ,
                        @source_key
                FROM    ( SELECT    p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + +ISNULL(CAST(ce.class AS VARCHAR(5)), 0) AS SectionCode ,
                                    p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(ce.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ce.riskgp AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ce.riskno AS VARCHAR(5)), 0) AS SectionDetailCode ,
                                    p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(ce.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ce.riskgp AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ce.riskno AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(risk.itemno AS VARCHAR(5)),
                                             0) AS CoverageCode ,
                                    CASE WHEN VW.StatTypeCode = 'BCL'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'BCL'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'BCL'
                                         THEN VW2.StatValueShortDesc
                                    END AS BUILDINGCONTENTCL ,
                                    CASE WHEN VW.StatTypeCode = 'C002'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'C002'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'C002'
                                         THEN VW2.StatValueShortDesc
                                    END AS CATASTROPHE ,
                                    CASE WHEN VW.StatTypeCode = 'F006'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'F006'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'F006'
                                         THEN VW2.StatValueShortDesc
                                    END AS FIREDECLARATION ,
                                    CASE WHEN VW.StatTypeCode = 'F007'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'F007'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'F007'
                                         THEN VW2.StatValueShortDesc
                                    END AS BUSINESSSECTORS ,
                                    CASE WHEN VW.StatTypeCode = 'HAZL'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'HAZL'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'HAZL'
                                         THEN VW2.StatValueShortDesc
                                    END AS HAZARDLEVELHK ,
                                    CASE WHEN VW.StatTypeCode = 'V001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'V001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'V001'
                                         THEN VW2.StatValueShortDesc
                                    END AS ALARMTYPE ,
                                    CASE WHEN VW.StatTypeCode = 'W001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'W001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'W001'
                                         THEN VW2.StatValueShortDesc
                                    END AS ECCLASSIFICATION ,
                                    RANK() OVER ( PARTITION BY p.policy,
                                                  p.rencnt, ce.riskgp,
                                                  ce.riskno, ce.class,
                                                  risk.itemno ORDER BY ISNULL(risk.uom1_c,
                                                              'ZZZ') ASC ) AS RnkofCoveragetype_NULL
                          FROM      AW_SRC.premium_hongkong.uwm100 p
                                    INNER JOIN #current_endorsement ce ON ce.policy = p.policy
                                                              AND ce.rencnt = p.rencnt
                                                              AND ce.endcnt = p.endcnt
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm120 bus_c ON bus_c.policy = p.policy
                                                              AND bus_c.rencnt = p.rencnt
                                                              AND bus_c.endcnt = ce.endcnt
                                                              AND bus_c.riskgp = ce.riskgp
                                                              AND bus_c.riskno = ce.riskno
                                    LEFT JOIN AW_SRC.premium_hongkong.xmm016 cls ON cls.class = bus_c.class
                                    LEFT JOIN AW_SRC.premium_hongkong.xmm031 pc ON pc.poltyp = p.poltyp
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm130 risk ON p.policy = risk.policy
                                                              AND p.rencnt = risk.rencnt
															  AND ce.endcnt = risk.endcnt
                                                              AND ce.riskgp = risk.riskgp
                                                              AND ce.riskno = risk.riskno
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW ON SUBSTRING(risk.styp20,
                                                              1, 4) = VW.StatTypeCode
                                                              AND SUBSTRING(risk.sval20,
                                                              1, 4) = VW.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW1 ON SUBSTRING(risk.styp20,
                                                              5, 4) = VW1.StatTypeCode
                                                              AND SUBSTRING(risk.sval20,
                                                              5, 4) = VW1.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW2 ON SUBSTRING(risk.styp20,
                                                              9, 4) = VW2.StatTypeCode
                                                              AND SUBSTRING(risk.sval20,
                                                              9, 4) = VW2.StatValueCode
                          WHERE     p.policy NOT IN (
                                    SELECT  policy
                                    FROM    AW_SRC.premium_hongkong.excluded_policies )
                        ) AS a
                WHERE   a.RnkofCoveragetype_NULL = 1
                UNION ALL

						/*Facultative RI Policy Code*/
                SELECT  DISTINCT
                        REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        REPLACE(SectionCode, ' ', '') AS SectionCode ,
                        REPLACE(SectionDetailCode, ' ', '') AS SectionDetailCode ,
                        REPLACE(CoverageCode, ' ', '') AS CoverageCode ,
                        BUILDINGCONTENTCL ,
                        CATASTROPHE ,
                        FIREDECLARATION ,
                        BUSINESSSECTORS ,
                        HAZARDLEVELHK ,
                        ALARMTYPE ,
                        ECCLASSIFICATION ,
                        @source_key
                FROM    ( SELECT    'RI_' + p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    'RI_' + p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + +ISNULL(CAST(ce.class AS VARCHAR(5)), 0) AS SectionCode ,
                                    'RI_' + p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(ce.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ce.riskgp AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ce.riskno AS VARCHAR(5)), 0) AS SectionDetailCode ,
                                    'RI_' + p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(ce.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ce.riskgp AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ce.riskno AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(risk.itemno AS VARCHAR(5)),
                                             0) AS CoverageCode ,
                                    CASE WHEN VW.StatTypeCode = 'BCL'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'BCL'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'BCL'
                                         THEN VW2.StatValueShortDesc
                                    END AS BUILDINGCONTENTCL ,
                                    CASE WHEN VW.StatTypeCode = 'C002'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'C002'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'C002'
                                         THEN VW2.StatValueShortDesc
                                    END AS CATASTROPHE ,
                                    CASE WHEN VW.StatTypeCode = 'F006'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'F006'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'F006'
                                         THEN VW2.StatValueShortDesc
                                    END AS FIREDECLARATION ,
                                    CASE WHEN VW.StatTypeCode = 'F007'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'F007'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'F007'
                                         THEN VW2.StatValueShortDesc
                                    END AS BUSINESSSECTORS ,
                                    CASE WHEN VW.StatTypeCode = 'HAZL'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'HAZL'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'HAZL'
                                         THEN VW2.StatValueShortDesc
                                    END AS HAZARDLEVELHK ,
                                    CASE WHEN VW.StatTypeCode = 'V001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'V001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'V001'
                                         THEN VW2.StatValueShortDesc
                                    END AS ALARMTYPE ,
                                    CASE WHEN VW.StatTypeCode = 'W001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'W001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'W001'
                                         THEN VW2.StatValueShortDesc
                                    END AS ECCLASSIFICATION ,
                                    RANK() OVER ( PARTITION BY p.policy,
                                                  p.rencnt, ce.riskgp,
                                                  ce.riskno, ce.class,
                                                  risk.itemno ORDER BY ISNULL(risk.uom1_c,
                                                              'ZZZ') ASC ) AS RnkofCoveragetype_NULL
                          FROM      AW_SRC.premium_hongkong.uwm100 p
                                    INNER JOIN #ri_policies ri ON ri.policy = p.policy
                                                              AND ri.rencnt = p.rencnt
                                    INNER JOIN #current_endorsement ce ON ce.policy = p.policy
                                                              AND ce.rencnt = p.rencnt
                                                              AND ce.endcnt = p.endcnt
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm120 bus_c ON bus_c.policy = p.policy
                                                              AND bus_c.rencnt = p.rencnt
                                                              AND bus_c.endcnt = ce.endcnt
                                                              AND bus_c.riskgp = ce.riskgp
                                                              AND bus_c.riskno = ce.riskno
                                    LEFT JOIN AW_SRC.premium_hongkong.xmm016 cls ON cls.class = bus_c.class
                                    LEFT JOIN AW_SRC.premium_hongkong.xmm031 pc ON pc.poltyp = p.poltyp
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm130 risk ON p.policy = risk.policy
                                                              AND p.rencnt = risk.rencnt
															  AND ce.endcnt = risk.endcnt
                                                              AND ce.riskgp = risk.riskgp
                                                              AND ce.riskno = risk.riskno
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW ON SUBSTRING(risk.styp20,
                                                              1, 4) = VW.StatTypeCode
                                                              AND SUBSTRING(risk.sval20,
                                                              1, 4) = VW.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW1 ON SUBSTRING(risk.styp20,
                                                              5, 4) = VW1.StatTypeCode
                                                              AND SUBSTRING(risk.sval20,
                                                              5, 4) = VW1.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW2 ON SUBSTRING(risk.styp20,
                                                              9, 4) = VW2.StatTypeCode
                                                              AND SUBSTRING(risk.sval20,
                                                              9, 4) = VW2.StatValueCode
                          WHERE     ri.PolicyCodeType = 'FNP'
                                    AND p.policy NOT IN (
                                    SELECT  policy
                                    FROM    AW_SRC.premium_hongkong.excluded_policies )
                        ) AS a
                WHERE   a.RnkofCoveragetype_NULL = 1
                UNION ALL

						/*Treaty RI Policy Code*/
                SELECT  DISTINCT
                        REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        REPLACE(SectionCode, ' ', '') AS SectionCode ,
                        REPLACE(SectionDetailCode, ' ', '') AS SectionDetailCode ,
                        REPLACE(CoverageCode, ' ', '') AS CoverageCode ,
                        BUILDINGCONTENTCL ,
                        CATASTROPHE ,
                        FIREDECLARATION ,
                        BUSINESSSECTORS ,
                        HAZARDLEVELHK ,
                        ALARMTYPE ,
                        ECCLASSIFICATION ,
                        @source_key
                FROM    ( SELECT    'RI_TTY_' + p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    'RI_TTY_' + p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + +ISNULL(CAST(ce.class AS VARCHAR(5)), 0) AS SectionCode ,
                                    'RI_TTY_' + p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(ce.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ce.riskgp AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ce.riskno AS VARCHAR(5)), 0) AS SectionDetailCode ,
                                    'RI_TTY_' + p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(ce.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ce.riskgp AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ce.riskno AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(risk.itemno AS VARCHAR(5)),
                                             0) AS CoverageCode ,
                                    CASE WHEN VW.StatTypeCode = 'BCL'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'BCL'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'BCL'
                                         THEN VW2.StatValueShortDesc
                                    END AS BUILDINGCONTENTCL ,
                                    CASE WHEN VW.StatTypeCode = 'C002'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'C002'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'C002'
                                         THEN VW2.StatValueShortDesc
                                    END AS CATASTROPHE ,
                                    CASE WHEN VW.StatTypeCode = 'F006'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'F006'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'F006'
                                         THEN VW2.StatValueShortDesc
                                    END AS FIREDECLARATION ,
                                    CASE WHEN VW.StatTypeCode = 'F007'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'F007'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'F007'
                                         THEN VW2.StatValueShortDesc
                                    END AS BUSINESSSECTORS ,
                                    CASE WHEN VW.StatTypeCode = 'HAZL'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'HAZL'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'HAZL'
                                         THEN VW2.StatValueShortDesc
                                    END AS HAZARDLEVELHK ,
                                    CASE WHEN VW.StatTypeCode = 'V001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'V001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'V001'
                                         THEN VW2.StatValueShortDesc
                                    END AS ALARMTYPE ,
                                    CASE WHEN VW.StatTypeCode = 'W001'
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 'W001'
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 'W001'
                                         THEN VW2.StatValueShortDesc
                                    END AS ECCLASSIFICATION ,
                                    RANK() OVER ( PARTITION BY p.policy,
                                                  p.rencnt, ce.riskgp,
                                                  ce.riskno, ce.class,
                                                  risk.itemno ORDER BY ISNULL(risk.uom1_c,
                                                              'ZZZ') ASC ) AS RnkofCoveragetype_NULL
                          FROM      AW_SRC.premium_hongkong.uwm100 p
                                    INNER JOIN #ri_policies ri ON ri.policy = p.policy
                                                              AND ri.rencnt = p.rencnt
                                    INNER JOIN #current_endorsement ce ON ce.policy = p.policy
                                                              AND ce.rencnt = p.rencnt
                                                              AND ce.endcnt = p.endcnt
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm120 bus_c ON bus_c.policy = p.policy
                                                              AND bus_c.rencnt = p.rencnt
                                                              AND bus_c.endcnt = ce.endcnt
                                                              AND bus_c.riskgp = ce.riskgp
                                                              AND bus_c.riskno = ce.riskno
                                    LEFT JOIN AW_SRC.premium_hongkong.xmm016 cls ON cls.class = bus_c.class
                                    LEFT JOIN AW_SRC.premium_hongkong.xmm031 pc ON pc.poltyp = p.poltyp
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm130 risk ON p.policy = risk.policy
                                                              AND p.rencnt = risk.rencnt
															  AND ce.endcnt = risk.endcnt
                                                              AND ce.riskgp = risk.riskgp
                                                              AND ce.riskno = risk.riskno
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW ON SUBSTRING(risk.styp20,
                                                              1, 4) = VW.StatTypeCode
                                                              AND SUBSTRING(risk.sval20,
                                                              1, 4) = VW.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW1 ON SUBSTRING(risk.styp20,
                                                              5, 4) = VW1.StatTypeCode
                                                              AND SUBSTRING(risk.sval20,
                                                              5, 4) = VW1.StatValueCode
                                    LEFT JOIN AW_SRC.premium_hongkong.VW_Statistics VW2 ON SUBSTRING(risk.styp20,
                                                              9, 4) = VW2.StatTypeCode
                                                              AND SUBSTRING(risk.sval20,
                                                              9, 4) = VW2.StatValueCode
                          WHERE     ri.PolicyCodeType = 'TTY'
                                    AND p.policy NOT IN (
                                    SELECT  policy
                                    FROM    AW_SRC.premium_hongkong.excluded_policies )
                        ) AS a
                WHERE   a.RnkofCoveragetype_NULL = 1;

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
