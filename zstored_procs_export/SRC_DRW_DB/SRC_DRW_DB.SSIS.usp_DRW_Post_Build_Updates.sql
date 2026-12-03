-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_Post_Build_Updates


CREATE PROCEDURE SSIS.usp_DRW_Post_Build_Updates
AS /*****************************************************************************
	**		Name:	SSIS.usp_DRW_Post_Build_Updates
	**		Desc:	add description here
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
			* Purpose:	Conversion SP for d:\Darwin\50_DRW_POST_BUILD_UPDATES.sql
			* Created By: rmotiani
			* Created On: 07/24/2009
			* Modified by: rmotiani 12/03/2009: Per Request from TQ. Updates to MAP_CLM_EDW
			* Modified by: rmotiani 12/23/2009 Per request from geastaugh Lob fix for duplicate lob codes with different names in MAP_POLICY_DIRECT
			* Modified by: tpickrell 11/27/2012 Update proc for subid >= 1000000
			* Modified by: tpickrell 12/17/2012 Performance tune
				rmm					12/18/12	proc template, moved stats & index to top of proc temporarily
			12/31/12		tq			remove genius ceded
			01/02/2013		tq			fix risk loc details for c007958/001
			01/04/2013		tq			STAT Miscodes added
			01/30/2013		tp			Break up proc into pieces for performance
			02/04/2013		tp			Stat Miscodes added
			02/13/2013		tp			Remove stat creation
			02/15/2013		tp			Update program manager
			02/25/2013		GE			Removal of C1PY updates as part of the Defense Base Act update
			02/26/2013		rmm			old data fixes
			03/22/2013		rmm			MGM runoff policy U003758459/001 coded incorrectly with a  5m claim coming in.
			05/23/2013		tq			Updated fix for business type for PLCY_NBR = 'P013208/001' 
			07/10/2013		tq			Added DISTINCT to MAP_POLICY_SIF_OIF insert to avoid duplicates
			09/28/2013		tq			Added FINACIAL_LOB_FIX for TIRS
			09/30/2013		tq			Added If Exists for drop
			10/25/2013		tq			Fix product group for Aviation
			11/12/2013		tq			Fix Policy C010296/006 US Business Type
			12/02/2013		tp			Fix actuariallob for Aviation
			01/07/2014		tq			Add Surety Fix for Risk Location State
			01/10/2014		tq			Statutory Miscodes
			02/18/2014		tq			Terrorism Flag Updates INC0138888
			03/03/2014		tq			Fix Renewal flags on Submission
			04/21/2014		tap			Move mpd index rebuild to usp_DRW_Post_Build_RS_DIRECT_UNDERWRITING for performance optimiization
			04/22/2014		tap			move code from this proc to usp_DRW_Map_Policy_Direct_Update for Procede outward bridge
			06/03/2014		GE			Add manual update for AWAC/London Bermuda Aviation override to use London Branch but Bermuda (AWAC) Paper
			06/03/2014		tq			Add Program Indicator for Arachas
			08/13/2014		tq			Binder Lookups
			09/04/2014		VB			Progam Indicator Update Logic changed for ARACHAS
			10/07/2014		tq			Product Group Fix for Genius CEAR to be PROPERTY
			10/09/2014		tq			Remove Product Code filter for Binder Table
			11/04/2014		tq			Temporary Fix for TIRS Ceded Transactions on Assumed Contracts - set values to 0
			11/04/2014		tq			MAP TIME Fix
			11/05/2014		tq			OB Binder Lookup removed dupes - get current version
			11/25/2014		tq			Bermuda ReOrg - Update Business Type on Att PLCY EDW
			11/28/2014		RMG			Incorporated Streebo hotfix in load of EDW_PREPROD.dbo.LOOKUP_BINDER_GENIUS.
			                      Updated EDW_PREPROD.dbo.LOOKUP_BINDER_GENIUS too so that the MasterEPI fields
			                      in both tables have the same size.
				                    AccuRev 1082. INC0179886, CCB #4460.
			12/11/2014		tq			Bermuda ReOrg - PLCY_PROD_DEPT_CD  NOT IN ('C9','AVGA','AVAL','AVAS')
			02/02/2015		tq			MAP_POLICY_SIF_OIF update to be more specific from company and branch
			03/26/2015		tq			AWLL to AWAL
			04/10/2015		tq			post build update to set uncoded policy to be Uncoded rather than Healthcare
			04/13/2015		tq			Fix logic on TIRS Ceded switch to ISNULL(ad.doc_key,ad.doc_no)
			05/11/2015		tq			Fix logic on updates to renewal flag from Yes to Renewal referencing LOOKUP_RENEWAL_FIXES
			05/12/2015		tq			Fix US Trade Credit policies with no risk location data to get info from assured
			06/17/2015		tap			Remove total lawyers update to att_plcy_edw for dragon as done in proc usp_DRW_Att_Plcy_Drw_Map_Policy_DRW
			07/13/2015    RMG     Made TIRS Ceded Transactions update in SRC_DRW_DB.SSIS.usp_DRW_Post_Build_Updates
			                      use a temporary table rather than a subquery to improve performance.
                            AccuRev #1543. INC0218433, CCB #5306.	
			08/27/2015		tq			Fix C5B Issue with LOB names
			09/10/2015		tq			UMR Logic changes
			10/13/2015		tq			Add SINGAST to SIF OIF logic
			10/26/2015		tq			AAO Broker fixes
			10/26/2015		tq			Stat updates
			11/18/2015		tq			SIF/OIF include Property
			12/23/2015		tq			Stat updates
			01/15/2016		tq			Issuance dates - remove filter on EYAWST
			05/09/2016		tq			Broker Zone Fixes - address
			05/12/2016		tq			PUC Fixes - MPD
			06/14/2016		tq			TIRS Zeroing out values - change to logic for ceded transactions
			06/18/2016		tq			NYFTZ - Fixes for US Statutory Reporting
			06/21/2016		tq			Uncoded policy fix dept code
			06/24/2016		kb			Update OB and GEN master policy ccy lookup, requested by DD
			08/02/2016		kb			Update set AWAC_PCT for COT AR#2634
			09/26/2016		tq			NYFTZ - Fixes for US Statutory Reporting - lookup table
			10/04/2016		kb			SQL from Xuber to extract correct Master / Agreement Type from OB+
			10/20/2016		kb			Added MAX() on EPI to get the build running. Will investigate root cause.
			11/01/2016		GE			Added correction FOR policy TC16116/005
			12/07/2016		RMG			Moved the EDW_PREPROD.dbo.ATT_PLCY_EDW NYFTZ UPDATE to usp_DRW_Att_Plcy_Drw_Map_Policy_DRW.
			                      AR#3103, INC0333162, CCB #: 7897.
			02/02/2017		RMG			Added GPI field.
			                      AR#3272, INC0350215, CCB #: 8141.			                      
			04/12/2017		TP			Performance tune added policy_source to update queries
			04/13/2017		MG			update SD_ORIG_CURR in EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW
			04/13/2017		MG			added override prod dept code l03 for 3 ASIA policies
			10/24/2017		TP			Update BDM_Name in att_brkr_edw for dragon producers
			29/03/2018		KB			SD-24932 Update policy limit currency for OB
			05/09/2018		KB			EDW-1691 OB assumed/direct flag is not correct (INC0210377)
			13/09/2018		PC			EDW-1723 Fix country miscode on TradeCredit Policy
										Added this line to get through changes to Master on BitBucket
			18/06/2019		RMG			Added call to EDW_PREPROD.dbo.usp_load_LOOKUP_BINDER_WEBSURE.
			                                                EDW-3271
			10/9/2019		TP			Delete any duplicate brokers created for edw2 that already exists from edw1 build
			
			02/10/2020      DP          aded logic to populate occ_retention column      
			7/5/2021		TP			Remove rs_ri_acct updates as they are now processed earlier in the build
			04/10/2023		RMG			Moved the population of EDW_PREPROD.dbo.LOOKUP_BINDER_OB to it's own proc in edw_staging as part of OB EDW2.
			11/04/2025		VG			DENG-270: Performance optimization
	******************************************************************************/

    SET NOCOUNT ON;
    --SET ANSI_WARNINGS OFF 
	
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
			
        UPDATE att
			SET att.POLICY_SUBPRODUCT = x.LOOKUP_POLICY_SUBPRODUCT 
		FROM EDW_PREPROD.dbo.ATT_PLCY_EDW att 
		CROSS APPLY (
			SELECT TOP 1 LOOKUP_POLICY_SUBPRODUCT = lk.POLICY_SUBPRODUCT
			FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp
			INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_LOB lob ON lob.BE_ID = mp.PLCY_LOB
			INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_TYPE ty ON ty.BE_ID = mp.PLCY_TYPE
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_SUBPRODUCT lk ON lk.LOB_CD COLLATE DATABASE_DEFAULT = lob.PLCY_LOB_CD
			WHERE   mp.policy_source = 'DRAGON'
				AND lk.POLICY_SUBPRODUCT IS NOT NULL
				AND mp.MSTR_PLCY_CD = att.MSTR_PLCY_CD
			) x
		WHERE att.POLICY_SOURCE = 'DRAGON' 
			AND att.POLICY_SUBPRODUCT IS NULL

	/********************************
	Update to MAP_POLICY_DIRECT

	*********************************/
	-- stat report zipcode fixes

        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     ASSRD_POSTAL_CD = ASSRD_ADDR_5
        WHERE   PLCY_NBR IN ( 'C006799/003', 'C007280/003', 'C009325/002',
                              'C009526/001', 'C011403/001', 'C011835/001',
                              'C011961/001', 'C012269/001', 'C012282/001' )
                AND ASSRD_ADDR_5 <> 'Uncoded'
                AND ASSRD_POSTAL_CD = 'Uncoded'
                AND policy_source = 'GENIUS'
				AND ASSRD_POSTAL_CD != ASSRD_ADDR_5;


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     ASSRD_POSTAL_CD = RIGHT(ASSRD_ADDR_2, 5) ,
                ASSRD_ADDR_5 = RIGHT(ASSRD_ADDR_2, 5)
        WHERE   PLCY_NBR IN ( 'C007280/003' )
                AND ASSRD_POSTAL_CD = 'Uncoded'
                AND policy_source = 'GENIUS';


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     ASSRD_POSTAL_CD = RIGHT(ASSRD_ADDR_3, 5) ,
                ASSRD_ADDR_5 = RIGHT(ASSRD_ADDR_3, 5)
        WHERE   PLCY_NBR IN ( 'U006294301/001' )
                AND ASSRD_POSTAL_CD = 'Uncoded'
                AND policy_source = 'GENIUS';


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     ASSRD_POSTAL_CD = SUBSTRING(ASSRD_ADDR_3,CHARINDEX('TX ', ASSRD_ADDR_3, 1) + 3, 5) ,
                ASSRD_ADDR_5 = SUBSTRING(ASSRD_ADDR_3,CHARINDEX('TX ', ASSRD_ADDR_3, 1) + 3, 5)
        WHERE   ASSRD_ADDR_3 LIKE '%TX 7%'
                AND ASSRD_POSTAL_CD = 'Uncoded'
                AND policy_source = 'GENIUS';


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     ASSRD_POSTAL_CD = SUBSTRING(ASSRD_ADDR_2, CHARINDEX('TX ', ASSRD_ADDR_2, 1) + 3, 5) ,
                ASSRD_ADDR_5 = SUBSTRING(ASSRD_ADDR_2, CHARINDEX('TX ', ASSRD_ADDR_2, 1) + 3, 5)
        WHERE   ASSRD_ADDR_2 LIKE '%TX 7%'
                AND ASSRD_POSTAL_CD = 'Uncoded'
                AND policy_source = 'GENIUS';


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     ASSRD_ST = 'TEXAS'
        WHERE   ASSRD_ADDR_2 LIKE '%TX 7%'
                AND ASSRD_ST = 'Uncoded'
                AND policy_source = 'GENIUS';


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     ASSRD_ST = 'TEXAS'
        WHERE   ASSRD_ADDR_3 LIKE '%TX 7%'
                AND ASSRD_ST = 'Uncoded'
                AND policy_source = 'GENIUS';


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     ASSRD_ST = 'TEXAS'
        WHERE   ASSRD_ADDR_4 LIKE '%TX%'
                AND ASSRD_ST = 'Uncoded'
                AND policy_source = 'GENIUS';


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     ASSRD_ST = 'OKLAHOMA'
        WHERE   ASSRD_ADDR_4 = 'OK'
                AND ASSRD_ST = 'Uncoded'
                AND policy_source = 'GENIUS';


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     ASSRD_ST = 'NEW YORK'
        WHERE   ASSRD_ADDR_4 = 'NY'
                AND ASSRD_ST = 'Uncoded'
                AND policy_source = 'GENIUS';


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     ASSRD_ST = 'TEXAS'
        WHERE   PLCY_NBR IN ( 'C006799/003', 'C007280/003', 'C009325/002',
                              'C009526/001', 'C011403/001', 'C011835/001',
                              'C011961/001', 'C012269/001', 'C012282/001' )
                AND ASSRD_ST = 'Uncoded'
                AND policy_source = 'GENIUS';


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     ASSRD_POSTAL_CD = LEFT(ASSRD_ADDR_5, 5)
        WHERE   ASSRD_ADDR_5 <> 'Uncoded'
                AND ASSRD_POSTAL_CD = 'Uncoded'
                AND policy_source = 'GENIUS';


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     ASSRD_POSTAL_CD = '60603'
        WHERE   PLCY_NBR IN ( '5060-0163/380021' )
                AND policy_source = 'DRAGON';

        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     ASSRD_POSTAL_CD = '54912'
        WHERE   PLCY_NBR IN ( '0305-0847/367860' )
                AND policy_source = 'DRAGON';


        UPDATE	pol
		SET		pol.ASSRD_ST = st.[State Name]
		FROM	EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol
		JOIN	EDW_PREPROD.dbo.LOOKUP_POLICY_STATE st ON st.[State Code] = pol.ASSRD_ADDR_4
		WHERE	pol.policy_source = 'GENIUS'
				AND (ASSRD_ST != st.[State Name] OR ASSRD_ST IS NULL)


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     ASSRD_ST = 'CALIFORNIA' ,
                ASSRD_POSTAL_CD = '94080' ,
                ASSRD_ADDR_3 = 'South San Francisco'
        WHERE   PLCY_NBR = 'C009534/001'
                AND policy_source = 'GENIUS';

	---Added by TQ 12/30/2009

        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     ASSRD_ANN_REV = '1534000000.00' ,
                ASSRD_MKT_CAP = '2824000000.00' ,
                ASSURED_TOTAL_REVENUE = '1534000000.00' ,
                ASSRD_NAIC = '524210'
        WHERE   ASSRD_CD = 'ARTH0003'
                AND policy_source = 'GENIUS';

	---Added by tquinn on 01/13/2010

        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     NYFTZ = ( SELECT    BE_ID
                          FROM      EDW_PREPROD.dbo.ATT_NYFTZ
                          WHERE     NYFTZ_CODE = 'NYFTZ'
                                    AND END_DATE = '12/31/9999'
                        )
        WHERE   PLCY_NBR IN ( SELECT    PLCY_NBR
                              FROM      EDW_PREPROD.dbo.LOOKUP_STAT_NYFTZ_FIX )
                AND policy_source in ('DRAGON','GENIUS');


        UPDATE  EDW_PREPROD.dbo.ATT_BRKR
        SET     DRBROKERTYPE = 'Wholesale'
        WHERE   DRBROKERTYPE = 'Wholesaler';


        UPDATE  EDW_PREPROD.dbo.ATT_BRKR
        SET     DRBROKERTYPE = 'Retail'
        WHERE   DRBROKERTYPE = 'Retailer';


        UPDATE  EDW_PREPROD.dbo.ATT_BRKR
        SET     DRBROKERTYPE = 'MGA'
        WHERE   DRBROKERTYPE = 'Program Administration';


        UPDATE  EDW_PREPROD.dbo.ATT_BRKR
        SET     DRBROKERTYPE = t.BrokerType COLLATE DATABASE_DEFAULT
        FROM    EDW_PREPROD.dbo.ATT_BRKR b
                INNER JOIN EDW_Staging.dbo.MAP_CRM_Broker_Types t ON b.BRKR_CD = t.Broker_Code COLLATE DATABASE_DEFAULT
        WHERE   b.DRBROKERTYPE <> t.BrokerType COLLATE DATABASE_DEFAULT;


        UPDATE  EDW_PREPROD.dbo.DRG_V_DW_EXPOSURES
        SET     EDW_PolicyNumber = '50600075/357520'
        WHERE   EDW_PolicyNumber = '5060 0075/357520';


        TRUNCATE TABLE EDW_PREPROD.dbo.TMP_PROPLIMITS;

        INSERT  INTO EDW_PREPROD.dbo.TMP_PROPLIMITS
                SELECT  pol.PLCY_NBR ,
                        cov.COV_TYPE ,
                        LEFT(cov.COV_CD, LEN(cov.COV_CD) - 6) AS Layer ,
                        cov.COV_LIMIT_AMT AS limit ,
                        cov.COV_LIMIT_USD AS limitusd ,
                        cov.COV_DED1 AS partof ,
                        cov.COV_DED1_USD AS partofusd ,
                        cov.COV_DED2 AS attachment ,
                        cov.COV_DED2_USD AS attachmentusd ,
                        cov.COV_EXCH_RT AS exchangerate
                FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol ,
                        EDW_PREPROD.dbo.ATT_COV_EDW cov
                WHERE   pol.COV = cov.BE_ID
                        AND pol.PLCY_PROD_DEPT_NAME = 'Property'
                        AND pol.BRCH_GRP_NAME = 'USA'
                        AND COV_TYPE = 'Occurrence';

	/***********************
	added by rmotiani 11/03/2010: some limit amounts are in USD causing failure to update below
	***********************/

        UPDATE  EDW_PREPROD.dbo.TMP_PROPLIMITS
        SET     limit = '0'
        WHERE   limit IS NOT NULL
                AND ISNUMERIC(limit) = 0;
		
        UPDATE  EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW
        SET     OCC_LIMIT = pl.limit ,
                OCC_PART_OF = pl.partof ,
                OCC_ATTACH = pl.attachment ,
                OCC_EXCH_RT = pl.exchangerate
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol ,
                EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd ,
                EDW_PREPROD.dbo.ATT_COV_EDW cov ,
                EDW_PREPROD.dbo.TMP_PROPLIMITS pl
        WHERE   pol.PLCY_SECT_DET = sd.BE_ID
                AND pol.COV = cov.BE_ID
                AND pol.PLCY_PROD_DEPT_NAME = 'Property'
                AND pol.BRCH_GRP_NAME = 'USA'
                AND pl.Layer = LEFT(sd.PLCY_SECT_DET_CD,
                                    LEN(sd.PLCY_SECT_DET_CD) - 3)
                AND ( sd.OCC_LIMIT + sd.OCC_PART_OF + sd.OCC_ATTACH ) = 0
                AND ( CONVERT(FLOAT, pl.limit) + CONVERT(FLOAT, pl.partof)
                      + CONVERT(FLOAT, pl.attachment) ) <> 0

		-- AR#2634
		;
			select temp_query.* into #tmp_awacPct from (
								   SELECT   MAPORF COLLATE Latin1_General_CI_AI PolicyNumber ,
											MAMANU + MAMASE PolicyCode ,
											SFMANU + SFMASE + SFRKRS + SFSDSQ SectionDetailCode ,
											MAX(zumy.MYENU1) AS AWAC_PCT ,
											MAMAPC ,
											MAX(zuco.COCTCO) AS COCTCO ,
											MIN(zuco.COCTCO) AS COCTCOMIN ,
											MAX(zumy.MYEDDC) MYEDDC ,
											MIN(zumy.MYEDDC) MYEDDCMAX
								   FROM     SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
											INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON MAMANU = SKMANU
																		  AND MAMASE = SKMASE
											INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON SKMANU = SFMANU
																		  AND SKMASE = SFMASE
																		  AND SKRKRS = SFRKRS
											INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON SFMANU = zuco.COMANU
																		  AND SFMASE = zuco.COMASE
																		  AND SFRKRS = CORKRS
																		  AND SFSDSQ = COSDSQ
																					--  AND zuco.COCTCO IN( 'PREM','INFO')
											INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
																		  AND zuco.COMASE = zum0.M0MASE
																		  AND zuco.CORKRS = zum0.M0RKRS
																		  AND zuco.COSDSQ = zum0.M0SDSQ
											INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
																		  AND MYEDDC IN (
																		  'PRMDTL',
																		  'PBVG1P',
																		  'PUED2P' )-- key 
								   WHERE    1 = 1
											AND zumy.MYENU1 <> 0.0
											AND zuma.MAMAPC NOT LIKE 'CEAR%'
								   GROUP BY MAPORF ,
											MAMANU + MAMASE ,
											SFMANU + SFMASE + SFRKRS + SFSDSQ ,
											MAMAPC
						-- CEAR ONLY
								   UNION ALL
								   SELECT   MAPORF COLLATE Latin1_General_CI_AI PolicyNumber ,
											MAMANU + MAMASE PolicyCode ,
											SFMANU + SFMASE + SFRKRS + SFSDSQ SectionDetailCode ,
											MAX(COCVPR) AS AWAC_PCT ,
											MAMAPC ,
											MAX(zuco.COCTCO) AS COCTCO ,
											MIN(zuco.COCTCO) AS COCTCOMIN ,
											MAX(zumy.MYEDDC) MYEDDC ,
											MIN(zumy.MYEDDC) MYEDDCMAX
								   FROM     SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
											INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON MAMANU = SKMANU
																		  AND MAMASE = SKMASE
											INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON SKMANU = SFMANU
																		  AND SKMASE = SFMASE
																		  AND SKRKRS = SFRKRS
											INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON SFMANU = zuco.COMANU
																		  AND SFMASE = zuco.COMASE
																		  AND SFRKRS = CORKRS
																		  AND SFSDSQ = COSDSQ
																		  AND zuco.COCTCO IN (
																		  'INFO' )
											INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
																		  AND zuco.COMASE = zum0.M0MASE
																		  AND zuco.CORKRS = zum0.M0RKRS
																		  AND zuco.COSDSQ = zum0.M0SDSQ
											INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
																		  AND MYEDDC IN (
																		  'PRMDTL',
																		  'PBVG1P',
																		  'PUED2P' )-- key 
								   WHERE    1 = 1
											AND COCVPR <> 0.0
											AND zuma.MAMAPC LIKE 'CEAR%'
								   GROUP BY MAPORF ,
											MAMANU + MAMASE ,
											SFMANU + SFMASE + SFRKRS + SFSDSQ ,
											MAMAPC
			) temp_query

            UPDATE  psd
            SET     psd.AWAC_PCT_TOTAL = awacPct.AWAC_PCT
            FROM    EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW psd
                    INNER JOIN #tmp_awacPct awacPct ON awacPct.SectionDetailCode = psd.PLCY_SECT_DET_CD COLLATE DATABASE_DEFAULT;



	-- fix nyftz for openbox pols
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     NYFTZ = ( SELECT    BE_ID
                          FROM      EDW_PREPROD.dbo.ATT_NYFTZ
                          WHERE     END_DATE = '12/31/9999'
                                    AND NYFTZ_CODE = '-9999'
                        )
        WHERE   policy_source = 'OPENBOX'
                AND NYFTZ IS NULL;


	-- 31-Mar-2010 issue with broker
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     BRKR_ST = 'ILLINOIS'
        WHERE   BRKR_CD = 'SWET0011'
                AND BRKR_ST = 'Uncoded'
                AND policy_source = 'GENIUS';

	-- tom q fix renewal flags for renewal/retention reporting
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     RENEW_BUS = '25701484' ,
                RENEW_BUS_CD = 'Y' ,
                RENEW_BUS_NAME = 'Renewal'
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_RENEWAL_FIXES rn ON rn.PolicyNumber = mp.PLCY_NBR;

	-- dj 2010-08-17 issue with postal code being incorrect
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     BRKR_POSTAL_CD = BRKR_ADDR_LN_5
        WHERE   BRKR_CD = 'kerw0003'
                AND policy_source = 'GENIUS';


	/* --------------------------------
	TQ 2011-02-15
	Fix old policies missing Renewal Biz desc 
	as per Funmi
	----------------------------------*/
        UPDATE  pol
        SET     RENEW_BUS_NAME = CASE WHEN MAMANR = '1' THEN 'New Business' ELSE 'Renewal' END ,
                RENEW_BUS = CASE WHEN MAMANR = '1' THEN '24846404' ELSE '25701484' END ,
                RENEW_BUS_CD = CASE WHEN MAMANR = '1' THEN 'N' ELSE 'Y' END
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol ON pol.PLCY_NBR = zuma.MAPORF COLLATE DATABASE_DEFAULT
        WHERE   MAPORF IN ( 'C000063', 'C000063/002', 'C001429/001',
                            'P000282/003', 'P002779/001', 'P002969/001',
                            'P003310/001', 'P003703/001', 'P003870/001',
                            'P003962/001', 'P004162/002', 'P004210/002',
                            'P004211/002', 'P004797/001', 'P005217/001',
                            'P005572/001', 'P002901/001', 'C004157/002',
                            'P004590/002', 'P001233/002', 'P006049/001',
                            'P005991/001', 'P004072/001' ) and pol.policy_source = 'GENIUS';

	-- beth kelly claims loss run issue assured legal name showing blanks
	-- issue is that legal name is null
	-- so set to be co name
	-- tq 11-apr-2011
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     ASSRD_LEGAL_NM = ASSRD_NAME
        WHERE   ASSRD_LEGAL_NM IS NULL;


