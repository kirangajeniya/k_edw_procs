-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_accumulation_locations


--EXEC dbo.usp_load_accumulation_locations

CREATE PROCEDURE dbo.usp_load_accumulation_locations
AS /*****************************************************************************
	**		Name:	dbo.usp_load_accumulation_locations
	**		Desc:	Loads dbo.accumulation_locations.
	**
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
	**		03/07/2016	Robert Mc Gonigle  Initial version.
	**                                   AccuRev 1936. INC0264732, CCB #6302.
  **    04/27/2016  Robert Mc Gonigle  Updated to use premium_hongkong_acc schema
  **                                   for HK data.
  **                                   AccuRev 2163. INC0280391, CCB #6760.
  **    06/24/2016  Robert Mc Gonigle  Remove JOIN to uwm503 for HK data as this was
  **                                   causing data loss. The join to uwm503 is
  **                                   not used in the original source report.
  **                                   AccuRev 2463. INC0293853, CCB #7115.
  **    07/05/2016  Robert Mc Gonigle  Updated to use _acc views in premium_hongkong schema
  **                                   rather than premium_hongkong_acc tables as these are
  **                                   unreliable.
  **                                   AccuRev 2512. INC0296568, CCB #7146.
  **	  09/23/2016  Robert Mc Gonigle  Changes to improve performance.
	**                                   AccuRev #2794. INC0313021, CCB #7526.
  **    10/03/2016  Robert Mc Gonigle  Include SG policies with a poltyp of 'PEC'.
  **                                   AccuRev 2853. INC0314796, CCB #7561.
  **    12/12/2016  Robert Mc Gonigle  Fixed a bug in the net fac calculations where
  **                                   the result can be zero if one of the percentages is 100.
  **                                   AccuRev 3107. INC0334443, CCB #7909.
  **    01/16/2017  Robert Mc Gonigle  Include SG policies with a poltyp of 'EDS'.
  **                                   AccuRev 3204. INC0346315, CCB #8039.
  **    01/20/2017  Robert Mc Gonigle  Added check for deleted records to SG data.
  **                                   AccuRev 3227. INC0347408, CCB #8075.  
  **   11/20/2018  Punna Reddy  Added Update for Premium AcceptaceCategory for HOR
  **                                SD (SD-49178) Errors in Accumulation Report:whenever new block code is 
									created in Premium system in relation to the input in Horizon, the Capacity Limit set in the Premium system could not be reflected in the accumulation report 
  **   07/24/2019  Punna Reddy  Divide by Zero - Exclude sigr = 0.0 from HK Locations load CCB-1847
  **   11/11/2019  Punna Reddy  Delta load conversion (premium Only)
	******************************************************************************/
  
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @starting_exp_date DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50); 

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP;
    SET @starting_exp_date = @v_process_start_datetime - ( 365 * 2 );

    BEGIN

		DECLARE @days_tostage INT;
	SELECT  @days_tostage = control_value_int
	FROM    EDW_PREPROD.edw2.build_control
	WHERE   control_name = 'accumulation_days_to_load';

        BEGIN TRY 
		
            BEGIN TRANSACTION; 
		          
            DECLARE @pol AS VARCHAR(40);
			    
    ----------------------------------------
    -- START SINGAPORE SECTION
    ----------------------------------------

  IF EXISTS
(
    SELECT 1
    FROM tempdb.dbo.sysobjects
    WHERE id = OBJECT_ID('tempdb.dbo.#SG_current_blocks')
)
    DROP TABLE #SG_current_blocks;

IF EXISTS
(
    SELECT 1
    FROM tempdb.dbo.sysobjects
    WHERE id = OBJECT_ID('tempdb.dbo.#SG_distinct_locations')
)
    DROP TABLE #SG_distinct_locations;


IF EXISTS
(
    SELECT 1
    FROM tempdb.dbo.sysobjects
    WHERE id = OBJECT_ID('tempdb.dbo.#pd')
)
    DROP TABLE #pd;

CREATE TABLE #pd
(
    policy VARCHAR(32) NULL,
    sval NUMERIC(15, 5) NULL,
    latest INT NULL,
    endcnt INT NULL,
    riskgp INT NULL,
    riskno INT NULL
);

 INSERT INTO #pd
SELECT policy,
       sval,
       latest,
       endcnt,
       riskgp,
       riskno
FROM
(
    SELECT uwm120.policy,
           (CAST(SUBSTRING(uwm120.sval20, CHARINDEX('005', uwm120.styp20, 1) + 1, 3) AS NUMERIC(15, 5)) / 100) AS sval,
           RANK() OVER (PARTITION BY policy ORDER BY endcnt DESC) AS latest,
           endcnt,
           riskgp,
           riskno
    FROM AW_SRC.premium_singapore.uwm120 uwm120
    WHERE EXISTS
    (
        SELECT 1
        FROM EDW_PREPROD.dbo.accumulation_policies_toprocess AS APT
        WHERE APT.policy = uwm120.policy
              --AND APT.rencnt = uwm120.rencnt
              AND APT.source_key = 5
    )
          AND CHARINDEX('005', uwm120.styp20) >= 1
          AND SUBSTRING(uwm120.sval20, CHARINDEX('005', styp20, 1), 1) = 'E'
          AND
          (
              riskgp IN ( 0, 1 )
              OR uwm120.class IN ( 'FFF', 'FIA', 'ECM' )
          )
          AND ISNULL(uwm120.deleted_flag, 0) != 1
) AS a
WHERE a.latest = 1;

IF EXISTS ( SELECT  1
            FROM    tempdb.dbo.sysobjects
            WHERE   id = OBJECT_ID('tempdb.dbo.#bi') )
    DROP TABLE #bi;
    
CREATE TABLE #bi
    (
        policy VARCHAR(32) NULL ,
        sval NUMERIC(15, 5) NULL ,
        latest INT NULL ,
        endcnt INT NULL ,
        riskgp INT NULL ,
        riskno INT NULL
    );
    
INSERT  INTO #bi
SELECT  policy ,
        sval ,
        latest ,
        endcnt ,
        riskgp ,
        riskno
FROM    ( SELECT    uwm120.policy ,
                    ( CAST(SUBSTRING(uwm120.sval20,
                                        CHARINDEX('005',
                                            uwm120.styp20, 1)
                                        + 1, 3) AS NUMERIC(15,
                                            5)) / 100 ) AS sval ,
                    RANK() OVER ( PARTITION BY policy ORDER BY endcnt DESC ) AS latest ,
                    endcnt ,
                    riskgp ,
                    riskno
            FROM      AW_SRC.premium_singapore.uwm120 uwm120
            WHERE     EXISTS (SELECT 1 FROM EDW_PREPROD.dbo.accumulation_policies_toprocess AS APT
							    WHERE APT.policy = uwm120.policy
								--AND APT.rencnt = uwm120.rencnt
								AND apt.source_key = 5
								)
					AND CHARINDEX('005', uwm120.styp20) > 1
                    AND SUBSTRING(uwm120.sval20,
                                    CHARINDEX('005',
                                            uwm120.styp20, 1),
                                    1) = 'E'
                    AND ( riskgp IN ( 2 )
                            OR uwm120.class IN ( 'FLP' )
                        )
                    AND ISNULL(uwm120.deleted_flag, 0) != 1
        ) AS a
WHERE   a.latest = 1;


IF EXISTS ( SELECT  1
            FROM    tempdb.dbo.sysobjects
            WHERE   id = OBJECT_ID('tempdb.dbo.#SG_current_policy') )
    DROP TABLE #SG_current_policy;
    
CREATE TABLE #SG_current_policy
    (
        policy VARCHAR(32) NULL ,
        endcnt INT NULL
    );
    
