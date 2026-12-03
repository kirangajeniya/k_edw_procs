-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_STG_CBE_COVERAGE_premium_HK


CREATE PROCEDURE [dbo].[usp_load_STG_CBE_COVERAGE_premium_HK]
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
                                RANK() OVER ( PARTITION BY p.policy,
                                              bus_c.rencnt, bus_c.class,
                                              bus_c.riskgp, bus_c.riskno ORDER BY bus_c.endcnt DESC ) AS is_current
                      FROM      AW_SRC.premium_hongkong.uwm100 p
                                LEFT JOIN AW_SRC.premium_hongkong.uwm120 bus_c ON bus_c.endcnt = p.endcnt
                                                              AND bus_c.policy = p.policy
                                                              AND bus_c.rencnt = p.rencnt
                                LEFT JOIN AW_SRC.premium_hongkong.uwm130 risk ON p.policy = risk.policy
                                                              AND p.endcnt = risk.endcnt
                                                              AND p.rencnt = risk.rencnt
                                                              AND bus_c.riskgp = risk.riskgp
                                                              AND bus_c.riskno = risk.riskno
                      WHERE     p.policy NOT IN (SELECT policy FROM AW_SRC.premium_hongkong.excluded_policies) 
								AND ISNULL(p.deleted_flag, 0) != 1 
								AND ISNULL(bus_c.deleted_flag, 0) != 1 
								AND ISNULL(risk.deleted_flag, 0) != 1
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
					AND ( rp.ripr != 0 OR ( rp.ric1 + rp.ric2 ) != 0 )
					AND ISNULL(ri.deleted_flag, 0) != 1
					AND ISNULL(p.deleted_flag, 0) != 1
					AND ISNULL(rp.deleted_flag, 0) != 1
					AND p.policy NOT IN (SELECT policy FROM AW_SRC.premium_hongkong.excluded_policies) 
	
			/*--Set Source key--*/
			DECLARE @source_key TINYINT
			SELECT @source_key = source_key FROM insight.dbo.sources WHERE source_name = 'PREMIUM HONG KONG'
        
			DELETE EDW_Staging.dbo.STG_CBE_Coverage_premium WHERE source_key = @source_key;

			/*--Delta load - Number of days to stage--*/
			DECLARE @days_tostage INT;
			SELECT  @days_tostage = control_value_int
			FROM    EDW_PREPROD.edw2.build_control
			WHERE   control_name = 'premium_days_to_stage';
		
        INSERT  INTO EDW_Staging..STG_CBE_Coverage_premium
                ( PolicyCode ,
                  SectionCode ,
                  SectionDetailCode ,
                  CoverageCode ,
                  CoverageEndorsementNumber ,
                  CoverageName ,
                  CoverageType ,
                  CoverageCategory ,
                  CoverageEndorsementStartDate ,
                  CoverageEndorsementEndDate ,
                  Kalido_TransactionDateTime ,
                  CoverageOrigCurrency ,
                  Deductible1Currency ,
                  Deductible2Currency ,
                  Premium ,
                  PremiumUSD ,
                  ExchangeRate ,
                  LimitAmount ,
                  LimitAmountUSD ,
                  COV_ProductCode ,
                  class,
				  source_key
                )
                SELECT  DISTINCT	
						REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        REPLACE(SectionCode, ' ', '') AS SectionCode ,
                        REPLACE(SectionDetailCode, ' ', '') AS SectionDetailCode ,
                        REPLACE(CoverageCode, ' ', '') AS CoverageCode ,
                        CoverageEndorsementNumber ,
                        CoverageName ,
                        CoverageCategory ,
                        CoverageType ,
                        CoverageEndorsementStartDate ,
                        CoverageEndorsementEndDate ,
                        Kalido_TransactionDateTime ,
                        CoverageOrigCurrency ,
                        Deductible1Currency ,
                        Deductible2Currency ,
                        Premium ,
                        PremiumUSD ,
                        ExchangeRate ,
                        LimitAmount ,
                        LimitAmountUSD ,
                        COV_ProductCode ,
                        class,
						@source_key
                FROM    ( SELECT    p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) 
									AS PolicyCode ,
                                    p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + + ISNULL(CAST(ce.class AS VARCHAR(5)),0) 
									AS SectionCode ,
                                    p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(ce.class AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(ce.riskgp AS VARCHAR(5)),0) + '_'
									+ ISNULL(CAST(ce.riskno AS VARCHAR(5)),0)
									AS SectionDetailCode ,
                                    p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(ce.class AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(ce.riskgp AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(ce.riskno AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(risk.itemno AS VARCHAR(5)),0) 
									AS CoverageCode ,
                                    ce.max_endcnt AS CoverageEndorsementNumber ,
                                    p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(ce.class AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(ce.riskgp AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(ce.riskno AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(risk.itemno AS VARCHAR(5)),0) + '_'
                                    + ISNULL(ctm.SectionDetailCoverageType,'Uncoded')
									AS CoverageName ,
									ctm.SectionDetailCoverageType AS CoverageCategory ,
                                    CASE WHEN ISNULL(risk.uom1_c,'') = ''
                                         THEN 'Occurrence_Limit'
                                         ELSE ctm.EDWCoverageDescription
                                    END AS CoverageType ,
                                    CASE WHEN dates.endcnt = 0
                                         THEN CONVERT(DATE, dates.trndat, 101)
                                         ELSE CONVERT(DATE, ISNULL(dates.enddat,
                                                              dates.trndat), 101)
                                    END AS CoverageEndorsementStartDate ,
                                    CASE WHEN ISNULL(dates.terdat, dates.expdat) IS NULL
                                         THEN '12/31/9999'
                                         ELSE CONVERT(DATE, ISNULL(dates.terdat,
                                                              dates.expdat), 101)
                                    END AS CoverageEndorsementEndDate ,
                                    dates.trndat AS Kalido_TransactionDateTime ,
                                    cur.CurrencyCode AS CoverageOrigCurrency ,
                                    cur.CurrencyCode AS Deductible1Currency ,
                                    cur.CurrencyCode AS Deductible2Currency ,
                                    CAST(ce.premium AS MONEY) AS Premium ,
                                    CAST(ce.premium
                                    * ( CASE WHEN cur.CurrencyCode = 'USD'
                                             THEN 1.00
                                             ELSE ce.siexch * ex.ExchangeRate
                                        END ) AS MONEY) AS PremiumUSD ,
                                    CASE WHEN cur.CurrencyCode = 'USD'
                                         THEN 1.00
                                         ELSE ce.siexch * ex.ExchangeRate
                                    END AS ExchangeRate ,
                                    CAST(SUM(ISNULL(risk.uom1_v, 0))OVER (PARTITION BY bus_c.policy,
																					   bus_c.rencnt,
																					   bus_c.class,
																					   bus_c.riskgp,
																					   bus_c.sicurr,
																					   bus_c.riskno,
																					   risk.itemno) AS MONEY)AS LimitAmount ,
                                    CAST(SUM(ISNULL(risk.uom1_v, 0)
                                    * ( CASE WHEN cur.CurrencyCode = 'USD'
                                             THEN 1.00
                                             ELSE ce.siexch
                                                  * ex.ExchangeRate
                                        END ))						OVER (PARTITION BY bus_c.policy,
																					   bus_c.rencnt,
																					   bus_c.class,
																					   bus_c.riskgp,
																					   bus_c.sicurr,
																					   bus_c.riskno,
																					   risk.itemno) AS MONEY)AS LimitAmountUSD ,
                                    lob.ProductGroupCode AS COV_ProductCode ,
                                    REPLACE(uom.uom_ds, '.', '') AS premium_desc ,
                                    ctm.PremiumCoverageType ,
                                    ctm.PremiumCoverageTypeDescription ,
                                    ce.class ,
									RANK() OVER (PARTITION BY p.policy, p.rencnt, ce.riskgp, ce.riskno, ce.class, risk.itemno ORDER BY ISNULL(risk.uom1_c,'ZZZ') ASC) AS RnkofCoveragetype_NULL
                          FROM      AW_SRC.premium_hongkong.uwm100 p
                                    INNER JOIN #current_endorsement ce ON	ce.policy = p.policy
																			AND ce.rencnt = p.rencnt
																			AND ce.endcnt = p.endcnt
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm120 bus_c ON	bus_c.policy = p.policy
																						AND bus_c.rencnt = p.rencnt
																						AND bus_c.endcnt = ce.endcnt
																						AND bus_c.riskgp = ce.riskgp
																						AND bus_c.riskno = ce.riskno
                                    LEFT JOIN AW_SRC.premium_hongkong.xmm016 cls ON cls.class = bus_c.class
                                    LEFT JOIN AW_SRC.premium_hongkong.xmm031 pc ON pc.poltyp = p.poltyp
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm130 risk ON p.policy = risk.policy
																					  AND p.rencnt = risk.rencnt
																					  --AND ce.endcnt = risk.endcnt
																					  AND ce.riskgp = risk.riskgp
																					  AND ce.riskno = risk.riskno

                                    LEFT JOIN DM_DataStandard.premium.CoverageTypeMap ctm	ON risk.uom1_c = ctm.PremiumCoverageType
                                    LEFT JOIN AW_SRC.premium_hongkong.xmm017 uom			ON uom.uom_c = risk.uom1_c
                                    LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob	ON lob.SectionCode = bus_c.class AND lob.source_key = @source_key
                                    LEFT JOIN DM_DataStandard.premium.CurrencyMap cur		ON ce.sicurr = cur.PremiumCurrencyCode
																							AND cur.Active = 1
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm100 dates ON dates.policy = ce.policy
                                                              AND dates.rencnt = ce.rencnt
                                                              AND dates.endcnt = ce.max_endcnt
									LEFT JOIN ETL.dbo.day d ON dates.trndat = d.sql_date
                                    LEFT JOIN ( SELECT  *
                                                FROM    EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
                                                WHERE   CurrencyCode = 'HKD'
                                              ) ex ON d.accounting_period_code = ex.JoinMonth COLLATE DATABASE_DEFAULT
                          WHERE     p.policy not in (Select policy from AW_SRC.premium_hongkong.excluded_policies)
									AND ISNULL(p.deleted_flag, 0) != 1
									AND ISNULL(bus_c.deleted_flag, 0) != 1
									AND ISNULL(risk.deleted_flag, 0) != 1
									AND ISNULL(dates.deleted_flag, 0) != 1
									AND --post acquisition--
									(dbo.IsNullOrBlank(p.comdat,p.trndat) >= '2015-04-01' OR 
									 p.trndat >= '2015-04-01' OR 
									 p.expdat >= '2015-04-01' OR 
									 EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.clm100 c 
									 WHERE c.entdat >= '2015-04-01' AND p.policy = c.policy AND c.rencnt = p.rencnt))
									 AND (p.trndat >= DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat >= DATEADD(day,-@days_tostage, GETDATE()))
                        ) AS a
						WHERE
						a.RnkofCoveragetype_NULL = 1
						
						UNION ALL

						/*Facultative RI Policy Code*/

						SELECT  DISTINCT	
						REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        REPLACE(SectionCode, ' ', '') AS SectionCode ,
                        REPLACE(SectionDetailCode, ' ', '') AS SectionDetailCode ,
                        REPLACE(CoverageCode, ' ', '') AS CoverageCode ,
                        CoverageEndorsementNumber ,
                        CoverageName ,
                        CoverageCategory ,
                        CoverageType ,
                        CoverageEndorsementStartDate ,
                        CoverageEndorsementEndDate ,
                        Kalido_TransactionDateTime ,
                        CoverageOrigCurrency ,
                        Deductible1Currency ,
                        Deductible2Currency ,
                        Premium ,
                        PremiumUSD ,
                        ExchangeRate ,
                        LimitAmount ,
                        LimitAmountUSD ,
                        COV_ProductCode ,
                        class,
						@source_key
                FROM    ( SELECT    'RI_' + p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) 
									AS PolicyCode ,
                                    'RI_' + p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + + ISNULL(CAST(ce.class AS VARCHAR(5)),0) 
									AS SectionCode ,
                                    'RI_' + p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(ce.class AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(ce.riskgp AS VARCHAR(5)),0) + '_'
									+ ISNULL(CAST(ce.riskno AS VARCHAR(5)),0)
									AS SectionDetailCode ,
                                    'RI_' + p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(ce.class AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(ce.riskgp AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(ce.riskno AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(risk.itemno AS VARCHAR(5)),0) 
									AS CoverageCode ,
                                    ce.max_endcnt AS CoverageEndorsementNumber ,
                                    'RI_' + p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(ce.class AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(ce.riskgp AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(ce.riskno AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(risk.itemno AS VARCHAR(5)),0) + '_'
                                    + ISNULL(ctm.SectionDetailCoverageType,'Uncoded')
									AS CoverageName ,
									ctm.SectionDetailCoverageType AS CoverageCategory ,
                                    CASE WHEN ISNULL(risk.uom1_c,'') = ''
                                         THEN 'Occurrence_Limit'
                                         ELSE ctm.EDWCoverageDescription
                                    END AS CoverageType ,
                                    CASE WHEN dates.endcnt = 0
                                         THEN CONVERT(DATE, dates.trndat, 101)
                                         ELSE CONVERT(DATE, ISNULL(dates.enddat,
                                                              dates.trndat), 101)
                                    END AS CoverageEndorsementStartDate ,
                                    CASE WHEN ISNULL(dates.terdat, dates.expdat) IS NULL
                                         THEN '12/31/9999'
                                         ELSE CONVERT(DATE, ISNULL(dates.terdat,
                                                              dates.expdat), 101)
                                    END AS CoverageEndorsementEndDate ,
                                    dates.trndat AS Kalido_TransactionDateTime ,
                                    cur.CurrencyCode AS CoverageOrigCurrency ,
                                    cur.CurrencyCode AS Deductible1Currency ,
                                    cur.CurrencyCode AS Deductible2Currency ,
                                    0 AS Premium ,
                                    0 AS PremiumUSD ,
                                    CASE WHEN cur.CurrencyCode = 'USD'
                                         THEN 1.00
                                         ELSE ce.siexch * ex.ExchangeRate
                                    END AS ExchangeRate ,
                                    0 AS LimitAmount ,
                                    0 AS LimitAmountUSD ,
                                    lob.ProductGroupCode AS COV_ProductCode ,
                                    REPLACE(uom.uom_ds, '.', '') AS premium_desc ,
                                    ctm.PremiumCoverageType ,
                                    ctm.PremiumCoverageTypeDescription ,
                                    ce.class ,
									RANK() OVER (PARTITION BY p.policy, p.rencnt, ce.riskgp, ce.riskno, ce.class, risk.itemno ORDER BY ISNULL(risk.uom1_c,'ZZZ') ASC) AS RnkofCoveragetype_NULL
                          FROM      AW_SRC.premium_hongkong.uwm100 p
									INNER JOIN #ri_policies ri ON ri.policy = p.policy
																  AND ri.rencnt = p.rencnt
                                    INNER JOIN #current_endorsement ce ON	ce.policy = p.policy
																			AND ce.rencnt = p.rencnt
																			AND ce.endcnt = p.endcnt
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm120 bus_c ON	bus_c.policy = p.policy
																						AND bus_c.rencnt = p.rencnt
																						AND bus_c.endcnt = ce.endcnt
																						AND bus_c.riskgp = ce.riskgp
																						AND bus_c.riskno = ce.riskno
                                    LEFT JOIN AW_SRC.premium_hongkong.xmm016 cls ON cls.class = bus_c.class
                                    LEFT JOIN AW_SRC.premium_hongkong.xmm031 pc ON pc.poltyp = p.poltyp
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm130 risk ON p.policy = risk.policy
																					  AND p.rencnt = risk.rencnt
																					  --AND ce.endcnt = risk.endcnt
																					  AND ce.riskgp = risk.riskgp
																					  AND ce.riskno = risk.riskno

                                    LEFT JOIN DM_DataStandard.premium.CoverageTypeMap ctm	ON risk.uom1_c = ctm.PremiumCoverageType
                                    LEFT JOIN AW_SRC.premium_hongkong.xmm017 uom			ON uom.uom_c = risk.uom1_c
                                    LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob	ON lob.SectionCode = bus_c.class AND lob.source_key = @source_key
                                    LEFT JOIN DM_DataStandard.premium.CurrencyMap cur		ON ce.sicurr = cur.PremiumCurrencyCode
																							AND cur.Active = 1
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm100 dates ON dates.policy = ce.policy
                                                              AND dates.rencnt = ce.rencnt
                                                              AND dates.endcnt = ce.max_endcnt
									LEFT JOIN ETL.dbo.day d ON dates.trndat = d.sql_date
                                    LEFT JOIN ( SELECT  *
                                                FROM    EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
                                                WHERE   CurrencyCode = 'HKD'
                                              ) ex ON d.accounting_period_code = ex.JoinMonth COLLATE DATABASE_DEFAULT
                          WHERE     
									ri.PolicyCodeType = 'FNP'
									AND p.policy not in (Select policy from AW_SRC.premium_hongkong.excluded_policies)
									AND ISNULL(p.deleted_flag, 0) != 1
									AND ISNULL(bus_c.deleted_flag, 0) != 1
									AND ISNULL(risk.deleted_flag, 0) != 1
									AND ISNULL(dates.deleted_flag, 0) != 1
									AND --post acquisition--
									(dbo.IsNullOrBlank(p.comdat,p.trndat) >= '2015-04-01' OR 
									 p.trndat >= '2015-04-01' OR 
									 p.expdat >= '2015-04-01' OR 
									 EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.clm100 c 
									 WHERE c.entdat >= '2015-04-01' AND p.policy = c.policy AND c.rencnt = p.rencnt))
									 AND (p.trndat >= DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat >= DATEADD(day,-@days_tostage, GETDATE()))
                        ) AS a
						WHERE
						a.RnkofCoveragetype_NULL = 1

						UNION ALL

						/*Treaty RI Policy Code*/

						SELECT  DISTINCT	
						REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        REPLACE(SectionCode, ' ', '') AS SectionCode ,
                        REPLACE(SectionDetailCode, ' ', '') AS SectionDetailCode ,
                        REPLACE(CoverageCode, ' ', '') AS CoverageCode ,
                        CoverageEndorsementNumber ,
                        CoverageName ,
                        CoverageCategory ,
                        CoverageType ,
                        CoverageEndorsementStartDate ,
                        CoverageEndorsementEndDate ,
                        Kalido_TransactionDateTime ,
                        CoverageOrigCurrency ,
                        Deductible1Currency ,
                        Deductible2Currency ,
                        Premium ,
                        PremiumUSD ,
                        ExchangeRate ,
                        LimitAmount ,
                        LimitAmountUSD ,
                        COV_ProductCode ,
                        class,
						@source_key
                FROM    ( SELECT    'RI_TTY_' + p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) 
									AS PolicyCode ,
                                    'RI_TTY_' + p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + + ISNULL(CAST(ce.class AS VARCHAR(5)),0) 
									AS SectionCode ,
                                    'RI_TTY_' + p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(ce.class AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(ce.riskgp AS VARCHAR(5)),0) + '_'
									+ ISNULL(CAST(ce.riskno AS VARCHAR(5)),0)
									AS SectionDetailCode ,
                                    'RI_TTY_' + p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(ce.class AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(ce.riskgp AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(ce.riskno AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(risk.itemno AS VARCHAR(5)),0) 
									AS CoverageCode ,
                                    ce.max_endcnt AS CoverageEndorsementNumber ,
                                    'RI_TTY_' + p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(ce.class AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(ce.riskgp AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(ce.riskno AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(risk.itemno AS VARCHAR(5)),0) + '_'
                                    + ISNULL(ctm.SectionDetailCoverageType,'Uncoded')
									AS CoverageName ,
									ctm.SectionDetailCoverageType AS CoverageCategory ,
                                    CASE WHEN ISNULL(risk.uom1_c,'') = ''
                                         THEN 'Occurrence_Limit'
                                         ELSE ctm.EDWCoverageDescription
                                    END AS CoverageType ,
                                    CASE WHEN dates.endcnt = 0
                                         THEN CONVERT(DATE, dates.trndat, 101)
                                         ELSE CONVERT(DATE, ISNULL(dates.enddat,
                                                              dates.trndat), 101)
                                    END AS CoverageEndorsementStartDate ,
                                    CASE WHEN ISNULL(dates.terdat, dates.expdat) IS NULL
                                         THEN '12/31/9999'
                                         ELSE CONVERT(DATE, ISNULL(dates.terdat,
                                                              dates.expdat), 101)
                                    END AS CoverageEndorsementEndDate ,
                                    dates.trndat AS Kalido_TransactionDateTime ,
                                    cur.CurrencyCode AS CoverageOrigCurrency ,
                                    cur.CurrencyCode AS Deductible1Currency ,
                                    cur.CurrencyCode AS Deductible2Currency ,
                                    0 AS Premium ,
                                    0 AS PremiumUSD ,
                                    CASE WHEN cur.CurrencyCode = 'USD'
                                         THEN 1.00
                                         ELSE ce.siexch * ex.ExchangeRate
                                    END AS ExchangeRate ,
                                    0 AS LimitAmount ,
                                    0 AS LimitAmountUSD ,
                                    lob.ProductGroupCode AS COV_ProductCode ,
                                    REPLACE(uom.uom_ds, '.', '') AS premium_desc ,
                                    ctm.PremiumCoverageType ,
                                    ctm.PremiumCoverageTypeDescription ,
                                    ce.class ,
									RANK() OVER (PARTITION BY p.policy, p.rencnt, ce.riskgp, ce.riskno, ce.class, risk.itemno ORDER BY ISNULL(risk.uom1_c,'ZZZ') ASC) AS RnkofCoveragetype_NULL
                          FROM      AW_SRC.premium_hongkong.uwm100 p
									INNER JOIN #ri_policies ri ON ri.policy = p.policy
																  AND ri.rencnt = p.rencnt
                                    INNER JOIN #current_endorsement ce ON	ce.policy = p.policy
																			AND ce.rencnt = p.rencnt
																			AND ce.endcnt = p.endcnt
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm120 bus_c ON	bus_c.policy = p.policy
																						AND bus_c.rencnt = p.rencnt
																						AND bus_c.endcnt = ce.endcnt
																						AND bus_c.riskgp = ce.riskgp
																						AND bus_c.riskno = ce.riskno
                                    LEFT JOIN AW_SRC.premium_hongkong.xmm016 cls ON cls.class = bus_c.class
                                    LEFT JOIN AW_SRC.premium_hongkong.xmm031 pc ON pc.poltyp = p.poltyp
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm130 risk ON p.policy = risk.policy
																					  AND p.rencnt = risk.rencnt
																					  --AND ce.endcnt = risk.endcnt
																					  AND ce.riskgp = risk.riskgp
																					  AND ce.riskno = risk.riskno

                                    LEFT JOIN DM_DataStandard.premium.CoverageTypeMap ctm	ON risk.uom1_c = ctm.PremiumCoverageType
                                    LEFT JOIN AW_SRC.premium_hongkong.xmm017 uom			ON uom.uom_c = risk.uom1_c
                                    LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob	ON lob.SectionCode = bus_c.class AND lob.source_key = @source_key
                                    LEFT JOIN DM_DataStandard.premium.CurrencyMap cur		ON ce.sicurr = cur.PremiumCurrencyCode
																							AND cur.Active = 1
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm100 dates ON dates.policy = ce.policy
                                                              AND dates.rencnt = ce.rencnt
                                                              AND dates.endcnt = ce.max_endcnt
									LEFT JOIN ETL.dbo.day d ON dates.trndat = d.sql_date
                                    LEFT JOIN ( SELECT  *
                                                FROM    EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
                                                WHERE   CurrencyCode = 'HKD'
                                              ) ex ON d.accounting_period_code = ex.JoinMonth COLLATE DATABASE_DEFAULT
                          WHERE     
									ri.PolicyCodeType = 'TTY'
									AND p.policy not in (Select policy from AW_SRC.premium_hongkong.excluded_policies)
									AND ISNULL(p.deleted_flag, 0) != 1
									AND ISNULL(bus_c.deleted_flag, 0) != 1
									AND ISNULL(risk.deleted_flag, 0) != 1
									AND ISNULL(dates.deleted_flag, 0) != 1
									AND --post acquisition--
									(dbo.IsNullOrBlank(p.comdat,p.trndat) >= '2015-04-01' OR 
									 p.trndat >= '2015-04-01' OR 
									 p.expdat >= '2015-04-01' OR 
									 EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.clm100 c 
									 WHERE c.entdat >= '2015-04-01' AND p.policy = c.policy AND c.rencnt = p.rencnt))
									 AND (p.trndat >= DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat >= DATEADD(day,-@days_tostage, GETDATE()))
                        ) AS a
						WHERE
						a.RnkofCoveragetype_NULL = 1

		/*Gather info for etl_controller*/
	    SET @vn_rows_processed = ROWCOUNT_BIG();
		
		/* Update Premium & LimitAmounts for Treaty Policy*/
    UPDATE  cov
    SET     cov.LimitAmount = tty.LimitAmount ,
            cov.LimitAmountUSD = cov.ExchangeRate * tty.LimitAmount ,
            cov.Premium = tty.Premium ,
            cov.PremiumUSD = cov.ExchangeRate * tty.Premium
    FROM    EDW_Staging.dbo.STG_CBE_Coverage_premium cov
            INNER JOIN ( SELECT 'RI_TTY_' + t.policy + '_'
                                + CAST(t.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                CAST(t.LimitAmount AS MONEY) AS LimitAmount ,
                                CAST(t.Premium AS MONEY) AS Premium
                         FROM   ( SELECT    p.policy ,
                                            p.rencnt ,
                                            SUM(p.risi) OVER ( PARTITION BY p.policy,
                                                              p.rencnt,
                                                              p.endcnt ) AS LimitAmount ,
                                            SUM(p.ripr) OVER ( PARTITION BY p.policy,
                                                              p.rencnt ) AS Premium ,
                                            RANK() OVER ( PARTITION BY p.policy,
                                                          p.rencnt ORDER BY p.endcnt DESC ) AS is_current
                                  FROM      AW_SRC.premium_hongkong.uwd200 p
                                            INNER JOIN #ri_policies ri ON ri.policy = p.policy
                                                              AND ri.rencnt = p.rencnt
                                  WHERE     ri.PolicyCodeType = 'TTY'
                                            AND p.csftq IN ( 'T', 'W' )
											AND ISNULL(p.deleted_flag, 0) != 1

                                ) AS t
                         WHERE  t.is_current = 1
                       ) tty ON tty.PolicyCode = cov.PolicyCode
    WHERE   cov.source_key = @source_key

		/* Update Premium & LimitAmounts for Facultative Policy*/
    UPDATE  cov
    SET     cov.LimitAmount = tty.LimitAmount ,
            cov.LimitAmountUSD = cov.ExchangeRate * tty.LimitAmount ,
            cov.Premium = tty.Premium ,
            cov.PremiumUSD = cov.ExchangeRate * tty.Premium
    FROM    EDW_Staging.dbo.STG_CBE_Coverage_premium cov
            INNER JOIN ( SELECT 'RI_' + t.policy + '_'
                                + CAST(t.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                CAST(t.LimitAmount AS MONEY) AS LimitAmount ,
                                CAST(t.Premium AS MONEY) AS Premium
                         FROM   ( SELECT    p.policy ,
                                            p.rencnt ,
                                            SUM(p.risi) OVER ( PARTITION BY p.policy,
                                                              p.rencnt,
                                                              p.endcnt ) AS LimitAmount ,
                                            SUM(p.ripr) OVER ( PARTITION BY p.policy,
                                                              p.rencnt ) AS Premium ,
                                            RANK() OVER ( PARTITION BY p.policy,
                                                          p.rencnt ORDER BY p.endcnt DESC ) AS is_current
                                  FROM      AW_SRC.premium_hongkong.uwd200 p
                                            INNER JOIN #ri_policies ri ON ri.policy = p.policy
                                                              AND ri.rencnt = p.rencnt
                                  WHERE     ri.PolicyCodeType = 'FNP'
                                            AND p.csftq IN ( 'C', 'D', 'F', '' )
											AND ISNULL(p.deleted_flag, 0) != 1
                                ) AS t
                         WHERE  t.is_current = 1
                       ) tty ON tty.PolicyCode = cov.PolicyCode
    WHERE   cov.source_key = @source_key
	
		/* End of Code */
		
		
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

	EXEC EDW_Staging..usp_load_STG_CBE_SECTIONDETAIL_premium_HK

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