-- procede catch all to remove genius ceded policies
        DELETE  mpr
        FROM    EDW_PREPROD.dbo.MAP_POLICY_RI mpr
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.PLCY_NBR = mpr.PLCY_NBR
        WHERE   mpr.INCEPT__1 > '12/31/2012'
                AND attp.POLICY_SOURCE = 'GENIUS';
						
	-- TIRS Contract Financial LOB FIX
        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_TIRS_T2T9_CODES' )
            DROP TABLE EDW_PREPROD.dbo.LOOKUP_TIRS_T2T9_CODES;
		  
        SELECT DISTINCT
                CONVERT(VARCHAR(10), trty_no) + CONVERT(VARCHAR(10), tm.und_yr) COLLATE Latin1_General_CI_AI AS CONTRACT_NBR ,
                t2_code ,
                t9_code
        INTO    EDW_PREPROD.dbo.LOOKUP_TIRS_T2T9_CODES
        FROM    SRC_TIRS_DB.dbo.trty_master tm
                LEFT OUTER JOIN SRC_TIRS_DB.dbo.[xrf_sun_tcode_mappings] tc ON tm.rpt_ofc_cd = tc.rpt_ofc_cd
                                                              AND tm.sub_dept_key = tc.sub_dept_key
                                                              AND tm.und_yr = tc.und_yr;

        UPDATE  mc
        SET     FINANCIAL_LOB = t2t9.t2_code
        FROM    EDW_PREPROD.dbo.MAP_CONTRACT mc
                LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_TIRS_T2T9_CODES t2t9 ON t2t9.CONTRACT_NBR = mc.CONTRACT_NBR
        WHERE   mc.FINANCIAL_LOB IS NULL
                AND mc.PLCY_SRC = 'TIRS'
                AND mc.CONTRACT_NBR <> 'Not classified at this level';
		
