-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_additional_sectiondetail_fields_LB


CREATE PROCEDURE dbo.usp_load_additional_sectiondetail_fields_LB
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

		DECLARE @source_key TINYINT
		SELECT @source_key = source_key FROM insight.dbo.sources WHERE source_name = 'PREMIUM LABUAN'
        
		DELETE EDW_Staging.dbo.ADDITIONAL_SECTIONDETAIL_FIELDS WHERE source_key = @source_key 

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
                    MAX(p.endcnt) OVER ( PARTITION BY p.policy, p.rencnt ) AS max_endcnt ,
                    SUM(ISNULL(bus_c.prem_r, 0)) OVER ( PARTITION BY bus_c.policy,
                                                        bus_c.rencnt,
                                                        bus_c.class,
                                                        bus_c.riskgp,
                                                        bus_c.riskno ) AS premium ,
                    RANK() OVER ( PARTITION BY p.policy, bus_c.rencnt,
                                  bus_c.class, bus_c.riskgp, bus_c.riskno ORDER BY bus_c.endcnt DESC ) AS is_current
          FROM      AW_SRC.premium_labuan.uwm100 p
                    LEFT JOIN AW_SRC.premium_labuan.uwm120 bus_c ON bus_c.endcnt = p.endcnt
                                                              AND bus_c.policy = p.policy
                                                              AND bus_c.rencnt = p.rencnt
                    LEFT JOIN AW_SRC.premium_labuan.uwm130 risk ON p.policy = risk.policy
                                                              AND p.endcnt = risk.endcnt
                                                              AND p.rencnt = risk.rencnt
                                                              AND bus_c.riskgp = risk.riskgp
                                                              AND bus_c.riskno = risk.riskno
          WHERE     1 = 1
                    AND p.branch = 'LB'
        ) AS a
WHERE   is_current = 1;

				/* Create dataset to list the facultative and treaty policies from uwm200 
				FNP = Facultative Non Propotional
				TTY = Treaty
				*/
IF EXISTS ( SELECT  *
            FROM    tempdb.dbo.sysobjects
            WHERE   id = OBJECT_ID('tempdb.dbo.#ri_policies') )
    DROP  TABLE #ri_policies;
			
SELECT  DISTINCT
        ri.policy ,
        ri.rencnt ,
                        --ri.endcnt ,
                        --rp.rico ,
        CASE WHEN rp.csftq IN ( 'C', 'D', 'F', '' ) THEN 'FNP'
             ELSE 'TTY'
        END AS PolicyCodeType
INTO    #ri_policies
FROM    AW_SRC.premium_labuan.uwm200 ri
        INNER JOIN AW_SRC.premium_labuan.uwm100 p ON p.policy = ri.policy
                                                     AND p.rencnt = ri.rencnt
                                                     AND p.endcnt = ri.endcnt
        INNER JOIN AW_SRC.premium_labuan.uwd200 rp ON rp.policy = ri.policy
                                                      AND rp.rencnt = ri.rencnt
                                                      AND rp.endcnt = ri.endcnt
WHERE   p.branch = 'LB'
        AND ( rp.ripr != 0
              OR ( rp.ric1 + rp.ric2 ) != 0
            );
	