INSERT  INTO #SG_current_policy
        SELECT  policy ,
                MAX(endcnt) AS endcnt
        FROM    AW_SRC.premium_singapore.uwm100 p
        WHERE   EXISTS (SELECT 1 FROM EDW_PREPROD.dbo.accumulation_policies_toprocess AS APT
							            WHERE APT.policy = p.policy
										--AND APT.rencnt = p.rencnt
										AND apt.source_key = 5
										)
                AND p.EXPDAT > GETDATE() - ( 365 * 2 )
                AND p.policy = ISNULL(@pol, p.policy)
                AND p.polsta != 'CA'
                AND ISNULL(p.deleted_flag, 0) != 1
        GROUP BY policy; 
			 
        SELECT  *
        INTO    #SG_current_blocks
        FROM    ( SELECT    blk.blok_n ,
                            blk.blok_d ,
                            blk.dist_n ,
                            blk.prov_n ,
                            blk.town_n ,
                            blk.latude ,
                            blk.lotude ,
                            blk.occlim ,
                            blk.bsurlt ,
                            RANK() OVER ( PARTITION BY blk.blok_n,
                                            blk.dist_n, blk.prov_n, blk.town_n ORDER BY blk.effdat DESC ) AS current_block ,
                            CAST(ISNULL(blk.prov_n, '') AS VARCHAR(10))
                            + ''
                            + CAST(ISNULL(blk.dist_n, '') AS VARCHAR(10))
                            + ''
                            + CAST(ISNULL(blk.blok_n, '') AS VARCHAR(10)) AS EML_block_code
                    FROM      AW_SRC.premium_singapore.uwm502 blk
                    WHERE     blk.blok_n != ''
                            AND blk.prov_n != ''
                            AND blk.dist_n != ''
                ) AS a
        WHERE   current_block = 1;

        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#SG_distinct_locations') )
            DROP TABLE #SG_distinct_locations;		

        SELECT DISTINCT
                policy ,
                rencnt ,
                riskgp ,
                riskno ,
                prov_n ,
                dist_n ,
                blok_n ,
                endcnt ,
                effdat ,
                expdat ,
                fptr
        INTO    #SG_distinct_locations
        FROM    AW_SRC.premium_singapore.uwd141
        WHERE   policy = ISNULL(@pol, policy)
        AND ISNULL(deleted_flag, 0) != 1;

DELETE  l FROM EDW_PREPROD.dbo.accumulation_locations l
WHERE   policy_system = 'PRMSG'
AND EXISTS (SELECT 1 
			    FROM EDW_PREPROD.dbo.accumulation_policies_toprocess AS APT 
				WHERE APT.source_key = 5
				AND l.policy_number = APT.policy COLLATE DATABASE_DEFAULT );

DELETE  l FROM EDW_PREPROD.dbo.accumulation_locations l
WHERE   policy_system ='PRMSG'
AND EXISTS (SELECT 1 
			FROM EDW_PREPROD.dbo.accumulation_policies p
            WHERE   policy_system = 'PRMSG'
			AND expiry_date <  GETDATE() - ( 365 * 2 ) 
			AND l.policy_number = p.policy_number)
AND l.policy_number <> 'x';

DELETE  EDW_PREPROD.dbo.accumulation_policies
            WHERE   policy_system = 'PRMSG'
			AND expiry_date <  GETDATE() - ( 365 * 2 )
			AND policy_number <> 'x'
			;
DELETE  l FROM EDW_PREPROD.dbo.accumulation_locations l
WHERE   policy_system ='PRMSG'
AND policy_number <> 'x'
AND l.location_deletion_date <  GETDATE() - ( 365 * 2 ) 
AND NOT EXISTS (SELECT 1 FROM EDW_PREPROD.dbo.accumulation_policies ap 
                  WHERE ap.policy_number = l.policy_number
				  AND ap.policy_system = l.policy_system
                      );

            INSERT  INTO dbo.accumulation_locations
                    ( location_bkey ,
                      policy_number ,
                      horizon_reference_number ,
                      EML_block_code ,
                      location_id ,
                      location_effective_date ,
                      location_deletion_date ,
                      latitude ,
                      longitude ,
                      address ,
                      location_currency ,
                      acceptance_category ,
                      building_sum_insured_orig ,
                      stock_sum_insured_orig ,
                      business_sum_insured_orig ,
                      total_sum_insured_orig ,
                      gross_EML_PD_orig ,
                      gross_EML_BI_orig ,
                      EML_percent_PD ,
                      EML_percent_BI ,
                      fac_out_sum_insured ,
                      fac_out_EML_PD ,
                      fac_out_EML_BI ,
                      net_fac_sum_insured ,
                      net_fac_EML_PD ,
                      net_fac_EML_BI ,
                      block_surplus ,
                      policy_system
                    )
                    SELECT  policy_number AS location_bkey ,
                            policy_number ,
                            '' AS horizon_reference_number ,
                            EML_block_code ,
                            location_id ,
                            location_effective_date ,
                            location_deletion_date ,
                            latitude ,
                            longitude ,
                            address ,
                            'SGD' AS location_currency ,
                            acceptance_category ,
                            0.00 AS building_sum_insured_orig ,
                            0.00 AS stock_sum_insured_orig ,
                            0.00 AS business_sum_insured_orig ,
                            CASE WHEN policy_system = 'PRMHK' THEN sum_insured
                                 ELSE ( ( sum_insured 
					  -- - ISNULL(fac_out_sum_insured, 0)
                                          ) * ( ISNULL(AW_share, 100) / 100.00 ) )
                            END AS total_sum_insured_orig ,
                            pd_precentage
                            * CASE WHEN policy_system = 'PRMHK'
                                   THEN sum_insured
                                   ELSE ( ( sum_insured 
					  -- - ISNULL(fac_out_sum_insured, 0)
                                            ) * ( ISNULL(AW_share, 100)
                                                  / 100.00 ) )
                              END AS gross_EML_PD_orig ,
                            bi_precentage
                            * CASE WHEN policy_system = 'PRMHK'
                                   THEN sum_insured
                                   ELSE ( ( sum_insured 
					  -- - ISNULL(fac_out_sum_insured, 0)
                                            ) * ( ISNULL(AW_share, 100)
                                                  / 100.00 ) )
                              END AS gross_EML_BI_orig ,
                            CAST(pd_precentage * 100 AS INT) AS EML_percent_PD ,
                            CAST(bi_precentage * 100 AS INT) AS EML_percent_BI ,
                            fac_out_sum_insured ,
                            pd_precentage * fac_out_sum_insured AS fac_out_EML_PD ,
                            bi_precentage * fac_out_sum_insured AS fac_out_EML_BI ,
                            net_fac_sum_insured , -- adding together coins and gross
                            pd_precentage * net_fac_sum_insured AS net_fac_EML_PD ,
                            bi_precentage * net_fac_sum_insured AS net_fac_EML_BI ,
                            block_surplus ,
                            policy_system
                    FROM    ( SELECT    p.policy AS policy_number ,
                                        CAST(pol.comdat AS DATETIME) AS location_effective_date ,
                                        CAST(pol.EXPDAT AS DATETIME) AS location_deletion_date ,
                                        CONCAT(p.policy COLLATE DATABASE_DEFAULT,
                                               CAST(p.endcnt AS VARCHAR(5)) COLLATE DATABASE_DEFAULT,
                                               CAST(si.riskgp AS VARCHAR(5)) COLLATE DATABASE_DEFAULT,
                                               CAST(si.riskno AS VARCHAR(5)) COLLATE DATABASE_DEFAULT) AS location_id ,
                                        CASE WHEN si.riskgp IN ( 0, 1 )
                                             THEN ISNULL(pd.sval, 1)
                                             ELSE 0
                                        END AS pd_precentage ,
                                        CASE WHEN si.riskgp IN ( 2 )
                                             THEN ISNULL(bi.sval, 1)
                                             ELSE 0
                                        END AS bi_precentage ,
                                        ( 100 - pol.co_per ) AS AW_share ,
                                        si.riskgp AS risk_group ,
                                        si.riskno AS risk_number ,
        --si.itemno AS item_number ,
                                        SUM(si.uom1_v * pol.curate) AS sum_insured ,
                                        fac.sifac * pol.curate AS fac_out_sum_insured ,
                                        ( fac.sigr
                                          - CASE WHEN pol.billco = 'N'
                                                 THEN fac.sigr * ( pol.co_per
                                                              / 100 )
                                                 ELSE fac.sico
                                            END - fac.sist - fac.sifac
                                          - fac.sitty ) * pol.curate AS net_fac_sum_insured ,
                                        pol.curbil AS policy_currency ,
                                        pol.releas AS release ,
                                        b.latude AS latitude ,
                                        b.lotude AS longitude ,
                                        b.occlim AS acceptance_category ,
                                        b.bsurlt AS block_surplus ,
                                        b.EML_block_code ,
                                        'PRMSG' AS policy_system ,
                                        ISNULL(zip.locn1, ' ') + ISNULL(zip.locn2, ' ')+ ISNULL(zip.locn3, ' ') AS address--EDW-4324
                              FROM      #SG_current_policy p
                                        JOIN AW_SRC.premium_singapore.uwm100 pol ON pol.policy = p.policy
                                                              AND pol.endcnt = p.endcnt
                                        JOIN AW_SRC.premium_singapore.uwm120 fac ON fac.policy = pol.policy
                                                              AND fac.endcnt = pol.endcnt
                                        JOIN AW_SRC.premium_singapore.uwm130 si ON si.policy = fac.policy
                                                              AND si.endcnt = fac.endcnt
                                                              AND si.riskgp = fac.riskgp
                                                              AND si.riskno = fac.riskno
                                        JOIN #SG_distinct_locations l ON pol.policy = l.policy
                                                              AND pol.endcnt = l.endcnt
                                                              AND pol.rencnt = l.rencnt
                                                              AND l.riskgp = fac.riskgp
                                                              AND l.riskno = fac.riskno
                                        JOIN #SG_current_blocks b ON b.blok_n = l.blok_n
                                                              AND b.dist_n = l.dist_n
                                                              AND b.prov_n = l.prov_n
                                        LEFT JOIN #pd pd ON pd.endcnt = fac.endcnt
                                                            AND pd.riskgp = fac.riskgp
                                                            AND pd.riskno = fac.riskno
                                                            AND pd.policy = fac.policy COLLATE DATABASE_DEFAULT
                                        LEFT JOIN #bi bi ON bi.endcnt = fac.endcnt
                                                            AND bi.riskgp = fac.riskgp
                                                            AND bi.riskno = fac.riskno
                                                            AND bi.policy = fac.policy COLLATE DATABASE_DEFAULT
									   LEFT JOIN AW_SRC.premium_singapore.uwm304 zip ON zip.policy = pol.policy
                                                              AND zip.rencnt = pol.rencnt
                                                              AND pol.endcnt = zip.endcnt
                                                              AND zip.riskgp = fac.riskgp
                                                              AND zip.riskno = fac.riskno
                              WHERE     1 = 1
                                        AND p.policy = ISNULL(@pol, p.policy)
                                        AND b.EML_block_code IS NOT NULL
                                        AND pol.polsta != 'CA'
                                        AND ISNULL(pol.deleted_flag, 0) != 1
                                        AND ISNULL(fac.deleted_flag, 0) != 1
                                        AND ISNULL(si.deleted_flag, 0) != 1
                    --AND b.EML_block_code = '03TT000001'
                              GROUP BY  p.policy ,
                                        pol.polsta ,
                                        p.endcnt ,
                                        CASE WHEN si.riskgp IN ( 0, 1 )
                                             THEN ISNULL(pd.sval, 1)
                                             ELSE 0
                                        END ,
                                        CASE WHEN si.riskgp IN ( 2 )
                                             THEN ISNULL(bi.sval, 1)
                                             ELSE 0
                                        END ,
                                        ( 100 - pol.co_per ) ,
                                        fac.sifac * pol.curate,
										si.riskgp ,
                                        si.riskno ,
                                        pol.curbil ,
                                        pol.releas ,
                                        b.latude ,
                                        b.lotude ,
                                        b.occlim ,
                                        b.bsurlt ,
                                        b.EML_block_code ,
                                        pol.comdat ,
                                        pol.EXPDAT ,
                                        ( fac.sigr
                                          - CASE WHEN pol.billco = 'N'
                                                 THEN fac.sigr * ( pol.co_per
                                                              / 100 )
                                                 ELSE fac.sico
                                            END - fac.sist - fac.sifac
                                          - fac.sitty ) * pol.curate,
										ISNULL(zip.locn1, ' ') + ISNULL(zip.locn2, ' ')+ ISNULL(zip.locn3, ' ')
                            ) AS a
							OPTION  ( MAXDOP 4 );

    ----------------------------------------
    -- END SINGAPORE SECTION
    ----------------------------------------

    ----------------------------------------
    -- START HONG KONG SECTION
    ----------------------------------------