-- TERRORISM FLAG UPDATES
        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'map_terr_flag' )
            DROP TABLE EDW_Staging.dbo.map_terr_flag;   
			
        SELECT  LTRIM(RTRIM(zuma.MAPORF)) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
                LTRIM(RTRIM(zuma.MAMANU)) + LTRIM(RTRIM(zuma.MAMASE)) AS PolicyCode ,
                LTRIM(RTRIM(zuma.MAMANU)) + LTRIM(RTRIM(zuma.MAMASE))
                + LTRIM(RTRIM(zuco.CORKRS)) + LTRIM(RTRIM(zuco.COSDSQ)) COLLATE Latin1_General_CI_AI AS SDCode ,
                CASE WHEN zumy.MYC103 = 'Y' THEN 'Yes'
                     ELSE 'No'
                END COLLATE Latin1_General_CI_AI AS TerrorismFlag
        INTO    EDW_Staging.dbo.map_terr_flag
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
                                                              AND zuma.MAMASE = zuco.COMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
        WHERE   1 = 1
                AND ( zuma.MAMAPC LIKE '%PROP%' )
                AND ( zuco.COCTCO = 'OCC' )
                AND MYC103 IN ( 'Y', 'N' ); 

        UPDATE  sd
        SET     PLCY_SD_FLG_6 = lkpterr.TerrorismFlag
        FROM    EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd
                INNER JOIN EDW_Staging.dbo.map_terr_flag lkpterr ON sd.PLCY_SECT_DET_CD = lkpterr.SDCode
        WHERE   1 = 1
                AND sd.PLCY_SD_FLG_6 <> lkpterr.TerrorismFlag;

