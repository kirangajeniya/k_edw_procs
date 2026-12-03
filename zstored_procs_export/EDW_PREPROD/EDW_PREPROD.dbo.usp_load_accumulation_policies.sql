-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_accumulation_policies



CREATE PROCEDURE dbo.usp_load_accumulation_policies @full_load INT = 0
AS /*****************************************************************************
**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **		03/07/2016	Robert Mc Gonigle  Initial version.
	**                                   AccuRev 1936. INC0264732, CCB #6302.
	**		03/23/2016	Robert Mc Gonigle  Revised Genius section.
  **    04/27/2016  Robert Mc Gonigle  Updated to use premium_hongkong_acc schema
  **                                   for HK data.
  **                                   AccuRev 2163. INC0280391, CCB #6760.
  **    07/05/2016  Robert Mc Gonigle  Updated to use _acc views in premium_hongkong schema
  **                                   rather than premium_hongkong_acc tables as these are
  **                                   unreliable.
  **                                   AccuRev 2512. INC0296568, CCB #7146.		  
  **    07/25/2016  Robert Mc Gonigle  Updated to check Genius narrative line for presence
  **                                   of '0022' code in a different position.
  **                                   AccuRev 2602. INC0301358, CCB #7249.
  **    10/03/2016  Robert Mc Gonigle  Include SG policies with a poltyp of 'PEC'.
  **                                   AccuRev 2853. INC0314796, CCB #7561.
  **    12/20/2016  Robert Mc Gonigle  Exclude quotes with blank related policy values from table.
  **                                   AccuRev 3124. INC0336997, CCB #7951.
  **    01/16/2017  Robert Mc Gonigle  Include SG policies with a poltyp of 'EDS'.
  **                                   AccuRev 3204. INC0346315, CCB #8039.
  **    01/20/2017  Robert Mc Gonigle  Added check for deleted records to SG data.
  **                                   AccuRev 3227. INC0347408, CCB #8075.
  **    07/22/2019  Punna Reddy        Exclude SNGLYD - Property no longer write on the Lloyd’s stamp in Singapore  CCB-1847
  **    08/20/2019  Punna Reddy        Change Filters:  Need '%cear%' adding for Onshore Construction (CEAR, CEARSB) EDW-3507
  **    11/20/2019  Punna Reddy       Delta load for premium 
	******************************************************************************/
  
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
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

    BEGIN
	
	DECLARE @days_tostage INT;
	SELECT  @days_tostage = control_value_int
	FROM    EDW_PREPROD.edw2.build_control
	WHERE   control_name = 'accumulation_days_to_load';

	BEGIN TRY 

         
   ----------------------------------------
    -- START HONG KONG SECTION
    ----------------------------------------		
	TRUNCATE TABLE  EDW_PREPROD.dbo.[accumulation_policies_toprocess];
       	
	INSERT INTO EDW_PREPROD.dbo.[accumulation_policies_toprocess]
		(
		    [policy],
		    [rencnt],
		    [poltyp],
		    [source_key],
			[deleted_flag]
		)
        SELECT  DISTINCT p.policy AS policy,
                p.rencnt AS rencnt,
				p.poltyp,
				7 AS source_key,
				ISNULL(p.archived,0) deleted_flag
       FROM [AW_SRC].[premium_hongkong].[uwm100_delta] p (NOLOCK) 
	   WHERE trndat >= '2013-01-01'
	   AND p.expdat > GETDATE() - ( 365 * 2 )
       --AND p.polsta <> 'CA'
	   AND (@full_load = 1 
	         OR
	        (p.sourcefile_date > GETDATE() -@days_tostage 
			 OR 
			 p.trndat > GETDATE() -@days_tostage 
			 OR
             P.lastmodified_date > GETDATE() -@days_tostage )
			)
		AND EXISTS (SELECT 1 FROM DM_DataStandard.premium.accumulation_products AS AP
		             WHERE p.poltyp = ap.poltyp
					 AND ap.source_key = 7);
		

	IF EXISTS
	(
		SELECT 1
		FROM tempdb.dbo.sysobjects
		WHERE id = OBJECT_ID('tempdb.dbo.#max_endorsement_and_gross_premium')
	)
		DROP TABLE #max_endorsement_and_gross_premium;

            CREATE TABLE #max_endorsement_and_gross_premium
                (
                  policy VARCHAR(64) NULL ,
                  rencnt INT NULL ,
                  latest_endorsement INT NULL ,
                  gross_premium NUMERIC(18, 5) NULL DEFAULT 0 ,
                  gross_premium_usd NUMERIC(18, 5) NULL DEFAULT 0 ,
                  gross_net NUMERIC(18, 5) NULL DEFAULT 0 ,
                  gross_net_usd NUMERIC(18, 5) NULL DEFAULT 0
                );
    
            INSERT  INTO #max_endorsement_and_gross_premium
                    SELECT  pol.policy ,
                            pol.rencnt ,
                            MAX(pol.endcnt) AS latest_endorsement ,
                            SUM(prem_c) AS gross_premium ,
                            SUM(prem_c * fx.ExchangeRate) AS gross_premium_usd ,
                            SUM(( prem_c - prem_t - com2_t - rfee_t - rtax_t
                                  - rstp_t - pstp - pfee - ptax )) AS gross_net ,
                            SUM(( prem_c - prem_t - com2_t - rfee_t - rtax_t
                                  - rstp_t - pstp - pfee - ptax )
                                * fx.ExchangeRate) AS gross_net_usd
                    FROM    AW_SRC.premium_hongkong.uwm100_delta pol 
					LEFT JOIN AW_SRC.premium_hongkong.uwd132 t ON pol.policy = t.policy 
                                                           --AND pol.endcnt = t.endcnt 
                                                         AND pol.rencnt = t.rencnt
					LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES fx ON CurrencyCode = 'HKD'
                                                              AND ( SUBSTRING(CONVERT (VARCHAR(40), pol.trndat, 112),
                                                              1, 4) + '/'
                                                              + SUBSTRING(CONVERT (VARCHAR(40), pol.trndat, 112),
                                                              5, 2) = fx.ExchangeRateDate )
                       WHERE  ISNULL(t.deleted_flag, 0) <> 1
					   AND pol.trndat >= '2013-01-01'
					   AND pol.archived = 0
						AND  EXISTS (SELECT 1 FROM EDW_PREPROD.dbo.[accumulation_policies_toprocess] AS [APT]
                                     WHERE APT.source_key = 7
									 AND APT.policy = pol.policy 
					                 AND APT.rencnt = pol.rencnt
									 )
                    GROUP BY pol.policy ,
                            pol.rencnt;

            BEGIN TRANSACTION;

            DELETE  EDW_PREPROD..accumulation_policies
            WHERE   policy_system = 'PRMHK'
			AND EXISTS (SELECT 1 FROM 
			             EDW_PREPROD.dbo.accumulation_policies_toprocess AS APT 
						 WHERE APT.source_key = 7
						 AND policy_number = APT.policy+'_'+CAST(APT.rencnt AS VARCHAR(3)) COLLATE DATABASE_DEFAULT 
						 )
			;


    --SELECT * FROM  #max_endorsement_and_gross_premium WHERE policy = 'VFIASB0046141501'
            INSERT  INTO EDW_PREPROD..accumulation_policies
                    ( location_bkey ,
                      policy_number ,
                      horizon_reference_number ,
                      inception_date ,
                      expiry_date ,
                      AW_share ,
                      assured_name ,
                      producing_operation ,
                      attachment_point ,
                      line_of_business ,
                      underwriter_name ,
                      policy_currency ,
                      gross_premium_usd ,
                      gross_net_usd ,
                      gross_premium_orig ,
                      gross_net_orig ,
                      reinsurance_flag ,
                      release_flag ,
                      policy_system
                    )
                    SELECT  location_bkey ,
                            policy_number ,
                            horizon_reference_number ,
                            inception_date ,
                            expiry_date ,
                            aw_share ,
                            assured_name ,
                            producing_operation ,
                            attachment_point ,
                            line_of_business ,
                            underwriter_name ,
                            policy_currency ,
                            gross_premium_usd ,
                            0 AS gross_net_usd ,
                            gross_premium_orig ,
                            0 AS gross_net_orig ,
                            reinsurance_flag ,
                            release_flag ,
                            policy_system
                    FROM    ( SELECT    CAST(p.policy AS VARCHAR(30)) + '_'
                                        + CAST(p.rencnt AS VARCHAR(10)) AS location_bkey ,
                                        CAST(p.policy AS VARCHAR(30)) + '_'
                                        + CAST(p.rencnt AS VARCHAR(10)) AS policy_number ,
                                        '' AS horizon_reference_number ,
                                        ISNULL(p.rendat, p.comdat) AS inception_date ,
                                        ISNULL(p.expdat, p.trndat) AS expiry_date ,
                                        p.rendat ,
                                        p.expdat ,
                                        p.comdat ,
                                        100 - ISNULL(co_per, 0) AS aw_share ,
                                        name1 AS assured_name ,
                                        'HNGKAST' AS producing_operation ,
                                        '' AS attachment_point ,
                                        p.poltyp AS line_of_business ,
                                        '' AS underwriter_name ,
                                        curbil AS policy_currency ,
                                        prem.gross_premium_usd AS gross_premium_usd ,
                                        prem.gross_premium AS gross_premium_orig ,                                       
                                        '' AS reinsurance_flag ,
                                        p.releas AS release_flag ,
                                        'PRMHK' AS policy_system ,
                                        CASE WHEN p.co_per > 0 THEN 'A'
                                             ELSE 'D'
                                        END AS direct_assumed_flag
                              FROM      AW_SRC.premium_hongkong.uwm100_delta p
                                        JOIN #max_endorsement_and_gross_premium prem ON prem.policy = p.policy
                                                              AND p.endcnt = prem.latest_endorsement
                                                              AND p.rencnt = prem.rencnt
                              WHERE     1 = 1
							  AND p.polsta <> 'CA'
							  AND p.trndat >= '2013-01-01'
					          AND p.archived = 0
                            ) AS a; 
							
    ----------------------------------------
    -- END HONG KONG SECTION
    ----------------------------------------

    ----------------------------------------
    -- START SINGAPORE SECTION
    ----------------------------------------

	 INSERT INTO EDW_PREPROD.dbo.[accumulation_policies_toprocess]
		(
		    [policy],
		    [rencnt],
		    [poltyp],
		    [source_key],
			[deleted_flag]
		)
        SELECT  DISTINCT p.policy AS policy,
                p.rencnt AS rencnt,
				p.poltyp,
				5 AS source_key,
				ISNULL(p.deleted_flag,0)  AS deleted_flag
	   FROM [AW_SRC].premium_singapore.uwm100 p 
	   WHERE 1=1--ISNULL(p.deleted_flag, 0) <> 1
	   AND p.expdat > GETDATE() - ( 365 * 2 )
       --AND p.polsta <> 'CA'
	   AND (@full_load = 1
	         OR 
		    (p.insert_datetime > GETDATE() -@days_tostage OR p.trndat > GETDATE() -@days_tostage OR p.modify_datetime > GETDATE() -@days_tostage)
		   )
		AND EXISTS (SELECT 1 FROM DM_DataStandard.premium.accumulation_products AS AP
		             WHERE p.poltyp = ap.poltyp
					 AND ap.source_key = 5);

         IF EXISTS ( SELECT  1
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.#max_endorsement_and_gross_premium_sg') )
                DROP TABLE #max_endorsement_and_gross_premium_sg;

            CREATE TABLE #max_endorsement_and_gross_premium_sg
                (
                  policy VARCHAR(64) NULL ,
				  rencnt INT NULL,
                  latest_endorsement INT NULL ,
                  gross_premium NUMERIC(15, 5) NULL ,
                  gross_premium_usd NUMERIC(15, 5) NULL ,
                  gross_net_usd NUMERIC(15, 5) NULL ,
                  gross_net NUMERIC(15, 5) NULL
                );

            INSERT  INTO #max_endorsement_and_gross_premium_sg
                    SELECT  pol.policy ,
							pol.rencnt ,
                            MAX(pol.endcnt) AS latest_endorsement ,
                            SUM(prem_c) AS gross_premium ,
                            SUM(prem_c * fx.ExchangeRate) AS gross_premium_usd ,
                            SUM(( prem_c - prem_t - com2_t - rfee_t - rtax_t
                                  - rstp_t - pstp - pfee - ptax )
                                * fx.ExchangeRate) AS gross_net_usd ,
                            SUM(prem_c - prem_t - com2_t - rfee_t - rtax_t
                                - rstp_t - pstp - pfee - ptax) AS gross_net
                    FROM    AW_SRC.premium_singapore.uwd132 t
                            JOIN AW_SRC.premium_singapore.uwm100 pol ON pol.policy = t.policy
                                                              AND pol.endcnt = t.endcnt
                            INNER JOIN EDW_PREPROD.dbo.[accumulation_policies_toprocess] AS [APT]
					                ON APT.policy = pol.policy 
					                AND APT.rencnt = pol.rencnt
                            LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES fx ON CurrencyCode = 'SGD'
                                                              AND ( SUBSTRING(CONVERT (VARCHAR(40), pol.TRNDAT, 112),
                                                              1, 4) + '/'
                                                              + SUBSTRING(CONVERT (VARCHAR(40), pol.TRNDAT, 112),
                                                              5, 2) = fx.ExchangeRateDate )
                    WHERE  APT.source_key = 5
                    AND ISNULL(pol.deleted_flag, 0) <> 1
                    AND ISNULL(t.deleted_flag, 0) <> 1	
                    GROUP BY pol.policy, pol.rencnt;


			DELETE	FROM EDW_PREPROD..accumulation_policies
			WHERE	policy_system = 'PRMSG'
					AND EXISTS 
					  (
						  SELECT 1
						  FROM EDW_PREPROD.dbo.accumulation_policies_toprocess AS APT
						  WHERE APT.source_key = 5
						  AND policy_number  = APT.policy COLLATE DATABASE_DEFAULT
					  );

            INSERT  INTO EDW_PREPROD..accumulation_policies
                    ( location_bkey ,
                      policy_number ,
                      horizon_reference_number ,
                      inception_date ,
                      expiry_date ,
                      AW_share ,
                      assured_name ,
                      producing_operation ,
                      attachment_point ,
                      line_of_business ,
                      underwriter_name ,
                      policy_currency ,
                      gross_premium_usd ,
                      gross_net_usd ,
                      gross_premium_orig ,
                      gross_net_orig ,
                      reinsurance_flag ,
                      release_flag ,
                      policy_system
                    )
                    SELECT  location_bkey ,
                            policy_number ,
                            horizon_reference_number ,
                            inception_date ,
                            expiry_date ,
                            AW_share ,
                            assured_name ,
                            producing_operation ,
                            attachment_point ,
                            line_of_business ,
                            underwriter_name ,
                            policy_currency ,
                            gross_premium_usd ,
                            0 AS gross_net_usd ,
                            gross_premium_orig ,
                            0 AS gross_net_orig ,
                            reinsurance_flag ,
                            release_flag ,
                            policy_system
                    FROM    ( SELECT    p.policy AS location_bkey ,
                                        p.policy AS policy_number ,
                                        '' AS horizon_reference_number ,
                                        ISNULL(comdat, TRNDAT) AS inception_date ,
                                        ISNULL(EXPDAT, DATEADD(DAY,30,TRNDAT)) AS expiry_date ,
                                        ( 100 - p.co_per ) AS AW_share ,
                                        name1 AS assured_name ,
                                        'SINGAST' AS producing_operation ,
                                        '' AS attachment_point ,
                                        p.poltyp AS line_of_business ,
                                        p.usrid AS underwriter_name ,
                                        curbil AS policy_currency ,
                                        prem.gross_premium_usd AS gross_premium_usd ,
                                --prem.gross_net_usd , -- descoped
                                        prem.gross_premium AS gross_premium_orig ,
                                --prem.gross_net AS gross_net_orig , -- descoped                               
                                        '' AS reinsurance_flag ,
                                        p.releas AS release_flag ,
                                        'PRMSG' AS policy_system
                              FROM      AW_SRC.premium_singapore.uwm100 p
                                        JOIN #max_endorsement_and_gross_premium_sg prem ON prem.policy = p.policy AND prem.rencnt = p.rencnt
                                                              AND p.endcnt = prem.latest_endorsement
                              WHERE   p.polsta != 'CA'
                                      AND p.EXPDAT > GETDATE() - ( 365 * 2 )
                                      AND ISNULL(p.deleted_flag, 0) != 1
                            ) AS a; 


    ----------------------------------------
    -- END SINGAPORE SECTION
    ----------------------------------------

    ----------------------------------------
    -- START GENIUS SECTION
    ----------------------------------------
    IF EXISTS ( SELECT  *
                FROM    tempdb.dbo.sysobjects
                WHERE   id = OBJECT_ID('tempdb.dbo.#genius_policies') )
        DROP TABLE #genius_policies;

    CREATE TABLE #genius_policies
    (
      location_bkey NVARCHAR(150) NULL,
      policy_number nvarchar(50) NULL,
      RelatedPolicyKey nvarchar(10) NULL,
      PolicyKey nvarchar(10) NULL,
      PolicyRecordType nvarchar(30) NULL,
      [horizon_reference_number] [VARCHAR](150) NULL,
      [inception_date] [DATETIME] NULL,
      [expiry_date] [DATETIME] NULL,
      [AW_share] [DECIMAL](12, 5) NULL,
      [assured_name] [VARCHAR](50) NULL,
      [producing_operation] [VARCHAR](10) NULL,
      [attachment_point] [VARCHAR](50) NULL,
      [line_of_business] [VARCHAR](50) NULL,
      [underwriter_name] [NVARCHAR](50) NULL,
      [policy_currency] [NVARCHAR](10) NULL,
      [gross_premium_usd] [MONEY] NULL,
      [gross_net_usd] [MONEY] NULL,
      [gross_premium_orig] [MONEY] NULL,
      [gross_net_orig] [MONEY] NULL,
      [reinsurance_flag] [NVARCHAR](10) NULL,
      [release_flag] [BIT] NULL,
      [policy_system] [VARCHAR](10) NULL
    );


	;WITH	currq AS 
	 ( SELECT  zuma.MAPORF,
			   MAX(zuco.COOGCU) AS Currency,
			   MAX(zuco.CORAAM) AS AttachmentPoint,
			   MAX(COEAEA) AS Rate,
			   CONVERT(DECIMAL(18, 2), MAX(zuco.CORAAM) * MAX(COEAEA)) AS AttachmentPointUSD
		FROM  SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco
			  INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma	ON MAMANU = COMANU AND MAMASE = COMASE
			  INNER JOIN DM_DataStandard.premium.accumulation_products AS AP				ON AP.poltyp = zuma.MAMAPC		
		WHERE CASE
				  WHEN (MAMAPC LIKE '%PROP%' OR MAMAPC LIKE '%mari%') AND COCTCO = 'OCC' THEN 1
				  WHEN MAMAPC LIKE '%CEAR%' AND COCTCO = 'PREM' THEN 1 ELSE 0
			  END = 1
			  AND zuma.MAMABN IN ( 'HNGKAST', 'SINGAST' )
			  AND AP.is_active = 1
			  AND AP.source_key = 2
		GROUP BY zuma.MAPORF
     ),

	 hoz_ref AS 
	 ( SELECT    mst.MAPORF AS Maporf ,
				 CASE	WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 9, 4))) = '0022' THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 14, 61)))
						WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 13, 4))) = '0022' THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 18, 61)))
				 END AS Horizon_ref
       FROM      SRC_GENIUS_DB.dbo.ZUMADF00_Master AS mst
				 INNER JOIN DM_DataStandard.premium.accumulation_products AS AP ON AP.source_key = 2 AND AP.poltyp = mst.MAMAPC 
                 INNER JOIN SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail AS Company ON mst.MAPNSN = Company.NCNACD
				 INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section AS sec ON mst.MAMANU = sec.SKMANU AND mst.MAMASE = sec.SKMASE
                 INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail AS secd ON sec.SKMANU = secd.SFMANU AND sec.SKMASE = secd.SFMASE AND sec.SKRKRS = secd.SFRKRS
				 INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage AS cov ON secd.SFMANU = cov.COMANU
																		  AND secd.SFMASE = cov.COMASE
																		  AND secd.SFRKRS = cov.CORKRS
																		  AND secd.SFSDSQ = cov.COSDSQ
                 INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 AS ced ON  cov.COMANU = ced.M0MANU
																  AND cov.COMASE = ced.M0MASE
																  AND cov.CORKRS = ced.M0RKRS
																  AND cov.COSDSQ = ced.M0SDSQ
																  AND cov.COCVSQ = ced.M0CVSQ
                 INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 AS ext ON ced.M0EDSG = ext.MYEDSG
                 INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine AS nrr ON cov.COCVNG = nrr.NRNRGU
		WHERE    1 = 1
				 AND cov.COCTCO = 'AFLD'
                 AND ((LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,9, 4))) = '0022') OR (LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,13, 4))) = '0022'))
                 AND mst.MAMABN IN ('HNGKAST','SINGAST')
				 AND ap.is_active = 1
	),

	trx AS 
	(SELECT		
                MAPORF ,
                MAMABN ,
                --E0MABN ,
                ZSE0.E0MANU + ZSE0.E0MASE PolicyCode ,
                SUM(E3E3A1) TransactionAmount ,
				GNS_Premium = SUM(CASE	WHEN E3E4CD = 0 AND ICRUREP.IAPRFG = 'Y' THEN E3E3A2 -- E3E3A1 = Original Currency, E3E3A2 = USD
                                        ELSE 0 END) ,
				GNS_Premium_orig = SUM(CASE WHEN E3E4CD = 0 AND ICRUREP.IAPRFG = 'Y' THEN E3E3A1 -- E3E3A1 = Original Currency, E3E3A2 = USD
                                        ELSE 0 END) ,                                                                  
				GNS_Acq = SUM(CASE WHEN E3E4CD = 0 AND IAAMCD IN ('BRK', 'NCB','PRG', 'MGT','COM', 'LIO','LIN' ) THEN E3E3A2 ELSE 0 END) ,
                GNS_net = SUM(CASE WHEN E3E4CD = 0 AND ICRUREP.IAPRFG = 'Y' THEN E3E3A2 ELSE 0 END)
                          + SUM(CASE WHEN E3E4CD = 0 AND IAAMCD IN ( 'BRK', 'NCB','PRG', 'MGT','COM', 'LIO','LIN' ) THEN E3E3A2 ELSE 0 END),
                GNS_net_orig = SUM(CASE WHEN E3E4CD = 0 AND ICRUREP.IAPRFG = 'Y' THEN E3E3A1 ELSE 0 END)
                          + SUM(CASE WHEN E3E4CD = 0 AND IAAMCD IN ('BRK', 'NCB','PRG', 'MGT','COM', 'LIO','LIN' ) THEN E3E3A1 ELSE 0 END)
	FROM      SRC_GENIUS_DB.dbo.ZSE1DF00_StatisticsHeaderAC ZSE1
              INNER JOIN SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader ZSE0
              INNER JOIN SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection ZSE2		ON ZSE0.E0E0CD = ZSE2.E2E0CD ON ZSE1.E1E0CD = ZSE0.E0E0CD
              RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ICRUREP_INCASRevenueCode ICRUREP
              RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount ZSE3 ON ICRUREP.IAAMCD = ZSE3.E3AMCD ON  ZSE2.E2E2CD = ZSE3.E3E2CD
																								AND ZSE2.E2E0CD = ZSE3.E3E0CD
              INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma ON E0MANU = MAMANU
                                                                  AND ZSE0.E0MASE = MAMASE
																  AND (CASE WHEN MAMAPC LIKE '%prop%' AND E0MABN = 'SNGLYD' THEN 0 ELSE 1 END= 1)
			  INNER JOIN DM_DataStandard.premium.accumulation_products AS AP ON AP.source_key = 2 AND AP.poltyp = zuma.MAMAPC
	WHERE     ZSE3.E3E3F1 <> N'2'
              AND zuma.MAMABN IN ('HNGKAST','SINGAST')
			  AND ap.is_active = 1
    GROUP BY  MAPORF ,
			  MAMABN ,
              ZSE0.E0MANU + ZSE0.E0MASE
	),
	rd_codes AS 
	( SELECT    
				zuma.MAPORF COLLATE Latin1_General_CI_AI AS PolicyNumber ,
                MAX(COALESCE(EDV.MZEDR1, ED.MYEDR1)) RD1Code
      FROM      SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection SS
				LEFT JOIN SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader ON E0E0CD = E2E0CD
                LEFT JOIN SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount SA ON SS.E2E0CD = SA.E3E0CD AND SS.E2E2CD = SA.E3E2CD
                LEFT JOIN SRC_GENIUS_DB.dbo.ZUM1DF00 SED ON	SED.M1E0CD = SS.E2E0CD	AND SED.M1E2CD = SS.E2E2CD
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 ED ON SED.M1EDSG = ED.MYEDSG -- This gets the E/D set needed to access E/D version
                LEFT JOIN SRC_GENIUS_DB.dbo.ZUMZDF00 EDV ON ED.MYEDSG = EDV.MZEDSG
															AND ED.MYEDSA = EDV.MZEDSA
															AND EDV.MZVENM = SS.E2CVEN  -- Match E/D version endorsement number to Stats section
				LEFT JOIN SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting ON E3E0CD = E5E0CD AND E5E6CD = E3E6CD
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma ON ss.E2MANU = MAMANU AND ss.E2MASE = MAMASE
				INNER JOIN DM_DataStandard.premium.accumulation_products AS AP ON AP.poltyp = zuma.MAMAPC
	WHERE		SS.E2CTCO = 'PREM'
                AND COALESCE(EDV.MZEDR1, ED.MYEDR1) <> ''
                AND zuma.MAMABN IN ('HNGKAST','SINGAST' )
                AND AP.is_active = 1
				AND AP.source_key = 2
	GROUP BY	zuma.MAPORF COLLATE Latin1_General_CI_AI
    ) 
    -- Insert both policies and submissions into our temporary table
    INSERT INTO #genius_policies
            ( location_bkey ,
              policy_number ,
              RelatedPolicyKey ,
              PolicyKey ,
              PolicyRecordType ,
              horizon_reference_number ,
              inception_date ,
              expiry_date ,
              AW_share ,
              assured_name ,
              producing_operation ,
              attachment_point ,
              line_of_business ,
              underwriter_name ,
              policy_currency ,
              gross_premium_usd ,
              gross_net_usd ,
              gross_premium_orig ,
              gross_net_orig ,              
              reinsurance_flag ,
              release_flag ,
              policy_system
            )
     SELECT DISTINCT
                    COALESCE(Horizon_ref, LTRIM(RTRIM(zuma.MAPORF)), 'Uncoded') AS location_bkey ,
                    LTRIM(RTRIM(zuma.MAPORF)) policy_number ,
                    zuma.MAMARM + zuma.MAMARS AS RelatedPolicyKey ,
                    zuma.MAMANU + zuma.MAMASE AS PolicyKey ,
                    CASE WHEN zuma.MAMAI1 = '1' THEN 'Policy' ELSE 'Submission/Quote' END AS PolicyRecordType ,
                    ISNULL(hoz_ref.Horizon_ref, 'Uncoded') AS horizon_reference_number ,
                    EDW_Staging.dbo.udfOconv(MAICDT) inception_date ,
                    EDW_Staging.dbo.udfOconv(MAEKDT) expiry_date ,
                    zuma.MASRPC AW_share ,
                    LTRIM(RTRIM(NANANM)) assured_name ,
                    CASE WHEN zuma.MAMABN = 'SINGAST' THEN 'SIN'
                         WHEN zuma.MAMABN = 'HNGKAST' THEN 'HKG'
                    END AS producing_operation ,
                    ISNULL(currq.AttachmentPointUSD, 0.0) AS attachment_point ,
                    SFC1CD line_of_business ,
                    EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(DPDPDS, 'Uncoded') underwriter_name ,
                    currq.Currency policy_currency ,
                    ISNULL(trx.GNS_Premium, 0) gross_premium_usd ,
                    ISNULL(trx.GNS_net, 0) gross_net_usd ,
                    ISNULL(trx.GNS_Premium_orig, 0) gross_premium_orig ,
                    ISNULL(trx.GNS_net_orig, 0) gross_net_orig ,                    
                    RD1Code reinsurance_flag ,
                    '' release_flag ,
                    'GENIUS' policy_system
            FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
					INNER JOIN DM_DataStandard.premium.accumulation_products AS AP	ON AP.source_key = 2 AND AP.poltyp = zuma.MAMAPC AND AP.is_active = 1
                    LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON SKMANU = zuma.MAMANU AND SKMASE = zuma.MAMASE
                    LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON SFMANU = SKMANU AND SFMASE = zusk.SKMASE AND zusk.SKRKRS = zusf.SFRKRS
                    LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNADF00_Name znna ON NANACD = zuma.MAPNSN
                    LEFT OUTER JOIN trx ON trx.PolicyCode = zuma.MAMANU + zuma.MAMASE
                    LEFT OUTER JOIN currq ON currq.MAPORF = zuma.MAPORF
				    LEFT OUTER JOIN hoz_ref ON hoz_ref.Maporf = zuma.MAPORF
                    LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHDPDF00_Department zhdp ON zhdp.DPDPCD = zuma.MADPCD
					LEFT OUTER JOIN rd_codes ON rd_codes.PolicyNumber = zuma.MAPORF
            WHERE   zuma.MAMABN IN ('HNGKAST', 'SINGAST')
                    AND zusk.SKRECD = 'F05'
                    AND hoz_ref.Horizon_ref IS NOT NULL;

    -- Update AW signed line
	;WITH aw_signedline
	AS (
	SELECT	--DISTINCT
            LTRIM(RTRIM(MAPORF)) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
            MYENU1 AWSignedPercent
    FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master ,
            SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ,
            SRC_GENIUS_DB.dbo.ZUM0DF00 ,
            SRC_GENIUS_DB.dbo.ZUMYDF00
    WHERE   MAMANU = COMANU
            AND MAMASE = COMASE
            AND COMANU = M0MANU
            AND COMASE = M0MASE
            AND COCVSQ = M0CVSQ
            AND M0EDSG = MYEDSG
                  AND ( ( MAMAPC IN ( 'CASG', 'CASGU','CEAR','CEARSB')
                          AND COCTCO = 'PREM'
                          AND MYEDDC = 'prmdtl'
                        )
                        OR ( MAMAPC IN ( 'PROP', 'PROPSB' )
                             AND COCTCO = 'OCC'
                             AND MYEDDC = 'PBVG1P'
                           )
                      )
                  AND ( CONVERT(FLOAT, MYENU1) <> 0 )
	)

    UPDATE	gp
    SET		gp.AW_share = sl.AWSignedPercent
    FROM	#genius_policies gp    
			INNER JOIN aw_signedline AS sl ON gp.policy_number = sl.PolicyNumber
      
	  
	-- Additional patch to incorporate CEAR signed line logic:
    ;WITH signedpercent AS 
	(SELECT LTRIM(RTRIM(MAPORF)) COLLATE Latin1_General_CI_AI AS PolicyNumber,
			COCVPR AS AWSignedPercent
	FROM	SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
			INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage	ON	zuma.MAMANU = ZUCODF00_Coverage.COMANU
																AND zuma.MAMASE = ZUCODF00_Coverage.COMASE
																AND ZUCODF00_Coverage.COCTCO = 'INFO'
			WHERE MAMAPC IN ( 'CEAR', 'CEARSB' )
	)
	UPDATE	gp
	SET		gp.AW_share = sl.AWSignedPercent
	FROM	#genius_policies gp
			INNER JOIN signedpercent sl ON gp.policy_number = sl.PolicyNumber;

				
				  
    DELETE  EDW_PREPROD..accumulation_policies
    WHERE   policy_system = 'GENIUS';

    -- Insert policies
    INSERT  INTO EDW_PREPROD..accumulation_policies
            ( location_bkey ,
              policy_number ,
              horizon_reference_number ,
              inception_date ,
              expiry_date ,
              AW_share ,
              assured_name ,
              producing_operation ,
              attachment_point ,
              line_of_business ,
              underwriter_name ,
              policy_currency ,
              gross_premium_usd ,
              gross_net_usd ,
              gross_premium_orig ,
              gross_net_orig ,              
              reinsurance_flag ,
              release_flag ,
              policy_system
            )
     SELECT 
              location_bkey ,
              policy_number ,
              horizon_reference_number ,
              inception_date ,
              expiry_date ,
              AW_share ,
              assured_name ,
              producing_operation ,
              attachment_point ,
              line_of_business ,
              underwriter_name ,
              policy_currency ,
              gross_premium_usd ,
              gross_net_usd ,
              gross_premium_orig ,
              gross_net_orig ,
              reinsurance_flag ,
              1 AS release_flag ,
              policy_system
     FROM #genius_policies
     WHERE PolicyRecordType = 'Policy'

    -- Insert submissions that do not have policies yet
    -- Note no aggregation here
    INSERT  INTO EDW_PREPROD..accumulation_policies
            ( location_bkey ,
              policy_number ,
              horizon_reference_number ,
              inception_date ,
              expiry_date ,
              AW_share ,
              assured_name ,
              producing_operation ,
              attachment_point ,
              line_of_business ,
              underwriter_name ,
              policy_currency ,
              gross_premium_usd ,
              gross_net_usd ,
              gross_premium_orig ,
              gross_net_orig ,              
              reinsurance_flag ,
              release_flag ,
              policy_system
            )
     SELECT 
              location_bkey ,
              policy_number ,
              horizon_reference_number ,
              inception_date ,
              expiry_date ,
              AW_share ,
              assured_name ,
              producing_operation ,
              attachment_point ,
              line_of_business ,
              underwriter_name ,
              policy_currency ,
              gross_premium_usd ,
              gross_net_usd ,
              gross_premium_orig ,
              gross_net_orig ,
              reinsurance_flag ,
              1 AS release_flag ,
              policy_system
     FROM #genius_policies
     WHERE PolicyRecordType != 'Policy'
     AND RelatedPolicyKey NOT IN (SELECT DISTINCT PolicyKey FROM #genius_policies WHERE PolicyRecordType = 'Policy')
     AND RelatedPolicyKey != ''

    ----------------------------------------
    -- END GENIUS SECTION
    ----------------------------------------
	DELETE dbo.accumulation_policies WHERE policy_number = 'x'

INSERT INTO dbo.accumulation_policies
        ( location_bkey ,
          policy_number ,
          horizon_reference_number ,
          inception_date ,
          expiry_date ,
          AW_share ,
          assured_name ,
          producing_operation ,
          attachment_point ,
          line_of_business ,
          underwriter_name ,
          policy_currency ,
          gross_premium_usd ,
          gross_net_usd ,
          gross_premium_orig ,
          gross_net_orig ,
          reinsurance_flag ,
          release_flag ,
          policy_system
        )
VALUES  ( N'x' , -- location_bkey - nvarchar(150)
          N'x' , -- policy_number - nvarchar(50)
          '' , -- horizon_reference_number - varchar(150)
          '2016-01-01' , -- inception_date - datetime
          '2016-01-01' , -- expiry_date - datetime
          100.00 , -- AW_share - decimal
          '' , -- assured_name - varchar(50)
          '' , -- producing_operation - varchar(10)
          '' , -- attachment_point - varchar(50)
          '' , -- line_of_business - varchar(50)
          N'' , -- underwriter_name - nvarchar(50)
          N'HKD' , -- policy_currency - nvarchar(10)
          NULL , -- gross_premium_usd - money
          NULL , -- gross_net_usd - money
          NULL , -- gross_premium_orig - money
          NULL , -- gross_net_orig - money
          N'' , -- reinsurance_flag - nvarchar(10)
          1 , -- release_flag - bit
          'PRMHK'  -- policy_system - varchar(10)
        )

		/*Gather info for etl_controller*/
			
			      DECLARE @RowsFound INT = 0
			      SELECT @RowsFound = COUNT(*) FROM dbo.accumulation_policies
            SELECT  @v_rows_processed = @RowsFound--ROWCOUNT_BIG();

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
	