--            DECLARE @pol AS VARCHAR(40);

    
IF OBJECT_ID('tempdb.dbo.#HK_current_blocks') IS NOT NULL
DROP TABLE #HK_current_blocks;

IF OBJECT_ID('tempdb.dbo.#HK_distinct_locations') IS NOT NULL
DROP TABLE #HK_distinct_locations;		

IF OBJECT_ID('tempdb.dbo.#HK_current_policy') IS NOT NULL
DROP TABLE #HK_current_policy;

IF OBJECT_ID('tempdb.dbo.#HK_distinct_locations') IS NOT NULL
DROP TABLE #HK_distinct_locations;		

--IF EXISTS ( SELECT  *
--            FROM    tempdb.dbo.sysobjects
--            WHERE   id = OBJECT_ID('tempdb.dbo.#HK_current_towns') )
--    DROP TABLE #HK_current_towns;		

    
--SELECT DISTINCT
--        prov_n ,
--        dist_n ,
--        town_n
--INTO    #HK_current_towns
--FROM    AW_SRC.premium_hongkong_acc.uwm503;  

            CREATE TABLE #HK_current_policy
                (
                  policy VARCHAR(32) NULL ,
                  rencnt INT NULL ,
                  endcnt INT NULL ,
                  riskgp INT NULL ,
                  riskno INT NULL
                );
    
            SELECT  *
            INTO    #HK_current_blocks
            FROM    ( SELECT    blk.blok_n ,
                                blk.blok_d ,
                                blk.dist_n ,
                                blk.prov_n ,
                                blk.town_n ,
                                blk.latitu ,
                                blk.longit ,
                                blk.occlim ,
                                blk.bsurlt ,
                                RANK() OVER ( PARTITION BY blk.blok_n,
                                              blk.dist_n, blk.prov_n, blk.town_n ORDER BY blk.effdat DESC ) AS current_block ,
                                CAST(ISNULL(blk.prov_n, '') AS VARCHAR(10))
                                + ''
                                + CAST(ISNULL(blk.dist_n, '') AS VARCHAR(10))
                                + ''
                                + CAST(ISNULL(blk.town_n, '') AS VARCHAR(10))
                                + ''
                                + CAST(ISNULL(blk.blok_n, '') AS VARCHAR(10)) AS EML_block_code
                      FROM      AW_SRC.premium_hongkong.uwm502 blk
                                --INNER JOIN #HK_current_towns twn ON twn.dist_n = blk.dist_n
                                --                              AND twn.prov_n = blk.prov_n
                                --                              AND twn.town_n = blk.town_n
                    ) AS a
            WHERE   current_block = 1 OPTION  ( MAXDOP 4 );
								


            SELECT DISTINCT
                    policy ,
                    rencnt ,
                    riskgp ,
                    riskno ,
                    prov_n ,
                    dist_n ,
                    blok_n ,
                    endcnt ,
                    effdat ,
                    fptr
            INTO    #HK_distinct_locations
            FROM    AW_SRC.premium_hongkong.uwd141_acc AS U
			WHERE EXISTS (SELECT 1 FROM EDW_PREPROD.dbo.accumulation_policies_toprocess AS APT
							            WHERE APT.policy = u.policy
										AND APT.rencnt = u.rencnt
										AND apt.source_key = 7
										); 		 

                           
INSERT  INTO #HK_current_policy
        SELECT  DISTINCT
                a.policy ,
                a.rencnt ,
                a.endcnt ,
                a.riskgp ,
                a.riskno
        FROM    ( SELECT    c.policy ,
                            c.rencnt ,
                            c.endcnt ,
                            c.riskgp ,
                            c.riskno ,
                            RANK() OVER ( PARTITION BY c.policy,
                                            c.rencnt, c.riskgp,
                                            c.riskno ORDER BY c.endcnt DESC ) AS is_current
                    FROM      AW_SRC.premium_hongkong.uwm120_delta c 
							WHERE  EXISTS (SELECT 1 FROM EDW_PREPROD.dbo.accumulation_policies_toprocess AS APT
							            WHERE APT.policy = c.policy
										AND APT.rencnt = c.rencnt
										AND apt.source_key = 7
										)
								AND ISNULL(c.archived, 0) = 0
                ) AS a
        WHERE   is_current = 1 OPTION  ( MAXDOP 4 );