-- END TERRORISM FLAG UPDATES

-- Submission Renewal Flag fix
--- Related Policies Fix
        UPDATE  mpdq
        SET     RENEW_BUS = mpd.RENEW_BUS ,
                RENEW_BUS_NAME = mpd.RENEW_BUS_NAME ,
                RENEW_BUS_CD = mpd.RENEW_BUS_CD
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN ( SELECT PolicyNumber ,
                                    RelatedPolicy
                             FROM   EDW_PREPROD.dbo.LOOKUP_RELATED_POLICIES rp
                           ) rp ON rp.PolicyNumber = mpd.PLCY_NBR
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpdq ON rp.RelatedPolicy = mpdq.PLCY_NBR
                                                              AND mpdq.PLCY_REC_TYPE_NAME = 'Quote'
        WHERE   mpd.policy_source = 'GENIUS' and mpd.PLCY_REC_TYPE_NAME = 'Policy'
                AND mpd.RENEW_BUS_NAME <> mpdq.RENEW_BUS_NAME;

--- Policy Stub Fix
        SELECT s1.PLCY_NBR AS SourcePolicyNumber ,
               s1.RENEW_BUS_NAME AS PolicyRenewal ,
               s1.RENEW_BUS ,
               s1.RENEW_BUS_CD ,
               s2.PLCY_NBR AS SubmissionNumber ,
               s2.RENEW_BUS_NAME AS SubmissionRenewal
        INTO   #temp_policy_stub
        FROM   EDW_PREPROD.dbo.MAP_POLICY_DIRECT s1
               INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT s2 ON s1.PLCY_NBR = SUBSTRING(s2.PLCY_NBR, 2, CHARINDEX('/', s2.PLCY_NBR) + 2)
        WHERE  s1.policy_source = 'GENIUS' AND s1.PLCY_REC_TYPE_NAME = 'Policy'
           AND s2.policy_source = 'GENIUS' AND s2.PLCY_REC_TYPE_NAME = 'Quote' 
		   AND s1.RENEW_BUS_NAME <> s2.RENEW_BUS_NAME

        UPDATE  mpd
        SET     RENEW_BUS_NAME = t1.PolicyRenewal ,
                RENEW_BUS_CD = t1.RENEW_BUS_CD ,
                RENEW_BUS = t1.RENEW_BUS
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN #temp_policy_stub t1 ON PLCY_NBR = t1.SubmissionNumber;
						   
-- Bermuda Aviation 2014-06-03
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     BRANCH = '7023960' ,
                BRANCH_CD = 'LONDON' ,
                BRANCH_NAME = 'AWAC London Branch'
        WHERE   PLCY_NBR = 'P020202/001'
                AND policy_source = 'GENIUS';
		
        UPDATE  EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING
        SET     TRANSACTION_BRANCH = '19764118'
        FROM    EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING T1
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT T2 ON T1.DIRECT_MASTER_POLICY = T2.BE_ID
        WHERE   T2.PLCY_NBR = 'P020202/001';	

-- End Aviation fix

-- Genius binder population refactored out to EDW_PREPROD.dbo.usp_load_LOOKUP_BINDER_GENIUS
	EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_BINDER_GENIUS;
        EXEC  EDW_PREPROD.dbo.usp_load_LOOKUP_BINDER_WEBSURE;

-- OB Binder
--Moved this to it's own proc in edw_staging as part of OB EDW2.
/*
        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_BINDER_OB;
        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_BINDER_OB
                SELECT DISTINCT
                        CONVERT(VARCHAR(50), pol.sPolicyReference) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
                        CONVERT(VARCHAR(50), tmpol.sTypeOfMasterPolicy) COLLATE Latin1_General_CI_AI PolicyType ,
                        CONVERT(VARCHAR(50), ISNULL(masterpol.sPolicyReference,
                                                    '')) COLLATE Latin1_General_CI_AI MasterPolicy ,
                        CONVERT(VARCHAR(50), pol.nYearOfAccount) COLLATE Latin1_General_CI_AI AS YOA ,
                        CONVERT(VARCHAR(50), ISNULL(bf.sBordereauFrequency, '')) COLLATE Latin1_General_CI_AI AS BordereauFrequency ,
                        MAX(ISNULL(CONVERT(DECIMAL(13, 2), ps.dMasterEPI), 0)) MasterEPI , -- Added MAX to resolve dupe issue a get the build running
                        c.SCCY AS EPI_CCY
                FROM    SRC_LLOYDS_DB.dbo.Policy pol
                        INNER JOIN SRC_LLOYDS_DB.dbo.PolicyFolder pf ON pf.lPolicyFolderKey = pol.lPolicyFolderKey
                        INNER JOIN SRC_LLOYDS_DB.dbo.TypeOfMasterPolicy tmpol ON tmpol.lTypeOfMasterPolicyKey = pol.lTypeofMasterPolicyKey      -- changed here to join to pol
                        LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.Policy masterpol ON pol.lMasterPolicyKey = masterpol.lPolicyKey
                        LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.BordereauFrequency bf ON bf.lBordereauFrequencyKey = pf.lBordereauFrequencyKey
                        LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.PolicySection ps ON ps.lPolicyActivityKey = pol.lActivePolicyActivityKey -- current version
                        LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS ON EIS.lInstanceKey = ps.lPolicySectionKey
                        LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON ESM.lEntityStateMemberKey = EIS.lEntityStateMemberKey
                        LEFT JOIN SRC_LLOYDS_DB.dbo.Currency c ON pf.lFolderCurrencyKey = c.LCURRENCYKEY
                WHERE   tmpol.lTypeOfMasterPolicyKey <> 1 -- not open market                     -- & potentially change to pol here if you want to exclude these OPM policies within Master folders.
				-- AND  pol.sPolicyReference = 'P09720L15B' -- PolNumbercausing dupes in PRD after Xuber fix
                GROUP BY pol.sPolicyReference ,
                        tmpol.sTypeOfMasterPolicy ,
                        masterpol.sPolicyReference ,
                        pol.nYearOfAccount ,
                        bf.sBordereauFrequency ,
                        c.SCCY;
*/

-- CEAR FIX

        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     PROD_GRP_NAME = 'PROPERTY' ,
                PROD_GRP_CD = 'PRO' ,
                PROD_GRP = '7085472'
        WHERE   PROD_DEPT_CD = 'CEAR'
                AND PROD_GRP_CD = 'CAS'
                AND policy_source in ('GENIUS','OPENBOX');

        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     PLCY_PROD_GRP_NAME = 'PROPERTY' ,
                PLCY_PROD_GRP_CD = 'PRO' ,
                PLCY_PROD_GRP = '7085472'
        WHERE   PROD_DEPT_CD = 'CEAR'
                AND PLCY_PROD_GRP_CD = 'CAS'
                AND policy_source in ('GENIUS','OPENBOX');

-- map time fix
        DELETE  FROM EDW_PREPROD.dbo.MAP_TIME
        WHERE   END_DATE <> '12/31/9999';
	