INSERT  INTO EDW_Staging.dbo.ADDITIONAL_SECTIONDETAIL_FIELDS
        ( POLICYCODE ,
          SECTIONCODE ,
          SECTIONDETAILCODE ,
          ProfitCentreCD ,
          CONSTRUCTION ,
          ESTMAXLOSS ,
          HAZARDLEVEL ,
          NEXTSURVEY ,
          PROFESSION ,
          RISKCLASSIFICATION ,
          SUPPCUSTINDPN ,
          SURVEYDONE ,
          YEWLIANSPARKSCHM ,
          CRESTAZONE ,
          CLASSIFICATION ,
          INCLUDINGUSACAN ,
          PROFITCENTERPKG ,
          source_key
        )
        SELECT  DISTINCT
                REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                REPLACE(SectionCode, ' ', '') AS SectionCode ,
                REPLACE(SectionDetailCode, ' ', '') AS SectionDetailCode ,
                ProfitCentreCD ,
                CONSTRUCTION ,
                ESTMAXLOSS ,
                HAZARDLEVEL ,
                NEXTSURVEY ,
                PROFESSION ,
                RISKCLASSIFICATION ,
                SUPPCUSTINDPN ,
                SURVEYDONE ,
                YEWLIANSPARKSCHM ,
                CRESTAZONE ,
                CLASSIFICATION ,
                INCLUDINGUSACAN ,
                PROFITCENTERPKG ,
                @source_key
        FROM    ( SELECT    p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                            p.policy + '_' + CAST(p.rencnt AS VARCHAR(3))
                            + '_' + +ISNULL(CAST(ce.class AS VARCHAR(5)), 0) AS SectionCode ,
                            p.policy + '_' + CAST(p.rencnt AS VARCHAR(3))
                            + '_' + ISNULL(CAST(ce.class AS VARCHAR(5)), 0)
                            + '_' + ISNULL(CAST(ce.riskgp AS VARCHAR(5)), 0)
                            + '_' + ISNULL(CAST(ce.riskno AS VARCHAR(5)), 0) AS SectionDetailCode ,
                            bus_c.prfcde AS ProfitCentreCD ,
                            CASE WHEN VW.StatTypeCode = 003
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 003
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 003
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 003
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 003
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 003
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 003
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 003
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 003
                                 THEN VW8.StatValueShortDesc
                            END AS CONSTRUCTION ,
                            CASE WHEN VW.StatTypeCode = 005
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 005
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 005
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 005
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 005
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 005
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 005
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 005
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 005
                                 THEN VW8.StatValueShortDesc
                            END AS ESTMAXLOSS ,
                            CASE WHEN VW.StatTypeCode = 007
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 007
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 007
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 007
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 007
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 007
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 007
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 007
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 007
                                 THEN VW8.StatValueShortDesc
                            END AS HAZARDLEVEL ,
                            CASE WHEN VW.StatTypeCode = 010
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 010
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 010
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 010
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 010
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 010
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 010
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 010
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 010
                                 THEN VW8.StatValueShortDesc
                            END AS NEXTSURVEY ,
                            CASE WHEN VW.StatTypeCode = 013
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 013
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 013
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 013
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 013
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 013
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 013
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 013
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 013
                                 THEN VW8.StatValueShortDesc
                            END AS PROFESSION ,
                            CASE WHEN VW.StatTypeCode = 014
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 014
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 014
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 014
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 014
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 014
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 014
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 014
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 014
                                 THEN VW8.StatValueShortDesc
                            END AS RISKCLASSIFICATION ,
                            CASE WHEN VW.StatTypeCode = 015
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 015
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 015
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 015
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 015
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 015
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 015
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 015
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 015
                                 THEN VW8.StatValueShortDesc
                            END AS SUPPCUSTINDPN ,
                            CASE WHEN VW.StatTypeCode = 016
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 016
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 016
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 016
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 016
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 016
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 016
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 016
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 016
                                 THEN VW8.StatValueShortDesc
                            END AS SURVEYDONE ,
                            CASE WHEN VW.StatTypeCode = 029
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 029
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 029
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 029
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 029
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 029
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 029
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 029
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 029
                                 THEN VW8.StatValueShortDesc
                            END AS YEWLIANSPARKSCHM ,
                            CASE WHEN VW.StatTypeCode = 030
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 030
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 030
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 030
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 030
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 030
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 030
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 030
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 030
                                 THEN VW8.StatValueShortDesc
                            END AS CRESTAZONE ,
                            CASE WHEN VW.StatTypeCode = 038
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 038
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 038
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 038
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 038
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 038
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 038
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 038
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 038
                                 THEN VW8.StatValueShortDesc
                            END AS CLASSIFICATION ,
                            CASE WHEN VW.StatTypeCode = 040
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 040
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 040
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 040
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 040
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 040
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 040
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 040
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 040
                                 THEN VW8.StatValueShortDesc
                            END AS INCLUDINGUSACAN ,
                            CASE WHEN VW.StatTypeCode = 079
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 079
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 079
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 079
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 079
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 079
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 079
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 079
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 079
                                 THEN VW8.StatValueShortDesc
                            END AS PROFITCENTERPKG ,
                            RANK() OVER ( PARTITION BY p.policy, p.rencnt,
                                          ce.riskgp, ce.riskno, ce.class,
                                          risk.itemno ORDER BY ISNULL(risk.uom1_c,
                                                              'ZZZ') ASC ) AS RnkofCoveragetype_NULL
                  FROM      AW_SRC.premium_labuan.uwm100 p
                            INNER JOIN #current_endorsement ce ON ce.policy = p.policy
                                                              AND ce.rencnt = p.rencnt
                                                              AND ce.endcnt = p.endcnt
                            LEFT JOIN AW_SRC.premium_labuan.uwm120 bus_c ON bus_c.policy = p.policy
                                                              AND bus_c.rencnt = p.rencnt
                                                              AND bus_c.endcnt = ce.endcnt
                                                              AND bus_c.riskgp = ce.riskgp
                                                              AND bus_c.riskno = ce.riskno
                            LEFT JOIN AW_SRC.premium_labuan.xmm016 cls ON cls.class = bus_c.class
                            LEFT JOIN AW_SRC.premium_labuan.xmm031 pc ON pc.poltyp = p.poltyp
                            LEFT JOIN AW_SRC.premium_labuan.uwm130 risk ON p.policy = risk.policy
                                                              AND p.rencnt = risk.rencnt
                                                              --AND ce.endcnt = risk.endcnt
                                                              AND ce.riskgp = risk.riskgp
                                                              AND ce.riskno = risk.riskno
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW ON SUBSTRING(bus_c.styp20,
                                                              1, 3) = VW.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              1, 4) = VW.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW1 ON SUBSTRING(bus_c.styp20,
                                                              5, 3) = VW1.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              5, 4) = VW1.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW2 ON SUBSTRING(bus_c.styp20,
                                                              9, 3) = VW2.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              9, 4) = VW2.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW3 ON SUBSTRING(bus_c.styp20,
                                                              13, 3) = VW3.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              13, 4) = VW3.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW4 ON SUBSTRING(bus_c.styp20,
                                                              17, 3) = VW4.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              17, 4) = VW4.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW5 ON SUBSTRING(bus_c.styp20,
                                                              21, 3) = VW5.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              21, 4) = VW5.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW6 ON SUBSTRING(bus_c.styp20,
                                                              25, 3) = VW6.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              25, 4) = VW6.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW7 ON SUBSTRING(bus_c.styp20,
                                                              29, 3) = VW7.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              29, 4) = VW7.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW8 ON SUBSTRING(bus_c.styp20,
                                                              33, 3) = VW8.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              33, 4) = VW8.StatValueCode
                  WHERE     1 = 1
                ) AS a
        WHERE   a.RnkofCoveragetype_NULL = 1
        UNION ALL
						
				/* RI sectiondetail Code for Facultative Policy */
        SELECT  DISTINCT
                REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                REPLACE(SectionCode, ' ', '') AS SectionCode ,
                REPLACE(SectionDetailCode, ' ', '') AS SectionDetailCode ,
                ProfitCentreCD ,
                CONSTRUCTION ,
                ESTMAXLOSS ,
                HAZARDLEVEL ,
                NEXTSURVEY ,
                PROFESSION ,
                RISKCLASSIFICATION ,
                SUPPCUSTINDPN ,
                SURVEYDONE ,
                YEWLIANSPARKSCHM ,
                CRESTAZONE ,
                CLASSIFICATION ,
                INCLUDINGUSACAN ,
                PROFITCENTERPKG ,
                @source_key
        FROM    ( SELECT    'RI_' + p.policy + '_'
                            + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                            'RI_' + p.policy + '_'
                            + CAST(p.rencnt AS VARCHAR(3)) + '_'
                            + +ISNULL(CAST(ce.class AS VARCHAR(5)), 0) AS SectionCode ,
                            'RI_' + p.policy + '_'
                            + CAST(p.rencnt AS VARCHAR(3)) + '_'
                            + ISNULL(CAST(ce.class AS VARCHAR(5)), 0) + '_'
                            + ISNULL(CAST(ce.riskgp AS VARCHAR(5)), 0) + '_'
                            + ISNULL(CAST(ce.riskno AS VARCHAR(5)), 0) AS SectionDetailCode ,
                            bus_c.prfcde AS ProfitCentreCD ,
                            CASE WHEN VW.StatTypeCode = 003
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 003
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 003
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 003
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 003
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 003
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 003
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 003
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 003
                                 THEN VW8.StatValueShortDesc
                            END AS CONSTRUCTION ,
                            CASE WHEN VW.StatTypeCode = 005
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 005
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 005
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 005
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 005
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 005
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 005
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 005
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 005
                                 THEN VW8.StatValueShortDesc
                            END AS ESTMAXLOSS ,
                            CASE WHEN VW.StatTypeCode = 007
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 007
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 007
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 007
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 007
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 007
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 007
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 007
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 007
                                 THEN VW8.StatValueShortDesc
                            END AS HAZARDLEVEL ,
                            CASE WHEN VW.StatTypeCode = 010
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 010
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 010
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 010
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 010
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 010
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 010
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 010
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 010
                                 THEN VW8.StatValueShortDesc
                            END AS NEXTSURVEY ,
                            CASE WHEN VW.StatTypeCode = 013
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 013
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 013
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 013
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 013
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 013
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 013
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 013
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 013
                                 THEN VW8.StatValueShortDesc
                            END AS PROFESSION ,
                            CASE WHEN VW.StatTypeCode = 014
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 014
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 014
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 014
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 014
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 014
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 014
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 014
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 014
                                 THEN VW8.StatValueShortDesc
                            END AS RISKCLASSIFICATION ,
                            CASE WHEN VW.StatTypeCode = 015
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 015
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 015
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 015
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 015
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 015
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 015
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 015
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 015
                                 THEN VW8.StatValueShortDesc
                            END AS SUPPCUSTINDPN ,
                            CASE WHEN VW.StatTypeCode = 016
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 016
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 016
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 016
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 016
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 016
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 016
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 016
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 016
                                 THEN VW8.StatValueShortDesc
                            END AS SURVEYDONE ,
                            CASE WHEN VW.StatTypeCode = 029
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 029
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 029
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 029
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 029
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 029
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 029
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 029
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 029
                                 THEN VW8.StatValueShortDesc
                            END AS YEWLIANSPARKSCHM ,
                            CASE WHEN VW.StatTypeCode = 030
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 030
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 030
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 030
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 030
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 030
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 030
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 030
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 030
                                 THEN VW8.StatValueShortDesc
                            END AS CRESTAZONE ,
                            CASE WHEN VW.StatTypeCode = 038
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 038
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 038
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 038
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 038
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 038
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 038
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 038
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 038
                                 THEN VW8.StatValueShortDesc
                            END AS CLASSIFICATION ,
                            CASE WHEN VW.StatTypeCode = 040
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 040
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 040
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 040
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 040
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 040
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 040
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 040
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 040
                                 THEN VW8.StatValueShortDesc
                            END AS INCLUDINGUSACAN ,
                            CASE WHEN VW.StatTypeCode = 079
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 079
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 079
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 079
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 079
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 079
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 079
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 079
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 079
                                 THEN VW8.StatValueShortDesc
                            END AS PROFITCENTERPKG ,
                            RANK() OVER ( PARTITION BY p.policy, p.rencnt,
                                          ce.riskgp, ce.riskno, ce.class,
                                          risk.itemno ORDER BY ISNULL(risk.uom1_c,
                                                              'ZZZ') ASC ) AS RnkofCoveragetype_NULL
                  FROM      #ri_policies ri
                            INNER JOIN AW_SRC.premium_labuan.uwm100 p ON p.policy = ri.policy
                                                              AND p.rencnt = ri.rencnt
                            INNER JOIN #current_endorsement ce ON ce.policy = p.policy
                                                              AND ce.rencnt = p.rencnt
                                                              AND ce.endcnt = p.endcnt
                            LEFT JOIN AW_SRC.premium_labuan.uwm120 bus_c ON bus_c.policy = p.policy
                                                              AND bus_c.rencnt = p.rencnt
                                                              AND bus_c.endcnt = ce.endcnt
                                                              AND bus_c.riskgp = ce.riskgp
                                                              AND bus_c.riskno = ce.riskno
                            LEFT JOIN AW_SRC.premium_labuan.xmm016 cls ON cls.class = bus_c.class
                            LEFT JOIN AW_SRC.premium_labuan.xmm031 pc ON pc.poltyp = p.poltyp
                            LEFT JOIN AW_SRC.premium_labuan.uwm130 risk ON p.policy = risk.policy
                                                              AND p.rencnt = risk.rencnt
                                                              AND ce.riskgp = risk.riskgp
                                                              AND ce.riskno = risk.riskno
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW ON SUBSTRING(bus_c.styp20,
                                                              1, 3) = VW.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              1, 4) = VW.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW1 ON SUBSTRING(bus_c.styp20,
                                                              5, 3) = VW1.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              5, 4) = VW1.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW2 ON SUBSTRING(bus_c.styp20,
                                                              9, 3) = VW2.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              9, 4) = VW2.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW3 ON SUBSTRING(bus_c.styp20,
                                                              13, 3) = VW3.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              13, 4) = VW3.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW4 ON SUBSTRING(bus_c.styp20,
                                                              17, 3) = VW4.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              17, 4) = VW4.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW5 ON SUBSTRING(bus_c.styp20,
                                                              21, 3) = VW5.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              21, 4) = VW5.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW6 ON SUBSTRING(bus_c.styp20,
                                                              25, 3) = VW6.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              25, 4) = VW6.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW7 ON SUBSTRING(bus_c.styp20,
                                                              29, 3) = VW7.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              29, 4) = VW7.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW8 ON SUBSTRING(bus_c.styp20,
                                                              33, 3) = VW8.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              33, 4) = VW8.StatValueCode
                  WHERE     1 = 1
                            AND ri.PolicyCodeType = 'FNP'
                ) AS a
        WHERE   a.RnkofCoveragetype_NULL = 1
        UNION ALL

				/* RI sectiondetail Code for Treaty Policy */
        SELECT  DISTINCT
                REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                REPLACE(SectionCode, ' ', '') AS SectionCode ,
                REPLACE(SectionDetailCode, ' ', '') AS SectionDetailCode ,
                ProfitCentreCD ,
                CONSTRUCTION ,
                ESTMAXLOSS ,
                HAZARDLEVEL ,
                NEXTSURVEY ,
                PROFESSION ,
                RISKCLASSIFICATION ,
                SUPPCUSTINDPN ,
                SURVEYDONE ,
                YEWLIANSPARKSCHM ,
                CRESTAZONE ,
                CLASSIFICATION ,
                INCLUDINGUSACAN ,
                PROFITCENTERPKG ,
                @source_key
        FROM    ( SELECT    'RI_TTY_' + p.policy + '_'
                            + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                            'RI_TTY_' + p.policy + '_'
                            + CAST(p.rencnt AS VARCHAR(3)) + '_'
                            + +ISNULL(CAST(ce.class AS VARCHAR(5)), 0) AS SectionCode ,
                            'RI_TTY_' + p.policy + '_'
                            + CAST(p.rencnt AS VARCHAR(3)) + '_'
                            + ISNULL(CAST(ce.class AS VARCHAR(5)), 0) + '_'
                            + ISNULL(CAST(ce.riskgp AS VARCHAR(5)), 0) + '_'
                            + ISNULL(CAST(ce.riskno AS VARCHAR(5)), 0) AS SectionDetailCode ,
                            bus_c.prfcde AS ProfitCentreCD ,
                            CASE WHEN VW.StatTypeCode = 003
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 003
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 003
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 003
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 003
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 003
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 003
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 003
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 003
                                 THEN VW8.StatValueShortDesc
                            END AS CONSTRUCTION ,
                            CASE WHEN VW.StatTypeCode = 005
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 005
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 005
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 005
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 005
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 005
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 005
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 005
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 005
                                 THEN VW8.StatValueShortDesc
                            END AS ESTMAXLOSS ,
                            CASE WHEN VW.StatTypeCode = 007
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 007
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 007
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 007
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 007
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 007
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 007
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 007
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 007
                                 THEN VW8.StatValueShortDesc
                            END AS HAZARDLEVEL ,
                            CASE WHEN VW.StatTypeCode = 010
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 010
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 010
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 010
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 010
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 010
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 010
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 010
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 010
                                 THEN VW8.StatValueShortDesc
                            END AS NEXTSURVEY ,
                            CASE WHEN VW.StatTypeCode = 013
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 013
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 013
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 013
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 013
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 013
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 013
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 013
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 013
                                 THEN VW8.StatValueShortDesc
                            END AS PROFESSION ,
                            CASE WHEN VW.StatTypeCode = 014
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 014
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 014
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 014
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 014
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 014
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 014
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 014
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 014
                                 THEN VW8.StatValueShortDesc
                            END AS RISKCLASSIFICATION ,
                            CASE WHEN VW.StatTypeCode = 015
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 015
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 015
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 015
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 015
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 015
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 015
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 015
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 015
                                 THEN VW8.StatValueShortDesc
                            END AS SUPPCUSTINDPN ,
                            CASE WHEN VW.StatTypeCode = 016
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 016
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 016
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 016
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 016
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 016
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 016
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 016
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 016
                                 THEN VW8.StatValueShortDesc
                            END AS SURVEYDONE ,
                            CASE WHEN VW.StatTypeCode = 029
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 029
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 029
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 029
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 029
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 029
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 029
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 029
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 029
                                 THEN VW8.StatValueShortDesc
                            END AS YEWLIANSPARKSCHM ,
                            CASE WHEN VW.StatTypeCode = 030
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 030
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 030
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 030
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 030
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 030
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 030
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 030
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 030
                                 THEN VW8.StatValueShortDesc
                            END AS CRESTAZONE ,
                            CASE WHEN VW.StatTypeCode = 038
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 038
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 038
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 038
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 038
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 038
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 038
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 038
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 038
                                 THEN VW8.StatValueShortDesc
                            END AS CLASSIFICATION ,
                            CASE WHEN VW.StatTypeCode = 040
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 040
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 040
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 040
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 040
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 040
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 040
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 040
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 040
                                 THEN VW8.StatValueShortDesc
                            END AS INCLUDINGUSACAN ,
                            CASE WHEN VW.StatTypeCode = 079
                                 THEN VW.StatValueShortDesc
                                 WHEN VW1.StatTypeCode = 079
                                 THEN VW1.StatValueShortDesc
                                 WHEN VW2.StatTypeCode = 079
                                 THEN VW2.StatValueShortDesc
                                 WHEN VW3.StatTypeCode = 079
                                 THEN VW3.StatValueShortDesc
                                 WHEN VW4.StatTypeCode = 079
                                 THEN VW4.StatValueShortDesc
                                 WHEN VW5.StatTypeCode = 079
                                 THEN VW5.StatValueShortDesc
                                 WHEN VW6.StatTypeCode = 079
                                 THEN VW6.StatValueShortDesc
                                 WHEN VW7.StatTypeCode = 079
                                 THEN VW7.StatValueShortDesc
                                 WHEN VW8.StatTypeCode = 079
                                 THEN VW8.StatValueShortDesc
                            END AS PROFITCENTERPKG ,
                            RANK() OVER ( PARTITION BY p.policy, p.rencnt,
                                          ce.riskgp, ce.riskno, ce.class,
                                          risk.itemno ORDER BY ISNULL(risk.uom1_c,
                                                              'ZZZ') ASC ) AS RnkofCoveragetype_NULL
                  FROM      #ri_policies ri
                            INNER JOIN AW_SRC.premium_labuan.uwm100 p ON p.policy = ri.policy
                                                              AND p.rencnt = ri.rencnt
                            INNER JOIN #current_endorsement ce ON ce.policy = p.policy
                                                              AND ce.rencnt = p.rencnt
                                                              AND ce.endcnt = p.endcnt
                            LEFT JOIN AW_SRC.premium_labuan.uwm120 bus_c ON bus_c.policy = p.policy
                                                              AND bus_c.rencnt = p.rencnt
                                                              AND bus_c.endcnt = ce.endcnt
                                                              AND bus_c.riskgp = ce.riskgp
                                                              AND bus_c.riskno = ce.riskno
                            LEFT JOIN AW_SRC.premium_labuan.xmm016 cls ON cls.class = bus_c.class
                            LEFT JOIN AW_SRC.premium_labuan.xmm031 pc ON pc.poltyp = p.poltyp
                            LEFT JOIN AW_SRC.premium_labuan.uwm130 risk ON p.policy = risk.policy
                                                              AND p.rencnt = risk.rencnt
                                                              AND ce.riskgp = risk.riskgp
                                                              AND ce.riskno = risk.riskno
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW ON SUBSTRING(bus_c.styp20,
                                                              1, 3) = VW.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              1, 4) = VW.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW1 ON SUBSTRING(bus_c.styp20,
                                                              5, 3) = VW1.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              5, 4) = VW1.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW2 ON SUBSTRING(bus_c.styp20,
                                                              9, 3) = VW2.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              9, 4) = VW2.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW3 ON SUBSTRING(bus_c.styp20,
                                                              13, 3) = VW3.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              13, 4) = VW3.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW4 ON SUBSTRING(bus_c.styp20,
                                                              17, 3) = VW4.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              17, 4) = VW4.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW5 ON SUBSTRING(bus_c.styp20,
                                                              21, 3) = VW5.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              21, 4) = VW5.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW6 ON SUBSTRING(bus_c.styp20,
                                                              25, 3) = VW6.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              25, 4) = VW6.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW7 ON SUBSTRING(bus_c.styp20,
                                                              29, 3) = VW7.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              29, 4) = VW7.StatValueCode
                            LEFT JOIN AW_SRC.premium_labuan.VW_Statistics VW8 ON SUBSTRING(bus_c.styp20,
                                                              33, 3) = VW8.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              33, 4) = VW8.StatValueCode
                  WHERE     1 = 1
                            AND ri.PolicyCodeType = 'TTY'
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