DELETE l FROM  EDW_PREPROD.dbo.accumulation_locations l 
WHERE   policy_system = 'PRMHK'
AND l.policy_number <> 'x'
AND EXISTS (SELECT 1 
			FROM EDW_PREPROD.dbo.accumulation_policies_toprocess AS APT 
			WHERE APT.source_key = 7
			AND l.policy_number = APT.policy+'_'+CAST(APT.rencnt AS VARCHAR(3)) COLLATE DATABASE_DEFAULT 
	        );

DELETE  l FROM EDW_PREPROD.dbo.accumulation_locations l
WHERE   policy_system = 'PRMHK'
AND l.policy_number <> 'x'
AND EXISTS (SELECT 1 
			FROM EDW_PREPROD.dbo.accumulation_policies p
			WHERE   policy_system = 'PRMHK'
			AND expiry_date <  GETDATE() - ( 365 * 2 ) 
			AND l.policy_number = p.policy_number
			);

DELETE  EDW_PREPROD.dbo.accumulation_policies
WHERE   policy_system = 'PRMHK'
AND policy_number <> 'x'
AND expiry_date <  GETDATE() - ( 365 * 2 )
;
--Delete Orphans 
DELETE  l FROM EDW_PREPROD.dbo.accumulation_locations l
WHERE   policy_system = 'PRMHK'
AND l.location_deletion_date <  GETDATE() - ( 365 * 2 ) 
AND policy_number NOT IN ('x',N'BDCEC15000188_8',N'BRCEC13000244_1',N'SDCZR17000019T_0')--Exclude 
AND NOT EXISTS (SELECT 1 FROM EDW_PREPROD.dbo.accumulation_policies ap 
				WHERE ap.policy_number = l.policy_number
				AND ap.policy_system = l.policy_system
            );


            INSERT  INTO dbo.accumulation_locations
                    ( location_bkey ,
                      policy_number ,
                      horizon_reference_number ,
                      EML_block_code ,
                      location_id ,
                      location_effective_date ,
                      location_deletion_date ,
                      latitude ,
                      longitude ,
                      address ,
                      location_currency ,
                      acceptance_category ,
                      total_sum_insured_orig ,
                      gross_EML_PD_orig ,
                      gross_EML_BI_orig ,
                      EML_percent_PD ,
                      EML_percent_BI ,
                      fac_out_sum_insured ,
                      fac_out_EML_PD ,
                      fac_out_EML_BI ,
                      net_fac_sum_insured ,
                      net_fac_EML_PD ,
                      net_fac_EML_BI ,
                      block_surplus ,
                      policy_system ,
                      previous_policy ,
                      current_policy
                    )
                    SELECT  policy_number AS location_bkey ,
                            policy_number ,
                            '' AS horizon_reference_number ,
                            EML_block_code ,
                            location_id ,
                            location_effective_date ,
                            location_deletion_date ,
                            latitude ,
                            longitude ,
                            address ,
                            'HKD' AS location_currency ,
                            acceptance_category ,
                            CASE WHEN policy_system = 'PRMHKS'
                                 THEN sum_insured
                                 ELSE ( ( sum_insured 
					  -- - ISNULL(fac_out_sum_insured, 0)
                                          ) * ( ISNULL(AW_share, 100) / 100.00 ) )
                            END AS total_sum_insured_orig ,
                            pd_precentage
                            * CASE WHEN policy_system = 'PRMHKS'
                                   THEN sum_insured
                                   ELSE ( ( sum_insured 
					  -- - ISNULL(fac_out_sum_insured, 0)
                                            ) * ( ISNULL(AW_share, 100)
                                                  / 100.00 ) )
                              END AS gross_EML_PD_orig ,
                            bi_precentage
                            * CASE WHEN policy_system = 'PRMHKS'
                                   THEN sum_insured
                                   ELSE ( ( sum_insured 
					  -- - ISNULL(fac_out_sum_insured, 0)
                                            ) * ( ISNULL(AW_share, 100)
                                                  / 100.00 ) )
                              END AS gross_EML_BI_orig ,
                            CAST(pd_precentage * 100 AS INT) AS EML_percent_PD ,
                            CAST(bi_precentage * 100 AS INT) AS EML_percent_BI ,
                            fac_out_sum_insured ,
                            pd_precentage * fac_out_sum_insured AS fac_out_EML_PD ,
                            bi_precentage * fac_out_sum_insured AS fac_out_EML_BI ,
                            ( ( ISNULL(AW_share, 100) / 100.00 ) * sum_insured )
                            - fac_out_sum_insured AS net_fac_sum_insured ,
                --( pd_precentage * net_fac_sum_insured ) + ( bi_precentage
                --                                            * net_fac_sum_insured ) AS net_fac_sum_insured , -- adding together coins and gross
                ----pd_precentage * net_fac_sum_insured AS net_fac_EML_PD ,
                --bi_precentage * net_fac_sum_insured AS net_fac_EML_BI ,
                --((1.00 - ((sum_insured - fac_out_sum_insured ) / sum_insured ))* pd_precentage * net_fac_sum_insured) + ((1.00 - ((sum_insured - fac_out_sum_insured ) / sum_insured )) * bi_precentage * net_fac_sum_insured) AS net_fac_sum_insured , -- adding together coins and gross
                --(--1.00 - 
				--((sum_insured - fac_out_sum_insured ) / sum_insured )) * pd_precentage * total_sum_insured_orig * ( ISNULL(AW_share, 100) / 100.00 )  AS net_fac_EML_PD ,
                --(--1.00 - 
				--((sum_insured - fac_out_sum_insured ) / sum_insured )) * bi_precentage * total_sum_insured_orig * ( ISNULL(AW_share, 100) / 100.00 )  AS net_fac_EML_BI ,
				--((sum_insured - fac_out_sum_insured ) / sum_insured )
                            ( pd_precentage * ( sum_insured
                                                * ( ISNULL(AW_share, 100)
                                                    / 100.00 ) ) )
                            - ( pd_precentage * fac_out_sum_insured ) AS net_fac_EML_PD ,
                            ( bi_precentage * ( sum_insured
                                                * ( ISNULL(AW_share, 100)
                                                    / 100.00 ) ) )
                            - ( bi_precentage * fac_out_sum_insured ) AS net_fac_EML_BI ,
                            block_surplus ,
                            policy_system ,
                            prvpol ,
                            policy
                    FROM    ( SELECT    CONCAT(p.policy COLLATE DATABASE_DEFAULT,
                                               '_',
                                               CAST(p.rencnt AS VARCHAR(5)) COLLATE DATABASE_DEFAULT) AS policy_number ,
                                        CAST(pol.comdat AS DATETIME) AS location_effective_date ,
                                        CAST(pol.expdat AS DATETIME) AS location_deletion_date ,
                                        CONCAT(p.policy COLLATE DATABASE_DEFAULT,
                                               CAST(p.rencnt AS VARCHAR(5)) COLLATE DATABASE_DEFAULT,
                                               CAST(p.endcnt AS VARCHAR(5)) COLLATE DATABASE_DEFAULT,
                                               CAST(si.riskgp AS VARCHAR(5)) COLLATE DATABASE_DEFAULT,
                                               CAST(si.riskno AS VARCHAR(5)) COLLATE DATABASE_DEFAULT) AS location_id ,
                                        CASE WHEN fac.class IN ( 'EMD', 'FFI',
                                                              'FHH', 'EFFI' )
                                             THEN ISNULL(si.emlor / 100.00,
                                                         100)
                                             ELSE 0
                                        END AS pd_precentage ,
                                        CASE WHEN fac.class IN ( 'FCL', 'FECL',
                                                              'ECL', 'EFCL' )
                                             THEN ISNULL(si.emlor / 100.00,
                                                         100)
                                             ELSE 0
                                        END AS bi_precentage ,
                                        ( 100 - pol.co_per ) AS AW_share ,
                                        si.riskgp AS risk_group ,
                                        si.riskno AS risk_number ,
        --si.itemno AS item_number ,                                      
										sum(si.uom1_v * fac.siexch) AS sum_insured ,
										sum((si.uom1_v * fac.siexch )) * (fac.sifac/ fac.sigr)   AS fac_out_sum_insured ,

                                        --( (fac.sigr
                                        --  - CASE WHEN pol.billco = 'N'
                                        --         THEN fac.sigr * ( pol.co_per
                                        --                      / 100 )
                                        --         ELSE fac.sico
                                        --    END - fac.sist - fac.sifac
                                        --  - fac.sitty ) * fac.siexch -- pol.curate
										
										sum(si.uom1_v * fac.siexch) - sum((si.uom1_v * fac.siexch )) * (fac.sifac/ fac.sigr)  AS net_fac_sum_insured ,
                                        pol.curbil AS policy_currency ,
                                        pol.releas AS release ,
                                        b.latitu AS latitude ,
                                        b.longit AS longitude ,
                                        CASE WHEN b.occlim = 'A' THEN '1'
                                             WHEN b.occlim = 'B' THEN '2'
                                             WHEN b.occlim = 'C' THEN '3'
                                             WHEN b.occlim = 'D' THEN '4'
                                             WHEN b.occlim = 'E' THEN '5'
                                             WHEN b.occlim = 'F' THEN '6'
                                             WHEN b.occlim = 'G' THEN '7'
                                             ELSE b.occlim
                                        END AS acceptance_category ,
                                        b.bsurlt AS block_surplus ,
                                        b.EML_block_code ,
                                        'PRMHK' AS policy_system ,
                                        ISNULL(locn1, ' ') + ISNULL(locn2, ' ')
                                        + ISNULL(locn3, ' ') AS address ,
                                        pol.prvpol ,
                                        p.policy
										--SELECT * 
                              FROM      #HK_current_policy p
                                        JOIN AW_SRC.premium_hongkong.uwm100_delta AS pol ON pol.policy = p.policy
                                                              AND pol.rencnt = p.rencnt
                                                              AND pol.endcnt = p.endcnt
                                        JOIN AW_SRC.premium_hongkong.uwm120_delta fac ON fac.policy = pol.policy
                                                              AND fac.rencnt = pol.rencnt
                                                              AND fac.endcnt = pol.endcnt
                                                              AND p.riskgp = fac.riskgp
                                                              AND p.riskno = fac.riskno
                                        JOIN AW_SRC.premium_hongkong.uwm130_delta si ON si.policy = fac.policy
                                                              AND si.rencnt = fac.rencnt
                                                              AND si.endcnt = fac.endcnt
                                                              AND si.riskgp = fac.riskgp
                                                              AND si.riskno = fac.riskno
                                        JOIN #HK_distinct_locations l ON pol.policy = l.policy
                                                              AND l.rencnt = pol.rencnt
                                                              AND pol.endcnt = l.endcnt
                                                              AND pol.rencnt = l.rencnt
                                                              AND l.riskgp = fac.riskgp
                                                              AND l.riskno = fac.riskno
                                        JOIN #HK_current_blocks b ON b.blok_n = l.blok_n
                                                              AND b.dist_n = l.dist_n
                                                              AND b.prov_n = l.prov_n
                                        LEFT JOIN AW_SRC.premium_hongkong.uwm304_acc zip ON zip.policy = pol.policy
                                                              AND zip.rencnt = pol.rencnt
                                                              AND pol.endcnt = zip.endcnt
                                                              AND zip.riskgp = fac.riskgp
                                                              AND zip.riskno = fac.riskno
                              WHERE     1 = 1
							  AND pol.archived = 0
							  AND fac.archived = 0
							  AND si.archived = 0
                    --AND ( pol.comdat > GETDATE()
                    --      OR pol.expdat > GETDATE()
                    --    )
                                        AND p.policy = ISNULL(@pol, p.policy)
                                        AND b.EML_block_code IS NOT NULL
                            --AND b.EML_block_code = '6L2107N10495'
                                        AND ( ( pol.poltyp IN ( 'CFA', 'CFC',
                                                              'CFR', 'CZB1',
                                                              'PHG', 'PHO',
                                                              'PYH' )
                                                AND fac.class NOT IN ( 'FEMM' )
                                              )
                                              OR ( pol.poltyp = 'CEK'
                                                   AND fac.class IN ( 'ECL',
                                                              'EFFI', 'EFCL' )
                                                 )
                                              OR ( pol.poltyp IN ( 'CEC',
                                                              'CEE', 'CEM','CZR' )
                                                   AND fac.class = 'EMD'
                                                 )
                                              OR ( pol.poltyp = 'CEP'
                                                   AND fac.class IN ( 'EMD',
                                                              'ECL' )
                                                 )
                                            )
                                        AND fac.rskdel != 1
										AND fac.sigr != 0.0
                              GROUP BY  p.policy ,
                                        p.rencnt ,
                                        CAST(pol.comdat AS DATETIME) ,
                                        CAST(pol.expdat AS DATETIME) ,
                                        CONCAT(p.policy COLLATE DATABASE_DEFAULT,
                                               CAST(p.rencnt AS VARCHAR(5)) COLLATE DATABASE_DEFAULT,
                                               CAST(p.endcnt AS VARCHAR(5)) COLLATE DATABASE_DEFAULT,
                                               CAST(si.riskgp AS VARCHAR(5)) COLLATE DATABASE_DEFAULT,
                                               CAST(si.riskno AS VARCHAR(5)) COLLATE DATABASE_DEFAULT) ,
                                        CASE WHEN fac.class IN ( 'EMD', 'FFI',
                                                              'FHH', 'EFFI' )
                                             THEN ISNULL(si.emlor / 100.00,
                                                         100)
                                             ELSE 0
                                        END ,
                                        CASE WHEN fac.class IN ( 'FCL', 'FECL',
                                                              'ECL', 'EFCL' )
                                             THEN ISNULL(si.emlor / 100.00,
                                                         100)
                                             ELSE 0
                                        END ,
                                        --( fac.sigr
                                        --  - CASE WHEN pol.billco = 'N'
                                        --         THEN fac.sigr * ( pol.co_per
                                        --                      / 100 )
                                        --         ELSE fac.sico
                                        --    END - fac.sist - fac.sifac
                                        --  - fac.sitty ) * fac.siexch ,
                                        ( 100 - pol.co_per ) ,
--si.uom1_v,
fac.sifac ,
--fac.siexch ,
fac.sigr,


                                        si.riskgp ,
                                        si.riskno ,
                                        pol.curbil ,
                                        pol.releas ,
                                        b.latitu ,
                                        b.longit ,
                                        b.occlim ,
                                        b.bsurlt ,
                                        b.EML_block_code ,
                                        ISNULL(locn1, ' ') + ISNULL(locn2, ' ')
                                        + ISNULL(locn3, ' ') ,
                                        prvpol
                            ) AS a
                    WHERE   sum_insured != 0
            OPTION  ( MAXDOP 4 );

    ----------------------------------------
    -- END HONG KONG SECTION
    ----------------------------------------
		
    ----------------------------------------
    -- START HORIZON SECTION
    ----------------------------------------
	
            DECLARE @vdt_endorsement_date DATETIME;

            SELECT  @vdt_endorsement_date = sql_date + 1
            FROM    ETL.dbo.day
            WHERE   today = 1;

			IF OBJECT_ID('tempdb..#currentHORLocations') IS NOT NULL
			DROP TABLE #currentHORLocations;

			  SELECT    --HBI.*,HL.TotalSumInsured,HBI.RSAProducingOffice,
                                        ISNULL(REPLACE(HL.EMLBlockCode, ' ',
                                                       ''), '') AS 'EML_block_code' , 
                                        CAST ('genius_policy_number' AS VARCHAR(50)) AS policy_number ,
                                        'SIN' AS 'producing_operation' ,
    						
										--HMLR.Description AS 'Policy.producingOffice' ,
                                        CONVERT(VARCHAR(19), GETDATE(), 126) AS 'inception_date' , 
                                        HL.RiskID AS 'risk_id' ,
                                        'PRP' AS 'line_of_business' , 
										--ISNULL(HD.RSASignedLine, 0) / 100 AS 'AW_share' ,
                                         
                                                                           'HOR' AS 'policy_system' ,
                                        HL.LocationID AS 'location_id' ,
                                        CASE HL.EffectiveDate
                                          WHEN '1900-01-01 00:00:00'
                                          THEN CONVERT(VARCHAR(19), HL.InceptionDate, 126)
                                          ELSE CONVERT(VARCHAR(19), HL.EffectiveDate, 126)
                                        END AS 'location_effective_date' ,
                                        CASE HL.ExpiryDate
                                          WHEN '1900-01-01 00:00:00'
                                          THEN '9999-12-31 00:00:00'
                                          ELSE CONVERT(VARCHAR(19), HL.ExpiryDate, 126)
                                        END AS 'location_deletion_date' ,
                                        '' AS 'building_name' ,
                                        '' AS 'building_number' ,
                                        '' AS 'street_name' ,
                                        '' AS 'city' ,
                                        ISNULL(HL.Country, '') AS 'country' ,
                                        ISNULL(HL.ZipCode, '') AS 'zipcode' ,
                                        HL.Long AS 'longitude' ,
                                        HL.Lat AS 'latitude' ,
                                        '' AS 'geocode_source' ,
                                        CASE WHEN ( HMGCA.Description = ''
                                                    OR HMGCA.Description IS NULL
                                                  ) THEN HL.GeocodeAccuracy
                                             ELSE HMGCA.Description
                                        END AS 'geocode_accuracy' ,
                                        ISNULL(REPLACE(REPLACE(REPLACE(REPLACE(Address,
                                                              ';', ''), '"',
                                                              ' '), CHAR(13),
                                                              ''), CHAR(10),
                                                       ''), '') AS 'address' ,
                                        '' AS 'occupancy_code' ,
                                        ISNULL(HL.Occupancy, '') AS 'occupancy_description' ,
                                        CASE HL.AcceptanceCategory
                                          WHEN 0 THEN ''
                                          ELSE CAST(HL.AcceptanceCategory AS VARCHAR)
                                        END AS 'acceptance_category' ,
                                        ISNULL(HL.IntemnityPeriod, 0) AS 'indemnity_period' ,
                                        HL.BuildingSumInsured AS 'building_sum_insured_orig' ,
                                        HL.Stocks AS 'stock_sum_insured_orig' ,
                                        ISNULL(HL.Contents, 0)
                                        + ISNULL(HL.Other, 0) AS 'business_sum_insured_orig' ,
                                        ISNULL(HL.BuildingSumInsured, 0)
                                        + ISNULL(HL.Other, 0)
                                        + ISNULL(HL.Stocks, 0)
                                        + ISNULL(HL.Contents, 0)
                                        + ISNULL(HL.AICOW, 0)
                                        + ISNULL(HL.BIOther, 0)
                                        + ISNULL(HL.GrossProfit, 0) AS 'total_sum_insured_orig' ,
                                        ( HL.TotalSumInsured
                                          - HL.SumInsuredNetFac )
                                        / ( ISNULL(HL.BuildingSumInsured, 0)
                                            + ISNULL(HL.Other, 0)
                                            + ISNULL(HL.Stocks, 0)
                                            + ISNULL(HL.Contents, 0)
                                            + ISNULL(HL.AICOW, 0)
                                            + ISNULL(HL.BIOther, 0)
                                            + ISNULL(HL.GrossProfit, 0) ) AS fac_ratio ,
                                        HL.PDTotal --* ( ISNULL(HL.EMLPD, 0) / 100 ) 
										AS 'gross_EML_PD_orig' ,
                                        HL.BITotal --* ( ISNULL(HL.EMLBI, 0) / 100 ) 
										AS 'gross_EML_BI_orig' ,
                                        ISNULL(HL.EMLPD, 0) AS 'EML_percent_PD' ,
                                        ISNULL(HL.EMLBI, 0) AS 'EML_percent_BI' ,
                                        HL.LocationCurrency AS 'location_currency' ,
                                        HL.TotalSumInsured
                                        - HL.SumInsuredNetFac AS fac_out_sum_insured ,
                                        HL.RiskID AS 'horizon_reference_number' ,
                                        '' AS 'Reinsurance Flag' ,
                                        '' AS 'release_flag' ,
                                        0.00 AS 'block_surplus' ,
                                        HL.EffectiveDate AS endorsement_date ,
                                        HL.SumInsuredNetFac ,
                                        HL.PremiumNetFac AS net_of_fac_premium_original ,
                                        HL.SumInsuredNetFac AS net_of_fac_sum_insured_original ,
                                        ISNULL(pol.AW_share, '100') / 100 AS AW_share
                              INTO #currentHORLocations
                          FROM     AW_STG.horizon.Horizon_Locations  HL
										  JOIN EDW_PREPROD..accumulation_policies pol    
										            ON HL.RiskID = pol.horizon_reference_number COLLATE DATABASE_DEFAULT
                                                              AND HL.Active = 1    AND pol.policy_system = 'GENIUS' 
                                        LEFT OUTER JOIN AW_STG.horizon.Horizon_Master_Common HMGCA 
										          ON HMGCA.ColumnName = 'GeoCodeAccuracy'
                                                              AND HMGCA.Code = HL.GeocodeAccuracy
                                                              AND HMGCA.Active = 1 
                              WHERE     HL.Active = 1
                                        AND HL.CreatedDate > '2016-03-31'
										--AND hl.CreatedDate > GETDATE() -@days_tostage
                                        --AND HL.EffectiveDate <= @vdt_endorsement_date
										AND hl.ModifiedDate >= GETDATE() -@days_tostage
                                        AND ( ISNULL(HL.BuildingSumInsured, 0)
                                              + ISNULL(HL.Other, 0)
                                              + ISNULL(HL.Stocks, 0)
                                              + ISNULL(HL.Contents, 0)
                                              + ISNULL(HL.AICOW, 0)
                                              + ISNULL(HL.BIOther, 0)
                                              + ISNULL(HL.GrossProfit, 0) != 0 );

             ---Delete and Reinsert current load data
			DELETE  AL 			
			FROM EDW_PREPROD..accumulation_locations AL 
			INNER JOIN #currentHORLocations  CL ON  AL.location_id = cl.location_id 
			                                    AND AL.horizon_reference_number = CL.horizon_reference_number COLLATE DATABASE_DEFAULT
            WHERE   AL.policy_system = 'HOR';

			---Delete Orphans
			DELETE AL FROM EDW_PREPROD..accumulation_locations AL 
			LEFT JOIN AW_STG.horizon.Horizon_Locations AS HL ON  al.location_id = hl.LocationID 
													     AND al.horizon_reference_number = hl.RiskID COLLATE DATABASE_DEFAULT

			WHERE  AL.policy_system = 'HOR'
			AND hl.LocationID IS NULL;

			---Delete inactive Loations
			DELETE AL FROM EDW_PREPROD..accumulation_locations AL 
			INNER JOIN AW_STG.horizon.Horizon_Locations AS HL ON  al.location_id = hl.LocationID 
													     AND al.horizon_reference_number = hl.RiskID COLLATE DATABASE_DEFAULT

			WHERE  AL.policy_system = 'HOR'
			AND  HL.Active = 0
			AND HL.CreatedDate > '2016-03-31';


            INSERT  INTO EDW_PREPROD..accumulation_locations
                    ( location_bkey ,
                      policy_number ,
                      horizon_reference_number ,
                      EML_block_code ,
                      location_id ,
                      location_effective_date ,
                      location_deletion_date ,
                      building_name ,
                      building_number ,
                      street_name ,
                      city ,
                      zipcode ,
                      country ,
                      latitude ,
                      longitude ,
                      address ,
                      geocode_accuracy ,
                      geocode_source ,
                      occupancy_code ,
                      occupancy_description ,
                      location_currency ,
                      acceptance_category ,
                      building_sum_insured_orig ,
                      stock_sum_insured_orig ,
                      business_sum_insured_orig ,
                      total_sum_insured_orig ,
                      gross_EML_PD_orig ,
                      gross_EML_BI_orig ,
                      EML_percent_PD ,
                      EML_percent_BI ,
                      fac_out_sum_insured ,
                      fac_out_EML_PD ,
                      fac_out_EML_BI ,
                      net_fac_sum_insured ,
                      net_fac_EML_PD ,
                      net_fac_EML_BI ,
                      indemnity_period ,
                      block_surplus ,
                      policy_system
                    )
                    SELECT  CASE WHEN ISNULL(horizon_reference_number, '') = ''
                                 THEN policy_number
                                 ELSE horizon_reference_number
                            END AS location_bkey ,
                            policy_number ,
                            ISNULL(horizon_reference_number, '') AS horizon_reference_number ,
                            EML_block_code ,
                            location_id ,
                            location_effective_date ,
                            location_deletion_date ,
                            building_name ,
                            building_number ,
                            street_name ,
                            city ,
                            zipcode ,
                            country ,
                            latitude ,
                            longitude ,
                            address ,
                            geocode_accuracy ,
                            geocode_source ,
                            occupancy_code ,
                            occupancy_description ,
                            location_currency ,
                            acceptance_category ,
                            AW_share * ISNULL(building_sum_insured_orig, 0.00) AS building_sum_insured_orig ,
                            AW_share * ISNULL(stock_sum_insured_orig, 0.00) AS stock_sum_insured_orig ,
                            AW_share * ISNULL(business_sum_insured_orig, 0.00) AS business_sum_insured_orig ,
                            AW_share * ISNULL(total_sum_insured_orig, 0.00) AS total_sum_insured_orig ,
                            AW_share * ( EML_percent_PD / 100 )
                            * ISNULL(gross_EML_PD_orig, 0.00) AS gross_EML_PD_orig ,
                            AW_share * ( EML_percent_BI / 100 )
                            * ISNULL(gross_EML_BI_orig, 0.00) AS gross_EML_BI_orig ,
                            EML_percent_PD ,
                            EML_percent_BI ,
                            AW_share * ISNULL(fac_out_sum_insured, 0.00) AS fac_out_sum_insured ,
                    --fac_ratio ,
                            AW_share * ( EML_percent_PD / 100 ) * ( fac_ratio
                                                              * gross_EML_PD_orig ) AS fac_out_EML_PD ,
                            AW_share * ( EML_percent_BI / 100 ) * ( fac_ratio
                                                              * gross_EML_BI_orig ) AS fac_out_EML_BI ,
                            AW_share * total_sum_insured_orig * ( ISNULL((NULLIF((1.00 - fac_ratio), 0)), 1.00) ) AS net_fac_sum_insured ,
                            AW_share * ( EML_percent_PD / 100 ) * ( ( ISNULL((NULLIF((1.00 - fac_ratio), 0)), 1.00) )
                                                              * gross_EML_PD_orig ) AS net_fac_EML_PD ,
                            AW_share * ( EML_percent_BI / 100 ) * ( ( ISNULL((NULLIF((1.00 - fac_ratio), 0)), 1.00) )
                                                              * gross_EML_BI_orig ) AS net_fac_EML_BI ,
                            indemnity_period ,
                            block_surplus ,
                            policy_system
                    FROM    #currentHORLocations;


    ----------------------------------------
    -- END HORIZON SECTION
    ----------------------------------------
	
INSERT INTO EDW_PREPROD..accumulation_locations
        ( location_bkey ,
          policy_number ,
          horizon_reference_number ,
          EML_block_code ,
          location_id ,
          location_effective_date ,
          location_deletion_date ,
          building_name ,
          building_number ,
          street_name ,
          city ,
          zipcode ,
          country ,
          latitude ,
          longitude ,
          address ,
          geocode_accuracy ,
          geocode_source ,
          occupancy_code ,
          occupancy_description ,
          location_currency ,
          acceptance_category ,
          building_sum_insured_orig ,
          stock_sum_insured_orig ,
          business_sum_insured_orig ,
          total_sum_insured_orig ,
          gross_EML_PD_orig ,
          gross_EML_BI_orig ,
          EML_percent_PD ,
          EML_percent_BI ,
          fac_out_sum_insured ,
          fac_out_EML_PD ,
          fac_out_EML_BI ,
          net_fac_sum_insured ,
          net_fac_EML_PD ,
          net_fac_EML_BI ,
          indemnity_period ,
          block_surplus ,
          policy_system ,
          gross_premium_original ,
          net_of_fac_premium_original ,
          net_of_fac_sum_insured_original ,
          endorsement_date
        )
SELECT  DISTINCT N'x' , -- location_bkey - nvarchar(150)
          N'x' , -- policy_number - nvarchar(50)
          '' , -- horizon_reference_number - varchar(150)
          EML_block_code, -- EML_block_code - nvarchar(150)
          'x' , -- location_id - varchar(100)
          '2016-01-01', -- location_effective_date - datetime
          '2016-01-01', -- location_deletion_date - datetime
          '' , -- building_name - varchar(100)
          '' , -- building_number - varchar(10)
          '' , -- street_name - varchar(100)
          '' , -- city - varchar(100)
          N'' , -- zipcode - nvarchar(50)
          N'' , -- country - nvarchar(10)
          NULL , -- latitude - decimal
          NULL , -- longitude - decimal
          N'' , -- address - nvarchar(2500)
          N'' , -- geocode_accuracy - nvarchar(50)
          '' , -- geocode_source - varchar(100)
          N'' , -- occupancy_code - nvarchar(50)
          N'' , -- occupancy_description - nvarchar(150)
          N'HKD' , -- location_currency - nvarchar(10)
CASE WHEN occlim = 'A' THEN '1'
                                             WHEN occlim = 'B' THEN '2'
                                             WHEN occlim = 'C' THEN '3'
                                             WHEN occlim = 'D' THEN '4'
                                             WHEN occlim = 'E' THEN '5'
                                             WHEN occlim = 'F' THEN '6'
                                             WHEN occlim = 'G' THEN '7'
                                             ELSE occlim
                                        END ,
           0.00 , -- building_sum_insured_orig - money
           0.00 , -- stock_sum_insured_orig - money
           0.00 , -- business_sum_insured_orig - money
           0.00 , -- total_sum_insured_orig - money
           0.00 , -- gross_EML_PD_orig - money
           0.00 , -- gross_EML_BI_orig - money
           0.00 , -- EML_percent_PD - decimal
           0.00 , -- EML_percent_BI - decimal
           0.00 , -- fac_out_sum_insured - money
           0.00 , -- fac_out_EML_PD - money
           0.00 , -- fac_out_EML_BI - money
           0.00 , -- net_fac_sum_insured - money
           0.00 , -- net_fac_EML_PD - money
           0.00 , -- net_fac_EML_BI - money
          '' , -- indemnity_period - varchar(25)
          bsurlt AS block_surplus ,
          'PRMHK' , -- policy_system - varchar(10)
          0.00 , -- gross_premium_original - money
           0.00 , -- net_of_fac_premium_original - money
           0.00 , -- net_of_fac_sum_insured_original - money
          '2016-01-01'  -- endorsement_date - datetime
FROM    #HK_current_blocks
WHERE   NOT EXISTS  (
        SELECT  1  
        FROM    EDW_PREPROD.dbo.accumulation_locations  al
		WHERE EML_block_code = al.EML_block_code COLLATE DATABASE_DEFAULT
		AND policy_system = 'PRMHK')
		OPTION  ( MAXDOP 4 );


	/********
	 (SD-49178) Errors in Accumulation Report:whenever new block code is created in Premium system in relation to the input in Horizon, the Capacity Limit set in the Premium system could not be reflected in the accumulation report
	******/
	UPDATE  l  
    SET     acceptance_category = x.acceptance_category ,  
            block_surplus = x.bsurlt 
    FROM    EDW_PREPROD..accumulation_locations l  
            INNER JOIN ( SELECT CASE WHEN occlim = 'A' THEN '1'  
                                             WHEN occlim = 'B' THEN '2'  
                                             WHEN occlim = 'C' THEN '3'  
                                             WHEN occlim = 'D' THEN '4'  
                                             WHEN occlim = 'E' THEN '5'  
                                             WHEN occlim = 'F' THEN '6'  
                                             WHEN occlim = 'G' THEN '7'  
                                             ELSE occlim  
                                        END AS acceptance_category,
										*
										FROM   #HK_current_blocks
						WHERE  current_block =1
                       ) AS x ON x.EML_block_code = l.EML_block_code   COLLATE DATABASE_DEFAULT
         where 1=1---l.EML_block_code = '6M0508N10792'
		 AND policy_system = 'HOR'
		 AND policy_number = 'genius_policy_number'
		 AND l.acceptance_category <> x.acceptance_category COLLATE DATABASE_DEFAULT
        OPTION  ( MAXDOP 4 );  
		/****END of FIX SD-49178-******/


            UPDATE  AL 
			   SET     Al.gross_premium_original = ISNULL(gross_premium_original,0.0),
					   Al.net_of_fac_premium_original = ISNULL(net_of_fac_premium_original,0.0),
			           Al.net_of_fac_sum_insured_original = ISNULL(net_of_fac_sum_insured_original,0.0),
			           Al.endorsement_date = ISNULL(endorsement_date,''),
			           Al.block_surplus = ISNULL(block_surplus,'')
			FROM dbo.accumulation_locations AL         
            WHERE   (
			        gross_premium_original IS NULL 
					OR 
                    net_of_fac_premium_original IS NULL 
					OR 
                    net_of_fac_sum_insured_original IS NULL 
					OR
					endorsement_date IS NULL 
					OR
                    block_surplus IS NULL 
					);
    
            UPDATE  x
            SET     x.town_description = t.town_d
            FROM    dbo.accumulation_locations x
                    JOIN AW_SRC.premium_hongkong.uwm503 t ON CONCAT(t.prov_n,
                                                              t.dist_n,
                                                              t.town_n) = SUBSTRING(x.EML_block_code,1, 6) COLLATE DATABASE_DEFAULT
            WHERE   x.policy_system IN ( 'PRMHK','HOR')
			AND x.town_description <> t.town_d COLLATE DATABASE_DEFAULT;

            UPDATE  x
            SET     x.district_description = d.dist_d
            FROM    dbo.accumulation_locations x
                    JOIN AW_SRC.premium_hongkong.uwm501 d ON CONCAT(d.prov_n,
                                                              d.dist_n) = SUBSTRING(x.EML_block_code,1, 4) COLLATE DATABASE_DEFAULT
            WHERE   x.policy_system IN ( 'PRMHK','HOR')
			AND x.district_description <> d.dist_d COLLATE DATABASE_DEFAULT
					OPTION  ( MAXDOP 4 );
		
            UPDATE  x
            SET     x.province_description = p.prov_d
            FROM    dbo.accumulation_locations x
                    JOIN AW_SRC.premium_hongkong.uwm500 p ON RTRIM(LTRIM(p.prov_n)) = SUBSTRING(x.EML_block_code,
                                                              1, 2) COLLATE DATABASE_DEFAULT
            WHERE   x.policy_system IN ( 'PRMHK','HOR')
			AND x.province_description <> p.prov_d COLLATE DATABASE_DEFAULT;

            UPDATE  l
            SET     l.include_in_calculations = 1
            FROM    EDW_PREPROD..accumulation_locations l
			WHERE l.include_in_calculations <> 1
			OPTION  ( MAXDOP 4 );
            
            UPDATE  l
            SET     l.include_in_calculations = 0
            FROM    EDW_PREPROD..accumulation_locations l
                    INNER JOIN EDW_PREPROD..accumulation_policies p ON p.location_bkey = l.location_bkey
            WHERE   l.policy_system = 'prmHK'
                    AND release_flag = 0
                    AND l.previous_policy IN (
                    SELECT  l.current_policy
                    FROM    EDW_PREPROD..accumulation_locations l
                            INNER JOIN EDW_PREPROD..accumulation_policies p ON p.location_bkey = l.location_bkey
                    WHERE   l.policy_system = 'prmHK'
                            AND release_flag = 1 
                            AND p.expiry_date > GETDATE() )
							OPTION  ( MAXDOP 4 );
							
            UPDATE  x
            SET     town_description = ''
            FROM    dbo.accumulation_locations x
            WHERE   x.policy_system = 'PRMSG'
			AND town_description <> '' 
			OPTION  ( MAXDOP 4 );


            UPDATE  x
            SET     town_description = t.street
            FROM    dbo.accumulation_locations x
                    JOIN AW_SRC.premium_singapore.uwm504 t ON CONCAT(t.prov_n,
                                                              t.dist_n,
                                                              --t.town_n,
															  t.blok_n) = SUBSTRING(x.EML_block_code,1, 10) COLLATE DATABASE_DEFAULT
            WHERE   x.policy_system = 'PRMSG'
			AND town_description <> t.street COLLATE DATABASE_DEFAULT
			OPTION  ( MAXDOP 4 );



            UPDATE  x
            SET     x.district_description = d.dist_d
            FROM    dbo.accumulation_locations x
                    JOIN AW_SRC.premium_singapore.uwm501 d ON CONCAT(d.prov_n,
                                                              d.dist_n) = SUBSTRING(x.EML_block_code,1, 4) COLLATE DATABASE_DEFAULT
            WHERE   x.policy_system = 'PRMSG'
			AND x.district_description <> d.dist_d COLLATE DATABASE_DEFAULT
			OPTION  ( MAXDOP 4 );
		
            UPDATE  x
            SET     x.province_description = p.prov_d
            FROM    dbo.accumulation_locations x
                    JOIN AW_SRC.premium_singapore.uwm500 p ON RTRIM(LTRIM(p.prov_n)) = SUBSTRING(x.EML_block_code,
                                                              1, 2) COLLATE DATABASE_DEFAULT
            WHERE   x.policy_system = 'PRMSG'
			AND  x.province_description <> p.prov_d COLLATE DATABASE_DEFAULT
			OPTION  ( MAXDOP 4 );

			
    UPDATE EDW_PREPROD..accumulation_policies
	SET underwriter_name = ''
    WHERE   policy_system != 'genius'
	OPTION  ( MAXDOP 4 );
	
    UPDATE  l
    SET     acceptance_category = x.acceptance_category ,
            block_surplus = x.block_surplus ,
            province_description = x.province_description ,
            district_description = x.district_description ,
            town_description = x.town_description
    FROM    EDW_PREPROD..accumulation_locations l
            INNER JOIN ( SELECT DISTINCT
                                EML_block_code ,
                                block_surplus ,
                                acceptance_category ,
                                province_description ,
                                district_description ,
                                town_description
                         FROM   EDW_PREPROD..accumulation_locations
                         WHERE  policy_system != 'HOR'
                       ) AS x ON x.EML_block_code = l.EML_block_code	
					   OPTION  ( MAXDOP 4 );

	
			
		--DELETE dbo.accumulation_locations WHERE include_in_calculations = 0 AND policy_system = 'PRMHK'
		
            --SELECT  l.previous_policy ,
            --        l.current_policy ,
            --        l.total_sum_insured_orig
            --FROM    EDW_PREPROD..accumulation_locations l
            --        INNER JOIN EDW_PREPROD..accumulation_policies p ON p.location_bkey = l.location_bkey
            --WHERE   l.policy_system = 'prmHK'
            --        AND l.EML_block_code = '6l0707n02934'
            --        AND release_flag = 0
            --        AND l.previous_policy IN (
            --        SELECT  l.current_policy
            --        FROM    EDW_PREPROD..accumulation_locations l
            --                INNER JOIN EDW_PREPROD..accumulation_policies p ON p.location_bkey = l.location_bkey
            --        WHERE   l.policy_system = 'prmHK'
            --                AND l.EML_block_code = '6l0707n02934'
            --                AND release_flag = 1
            --                AND p.expiry_date > GETDATE() );

		
			--SELECT * FROM ( 
			--SELECT  RANK() OVER ( PARTITION BY EML_block_code, l.policy_number ORDER BY p.release_flag DESC ) AS latest ,
   --                 release_flag , current_policy, previous_policy
   --         FROM    EDW_PREPROD..accumulation_locations l
   --                 INNER JOIN EDW_PREPROD..accumulation_policies p ON p.location_bkey = l.location_bkey
   --         WHERE   l.policy_system = 'prmHK'
   --                 AND l.EML_block_code = '6l0707n02934'
			--		AND l.release_flag = 0
			----ORDER BY p.policy_number ,
   --         --        l.EML_block_code
			--		) AS a

		/*Gather info for etl_controller*/
			
            SELECT  @v_rows_processed = ROWCOUNT_BIG();

            SET @v_last_processed_event_id = SCOPE_IDENTITY();
            SET @v_process_end_datetime = CURRENT_TIMESTAMP;
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id);                                                

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id;									
							

            COMMIT TRANSACTION; 

        END TRY

        BEGIN CATCH
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message = 'Error: Loading dbo.accumulation_locations between '
                + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
                + CAST(@v_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id;
                        
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team';
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state );

        END CATCH;

    END;
	