-- AWLL to AWAL BEGINS
-- MPD
		UPDATE mpd
		SET 
				INSRD = ttl.BE_ID,
				INSRD_NAME = ttl.BE_NAME,
				INSRD_REG = ttl.INSRD_REG,
				INSRD_CTRY = ttl.INSRD_CTRY,
				INSRD_ST = ttl.INSRD_ST,
				INSRD_NAIC = ttl.INSRD_NAIC,
				INSRD_LEGAL_NM = ttl.INSRD_LEGAL_NM,
				INSRD_ADDR_NM = ttl.INSRD_ADDR_NM,
				INSRD_ADDR = ttl.INSRD_ADDR,
				INSRED_POSTAL_CD = ttl.INSRED_POSTAL_CD,
				INSRD_FORTUNE_500 = ttl.INSRD_FORTUNE_500,
				INSRD_MKT_CAP = ttl.INSRD_MKT_CAP,
				INSRD_ANN_REV = ttl.INSRD_ANN_REV,
				INSRD_D_AND_B = ttl.INSRD_D_AND_B,
				INSRD_PHONE_NBR = ttl.INSRD_PHONE_NBR,
				INSRD_FAX_NBR = ttl.INSRD_FAX_NBR,
				INSRD_CD = ttl.INSRD_CD
		FROM	EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
		JOIN	EDW_Staging.dbo.MAP_LLOYDS_DELTA delta ON delta.MAPORF COLLATE DATABASE_DEFAULT = mpd.PLCY_NBR
		CROSS JOIN (
					SELECT TOP 1 *
					FROM EDW_PREPROD.dbo.ATT_INSRD
					WHERE INSRD_CD = 'AWAL' AND END_DATE = '12/31/9999'
				) ttl
		WHERE	mpd.policy_source = 'GENIUS'
				AND (
					COALESCE(mpd.INSRD, '') <> COALESCE(ttl.BE_ID, '') OR
					COALESCE(mpd.INSRD_NAME, '') <> COALESCE(ttl.BE_NAME, '') OR
					COALESCE(mpd.INSRD_REG, '') <> COALESCE(ttl.INSRD_REG, '') OR
					COALESCE(mpd.INSRD_CTRY, '') <> COALESCE(ttl.INSRD_CTRY, '') OR
					COALESCE(mpd.INSRD_ST, '') <> COALESCE(ttl.INSRD_ST, '') OR
					COALESCE(mpd.INSRD_NAIC, '') <> COALESCE(ttl.INSRD_NAIC, '') OR
					COALESCE(mpd.INSRD_LEGAL_NM, '') <> COALESCE(ttl.INSRD_LEGAL_NM, '') OR
					COALESCE(mpd.INSRD_ADDR_NM, '') <> COALESCE(ttl.INSRD_ADDR_NM, '') OR
					COALESCE(mpd.INSRD_ADDR, '') <> COALESCE(ttl.INSRD_ADDR, '') OR
					COALESCE(mpd.INSRED_POSTAL_CD, '') <> COALESCE(ttl.INSRED_POSTAL_CD, '') OR
					COALESCE(mpd.INSRD_FORTUNE_500, '') <> COALESCE(ttl.INSRD_FORTUNE_500, '') OR
					COALESCE(mpd.INSRD_MKT_CAP, '') <> COALESCE(ttl.INSRD_MKT_CAP, '') OR
					COALESCE(mpd.INSRD_ANN_REV, '') <> COALESCE(ttl.INSRD_ANN_REV, '') OR
					COALESCE(mpd.INSRD_D_AND_B, '') <> COALESCE(ttl.INSRD_D_AND_B, '') OR
					COALESCE(mpd.INSRD_PHONE_NBR, '') <> COALESCE(ttl.INSRD_PHONE_NBR, '') OR
					COALESCE(mpd.INSRD_FAX_NBR, '') <> COALESCE(ttl.INSRD_FAX_NBR, '') OR
					COALESCE(mpd.INSRD_CD, '') <> COALESCE(ttl.INSRD_CD, '')
				);

-- AWLL to AWAL ENDS

-- post build update to set uncoded policy to be Uncoded rather than Healthcare
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     PLCY_PROD_SECT_NAME = 'Uncoded' ,
                PLCY_PROD_DEPT_NAME = 'Uncoded'
        WHERE   BE_ID = '9033237';

-- US Trade Credit Fixes to update risk location data to match assured data BEGINS
        UPDATE  mpd
        SET     mpd.RISK_LOC_REG = reg.BE_ID ,
                mpd.RISK_LOC_REG_CD = reg.RISK_LOC_REG_CD ,
                mpd.RISK_LOC_REG_NAME = reg.BE_NAME ,
                mpd.RISK_LOC_CTRY = ctry.BE_ID ,
                mpd.RISK_LOC_CTRY_CD = ctry.RISK_LOC_CTRY_CD ,
                mpd.RISK_LOC_CTRY_NAME = ctry.BE_NAME ,
                mpd.RISK_LOC_ST = st.BE_ID ,
                mpd.RISK_LOC_ST_CD = st.RISK_LOC_ST_CD ,
                mpd.RISK_LOC_ST_NAME = st.BE_NAME
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
                LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_REG reg ON reg.BE_NAME = mpd.ASSRD_REG
                                                              AND reg.END_DATE = '12/31/9999'
                LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_ST st ON st.BE_NAME = mpd.ASSRD_ST
                                                              AND st.END_DATE = '12/31/9999'
                LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_CTRY ctry ON ctry.BE_NAME = mpd.ASSRD_CTRY
                                                              AND ctry.END_DATE = '12/31/9999'
        WHERE   1 = 1
                AND mpd.policy_source = 'GENIUS'
                AND mpd.BRCH_GRP_NAME = 'USA'
                AND mpd.PLCY_PROD_DEPT_NAME = 'Trade Credit'
                AND mpd.INCEPT__1 >= '01/01/2015'
                AND mpd.RISK_LOC_CTRY_CD = '-9999';

-- US Trade Credit Fixes to update risk location data to match assured data ENDS
-- C5B Issue fix
-- FIX for C5B mismatch between Dragon and Genius

        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     PLCY_LOB_CD = 'C5BRPP' ,
                LOB_CD = 'C5BRPP'
        WHERE   PLCY_LOB_CD = 'c5b'
                AND SECT_CD = 'C5B'
				AND POLICY_SOURCE in ('DRAGON','GENIUS');

-- FIX for C5B mismatch between Dragon and Genius ENDS

---------------------------------------
-- Post build update AAO Broker Data
---------------------------------------
        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'AAO_Fix_BrokerData' )
            DROP TABLE EDW_Staging.dbo.AAO_Fix_BrokerData;

-- Build AAO table
        SELECT  DISTINCT
                LTRIM(RTRIM(N8NACD)) AS CompanyCode ,
                LTRIM(RTRIM(N8AT04)) AS N8AT04 , -- SL License Nbr / Broker General 1
                LTRIM(RTRIM(N8AT05)) AS N8AT05 , -- SLA Nbr / Broker General 2
                GETDATE() AS TRANSACTION_DATE
        INTO    EDW_Staging.dbo.AAO_Fix_BrokerData
        FROM    SRC_GENIUS_DB.dbo.ZNN8DF00_AdditionalDetails
        WHERE   ( ( CONVERT(VARCHAR(10), N8AT01) + CONVERT(VARCHAR(10), N8NACD) ) IN (
                  SELECT    CONVERT(VARCHAR(10), MAX(N8AT01))
                            + CONVERT(VARCHAR(10), N8NACD)
                  FROM      SRC_GENIUS_DB.dbo.ZNN8DF00_AdditionalDetails COPY -- added by TQ Aug-11-2015 restrict to assureds
                            INNER JOIN EDW_PREPROD.dbo.ATT_BRKR brkr ON COPY.N8NACD  COLLATE Latin1_General_CI_AI = BRKR_CD
                                                              AND brkr.END_DATE = '12/31/9999'
                  WHERE     1 = 1
                            AND N8NUCD = 'AAO'
                  GROUP BY  N8NACD ) );

-- Run updates
-- update broker table
        UPDATE  brk
        SET     brk.BROKER_GENERAL_1 = fix.N8AT04 ,
                brk.BROKER_GENERAL_2 = fix.N8AT05
        FROM    EDW_PREPROD.dbo.ATT_BRKR_EDW brk
                INNER JOIN EDW_Staging.dbo.AAO_Fix_BrokerData fix ON fix.CompanyCode  COLLATE Latin1_General_CI_AI = BRKR_CD
                                                              AND END_DATE = '12/31/9999';

-- update mpd
        UPDATE  mpd
        SET     mpd.BROKER_GENERAL_1 = fix.N8AT04 ,
                mpd.BROKER_GENERAL_2 = fix.N8AT05
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_Staging.dbo.AAO_Fix_BrokerData fix ON fix.CompanyCode  COLLATE Latin1_General_CI_AI = mpd.BRKR_CD
                                                              AND mpd.END_DATE = '12/31/9999'
        WHERE   policy_source = 'GENIUS';
---------------------------------------
-- Post build update AAO Broker Data ** ENDS
---------------------------------------

-- STAT Updates 10-26-2015
        UPDATE  mpd
        SET     mpd.RISK_LOC_ST = rls.BE_ID ,
                mpd.RISK_LOC_ST_NAME = rls.BE_NAME ,
                mpd.RISK_LOC_ST_CD = rls.RISK_LOC_ST_CD
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                LEFT OUTER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_ST rls ON rls.RISK_LOC_ST_CD = 'ON'
                                                              AND rls.END_DATE = '12/31/9999'
        WHERE   PLCY_NBR IN ( '0308-9612/1228938', '0308-9612/1406491' )
                AND mpd.RISK_LOC_ST_CD = 'MISC'
                AND policy_source = 'DRAGON';

        UPDATE  mpd
        SET     mpd.RISK_LOC_ST = rls.BE_ID ,
                mpd.RISK_LOC_ST_NAME = rls.BE_NAME ,
                mpd.RISK_LOC_ST_CD = rls.RISK_LOC_ST_CD
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                LEFT OUTER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_ST rls ON rls.RISK_LOC_ST_CD = 'MO'
                                                              AND rls.END_DATE = '12/31/9999'
        WHERE   PLCY_NBR IN ( 'TC16116/004' )
                AND policy_source = 'GENIUS';

-- stat updates 12/23/2015

