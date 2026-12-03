-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_additional_coverage_fields_SG


CREATE PROCEDURE dbo.usp_load_additional_coverage_fields_SG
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
        WHERE   source_name = 'PREMIUM SINGAPORE';
        
        DELETE  EDW_Staging.dbo.additional_coverage_fields
        WHERE   source_key = @source_key;

		/*--Delta load - Number of days to stage--*/
			DECLARE @days_tostage INT;
			SELECT  @days_tostage = control_value_int
			FROM    EDW_PREPROD.edw2.build_control
			WHERE   control_name = 'premium_days_to_stage';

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
							MAX(p.endcnt) OVER (PARTITION BY p.policy,p.rencnt) AS max_endcnt ,
                            SUM(ISNULL(bus_c.prem_r, 0)) OVER ( PARTITION BY bus_c.policy,
                                                              bus_c.rencnt,
                                                              bus_c.class,
                                                              bus_c.riskgp,
                                                              bus_c.riskno ) AS premium ,
                            RANK() OVER ( PARTITION BY p.policy, bus_c.rencnt,
                                          bus_c.class, bus_c.riskgp,
                                          bus_c.riskno
										  ORDER BY bus_c.endcnt DESC ) AS is_current
                  FROM      AW_SRC.premium_singapore.uwm100 p
                            LEFT JOIN AW_SRC.premium_singapore.uwm120 bus_c ON	bus_c.endcnt = p.endcnt
																				AND bus_c.policy = p.policy
																				AND bus_c.rencnt = p.rencnt
                            LEFT JOIN AW_SRC.premium_singapore.uwm130 risk ON p.policy = risk.policy
																		  AND p.endcnt = risk.endcnt
																		  AND p.rencnt = risk.rencnt
																		  AND bus_c.riskgp = risk.riskgp
																		  AND bus_c.riskno = risk.riskno
                  WHERE     1 = 1
                            AND p.branch = 'SB'
							AND ISNULL(p.deleted_flag, 0) != 1
							AND ISNULL(bus_c.deleted_flag, 0) != 1
							AND ISNULL(risk.deleted_flag, 0) != 1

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
                        a.policy ,
                        a.rencnt ,
                        a.PolicyCodeType ,
                        rico = CASE WHEN PolicyCodeType = 'FNP' THEN NULL
                                    ELSE a.rico
                               END
                INTO    #ri_policies
                FROM    ( SELECT    ri.policy ,
                                    ri.rencnt ,
								  --ri.endcnt ,
								  --rp.rico ,
                                    CASE WHEN rp.csftq IN ( 'C', 'D', 'F', '' )
                                         THEN 'FNP'
                                         ELSE 'TTY'
                                    END AS PolicyCodeType ,
                                    rp.rico
                          FROM      AW_SRC.premium_singapore.uwm200 ri
                                    INNER JOIN AW_SRC.premium_singapore.uwm100 p ON p.policy = ri.policy
                                                              AND p.rencnt = ri.rencnt
                                                              AND p.endcnt = ri.endcnt
                                    INNER JOIN AW_SRC.premium_singapore.uwd200 rp ON rp.policy = ri.policy
                                                              AND rp.rencnt = ri.rencnt
                                                              AND rp.endcnt = ri.endcnt
                          WHERE     p.branch = 'SB'
                                    AND ( rp.ripr != 0
                                          OR ( rp.ric1 + rp.ric2 ) != 0
                                        )
                                    AND ISNULL(ri.deleted_flag, 0) != 1
                                    AND ISNULL(p.deleted_flag, 0) != 1
                                    AND ISNULL(rp.deleted_flag, 0) != 1
                        ) AS a
                WHERE   rico IS NOT NULL;

		/*Create dataset to list policies for still open/reopen claims which were raised prior to acquisition*/

			IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('TEMPDB.DBO.#CLMENTRY'))
            DROP TABLE #CLMENTRY;

            SELECT  DISTINCT
                    c.claim ,
                    c.policy ,
                    c.rencnt
			INTO	#CLMENTRY
            FROM    AW_SRC.premium_singapore.clm100 c
                    LEFT JOIN AW_SRC.premium_singapore.clm130 gp ON c.claim = gp.claim
                    LEFT JOIN AW_SRC.premium_singapore.clm131 gr ON c.claim = gr.claim
                    LEFT JOIN AW_SRC.premium_singapore.clm301 cp ON c.claim = cp.claim
            WHERE    
                    (
                    CAST(c.entdat AS DATE) >= '2015-04-01'
                    OR CAST(ISNULL(gp.trndat,gp.entdat) AS DATE) >= '2015-04-01'
                    OR CAST(ISNULL(gr.trndat,gr.entdat) AS DATE) >= '2015-04-01'
                    OR CAST(ISNULL(cp.trndat,cp.entdat) AS DATE) >= '2015-04-01'
                    )
		

        INSERT  INTO EDW_Staging.dbo.additional_coverage_fields
                ( POLICYCODE ,
                  SECTIONCODE ,
                  SECTIONDETAILCODE ,
                  COVERAGECODE ,
                  GIASUBCLASS ,
                  HAZARDLEVEL ,
                  MAKEMODEL ,
                  OCCUPATION ,
                  TYPEOFVESSEL ,
                  YEWLIANSPARKSCHM ,
                  ATTACHMENTS ,
                  BACKCABINSEATING ,
                  source_key
                )
                SELECT  DISTINCT
                        REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        REPLACE(SectionCode, ' ', '') AS SectionCode ,
                        REPLACE(SectionDetailCode, ' ', '') AS SectionDetailCode ,
                        REPLACE(CoverageCode, ' ', '') AS CoverageCode ,
                        GIASUBCLASS ,
                        HAZARDLEVEL ,
                        MAKEMODEL ,
                        OCCUPATION ,
                        TYPEOFVESSEL ,
                        YEWLIANSPARKSCHM ,
                        ATTACHMENTS ,
                        BACKCABINSEATING ,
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
                                    CASE WHEN VW.StatTypeCode = 006
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 006
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 006
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 006
                                         THEN VW3.StatValueShortDesc
                                    END AS GIASUBCLASS ,
                                    CASE WHEN VW.StatTypeCode = 007
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 007
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 007
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 007
                                         THEN VW3.StatValueShortDesc
                                    END AS HAZARDLEVEL ,
                                    CASE WHEN VW.StatTypeCode = 009
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 009
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 009
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 009
                                         THEN VW3.StatValueShortDesc
                                    END AS MAKEMODEL ,
                                    CASE WHEN VW.StatTypeCode = 011
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 011
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 011
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 011
                                         THEN VW3.StatValueShortDesc
                                    END AS OCCUPATION ,
                                    CASE WHEN VW.StatTypeCode = 017
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 017
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 017
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 017
                                         THEN VW3.StatValueShortDesc
                                    END AS TYPEOFVESSEL ,
                                    CASE WHEN VW.StatTypeCode = 029
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 029
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 029
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 029
                                         THEN VW3.StatValueShortDesc
                                    END AS YEWLIANSPARKSCHM ,
                                    CASE WHEN VW.StatTypeCode = 068
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 068
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 068
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 068
                                         THEN VW3.StatValueShortDesc
                                    END AS ATTACHMENTS ,
                                    CASE WHEN VW.StatTypeCode = 069
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 069
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 069
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 069
                                         THEN VW3.StatValueShortDesc
                                    END AS BACKCABINSEATING ,
                                    RANK() OVER ( PARTITION BY p.policy,
                                                  p.rencnt, ce.riskgp,
                                                  ce.riskno, ce.class,
                                                  risk.itemno ORDER BY ISNULL(risk.uom1_c,
                                                              'ZZZ') ASC ) AS RnkofCoveragetype_NULL
                          FROM      AW_SRC.premium_singapore.uwm100 p
                                    INNER JOIN #current_endorsement ce ON ce.policy = p.policy
                                                              AND ce.rencnt = p.rencnt
                                                              AND ce.endcnt = p.endcnt
                                    LEFT JOIN AW_SRC.premium_singapore.uwm120 bus_c ON bus_c.policy = p.policy
                                                              AND bus_c.rencnt = p.rencnt
                                                              AND bus_c.endcnt = ce.endcnt
                                                              AND bus_c.riskgp = ce.riskgp
                                                              AND bus_c.riskno = ce.riskno
                                    LEFT JOIN AW_SRC.premium_singapore.xmm016 cls ON cls.class = bus_c.class
                                    LEFT JOIN AW_SRC.premium_singapore.uwm130 risk ON p.policy = risk.policy
                                                              AND p.rencnt = risk.rencnt
															  AND ce.endcnt = risk.endcnt
                                                              AND ce.riskgp = risk.riskgp
															  AND ce.riskno = risk.riskno
									LEFT JOIN AW_SRC.premium_singapore.uwm100 dates ON dates.policy = ce.policy
                                                              AND dates.rencnt = ce.rencnt
                                                              AND dates.endcnt = ce.max_endcnt
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW ON SUBSTRING(risk.styp20,
                                                              1, 3) = VW.StatTypeCode
                                                              AND SUBSTRING(risk.sval20,
                                                              1, 4) = VW.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW1 ON SUBSTRING(risk.styp20,
                                                              5, 3) = VW1.StatTypeCode
                                                              AND SUBSTRING(risk.sval20,
                                                              5, 4) = VW1.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW2 ON SUBSTRING(risk.styp20,
                                                              9, 3) = VW2.StatTypeCode
                                                              AND SUBSTRING(risk.sval20,
                                                              9, 4) = VW2.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW3 ON SUBSTRING(risk.styp20,
                                                              13, 3) = VW3.StatTypeCode
                                                              AND SUBSTRING(risk.sval20,
                                                              13, 4) = VW3.StatValueCode
                          WHERE     1 = 1
									AND ISNULL(p.deleted_flag, 0) != 1
									AND ISNULL(bus_c.deleted_flag, 0) != 1
									AND ISNULL(risk.deleted_flag, 0) != 1
									AND ISNULL(dates.deleted_flag, 0) != 1
									AND --post acquisition--
									(ISNULL(p.comdat,p.trndat) >= '2015-04-01' OR 
									 p.trndat >= '2015-04-01' OR 
									 p.expdat >= '2015-04-01' OR 
									 EXISTS (SELECT policy FROM #CLMENTRY c WHERE c.policy=p.policy AND c.rencnt=p.rencnt)
									)
									AND (p.trndat >= DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat >= DATEADD(day,-@days_tostage, GETDATE()))
                        ) AS a
                WHERE   a.RnkofCoveragetype_NULL = 1
                UNION ALL				
				/* RI Coverage Code for Facultative Policy */
                SELECT  DISTINCT
                        REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        REPLACE(SectionCode, ' ', '') AS SectionCode ,
                        REPLACE(SectionDetailCode, ' ', '') AS SectionDetailCode ,
                        REPLACE(CoverageCode, ' ', '') AS CoverageCode ,
                        GIASUBCLASS ,
                        HAZARDLEVEL ,
                        MAKEMODEL ,
                        OCCUPATION ,
                        TYPEOFVESSEL ,
                        YEWLIANSPARKSCHM ,
                        ATTACHMENTS ,
                        BACKCABINSEATING ,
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
                                    CASE WHEN VW.StatTypeCode = 006
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 006
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 006
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 006
                                         THEN VW3.StatValueShortDesc
                                    END AS GIASUBCLASS ,
                                    CASE WHEN VW.StatTypeCode = 007
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 007
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 007
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 007
                                         THEN VW3.StatValueShortDesc
                                    END AS HAZARDLEVEL ,
                                    CASE WHEN VW.StatTypeCode = 009
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 009
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 009
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 009
                                         THEN VW3.StatValueShortDesc
                                    END AS MAKEMODEL ,
                                    CASE WHEN VW.StatTypeCode = 011
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 011
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 011
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 011
                                         THEN VW3.StatValueShortDesc
                                    END AS OCCUPATION ,
                                    CASE WHEN VW.StatTypeCode = 017
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 017
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 017
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 017
                                         THEN VW3.StatValueShortDesc
                                    END AS TYPEOFVESSEL ,
                                    CASE WHEN VW.StatTypeCode = 029
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 029
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 029
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 029
                                         THEN VW3.StatValueShortDesc
                                    END AS YEWLIANSPARKSCHM ,
                                    CASE WHEN VW.StatTypeCode = 068
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 068
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 068
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 068
                                         THEN VW3.StatValueShortDesc
                                    END AS ATTACHMENTS ,
                                    CASE WHEN VW.StatTypeCode = 069
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 069
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 069
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 069
                                         THEN VW3.StatValueShortDesc
                                    END AS BACKCABINSEATING ,
                                    RANK() OVER ( PARTITION BY p.policy,
                                                  p.rencnt, ce.riskgp,
                                                  ce.riskno, ce.class,
                                                  risk.itemno ORDER BY ISNULL(risk.uom1_c,
                                                              'ZZZ') ASC ) AS RnkofCoveragetype_NULL
                          FROM      #ri_policies ri
                                    INNER JOIN AW_SRC.premium_singapore.uwm100 p ON p.policy = ri.policy
                                                              AND p.rencnt = ri.rencnt
                                    INNER JOIN #current_endorsement ce ON ce.policy = p.policy
                                                              AND ce.rencnt = p.rencnt
                                                              AND ce.endcnt = p.endcnt
                                    LEFT JOIN AW_SRC.premium_singapore.uwm120 bus_c ON bus_c.policy = p.policy
                                                              AND bus_c.rencnt = p.rencnt
                                                              AND bus_c.endcnt = ce.endcnt
                                                              AND bus_c.riskgp = ce.riskgp
                                                              AND bus_c.riskno = ce.riskno
                                    LEFT JOIN AW_SRC.premium_singapore.xmm016 cls ON cls.class = bus_c.class
                                    LEFT JOIN AW_SRC.premium_singapore.xmm031 pc ON pc.poltyp = p.poltyp
                                    LEFT JOIN AW_SRC.premium_singapore.uwm130 risk ON p.policy = risk.policy
															  AND p.rencnt = risk.rencnt
															  AND ce.endcnt = risk.endcnt
                                                              AND ce.riskgp = risk.riskgp
															  AND ce.riskno = risk.riskno
									LEFT JOIN AW_SRC.premium_singapore.uwm100 dates ON dates.policy = ce.policy
                                                              AND dates.rencnt = ce.rencnt
                                                              AND dates.endcnt = ce.max_endcnt
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW ON SUBSTRING(risk.styp20,
                                                              1, 3) = VW.StatTypeCode
                                                              AND SUBSTRING(risk.sval20,
                                                              1, 4) = VW.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW1 ON SUBSTRING(risk.styp20,
                                                              5, 3) = VW1.StatTypeCode
                                                              AND SUBSTRING(risk.sval20,
                                                              5, 4) = VW1.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW2 ON SUBSTRING(risk.styp20,
                                                              9, 3) = VW2.StatTypeCode
                                                              AND SUBSTRING(risk.sval20,
                                                              9, 4) = VW2.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW3 ON SUBSTRING(risk.styp20,
                                                              13, 3) = VW3.StatTypeCode
                                                              AND SUBSTRING(risk.sval20,
                                                              13, 4) = VW3.StatValueCode
                          WHERE     1 = 1
									AND ri.PolicyCodeType = 'FNP'
									AND ISNULL(p.deleted_flag, 0) != 1
									AND ISNULL(bus_c.deleted_flag, 0) != 1
									AND ISNULL(risk.deleted_flag, 0) != 1
									AND ISNULL(dates.deleted_flag, 0) != 1
									AND --post acquisition--
									(ISNULL(p.comdat,p.trndat) >= '2015-04-01' OR 
									 p.trndat >= '2015-04-01' OR 
									 p.expdat >= '2015-04-01' OR 
									 EXISTS (SELECT policy FROM #CLMENTRY c WHERE c.policy=p.policy AND c.rencnt=p.rencnt)
									 )
									 AND (p.trndat >= DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat >= DATEADD(day,-@days_tostage, GETDATE()))
                        ) AS a
                WHERE   a.RnkofCoveragetype_NULL = 1
                UNION ALL

				/* RI Coverage Code for Treaty Policy */
                SELECT  DISTINCT
                        REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        REPLACE(SectionCode, ' ', '') AS SectionCode ,
                        REPLACE(SectionDetailCode, ' ', '') AS SectionDetailCode ,
                        REPLACE(CoverageCode, ' ', '') AS CoverageCode ,
                        GIASUBCLASS ,
                        HAZARDLEVEL ,
                        MAKEMODEL ,
                        OCCUPATION ,
                        TYPEOFVESSEL ,
                        YEWLIANSPARKSCHM ,
                        ATTACHMENTS ,
                        BACKCABINSEATING ,
                        @source_key
                FROM    ( SELECT    'PSG' + UPPER(CAST(ri.rico AS VARCHAR(20))) AS PolicyCode ,
                                    'PSG' + UPPER(CAST(ri.rico AS VARCHAR(20))) + '01' AS SectionCode ,
									'PSG' + UPPER(CAST(ri.rico AS VARCHAR(20))) + '01001' AS SectionDetailCode ,
									'PSG' + UPPER(CAST(ri.rico AS VARCHAR(20))) + '01001001' AS CoverageCode ,
                                    NULL AS GIASUBCLASS ,
                                    NULL AS HAZARDLEVEL ,
                                    NULL AS MAKEMODEL ,
                                    NULL AS OCCUPATION ,
                                    NULL AS TYPEOFVESSEL ,
                                    NULL AS YEWLIANSPARKSCHM ,
                                    NULL AS ATTACHMENTS ,
                                    NULL AS BACKCABINSEATING ,
                                    RANK() OVER ( PARTITION BY p.policy, p.rencnt ORDER BY p.policy ) AS RnkofCoveragetype_NULL
                          FROM      #ri_policies ri
                                    INNER JOIN AW_SRC.premium_singapore.uwm100 p ON p.policy = ri.policy
																					AND p.rencnt = ri.rencnt
									INNER JOIN AW_SRC.premium_singapore.xmm025 tty ON ri.rico = tty.treaty
                                    --LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW ON SUBSTRING(risk.styp20,
                                    --                          1, 3) = VW.StatTypeCode
                                    --                          AND SUBSTRING(risk.sval20,
                                    --                          1, 4) = VW.StatValueCode
                                    --LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW1 ON SUBSTRING(risk.styp20,
                                    --                          5, 3) = VW1.StatTypeCode
                                    --                          AND SUBSTRING(risk.sval20,
                                    --                          5, 4) = VW1.StatValueCode
                                    --LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW2 ON SUBSTRING(risk.styp20,
                                    --                          9, 3) = VW2.StatTypeCode
                                    --                          AND SUBSTRING(risk.sval20,
                                    --                          9, 4) = VW2.StatValueCode
                                    --LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW3 ON SUBSTRING(risk.styp20,
                                    --                          13, 3) = VW3.StatTypeCode
                                    --                          AND SUBSTRING(risk.sval20,
                                    --                          13, 4) = VW3.StatValueCode
                          WHERE     1 = 1
                                    AND ri.PolicyCodeType = 'TTY'
									AND ISNULL(p.deleted_flag, 0) != 1
									AND --post acquisition--
									(ISNULL(p.comdat,p.trndat) >= '2015-04-01' OR 
									 p.trndat >= '2015-04-01' OR 
									 p.expdat >= '2015-04-01' OR 
									 EXISTS (SELECT policy FROM #CLMENTRY c WHERE c.policy=p.policy AND c.rencnt=p.rencnt)
									 )
									 AND (p.trndat >= DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat >= DATEADD(day,-@days_tostage, GETDATE()))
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