-- Uruguay
        UPDATE  mpd
        SET     mpd.RISK_LOC_CTRY = rlc.BE_ID ,
                mpd.RISK_LOC_CTRY_NAME = rlc.BE_NAME ,
                mpd.RISK_LOC_CTRY_CD = rlc.RISK_LOC_CTRY_CD ,
                mpd.RISK_LOC_ST = rls.BE_ID ,
                mpd.RISK_LOC_ST_NAME = rls.BE_NAME ,
                mpd.RISK_LOC_ST_CD = rls.RISK_LOC_ST_CD
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_CTRY rlc ON 1 = 1
                                                              AND rlc.BE_NAME = 'uruguay'
                                                              AND rlc.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_ST rls ON 1 = 1
                                                              AND rls.RISK_LOC_ST_CD = 'misc'
                                                              AND rls.END_DATE = '12/31/9999'
                                                              AND PLCY_NBR IN (
                                                              'TC23545/001',
                                                              'tm22891/001',
                                                              'TM17343/002' )
                                                              AND policy_source = 'GENIUS';

-- Brazil
        UPDATE  mpd
        SET     mpd.RISK_LOC_CTRY = rlc.BE_ID ,
                mpd.RISK_LOC_CTRY_NAME = rlc.BE_NAME ,
                mpd.RISK_LOC_CTRY_CD = rlc.RISK_LOC_CTRY_CD ,
                mpd.RISK_LOC_ST = rls.BE_ID ,
                mpd.RISK_LOC_ST_NAME = rls.BE_NAME ,
                mpd.RISK_LOC_ST_CD = rls.RISK_LOC_ST_CD
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_CTRY rlc ON 1 = 1
                                                              AND rlc.BE_NAME = 'brazil'
                                                              AND rlc.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_ST rls ON 1 = 1
                                                              AND rls.RISK_LOC_ST_CD = 'misc'
                                                              AND rls.END_DATE = '12/31/9999'
                                                              AND PLCY_NBR IN (
                                                              'TC23502/001',
                                                              'TC23786/001',
                                                              'TC23760/001',
                                                              'TC24227/001',
                                                              'TC23188/001',
                                                              'TC23479/001' )
                                                              AND policy_source = 'GENIUS';

-- chile
        UPDATE  mpd
        SET     mpd.RISK_LOC_CTRY = rlc.BE_ID ,
                mpd.RISK_LOC_CTRY_NAME = rlc.BE_NAME ,
                mpd.RISK_LOC_CTRY_CD = rlc.RISK_LOC_CTRY_CD ,
                mpd.RISK_LOC_ST = rls.BE_ID ,
                mpd.RISK_LOC_ST_NAME = rls.BE_NAME ,
                mpd.RISK_LOC_ST_CD = rls.RISK_LOC_ST_CD
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_CTRY rlc ON 1 = 1
                                                              AND rlc.BE_NAME = 'chile'
                                                              AND rlc.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_ST rls ON 1 = 1
                                                              AND rls.RISK_LOC_ST_CD = 'misc'
                                                              AND rls.END_DATE = '12/31/9999'
                                                              AND PLCY_NBR IN (
                                                              'TC22891-101/001',
                                                              'TC22891-104/001',
                                                              'TC22891-105/001',
                                                              'TC23035/001' )
                                                              AND policy_source = 'GENIUS';

-- peru
        UPDATE  mpd
        SET     mpd.RISK_LOC_CTRY = rlc.BE_ID ,
                mpd.RISK_LOC_CTRY_NAME = rlc.BE_NAME ,
                mpd.RISK_LOC_CTRY_CD = rlc.RISK_LOC_CTRY_CD ,
                mpd.RISK_LOC_ST = rls.BE_ID ,
                mpd.RISK_LOC_ST_NAME = rls.BE_NAME ,
                mpd.RISK_LOC_ST_CD = rls.RISK_LOC_ST_CD
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_CTRY rlc ON 1 = 1
                                                              AND rlc.BE_NAME = 'peru'
                                                              AND rlc.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_ST rls ON 1 = 1
                                                              AND rls.RISK_LOC_ST_CD = 'misc'
                                                              AND rls.END_DATE = '12/31/9999'
                                                              AND PLCY_NBR IN (
                                                              'TC22891-103/001',
                                                              'TC22891-106/001' )
                                                              AND policy_source = 'GENIUS';
-- mexico
        UPDATE  mpd
        SET     mpd.RISK_LOC_CTRY = rlc.BE_ID ,
                mpd.RISK_LOC_CTRY_NAME = rlc.BE_NAME ,
                mpd.RISK_LOC_CTRY_CD = rlc.RISK_LOC_CTRY_CD ,
                mpd.RISK_LOC_ST = rls.BE_ID ,
                mpd.RISK_LOC_ST_NAME = rls.BE_NAME ,
                mpd.RISK_LOC_ST_CD = rls.RISK_LOC_ST_CD
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_CTRY rlc ON 1 = 1
                                                              AND rlc.BE_NAME = 'mexico'
                                                              AND rlc.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_ST rls ON 1 = 1
                                                              AND rls.RISK_LOC_ST_CD = 'misc'
                                                              AND rls.END_DATE = '12/31/9999'
                                                              AND PLCY_NBR IN (
                                                              'TC23501-101/001' )
                                                              AND policy_source = 'GENIUS';

-- honduras
        UPDATE  mpd
        SET     mpd.RISK_LOC_CTRY = rlc.BE_ID ,
                mpd.RISK_LOC_CTRY_NAME = rlc.BE_NAME ,
                mpd.RISK_LOC_CTRY_CD = rlc.RISK_LOC_CTRY_CD ,
                mpd.RISK_LOC_ST = rls.BE_ID ,
                mpd.RISK_LOC_ST_NAME = rls.BE_NAME ,
                mpd.RISK_LOC_ST_CD = rls.RISK_LOC_ST_CD
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_CTRY rlc ON 1 = 1
                                                              AND rlc.BE_NAME = 'honduras'
                                                              AND rlc.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_ST rls ON 1 = 1
                                                              AND rls.RISK_LOC_ST_CD = 'misc'
                                                              AND rls.END_DATE = '12/31/9999'
                                                              AND PLCY_NBR IN (
                                                              'TC16116/004',
                                                              'TC16116/005' )
                                                              AND policy_source = 'GENIUS';

-- israel
        UPDATE  mpd
        SET     mpd.RISK_LOC_CTRY = rlc.BE_ID ,
                mpd.RISK_LOC_CTRY_NAME = rlc.BE_NAME ,
                mpd.RISK_LOC_CTRY_CD = rlc.RISK_LOC_CTRY_CD ,
                mpd.RISK_LOC_ST = rls.BE_ID ,
                mpd.RISK_LOC_ST_NAME = rls.BE_NAME ,
                mpd.RISK_LOC_ST_CD = rls.RISK_LOC_ST_CD
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_CTRY rlc ON 1 = 1
                                                              AND rlc.BE_NAME = 'israel'
                                                              AND rlc.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_ST rls ON 1 = 1
                                                              AND rls.RISK_LOC_ST_CD = 'misc'
                                                              AND rls.END_DATE = '12/31/9999'
                                                              AND PLCY_NBR IN (
                                                              'TC18501/003' )
                                                              AND policy_source = 'GENIUS';

-- colombia
        UPDATE  mpd
        SET     mpd.RISK_LOC_CTRY = rlc.BE_ID ,
                mpd.RISK_LOC_CTRY_NAME = rlc.BE_NAME ,
                mpd.RISK_LOC_CTRY_CD = rlc.RISK_LOC_CTRY_CD ,
                mpd.RISK_LOC_ST = rls.BE_ID ,
                mpd.RISK_LOC_ST_NAME = rls.BE_NAME ,
                mpd.RISK_LOC_ST_CD = rls.RISK_LOC_ST_CD
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_CTRY rlc ON 1 = 1
                                                              AND rlc.BE_NAME = 'colombia'
                                                              AND rlc.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_ST rls ON 1 = 1
                                                              AND rls.RISK_LOC_ST_CD = 'misc'
                                                              AND rls.END_DATE = '12/31/9999'
                                                              AND PLCY_NBR IN (
                                                              'TC22438/001',
                                                              'TC22765/001',
                                                              'TC23189/001',
                                                              'TC24200/001' )
                                                              AND policy_source = 'GENIUS';

-- ecuador
        UPDATE  mpd
        SET     mpd.RISK_LOC_CTRY = rlc.BE_ID ,
                mpd.RISK_LOC_CTRY_NAME = rlc.BE_NAME ,
                mpd.RISK_LOC_CTRY_CD = rlc.RISK_LOC_CTRY_CD ,
                mpd.RISK_LOC_ST = rls.BE_ID ,
                mpd.RISK_LOC_ST_NAME = rls.BE_NAME ,
                mpd.RISK_LOC_ST_CD = rls.RISK_LOC_ST_CD
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_CTRY rlc ON 1 = 1
                                                              AND rlc.BE_NAME = 'ecuador'
                                                              AND rlc.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_RISK_LOC_ST rls ON 1 = 1
                                                              AND rls.RISK_LOC_ST_CD = 'misc'
                                                              AND rls.END_DATE = '12/31/9999'
                                                              AND PLCY_NBR IN (
                                                              'TC19907/002' )
                                                              AND policy_source = 'GENIUS';

------------------------
-- Broker Zone Issues
------------------------

-- Create Fix Table
        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'MAP_BROKER_ZONE_FIXES' )
            DROP TABLE EDW_Staging.dbo.MAP_BROKER_ZONE_FIXES;

-- Add records to table to fix
        SELECT  CompanyCode COLLATE Latin1_General_CI_AI BRKR_CD ,
                Zone AS BROKER_ZONE
        INTO    EDW_Staging.dbo.MAP_BROKER_ZONE_FIXES
        FROM    EDW_Staging.dbo.MAP_DRW_BROKER dbb
                INNER JOIN EDW_PREPROD.dbo.ATT_BRKR_EDW attb ON attb.BRKR_CD = dbb.CompanyCode COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND attb.BROKER_ZONE <> dbb.Zone COLLATE Latin1_General_CI_AI; 

-- UPDATE records to be fixed
        UPDATE  attb
        SET     BROKER_ZONE = fix.BROKER_ZONE
        FROM    EDW_PREPROD.dbo.ATT_BRKR_EDW attb
                INNER JOIN EDW_Staging.dbo.MAP_BROKER_ZONE_FIXES fix ON fix.BRKR_CD = attb.BRKR_CD;
				
        UPDATE  attb
        SET     BDM_NAME = stg_brkr.MANAGER
        FROM    EDW_PREPROD.dbo.ATT_BRKR_EDW attb
                INNER JOIN EDW_Staging.dbo.MAP_DRW_BROKER stg_brkr on attb.BRKR_CD = stg_brkr.CompanyCode collate database_default
        where   attb.BRKR_CD like 'DRP%' and attb.end_date = '12/31/9999'
				
------------------------
-- PUC Fixes
------------------------
--- create fix table
        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_PUC_FIX' )
            DROP TABLE EDW_PREPROD.dbo.LOOKUP_PUC_FIX;

        SELECT DISTINCT
                LTRIM(RTRIM(MAPORF)) COLLATE Latin1_General_CI_AI PLCY_NBR ,
                MAMANU + MAMASE PLCY_CD ,
                MAMABN BRANCH_CD ,
                SFMANU + SFMASE + SFRKRS + SFSDSQ PLCY_SECT_DET_CD ,
                SFC3CD PLCY_PUC_CD ,
                c3.C3C3DS PLCY_PUC_NAME
        INTO    EDW_PREPROD.dbo.LOOKUP_PUC_FIX
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail ON SFMANU = MAMANU
                                                              AND SFMASE = MAMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZHC3DF00_Class3 c3 ON c3.C3C3CD = SFC3CD
        WHERE   1 = 1
                AND SFSFMT = 'F05'
                AND SFC3CD NOT IN ( 'CNV' )
                AND MAPORF NOT LIKE 'U%';

-- update PUC on MPD
        UPDATE  mpd
        SET     PUC_CD = ppp.PUC_CD ,
                PUC = ppp.BE_ID ,
                PUC_NAME = ppp.BE_NAME ,
                PLCY_PUC_CD = sdppp.PLCY_PUC_CD ,
                PLCY_PUC = sdppp.BE_ID ,
                PLCY_PUC_NAME = sdppp.BE_NAME
        FROM    EDW_PREPROD.dbo.LOOKUP_PUC_FIX fix
                INNER JOIN EDW_PREPROD.dbo.ATT_PUC ppp ON ppp.PUC_CD = fix.PLCY_PUC_CD COLLATE Latin1_General_CI_AI
                                                          AND ppp.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_PUC sdppp ON sdppp.PLCY_PUC_CD = fix.PLCY_PUC_CD COLLATE Latin1_General_CI_AI
                                                              AND sdppp.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.PLCY_NBR = fix.PLCY_NBR
                                                              AND mpd.MSTR_PLCY_CD_2 = PLCY_SECT_DET_CD COLLATE Latin1_General_CI_AI
                                                              AND ( ( mpd.PUC_CD <> ppp.PUC_CD )
                                                              OR ( mpd.PLCY_PUC_CD <> sdppp.PLCY_PUC_CD )
                                                              )
                                                              AND policy_source = 'GENIUS'; 

-- NYFTZ Updates
-- NYFTZ MPD UPDATES
-- Class 1
        UPDATE  mpd
        SET     NYFTZ = ( SELECT    BE_ID
                          FROM      EDW_PREPROD.dbo.ATT_NYFTZ
                          WHERE     END_DATE = '12/31/9999'
                                    AND NYFTZ_CODE IN ( '1' )
                        ) -- Class 1
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.dbo.ATT_NYFTZ fff ON fff.BE_ID = mpd.NYFTZ
                                                            AND fff.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_NYFTZ_OVERRIDES OVR ON OVR.PLCY_LOB_NAME = mpd.PLCY_LOB_NAME
                                                              AND OVR.FTZ_Class = '1'
        WHERE   fff.NYFTZ_CODE <> '1';
		
-- Class 2
        UPDATE  mpd
        SET     NYFTZ = ( SELECT    BE_ID
                          FROM      EDW_PREPROD.dbo.ATT_NYFTZ
                          WHERE     END_DATE = '12/31/9999'
                                    AND NYFTZ_CODE IN ( '2' )
                        ) -- Class 2
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.dbo.ATT_NYFTZ fff ON fff.BE_ID = mpd.NYFTZ
                                                            AND fff.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_NYFTZ_OVERRIDES OVR ON OVR.PLCY_LOB_NAME = mpd.PLCY_LOB_NAME
                                                              AND OVR.FTZ_Class = '2'
        WHERE   fff.NYFTZ_CODE <> '2';
		
-- Non-FTZ
        UPDATE  mpd
        SET     NYFTZ = ( SELECT    BE_ID
                          FROM      EDW_PREPROD.dbo.ATT_NYFTZ
                          WHERE     END_DATE = '12/31/9999'
                                    AND NYFTZ_CODE IN ( 'Non-FTZ' )
                        ) -- Non-FTZ
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.dbo.ATT_NYFTZ fff ON fff.BE_ID = mpd.NYFTZ
                                                            AND fff.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_NYFTZ_OVERRIDES OVR ON OVR.PLCY_LOB_NAME = mpd.PLCY_LOB_NAME
                                                              AND OVR.FTZ_Class = 'Non-FTZ'
        WHERE   fff.NYFTZ_CODE <> 'Non-FTZ';

-- Uncoded policy fix
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     PLCY_PROD_GRP_NAME = 'Uncoded' ,
                PLCY_PROD_GRP_CD = '-9999' ,
                PLCY_PROD_DEPT_NAME = 'Uncoded' ,
                PLCY_PROD_DEPT_CD = '-9999'
        WHERE   PLCY_NBR = 'Uncoded';

-- update SD_ORIG_CURR in EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW

   SELECT   MP.MSTR_PLCY_CD_2 AS PolicySectionDetailCode ,
            MP.PLCY_NBR AS PolicyNumber ,
            SD_ORIG_CURR AS LimitOriginalCurrency ,
            CASE WHEN SECT.OCC_LIMIT IS NULL THEN SECT.AGG_LIAB_LIMIT
                 ELSE SECT.OCC_LIMIT
            END AS ExposureOriginal ,
            CASE WHEN SECT.OCC_PART_OF IS NULL THEN SECT.AGG_LIAB_PART_OF
                 ELSE SECT.OCC_PART_OF
            END AS LimitOriginal ,
            CASE WHEN SECT.OCC_ATTACH IS NULL THEN SECT.AGG_LIAB_ATTACH
                 ELSE SECT.OCC_ATTACH
            END AS ExcessOriginal ,
            CASE WHEN SECT.OCC_LIMIT IS NULL
                 THEN SECT.AGG_LIAB_LIMIT * AGG_LIAB_EXCH_RT
                 ELSE SECT.OCC_LIMIT * OCC_EXCH_RT
            END AS ExposureOriginalUSD ,
            CASE WHEN SECT.OCC_PART_OF IS NULL
                 THEN SECT.AGG_LIAB_PART_OF * AGG_LIAB_EXCH_RT
                 ELSE SECT.OCC_PART_OF * OCC_EXCH_RT
            END AS LimitOriginalUSD ,
            CASE WHEN SECT.OCC_ATTACH IS NULL
                 THEN SECT.AGG_LIAB_ATTACH * AGG_LIAB_EXCH_RT
                 ELSE SECT.OCC_ATTACH * OCC_EXCH_RT
            END AS ExcessUSD ,
            CASE WHEN SECT.OCC_LIMIT IS NULL THEN SECT.AGG_LIAB_EXCH_RT
                 ELSE SECT.OCC_EXCH_RT
            END AS LimitROE ,
            0 AS WrittenLnPct
   INTO     #Missing_SDCurr
   FROM     EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP --map policy
            JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW SECT ---on section detail
            ON MP.PLCY_SECT_DET = SECT.BE_ID
               AND SECT.START_DATE <= GETDATE()
               AND SECT.END_DATE > GETDATE()--on current records
            JOIN EDW_PREPROD.dbo.ATT_PLCY ATT_PLCY --on policy
            ON ATT_PLCY.MSTR_PLCY_CD = MP.MSTR_PLCY_CD --on policy code
   WHERE    1 = 1
            AND SD_ORIG_CURR = '-9999'
            AND MP.PLCY_REC_TYPE_NAME = 'Policy' --record type policy
                  -- AND MP.BRANCH_CD in ('snglyd','LLYSING','LLYMIA')---singapore lloyds branch
            AND MP.INCEPT__1 >= {TS '2010-01-01 00:00:00.000'}
            AND MP.POLICY_SOURCE = 'GENIUS'--genius policies only
            AND MP.MSTR_PLCY_CD_2 <> 'Not classified at this level'

   GROUP BY MP.MSTR_PLCY_CD_2 ,
            MP.PLCY_NBR ,
            SD_ORIG_CURR ,
            CASE WHEN SECT.OCC_LIMIT IS NULL THEN SECT.AGG_LIAB_LIMIT
                 ELSE SECT.OCC_LIMIT
            END ,
            CASE WHEN SECT.OCC_PART_OF IS NULL THEN SECT.AGG_LIAB_PART_OF
                 ELSE SECT.OCC_PART_OF
            END ,
            CASE WHEN SECT.OCC_ATTACH IS NULL THEN SECT.AGG_LIAB_ATTACH
                 ELSE SECT.OCC_ATTACH
            END ,
            CASE WHEN SECT.OCC_LIMIT IS NULL
                 THEN SECT.AGG_LIAB_LIMIT * AGG_LIAB_EXCH_RT
                 ELSE SECT.OCC_LIMIT * OCC_EXCH_RT
            END ,
            CASE WHEN SECT.OCC_PART_OF IS NULL
                 THEN SECT.AGG_LIAB_PART_OF * AGG_LIAB_EXCH_RT
                 ELSE SECT.OCC_PART_OF * OCC_EXCH_RT
            END ,
            CASE WHEN SECT.OCC_ATTACH IS NULL
                 THEN SECT.AGG_LIAB_ATTACH * AGG_LIAB_EXCH_RT
                 ELSE SECT.OCC_ATTACH * OCC_EXCH_RT
            END ,
            CASE WHEN SECT.OCC_LIMIT IS NULL THEN SECT.AGG_LIAB_EXCH_RT
                 ELSE SECT.OCC_EXCH_RT
            END



   SELECT DISTINCT
            MAPORF COLLATE Latin1_General_CI_AI PolicyNumber ,
            SFMANU + SFMASE + SFRKRS + zusf.SFSDSQ COLLATE Latin1_General_CI_AI SDCode ,
            zusf.SFSFTL ,
            COOGCU AS GeniusCurrency ,
            moc.ORIG_CURR_CD EDWCurrencyCode
   INTO     #Missing_SDCurrFixes
   FROM     SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
            INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON zuma.MAMANU = zusf.SFMANU
                                                              AND zuma.MAMASE = zusf.SFMASE
            INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuco.COMANU = zusf.SFMANU
                                                              AND zuco.COMASE = zusf.SFMASE
                                                              AND zuco.CORKRS = zusf.SFRKRS
                                                              AND zuco.COSDSQ = zusf.SFSDSQ
            INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY moc ON moc.OLD_ORIG_CURR_CD = zuco.COOGCU COLLATE Latin1_General_CI_AI
            INNER JOIN #Missing_SDCurr sdc ON sdc.PolicyNumber = MAPORF COLLATE Latin1_General_CI_AI
                                                         AND sdc.PolicySectionDetailCode = zusf.SFMANU
                                                         + zusf.SFMASE
                                                        + zusf.SFRKRS
                                                         + zusf.SFSDSQ COLLATE Latin1_General_CI_AI
   WHERE    1 = 1
            AND SFSFTL NOT LIKE '%(USD)%'
            AND SFSFMT <> 'POL'

--SELECT sd.PLCY_SECT_DET_CD,SD_ORIG_CURR, EDWCurrencyCode
UPDATE sd
SET sd.SD_ORIG_CURR = fix.EDWCurrencyCode
FROM EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd
INNER JOIN #Missing_SDCurrFixes fix ON fix.SDCode = sd.PLCY_SECT_DET_CD
WHERE END_DATE = '12/31/9999'
AND sd.SD_ORIG_CURR  ='-9999'


-- SD-24932 Update policy limit currency for OB
UPDATE  ATT_PLCY
	SET ATT_PLCY.PLCY_CURR_CD = cur.SCCY
FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mp
        INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON ATT_PLCY.MSTR_PLCY_CD = mp.MSTR_PLCY_CD
		INNER JOIN SRC_LLOYDS_DB.dbo.Policy pol ON mp.PLCY_NBR = pol.sPolicyReference COLLATE DATABASE_DEFAULT
		INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection ps ON pol.lPolicyKey = ps.lPolicyKey
		INNER JOIN SRC_LLOYDS_DB.dbo.Currency cur ON ps.lPSLimitCcyKey = cur.LCURRENCYKEY
WHERE   NOT ATT_PLCY.ICP IS NULL
        AND ATT_PLCY.POLICY_SOURCE = 'OPENBOX'
		AND ATT_PLCY.PLCY_CURR_CD = '-9999'


-- EDW-1691 OB assumed/direct flag is not correct (INC0210377)
-- UPDATE mpd
-- 		SET mpd.ASSMD_DIRECT_NAME = x.NewAssumedDirectFlag
-- FROM    EDW_PREPROD.dbo.vw_MAP_POLICY_DIRECT_EDW coguda00 
--         INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW coguda01 ON coguda00.PLCY_SECT_DET = coguda01.BE_ID
--         INNER JOIN EDW_PREPROD.dbo.ATT_COV_EDW coguda02 ON coguda00.COV = coguda02.BE_ID
--         INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON ATT_PLCY.MSTR_PLCY_CD = coguda00.MSTR_PLCY_CD
-- 		INNER JOIN (SELECT  SUBSTRING(b.sSectionReference,1,10) Policy_Number,
-- 							CASE WHEN c.sCode IN ( 'FNP', 'FAP' ) THEN 'Assumed'
-- 								 ELSE 'Direct'
-- 							END AS NewAssumedDirectFlag
-- 					FROM    SRC_LLOYDS_DB.dbo.PolicySection b
-- 							INNER JOIN SRC_LLOYDS_DB.dbo.ClientMOP c ON b.lTypeOfClientMOPKey = c.lClientMOPKey
-- 							inner join SRC_LLOYDS_DB.dbo.Policy p on P.lPolicyKey = b.lPolicyKey and p.lActivePolicyActivityKey = b.lPolicyActivitykey) x
-- 							ON x.Policy_Number = coguda00.PLCY_NBR COLLATE DATABASE_DEFAULT
-- 		INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON coguda00.PLCY_NBR = mpd.PLCY_NBR
-- WHERE   coguda01.START_DATE <= GETDATE()
--         AND coguda01.END_DATE > GETDATE()
--         AND coguda02.START_DATE <= GETDATE()
--         AND coguda02.END_DATE > GETDATE()    
--         AND NOT ATT_PLCY.ICP IS NULL
--         AND ATT_PLCY.POLICY_SOURCE = 'OPENBOX'

	--	EDW-1723: Fix country miscode on TradeCredit Policy, Added by Paul Cusack on 09/13/2018

	UPDATE  [EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT]
		SET [RISK_LOC_CTRY_NAME] = 'URUGUAY'
			, [RISK_LOC_CTRY_CD] = 'URUGU'
	FROM EDW_PREPROD..MAP_POLICY_DIRECT
	WHERE [PLCY_NBR] = 'TC22891-118/001'
	AND [RISK_LOC_CTRY_NAME] = 'GUATEMALA'

    -- EDW-4048added logic to populate OCC_Retention
	if object_id('tempdb..#Occurrence_Retention_limit') is not null
drop table #Occurrence_Retention_limit

SELECT   DISTINCT  MAPORF COLLATE Latin1_General_CI_AI PolicyNumber ,
                                            MAMANU + MAMASE PolicyCode ,
                                            SFMANU + SFMASE + SFRKRS + SFSDSQ SectionDetailCode ,
                                            MAX(zumy.MYENU1) Occurrence_Retention_limit  -- either MYEDS1
                                          into #Occurrence_Retention_limit  
                                   FROM     SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                                            INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON MAMANU = SKMANU
                                                                          AND MAMASE = SKMASE
                                            INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON SKMANU = SFMANU
                                                                          AND SKMASE = SFMASE
                                                                          AND SKRKRS = SFRKRS
                                            INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON SFMANU = zuco.COMANU
                                                                          AND SFMASE = zuco.COMASE
                                                                          AND SFRKRS = CORKRS
                                                                          AND SFSDSQ = COSDSQ
                                                                                    --  AND zuco.COCTCO IN( 'PREM','INFO')
                                            INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                                          AND zuco.COMASE = zum0.M0MASE
                                                                          AND zuco.CORKRS = zum0.M0RKRS
                                                                          AND zuco.COSDSQ = zum0.M0SDSQ
                                            INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG

 

                                   WHERE    1 = 1
                                            AND zumy.MYENU1 <> 0.0
                                            AND (( zuco.COCTCO = 'OCC') OR  (zuco.COCTCO = 'AGL' ))
                                            
                                   GROUP BY MAPORF ,
                                            MAMANU + MAMASE ,
                                            SFMANU + SFMASE + SFRKRS + SFSDSQ 
                  
		    UPDATE  psd
            SET     psd.OCC_RETENTION= awacPct.Occurrence_Retention_limit           
            FROM    EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW psd
                    INNER JOIN #Occurrence_Retention_limit awacPct 
                    ON awacPct.SectionDetailCode = psd.PLCY_SECT_DET_CD COLLATE DATABASE_DEFAULT
                    WHERE psd.END_DATE = '9999-12-31 00:00:00.000';
-----------------------------------------------------------------------------------------------------------------------
--   place all code above this line

        EXEC EDW_PREPROD..usp_post_build_rs_direct_underwriting;
        EXEC SSIS.usp_DRW_Post_Build_RS_DIRECT_CLAIM;
        --EXEC SSIS.usp_DRW_Post_Build_RS_DIRECT_ACCOUNT;  -- Removed as part of ECU-24

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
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
						
    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading destination_table_name between '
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

