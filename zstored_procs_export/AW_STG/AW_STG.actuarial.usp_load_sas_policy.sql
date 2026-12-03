-- Database: AW_STG
-- Schema: actuarial
-- Procedure: usp_load_sas_policy


--30 minutes
--EXEC [actuarial].[usp_load_sas_policy]

CREATE PROCEDURE [actuarial].[usp_load_sas_policy]
AS /*****************************************************************************
	*		Name:	actuarial.usp_load_sas_policy
	*		Desc:	Loads policy fact tables used by the actuaries inside of SAS
	*		Tables:  
	*			actuarial.SAS_Policy
	*
	*		Date:		Author:			Description:
	*		----------	------------	---------------------------------------
	*		08/02/2011	Jeff Devine		Initial version
	*		08/05/2011	Jeff Devine		Updated to new template
	*		6/5/12		RMM				reworked query to use #tmp tables, made use of INNER JOINS, 
										removed SELECT * FROM EDW_PREPROD.dbo.ATT_PLCY_EDW, changed to use actual used cols
						RMM				added 3 indexes:
									-- [idx_sas_policy] removes a table scan on [ATT_PLCY_EDW]
									-- [idx_sas_policy2] removes a table scan on [ATT_COV_EDW]
									-- [idx_sas_policy3] removes a table scan on [ATT_PLCY_SECT_DET_EDW]
										before tune, proc ran in 20+ mins
		6/13/12		rmm				made READ UNCOMMITTED
										moved index / stat work outside of transaction
		6/22/12			rmm				moved the MPD index create to usp_drw_map_policy_direct_create_indexes
		7/11/12			rmm				the UPDATE SAS_POLICY queries are hanging for 30 mins - here is the fix:
										removed index on lookup_related_policies & dumped this table into a #tmp with proper collation
										changed the UPDATE SAS_POLICY to use the #tmp and forced an OPTION MERGE JOIN
		8/7/12			rmm				added MAXDOP = 1, trying to avoid PAGEIO_LATCH during Earnings index build
		11/26/12		tap				Update proc for subid >= 1000000
		1/30/13			tap				Move index create to post build update prod
  * 09/02/2014	Robert Mc Gonigle  Moving Actuarial SAS procs to AW_STG.
  *                                Kanban #1217. AccuRev 905. INC0168107, CCB #4025.
  	29-Jul-2015			tq				removed filter on program business
	21-Sep-2016			tq				SUNIL changes 
  * 23/03/2017	Robert Mc Gonigle  The proc now needs to use collation clauses.
  *                                AccuRev 3408. INC0361740, CCB #8396.
  **    06/01/2017	Robert Mc Gonigle  ATT_PLCY_EDW.PLCY_DEDUCTIBLE_USD became a varchar.
  **                                   AccuRev 3586. Jira SD-1679, CCB #8695.
  **    08/02/2017	Robert Mc Gonigle  Include FirstGen data.
  **                                   AccuRev 3845. SD-8907, CCB #8998.  
  **    15/04/2019	Robert Mc Gonigle  Exclude Websure policies that have the old format numbers.
  **                                   Jira WEB-176.
  **    03/07/2019	Robert Mc Gonigle  Websure refinements.
  **                                   Jira EDW-3142, EDW-3333.
  **    03/06/2020  Jerry Fernandez  Added mapping for new Original Currency fields in SAS_Policy table
  **    2022-08-12  ststeedman         SD-18192 / SD-163890 Currency and Risk Location
  **    2022-08-12  ststeedman         SD-15339 Corp_Rate_Change_perc for OpenBox   
  **    2022-09-05  ststeedman         SD-1679 Column name changes 
  **    2022-09-06  ststeedman         SD-1679 Check merge is correct
  **    2024-02-01  Brent Dej          SD-270955 Include new Scheme 692 (GM Commericial UKC)
  **
	******************************************************************************/
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 
	
        DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    begin try 
        BEGIN TRANSACTION 
	
    	IF OBJECT_ID(N'tempdb..#tmpATT_PLCY') IS NOT NULL
			BEGIN
			DROP TABLE #tmpATT_PLCY
			END
					

        SELECT  ACTUARIAL_LOB ,
                POLICY_SOURCE ,
                US_BUSINESS_TYPE ,
                MSTR_PLCY_CD ,
				ADR_LEVEL
        INTO    #tmpATT_PLCY
        FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY
        WHERE   NOT ATT_PLCY.ICP IS NULL;
			                
			     
			     -- removes table scan and missing stats on [#tmpATT_PLCY]
        CREATE INDEX tmpidx ON [#tmpATT_PLCY] (MSTR_PLCY_CD);
        --CREATE STATISTICS missing_stats ON [#tmpATT_PLCY] (ACTUARIAL_LOB, POLICY_SOURCE, US_BUSINESS_TYPE, MSTR_PLCY_CD);
        --CREATE STATISTICS missing_stats2 ON [#tmpATT_PLCY] (POLICY_SOURCE, US_BUSINESS_TYPE, MSTR_PLCY_CD);

        TRUNCATE TABLE AW_STG.actuarial.SAS_Policy;
			
		 	IF OBJECT_ID(N'tempdb..#tmpT1') IS NOT NULL
			BEGIN
			DROP TABLE #tmpT1
			END
			
		
					
		    --7 minutes
        SELECT  MPD.PLCY_COV_TYPE_NAME AS PLCY_COV_TYPE_NAME ,
                MPD.BRCH_GRP_NAME AS BRCH_GRP_NAME ,
                MPD.BRANCH_NAME AS BRANCH_NAME ,
                MPD.MSTR_PLCY_CD AS MSTR_PLCY_CD ,
                MPD.RENEW_BUS_NAME AS RENEW_BUS_NAME ,
                MPD.ASSMD_DIRECT_NAME AS ASSMD_DIRECT_NAME ,
                MPD.RISK_LOC_ST_NAME AS RISK_LOC_ST_NAME ,
                MPD.GEO_CLASS_NAME AS GEO_CLASS_NAME ,
                MPD.PLCY_STAT_NAME AS PLCY_STAT_NAME ,
                MPD.PLCY_REC_TYPE_NAME AS PLCY_REC_TYPE_NAME ,
                MPD.UW_NAME AS UW_NAME ,
                MPD.BRKR_LEGAL_NM AS BRKR_LEGAL_NM ,
                MPD.INSRD_NAME AS INSRD_NAME ,
                MPD.ASSRD_D_AND_B AS ASSRD_D_AND_B ,
                MPD.ASSRD_LEGAL_NM AS ASSRD_LEGAL_NM ,
                MPD.ASSRD_ST AS ASSRD_ST ,
                MPD.ASSRD_NAIC AS ASSRD_NAIC ,
                MPD.PLCY_NBR AS PLCY_NBR ,
                sd.PLCY_SD_RECUR_FLG AS PLCY_SD_RECUR_FLG ,
                sd.AGG_LIAB_LIMIT AS AGG_LIAB_LIMIT ,
                sd.AGG_LIAB_PART_OF AS AGG_LIAB_PART_OF ,
                sd.AGG_LIAB_ATTACH AS AGG_LIAB_ATTACH ,
                sd.AGG_LIAB_EXCH_RT AS AGG_LIAB_EXCH_RT ,
                sd.AOP_SUBLIMIT AS AOP_SUBLIMIT ,
                sd.AOP_AGGREGATE_LIMIT AS AOP_AGGREGATE_LIMIT ,
                sd.AOP_DEDUCTIBLE AS AOP_DEDUCTIBLE ,
                sd.AOP_EXCH_RT AS AOP_EXCH_RT ,
                sd.FLOOD_OCC_LIMIT AS FLOOD_OCC_LIMIT ,
                sd.FLOOD_AGG_LIMIT AS FLOOD_AGG_LIMIT ,
                sd.FLOOD_DED AS FLOOD_DED ,
                sd.FLOOD_EXCH_RT AS FLOOD_EXCH_RT ,
                sd.FLOOD_MIN_DED AS FLOOD_MIN_DED ,
                sd.FLOOD_MAX_DED AS FLOOD_MAX_DED ,
                sd.MACH_BRKDWN_SUBLIMIT AS MACH_BRKDWN_SUBLIMIT ,
                sd.MACH_BRKDWN_AGG_LIMIT AS MACH_BRKDWN_AGG_LIMIT ,
                sd.MACH_BRKDWN_DED AS MACH_BRKDWN_DED ,
                sd.MACH_BRKDWN_MIN_DED AS MACH_BRKDWN_MIN_DED ,
                sd.MACH_BRKDWN_MAX_DED AS MACH_BRKDWN_MAX_DED ,
                sd.MACH_BRKDWN_EXCH_RT AS MACH_BRKDWN_EXCH_RT ,
                sd.OCC_LIMIT AS OCC_LIMIT1 ,
                sd.OCC_PART_OF AS OCC_PART_OF ,
                sd.OCC_ATTACH AS OCC_ATTACH ,
                sd.OCC_EXCH_RT AS OCC_EXCH_RT ,
                sd.EQ_OCC_LIMIT AS EQ_OCC_LIMIT ,
                sd.EQ_AGG_LIMIT AS EQ_AGG_LIMIT ,
                sd.EQ_DED AS EQ_DED ,
                sd.EQ_EXCH_RT AS EQ_EXCH_RT ,
                sd.EQ_MIN_DED AS EQ_MIN_DED ,
                sd.EQ_MAX_DED AS EQ_MAX_DED ,
                sd.SIR_LIMIT AS SIR_LIMIT ,
                sd.SIR_EXCH_RT AS SIR_EXCH_RT ,
                sd.AGG_SUBLIMIT_AMT AS AGG_SUBLIMIT_AMT ,
                sd.AGG_SUBLIMIT_EXCH_RT AS AGG_SUBLIMIT_EXCH_RT ,
                sd.AGG_SUBLIMIT_PART_OF AS AGG_SUBLIMIT_PART_OF ,
                sd.AGG_SUBLIMIT_ATTACH AS AGG_SUBLIMIT_ATTACH ,
                sd.AWAC_NON_TERRORISM_PREM AS AWAC_NON_TERRORISM_PREM ,
                sd.TERR_EXCH_RT AS TERR_EXCH_RT ,
                sd.AWAC_TERR_PREMIUM AS AWAC_TERR_PREMIUM ,
                sd.TIV AS TIV ,
                sd.WIND_OCC_LIMIT AS WIND_OCC_LIMIT ,
                sd.WIND_AGG_LIMIT AS WIND_AGG_LIMIT ,
                sd.WIND_DED AS WIND_DED ,
                sd.WIND_EXCH_RT AS WIND_EXCH_RT ,
                MPD.INCEPT__1 AS INCEPT__1 ,
                MPD.EXP__1 AS EXP__1 ,
                MPD.PLCY_LOB_NAME AS PLCY_LOB_NAME ,
                MPD.PLCY_PUC_NAME AS PLCY_PUC_NAME ,
                MPD.PLCY_PUC_CD AS PLCY_PUC_CD ,
                MPD.PLCY_PROD_GRP_NAME AS PLCY_PROD_GRP_NAME ,
                MPD.PLCY_PROD_DEPT_NAME AS PLCY_PROD_DEPT_NAME ,
                MPD.PLCY_PROD_SECT_NAME AS PLCY_PROD_SECT_NAME ,
                SD.AOP_MIN_DEDUCTIBLE ,
                SD.AOP_MAX_DEDUCTIBLE ,
                CEAR.SECTIONTYPE AS SECT_DET_NAME ,
				sd.PLCY_SECT_DET_CD ,
				MPD.BE_ID,
				MPD.Policy_Source,
                CAST('Open Market' AS VARCHAR(75)) AS DeclarationType
				, CEAR.DEDUCTIBLETYPE 
				, CEAR.WORKSGENERAL
				, CEAR.TESTINGCOMMISSIONING
				, CEAR.MAINTENANCE
				, CEAR.ALOPDeductible
				, CEAR.TPLDeductible
				--, AW_SHARE = isnull(sd.OCC_LIMIT/ nullif(sd.OCC_PART_OF,0),0) 
				, CEAR.AWTSI AS 'AWTSIORIG' /* isnull(sd.OCC_LIMIT/ nullif(sd.OCC_PART_OF,0),0) */
				, CEAR.AWTSIUSD /* isnull(sd.OCC_LIMIT/ nullif(sd.OCC_PART_OF,0),0) */
				, CEAR.PMLAMOUNT AS 'PMLAMOUNTORIG'
				, CEAR.PMLAMOUNTUSD
				, CEAR.PMLPercent
				, CEAR.TSIORIG
				, CEAR.TSIUSD
                , sd.sd_orig_curr
                , mpd.risk_loc_ctry_name
	        INTO    #tmpT1

        FROM     [EDW_PREPROD].dbo.MAP_POLICY_DIRECT MPD
				 JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd 
					ON MPD.PLCY_SECT_DET = sd.BE_ID
				 left outer JOIN EDW_PREPROD.dbo.LOOKUP_CEAR cear 
				 ON mpd.PLCY_NBR = cear.PolicyNumber
				 AND cear.SectionDetailCode = mpd.MSTR_PLCY_CD_2
				 --LEFT OUTER JOIN EDW_PREPROD.[dbo].[LOOKUP_PML] PML
					--ON pml.SectionDetailCode = mpd.MSTR_PLCY_CD_2
     --               AND mpd.PLCY_CD = pml.PolicyCode
		 
        WHERE   sd.END_DATE = '12/31/9999'
                AND 
				MPD.PLCY_PROD_DEPT_NAME NOT IN ( 'ibind' )
				 --new
                AND sd.BE_NAME NOT IN ( 'Not classified at this level' ,'POLICY INFORMATION') 
				;
						
        CREATE INDEX tmpidx ON #tmpT1 (MSTR_PLCY_CD) WITH(SORT_IN_TEMPDB = ON, MAXDOP=8);
 
        CREATE NONCLUSTERED INDEX wstmpidx ON #tmpT1 ([Policy_Source]) INCLUDE ([PLCY_NBR],[PLCY_LOB_NAME],[BE_ID])

         --
        -- EDW-3142 Websure LR and Rate Change Mapping
        --
        --drop table #WebsurePolicyLOBs
        --We want to EXCLUDE any Websure Policy/LOB combinations that have no associated premium
        --So remove any Websure records from SAS_Policy that are not in this table.
        --SELECT TOP 100 T1.PLCY_SECT_DET_CD, SUM(rsdu.PREMIUM) AS PREMIUM
					
		 	IF OBJECT_ID(N'tempdb..#WebsurePolicyLOBs') IS NOT NULL
			BEGIN
			DROP TABLE #WebsurePolicyLOBs
			END
			
        --3 minutes
        SELECT DISTINCT T1.PLCY_NBR, T1.PLCY_LOB_NAME, T1.BE_ID
        INTO #WebsurePolicyLOBs
        FROM #tmpT1 T1
        JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rsdu
        ON T1.BE_ID = rsdu.DIRECT_MSTR_PLCY_OID
        --JOIN #tmpATT_PLCY ATT_PLCY
        --ON ATT_PLCY.MSTR_PLCY_CD = T1.MSTR_PLCY_CD
        WHERE T1.Policy_Source = 'WEBSURE' AND T1.PLCY_NBR LIKE '%/%'
        AND rsdu.is_procede = 0
        GROUP BY T1.PLCY_NBR, T1.PLCY_LOB_NAME, T1.BE_ID
        HAVING SUM(rsdu.TOT_ALLOC_AMT_ORIG) != 0
        ORDER BY T1.PLCY_NBR, T1.PLCY_LOB_NAME, T1.BE_ID

        DELETE  pol
        --this will get all the SAS entries that HAVE premium, we want to delete all those that DO NOT have premium.
        --we want to delete records that don't make this JOIN
        --SELECT pol.PlcyNbr, pol.LOB, ws.PLCY_NBR, ws.PLCY_LOB_NAME
        --FROM (SELECT * FROM AW_STG.actuarial.SAS_Policy WHERE PlcyNbr = '142743/291463') pol
        FROM #tmpT1 pol
        LEFT JOIN #WebsurePolicyLOBs ws ON pol.PLCY_NBR = ws.PLCY_NBR COLLATE DATABASE_DEFAULT
        AND pol.PLCY_LOB_NAME = ws.PLCY_LOB_NAME COLLATE DATABASE_DEFAULT
        AND pol.BE_ID = ws.BE_ID
        --AND ws.PLCY_NBR = '142743/291463'
        --WHERE ws.PLCY_NBR = '142743/291463'
        WHERE ws.PLCY_NBR IS NULL
        AND pol.Policy_Source = 'Websure'
        --ORDER BY ws.PLCY_NBR, ws.PLCY_LOB_NAME

        --We don't want to see these records either apparently
        DELETE FROM #tmpT1 WHERE Policy_Source = 'WEBSURE' 
        AND PLCY_LOB_NAME = 'Policy Adjustments'
        --
        --  EDW-3581
        --

        IF EXISTS ( SELECT  *
                      FROM    tempdb.dbo.sysobjects
                      WHERE   id = OBJECT_ID('tempdb.dbo.#PIQExcess') )
          DROP TABLE #PIQExcess;
                  
        SELECT RecordID,
        (LTRIM(RTRIM((CAST(ISNULL((NULLIF(pol.CertificateNumber, '')), '-9999') AS  VARCHAR(15)) + '/' + CAST(pol.PolicyCode AS  VARCHAR(10)))))) AS PolicyCode
        , TabName, ExtraNumeric21 AS PIQExcessLayerAttachment, ExtraNumeric22 AS PIQExcessRetention
        --, ExtraInfo41 AS DORetention, ExtraInfo49 AS CLLRetention, ExtraInfo48 AS EPLRetention
        INTO #PIQExcess
        FROM AW_STG.Websure.tblExtraInfo tbl
        JOIN AW_STG.Websure.qryEDW_Policy pol
        ON tbl.RecordID = pol.PolicyCode
        WHERE TabName IN ('PI Q')--, 'DO')
        AND pol.SchemeCode IN (612, 672, 692)
        AND pol.CoverFrom >= '2017-12-16' --  we only want to count 2018/01 values
        AND (ExtraNumeric21 IS NOT NULL OR ExtraNumeric22 IS NOT NULL)-- OR ExtraInfo41 IS NOT NULL OR ExtraInfo49 IS NOT NULL OR ExtraInfo48 IS NOT NULL)

        IF EXISTS ( SELECT  *
                      FROM    tempdb.dbo.sysobjects
                      WHERE   id = OBJECT_ID('tempdb.dbo.#DORet') )
          DROP TABLE #DORet;

        SELECT RecordID,
        (LTRIM(RTRIM((CAST(ISNULL((NULLIF(pol.CertificateNumber, '')), '-9999') AS  VARCHAR(15)) + '/' + CAST(pol.PolicyCode AS  VARCHAR(10)))))) AS PolicyCode
        , TabName, ExtraInfo41 AS Ret
        INTO #DORet
        FROM AW_STG.Websure.tblExtraInfo tbl
        JOIN AW_STG.Websure.qryEDW_Policy pol
        ON tbl.RecordID = pol.PolicyCode
        WHERE TabName IN ('DO')
        AND pol.SchemeCode IN (612, 672, 692)
        AND pol.CoverFrom >= '2017-12-16' --  we only want to count 2018/01 values
        AND ExtraInfo41 IS NOT NULL

        IF EXISTS ( SELECT  *
                      FROM    tempdb.dbo.sysobjects
                      WHERE   id = OBJECT_ID('tempdb.dbo.#CLLRet') )
          DROP TABLE #CLLRet;

        SELECT RecordID,
        (LTRIM(RTRIM((CAST(ISNULL((NULLIF(pol.CertificateNumber, '')), '-9999') AS  VARCHAR(15)) + '/' + CAST(pol.PolicyCode AS  VARCHAR(10)))))) AS PolicyCode
        , TabName, ExtraInfo49 AS Ret
        INTO #CLLRet
        FROM AW_STG.Websure.tblExtraInfo tbl
        JOIN AW_STG.Websure.qryEDW_Policy pol
        ON tbl.RecordID = pol.PolicyCode
        WHERE TabName IN ('DO')
        AND pol.SchemeCode IN (612, 672, 692)
        AND pol.CoverFrom >= '2017-12-16' --  we only want to count 2018/01 values
        AND ExtraInfo49 IS NOT NULL

        IF EXISTS ( SELECT  *
                      FROM    tempdb.dbo.sysobjects
                      WHERE   id = OBJECT_ID('tempdb.dbo.#EPLRet') )
          DROP TABLE #EPLRet;

        SELECT RecordID,
        (LTRIM(RTRIM((CAST(ISNULL((NULLIF(pol.CertificateNumber, '')), '-9999') AS  VARCHAR(15)) + '/' + CAST(pol.PolicyCode AS  VARCHAR(10)))))) AS PolicyCode
        , TabName, ExtraInfo48 AS Ret
        INTO #EPLRet
        FROM AW_STG.Websure.tblExtraInfo tbl
        JOIN AW_STG.Websure.qryEDW_Policy pol
        ON tbl.RecordID = pol.PolicyCode
        WHERE TabName IN ('DO')
        AND pol.SchemeCode IN (612, 672, 692)
        AND pol.CoverFrom >= '2017-12-16' --  we only want to count 2018/01 values
        AND ExtraInfo48 IS NOT NULL

        --Update PI
        UPDATE  pol
        SET     pol.OCC_ATTACH = ws.PIQExcessLayerAttachment ,
                pol.AOP_DEDUCTIBLE = ws.PIQExcessRetention,
                pol.AOP_EXCH_RT = CASE WHEN pol.AOP_EXCH_RT IS NULL THEN pol.OCC_EXCH_RT ELSE pol.AOP_EXCH_RT END
        --SELECT pol.PLCY_NBR, pol.PLCY_LOB_NAME, ws.PolicyCode, map.SectionName, pol.OCC_EXCH_RT, pol.AOP_EXCH_RT
        FROM #tmpT1 pol
        JOIN #PIQExcess ws
        ON ws.PolicyCode = pol.PLCY_NBR COLLATE DATABASE_DEFAULT -- this needs to be at a lower level than policy.
        JOIN DM_DataStandard.websure.PolicyLOB map
        ON map.WebsureSectionCode = 'PI'
        AND pol.PLCY_LOB_NAME = map.SectionName COLLATE DATABASE_DEFAULT
        --WHERE pol.OCC_EXCH_RT IS NULL

        --Update DO
        UPDATE  pol
        SET     pol.AOP_DEDUCTIBLE = ws.Ret,
                pol.AOP_EXCH_RT = CASE WHEN pol.AOP_EXCH_RT IS NULL THEN pol.OCC_EXCH_RT ELSE pol.AOP_EXCH_RT END
        --SELECT pol.PLCY_NBR, pol.PLCY_LOB_NAME, ws.PolicyCode, map.SectionName, pol.OCC_EXCH_RT, pol.AOP_EXCH_RT
        FROM #tmpT1 pol
        JOIN #DORet ws
        ON ws.PolicyCode = pol.PLCY_NBR COLLATE DATABASE_DEFAULT -- this needs to be at a lower level than policy.
        AND ISNUMERIC(ws.Ret) = 1
        JOIN DM_DataStandard.websure.PolicyLOB map
        ON map.WebsureSectionCode = 'DO'
        AND pol.PLCY_LOB_NAME = map.SectionName COLLATE DATABASE_DEFAULT

        --Update CLL
        UPDATE  pol
        SET     pol.AOP_DEDUCTIBLE = ws.Ret,
                pol.AOP_EXCH_RT = CASE WHEN pol.AOP_EXCH_RT IS NULL THEN pol.OCC_EXCH_RT ELSE pol.AOP_EXCH_RT END
        --SELECT pol.PLCY_NBR, pol.PLCY_LOB_NAME, ws.PolicyCode, map.SectionName, pol.OCC_EXCH_RT, pol.AOP_EXCH_RT
        FROM #tmpT1 pol
        JOIN #CLLRet ws
        ON ws.PolicyCode = pol.PLCY_NBR COLLATE DATABASE_DEFAULT -- this needs to be at a lower level than policy.
        JOIN DM_DataStandard.websure.PolicyLOB map
        ON map.WebsureSectionCode = 'CLL'
        AND pol.PLCY_LOB_NAME = map.SectionName COLLATE DATABASE_DEFAULT

        --Update EPL
        UPDATE  pol
        SET     pol.AOP_DEDUCTIBLE = ws.Ret,
                pol.AOP_EXCH_RT = CASE WHEN pol.AOP_EXCH_RT IS NULL THEN pol.OCC_EXCH_RT ELSE pol.AOP_EXCH_RT END
        --SELECT pol.PLCY_NBR, pol.PLCY_LOB_NAME, ws.PolicyCode, map.SectionName, pol.OCC_EXCH_RT, pol.AOP_EXCH_RT
        FROM #tmpT1 pol
        JOIN #EPLRet ws
        ON ws.PolicyCode = pol.PLCY_NBR COLLATE DATABASE_DEFAULT -- this needs to be at a lower level than policy.
        JOIN DM_DataStandard.websure.PolicyLOB map
        ON map.WebsureSectionCode = 'EPL'
        AND pol.PLCY_LOB_NAME = map.SectionName COLLATE DATABASE_DEFAULT

         --SELECT * FROM DM_DataStandard.websure.PolicyLOB map
        --
        -- END EDW-3581
        --

			-- Load table
        INSERT  INTO AW_STG.actuarial.Sas_Policy
                ( PlcyRecType ,
                  BranchGroup ,
                  Branch ,
                  ActuarialLOB ,
                  PlcyNbr ,
                  QuoteNbr ,
                  ProdGrpNm ,
                  ProdDeptNm ,
                  LOB ,
                  SectionName ,
                  PUCCode ,
                  PUC ,
                  PlcyCovType ,
                  InsurerName ,
                  AssmdDirFlg ,
                  RiskLocSt ,
                  InceptionDate ,
                  ExpiryDate ,
                  PlcySrc ,
                  USBusType ,
                  GeoClass ,
                  RenewalDesc ,
                  RecurFlag ,
                  PlcyStatus ,
                  BrkrLegalNm ,
                  AssrdLegalNm ,
                  AssrdSt ,
                  UWNm ,
                  AssrdDB ,
                  AssrdNAIC ,
                  AssrdNAICSector ,
                  AssrdNAICSubsector ,
                  AssrdNAICIndGrp ,
                  TIV ,
                  AGGLIABLIMITUSD ,
				  AGGLIABLIMITORIG ,
                  AGGLIABPARTOFUSD ,
				  AGGLIABPARTOFORIG ,
                  AGGLIABATTACHUSD ,
				  AGGLIABATTACHORIG ,
                  AGGSUBLIMITAMTUSD ,
				  AGGSUBLIMITAMTORIG ,
                  AGGSUBLIMITPARTOFUSD ,
				  AGGSUBLIMITPARTOFORIG ,
                  AGGSUBLIMITATTACHUSD ,
				  AGGSUBLIMITATTACHORIG ,
                  AOPSublimitUSD ,
				  AOPSublimitORIG ,
                  AOPAggLimitUSD ,
                  AOPAggLimitORIG ,
                  AOPDeductibleUSD_ ,
				  -- new/missing
                  [AOPDeductibleORIG] ,
                  [Section] ,
                  EQ1OCCLIMITUSD ,
				  EQ1OCCLIMITORIG ,
                  EQ1AGGLIMITUSD ,
				  EQ1AGGLIMITORIG ,
                  EQ1AGGDEDUSD ,
				  EQ1AGGDEDORIG ,
                  EQ1MINDEDUSD ,
				  EQ1MINDEDORIG ,
                  EQ1MAXDEDUSD ,
				  EQ1MAXDEDORIG ,
                  FLOOD1OCCLMTUSD ,
				  FLOOD1OCCLMTORIG ,
				  FLOOD1AGGLMTUSD ,
				  FLOOD1AGGLMTORIG ,
                  FLOOD1DEDUSD ,
				  FLOOD1DEDORIG ,
                  FLOOD1MINDEDUSD ,
				  FLOOD1MINDEDORIG ,
                  FLOOD1MAXDEDUSD ,
				  FLOOD1MAXDEDORIG ,
                  MBMAXDEDUSD ,
				  MBMAXDEDORIG ,
                  MBMINDEDUSD ,
				  MBMINDEDORIG ,
                  MBAGGLMTUSD ,
				  MBAGGLMTORIG ,
                  MBSUBLMTUSD ,
				  MBSUBLMTORIG ,
                  MBDEDUSD ,
				  MBDEDORIG ,
                  OCCLMTUSD ,
                  OCCLMTORIG ,
                  OCCPARTODUSD ,
                  OCCPARTOFORIG ,
                  OCCATTUSD ,
                  OCCATTORIG ,
                  SIRLMTUSD ,
				  SIRLMTORIG ,
                  WIND1OCCLMTUSD ,
				  WIND1OCCLMTORIG ,
                  WIND1AGGLMTUSD ,
				  WIND1AGGLMTORIG ,
                  WIND1DEDUSD ,
				  WIND1DEDORIG ,
                  AWTERRPRM ,
                  TERREXCHRT ,
                  AWNONNTERRPRM ,
                  CY ,
                  AOP_MIN_DEDUCTIBLE ,
                  AOP_MAX_DEDUCTIBLE ,
                  DeclarationType ,
				  [DeductibleType],
		          [WorksGeneral],
		          [Maintenance] ,
		          [TestingCommissioning],
		          [ALOPDeductible],
		          [TPLDeductible],
				  [PMLAmountORIG] ,
				  [PMLAmountUSD] ,
				  [PMLPercent] ,
				  [AWTSIORIG] ,
				  [AWTSIUSD],
				  [TSIORIG],
				  [TSIUSD]
                , sd_orig_curr
                , risk_loc_ctry_name
				, [ADR_LEVEL]
                )
                SELECT DISTINCT
                        T1.PLCY_REC_TYPE_NAME AS PlcyRecType
						, T1.BRCH_GRP_NAME AS BranchGroup 
						, T1.BRANCH_NAME AS Branch 
						, ATT_PLCY.ACTUARIAL_LOB AS ActuarialLOB 
						, T1.PLCY_NBR AS PlcyNbr 
						, T1.PLCY_NBR AS QuoteNbr 
						, T1.PLCY_PROD_GRP_NAME AS ProdGrpNm 
						, T1.PLCY_PROD_DEPT_NAME AS ProdDeptNm 
						, T1.PLCY_LOB_NAME AS LOB 
						, T1.PLCY_PROD_SECT_NAME AS SectionName 
						, T1.PLCY_PUC_CD AS PUCCode 
						, T1.PLCY_PUC_NAME AS PUC 
						, T1.PLCY_COV_TYPE_NAME AS PlcyCovType 
						, T1.INSRD_NAME AS InsurerName 
						, T1.ASSMD_DIRECT_NAME AS AssmdDirFlg 
						, T1.RISK_LOC_ST_NAME AS RiskLocSt 
						, T1.INCEPT__1 AS InceptionDate 
						, T1.EXP__1 AS ExpiryDate 
						, ATT_PLCY.POLICY_SOURCE AS PlcySrc 
						, ATT_PLCY.US_BUSINESS_TYPE AS USBusType 
						, T1.GEO_CLASS_NAME AS GeoClass 
						, T1.RENEW_BUS_NAME AS RenewalDesc 
						, T1.PLCY_SD_RECUR_FLG AS RecurFlag 
						, T1.PLCY_STAT_NAME AS PlcyStatus 
						, T1.BRKR_LEGAL_NM AS BrkrLegalNm 
						, T1.ASSRD_LEGAL_NM AS AssrdLegalNm 
						, T1.ASSRD_ST AS AssrdSt 
						, T1.UW_NAME AS UWNm 
						, T1.ASSRD_D_AND_B AS AssrdDB 
						, T1.ASSRD_NAIC AS AssrdNAIC 
						, NAIC_2007_Assured.Sector AS AssrdNAICSector 
						, NAIC_2007_Assured.Subsector AS AssrdNAICSubsector 
						, NAIC_2007_Assured.Industry_Group AS AssrdNAICIndGrp 
						, T1.TIV AS TIV 
						, T1.AGG_LIAB_LIMIT * T1.AGG_LIAB_EXCH_RT AS AGGLIABLIMITUSD 
						, T1.AGG_LIAB_LIMIT AS AGGLIABLIMITORIG 
						, T1.AGG_LIAB_PART_OF * T1.AGG_LIAB_EXCH_RT AS AGGLIABPARTOFUSD 
						, T1.AGG_LIAB_PART_OF AS AGGLIABPARTOFORIG 
						, T1.AGG_LIAB_ATTACH * T1.AGG_LIAB_EXCH_RT AS AGGLIABATTACHUSD 
						, T1.AGG_LIAB_ATTACH  AS AGGLIABATTACHORIG 
						, T1.AGG_SUBLIMIT_AMT * T1.AGG_SUBLIMIT_EXCH_RT AS AGGSUBLIMITAMTUSD 
						, T1.AGG_SUBLIMIT_AMT  AS AGGSUBLIMITAMTORIG 
						, T1.AGG_SUBLIMIT_PART_OF * T1.AGG_SUBLIMIT_EXCH_RT AS AGGSUBLIMITPARTOFUSD 
						, T1.AGG_SUBLIMIT_PART_OF AS AGGSUBLIMITPARTOFORIG 
						, T1.AGG_SUBLIMIT_ATTACH * T1.AGG_SUBLIMIT_EXCH_RT AS AGGSUBLIMITATTACHUSD 
						, T1.AGG_SUBLIMIT_ATTACH AS AGGSUBLIMITATTACHORIG 
						, T1.AOP_SUBLIMIT * T1.AOP_EXCH_RT AS AOPSublimitUSD 
						, T1.AOP_SUBLIMIT  AS AOPSublimitORIG 
						, T1.AOP_AGGREGATE_LIMIT * T1.AOP_EXCH_RT AS AOPAggLimitUSD 
						, T1.AOP_AGGREGATE_LIMIT [AOPAggLimitORIG] 
						, T1.AOP_DEDUCTIBLE * T1.AOP_EXCH_RT AS AOPDeductibleUSD_ 
						-- new/missing
						, T1.AOP_DEDUCTIBLE [AOPDeductibleORIG] 
						, T1.SECT_DET_NAME [Section] 
						, T1.EQ_OCC_LIMIT * T1.EQ_EXCH_RT AS EQ1OCCLIMITUSD 
						, T1.EQ_OCC_LIMIT AS EQ1OCCLIMITORIG 
						, T1.EQ_AGG_LIMIT * T1.EQ_EXCH_RT AS EQ1AGGLIMITUSD 
						, T1.EQ_AGG_LIMIT AS EQ1AGGLIMITORIG 
						, T1.EQ_DED * T1.EQ_EXCH_RT AS EQ1AGGDEDUSD 
						, T1.EQ_DED  AS EQ1AGGDEDORIG 
						, T1.EQ_MIN_DED * T1.EQ_EXCH_RT AS EQ1MINDEDUSD 
						, T1.EQ_MIN_DED AS EQ1MINDEDORIG 
						, T1.EQ_MAX_DED * T1.EQ_EXCH_RT AS EQ1MAXDEDUSD 
						, T1.EQ_MAX_DED AS EQ1MAXDEDORIG 
						, T1.FLOOD_OCC_LIMIT * T1.FLOOD_EXCH_RT AS FLOOD1OCCLMTUSD 
						, T1.FLOOD_OCC_LIMIT AS FLOOD1OCCLMTORIG 
						, T1.FLOOD_AGG_LIMIT * T1.FLOOD_EXCH_RT AS FLOOD1AGGLMTUSD 
						, T1.FLOOD_AGG_LIMIT AS FLOOD1AGGLMTORIG 
						, T1.FLOOD_DED * T1.FLOOD_EXCH_RT AS FLOOD1DEDUSD 
						, T1.FLOOD_DED  AS FLOOD1DEDORIG 
						, T1.FLOOD_MIN_DED * T1.FLOOD_EXCH_RT AS FLOOD1MINDEDUSD 
						, T1.FLOOD_MIN_DED  AS FLOOD1MINDEDORIG 
						, T1.FLOOD_MAX_DED * T1.FLOOD_EXCH_RT AS FLOOD1MAXDEDUSD 
						, T1.FLOOD_MAX_DED AS FLOOD1MAXDEDORIG 
						, T1.MACH_BRKDWN_MAX_DED * T1.MACH_BRKDWN_EXCH_RT AS MBMAXDEDUSD 
						, T1.MACH_BRKDWN_MAX_DED  AS MBMAXDEDORIG 
						, T1.MACH_BRKDWN_MIN_DED * T1.MACH_BRKDWN_EXCH_RT AS MBMINDEDUSD 
						, T1.MACH_BRKDWN_MIN_DED  AS MBMINDEDORIG 
						, T1.MACH_BRKDWN_AGG_LIMIT * T1.MACH_BRKDWN_EXCH_RT AS MBAGGLMTUSD 
						, T1.MACH_BRKDWN_AGG_LIMIT  AS MBAGGLMTORIG 
						, T1.MACH_BRKDWN_SUBLIMIT * T1.MACH_BRKDWN_EXCH_RT AS MBSUBLMTUSD 
						, T1.MACH_BRKDWN_SUBLIMIT AS MBSUBLMTORIG 
						, T1.MACH_BRKDWN_DED * T1.MACH_BRKDWN_EXCH_RT AS MBDEDUSD 
						, T1.MACH_BRKDWN_DED AS MBDEDORIG 
						, ISNULL(T1.OCC_LIMIT1, 0.0) * ISNULL(T1.OCC_EXCH_RT, 0.0) AS OCCLMTUSD 
						, ISNULL(T1.OCC_LIMIT1, 0.0) AS OCCLMTORIG 
						, ISNULL(T1.OCC_PART_OF, 0.0) * ISNULL(T1.OCC_EXCH_RT, 0.0) AS OCCPARTODUSD 
						, ISNULL(T1.OCC_PART_OF, 0.0) AS OCCPARTODORIG 
						, T1.OCC_ATTACH * T1.OCC_EXCH_RT AS OCCATTUSD 
						, T1.OCC_ATTACH AS OCCATTORIG 
						, T1.SIR_LIMIT * T1.SIR_EXCH_RT AS SIRLMTUSD 
						, T1.SIR_LIMIT AS SIRLMTORIG 
						, T1.WIND_OCC_LIMIT * T1.WIND_EXCH_RT AS WIND1OCCLMTUSD 
						, T1.WIND_OCC_LIMIT AS WIND1OCCLMTORIG 
						, T1.WIND_AGG_LIMIT * T1.WIND_EXCH_RT AS WIND1AGGLMTUSD 
						, T1.WIND_AGG_LIMIT AS WIND1AGGLMTORIG 
						, T1.WIND_DED * T1.WIND_EXCH_RT AS WIND1DEDUSD 
						, T1.WIND_DED AS WIND1DEDORIG 
						, T1.AWAC_TERR_PREMIUM AS AWTERRPRM 
						, T1.TERR_EXCH_RT AS TERREXCHRT 
						, T1.AWAC_NON_TERRORISM_PREM AS AWNONNTERRPRM 
						, DATEPART(YEAR, T1.INCEPT__1) AS CY 
						, T1.AOP_MIN_DEDUCTIBLE 
						, T1.AOP_MAX_DEDUCTIBLE 
						, T1.DeclarationType
						, T1.DEDUCTIBLETYPE
						, T1.WORKSGENERAL 
						, T1.MAINTENANCE 
						, T1.TESTINGCOMMISSIONING 
						, T1.ALOPDeductible
						, T1.TPLDeductible
						, T1.PMLAMOUNTORIG
						, T1.PMLAMOUNTUSD 
						, T1.PMLPERCENT 
						, T1.AWTSIORIG
						, T1.AWTSIUSD
						, T1.TSIORIG 
						, T1.TSIUSD 
                                                , T1.sd_orig_curr
                                                , T1.risk_loc_ctry_name
						, ATT_PLCY.ADR_LEVEL
                --INTO AW_STG.dbo.TMP_SAS_Policy
                FROM    #tmpATT_PLCY ATT_PLCY
                        INNER JOIN #tmpT1 T1 ON ATT_PLCY.MSTR_PLCY_CD = T1.MSTR_PLCY_CD
                        LEFT JOIN EDW_PREPROD.dbo.NAIC_2007 NAIC_2007_Assured ON T1.ASSRD_NAIC = NAIC_2007_Assured.NAIC_Code
                WHERE   ( ( ATT_PLCY.POLICY_SOURCE = 'GENIUS'
                            AND T1.OCC_LIMIT1 + T1.AGG_LIAB_LIMIT > 1
                          )
                          OR
                          ( ATT_PLCY.POLICY_SOURCE = 'WEBSURE'
                            AND T1.PLCY_NBR LIKE '%/%'
                            --AND ISNULL(T1.OCC_ATTACH, 0) != 0
                          )

                          OR ( ATT_PLCY.POLICY_SOURCE IN ( 'OPENBOX', 'DRAGON', 'FIRSTGEN', 'PREMIUM'  ) )
                          OR ( ATT_PLCY.POLICY_SOURCE = 'GENIUS'
                               AND T1.PLCY_SD_RECUR_FLG NOT IN (
                               'Not classified at this level' )
                             )
                        );  
        
		-- drop table sandbox.dbo.TMP_SAS_Policy

		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG();



	-- fix the quote number for Genius and Dragon
        SELECT  RelatedPolicy COLLATE SQL_Latin1_General_CP1_CI_AS RelatedPolicy ,
                PolicyNumber COLLATE SQL_Latin1_General_CP1_CI_AS policynumber
        INTO    #tmp_LOOKUP_RELATED_POLICIES
        FROM    EDW_PREPROD.dbo.LOOKUP_RELATED_POLICIES;
	
        UPDATE  AW_STG.actuarial.Sas_Policy
        SET     QuoteNbr = rp.RelatedPolicy
        FROM    AW_STG.actuarial.Sas_Policy pol
                LEFT OUTER JOIN #tmp_LOOKUP_RELATED_POLICIES rp ON pol.PlcyNbr = rp.policynumber COLLATE DATABASE_DEFAULT
        WHERE   PlcySrc = 'GENIUS'
        OPTION  ( MAXDOP 1, MERGE JOIN );


        UPDATE  AW_STG.actuarial.Sas_Policy
        SET     QuoteNbr = RIGHT(PlcyNbr, 6)
        FROM    AW_STG.actuarial.Sas_Policy pol
                LEFT OUTER JOIN #tmp_LOOKUP_RELATED_POLICIES rp ON pol.PlcyNbr = rp.policynumber COLLATE DATABASE_DEFAULT
        WHERE   PlcySrc = 'DRAGON'
        OPTION  ( MAXDOP 1, MERGE JOIN );		
			
		IF EXISTS ( SELECT  *
                      FROM    tempdb.dbo.sysobjects
                      WHERE   id = OBJECT_ID('tempdb.dbo.#tmpSAS_Policy_DragonLimits') )
          DROP TABLE #tmpSAS_Policy_DragonLimits;	
			
				
        SELECT  CASE WHEN LEN(SUBID) < 6
                     THEN ISNULL(SUBPOLICYNO,
                                 REPLICATE('0', 6 - LEN(SUBID)) + SUBID) + '/'
                          + REPLICATE('0', 6 - LEN(SUBID)) + SUBID
                     ELSE ISNULL(SUBPOLICYNO, SUBID) + '/' + SUBID
                END AS PolicyNo ,
                ISNULL(CONVERT(FLOAT, SUBDED1), 0) AS AOPDeductibleUSD ,
                ISNULL(CONVERT(FLOAT, SUBLIMIT1), 0) AS OccLimitUSD ,
                ISNULL(CONVERT(FLOAT, SUBLIMIT3), 0) AS OccPartOfUSD
        INTO    #tmpSAS_Policy_DragonLimits
        FROM    SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC
        WHERE   1 = 1
                AND ISNULL(CONVERT(FLOAT, SUBDED1), 0)
                + ISNULL(CONVERT(FLOAT, SUBLIMIT1), 0)
                + ISNULL(CONVERT(FLOAT, SUBLIMIT3), 0) <> 0
                AND SUBAWPRODUCTLINE IN ( 'p1', 'im' );
				
			
        UPDATE  pol
        SET     AOPDeductibleUSD_ = lmt.AOPDeductibleUSD ,
                OCCLMTUSD = lmt.OccLimitUSD ,
                OCCLMTORIG = lmt.OccLimitUSD ,
                OCCPARTODUSD = lmt.OccPartOfUSD ,
                OCCPARTOFORIG = lmt.OccPartOfUSD
        FROM    AW_STG.actuarial.Sas_Policy pol
                INNER JOIN #tmpSAS_Policy_DragonLimits lmt ON lmt.PolicyNo = pol.PlcyNbr COLLATE DATABASE_DEFAULT
				

		-- Request #1 INC0306430 Add PMD Flags
		IF EXISTS ( SELECT  *
                      FROM    tempdb.dbo.sysobjects
                      WHERE   id = OBJECT_ID('tempdb.dbo.#tmpSAS_Policy_PMD') )
          DROP TABLE #tmpSAS_Policy_PMD;	

        SELECT DISTINCT
                p.policynumber ,
                CASE p.is_pmd_non_renewal
                  WHEN 'N' THEN 'Y'
                  ELSE 'N'
                END is_pmd_renewal ,
                p.Expected_Loss_Ratio_Perc ,
                p.Deductibles_Limits_Perc ,
                p.Breadth_of_Cover_Perc ,
                p.All_Other_Factors_Perc ,
                p.Pure_Rate_Change_Perc ,
                COALESCE(corp.Corporate_Rate_Change_Perc, p.Corp_Rate_Change_Perc, 0.00) Corporate_Rate_Change_Perc -- 2022-08-12 ststeedman SD-15339 Corp_Rate_Change_perc for OpenBox from pricing
        INTO    #tmpSAS_Policy_PMD
        FROM    EDW_Staging.dbo.TBL_PRICING_PMD p
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.PLCY_NBR = p.policynumber COLLATE Latin1_General_CI_AI -- only direct
                LEFT OUTER JOIN ( SELECT    LTRIM(RTRIM(mst.MAPORF)) AS Policynumber ,
                                            LTRIM(RTRIM(ext.MYC103)) AS PMD_non_Renewal , --flip the flag to be consistent with OB
                                            LTRIM(RTRIM(REPLACE(ext.MYCO02, '',
                                                              NULL))) AS Non_Renewal_Reason ,
                                            ISNULL(ext.MYENU2, 0) AS Expected_Loss_Ratio_Perc ,
                                            ISNULL(ext.MYENU3, 0) AS Deductibles_Limits_Perc ,
                                            ISNULL(ext.MYENU4, 0) AS Breadth_of_Cover_Perc ,
                                            ISNULL(ext.MYENU5, 0) AS All_Other_Factors_Perc ,
                                            ISNULL(ext.MYENU6, 0) AS Pure_Rate_Change_Perc ,
                                            ISNULL(ext.MYENU8, 0) AS Corporate_Rate_Change_Perc
                                  FROM      SRC_GENIUS_DB.dbo.ZUCODF00_Coverage cov
                                            INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 ced ON cov.COMANU = ced.M0MANU
                                                              AND cov.COMASE = ced.M0MASE
                                                              AND cov.CORKRS = ced.M0RKRS
                                                              AND cov.COSDSQ = ced.M0SDSQ
                                                              AND cov.COCVSQ = ced.M0CVSQ
                                            INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 ext ON ced.M0EDSG = ext.MYEDSG
                                            INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master mst ON cov.COMANU = mst.MAMANU
                                                              AND cov.COMASE = mst.MAMASE
                                  WHERE     cov.COCTCO = 'LYPM'
                                            AND cov.COSDSQ = '001'
                                            AND ISNULL(ext.MYENU8, 0) <> 0
                                ) corp ON corp.Policynumber = p.policynumber COLLATE DATABASE_DEFAULT
        WHERE   p.Expected_Loss_Ratio_Perc + p.Deductibles_Limits_Perc
                + p.Breadth_of_Cover_Perc + p.All_Other_Factors_Perc
                + p.Pure_Rate_Change_Perc <> 0;
	
        UPDATE  pol
        SET     is_pmd_renewal = pmd.is_pmd_renewal ,
                Expected_Loss_Ratio_Perc = pmd.Expected_Loss_Ratio_Perc ,
                Deductibles_Limits_Perc = pmd.Deductibles_Limits_Perc ,
                Breadth_of_Cover_Perc = pmd.Breadth_of_Cover_Perc ,
                All_Other_Factors_Perc = pmd.All_Other_Factors_Perc ,
                Pure_Rate_Change_Perc = pmd.Pure_Rate_Change_Perc ,
                Corporate_Rate_Change_Perc = pmd.Corporate_Rate_Change_Perc
        FROM    AW_STG.actuarial.Sas_Policy pol
                INNER JOIN #tmpSAS_Policy_PMD pmd ON pmd.policynumber = pol.PlcyNbr COLLATE DATABASE_DEFAULT
		
		-- Request #2 INC0167606 Fix AOPDeductibleUSD for OB Property Data		
        UPDATE  spol
        SET     AOPDeductibleUSD_ = ded.PolicyDeductibleUSD ,
                AOPDeductibleORIG = ded.PolicyDeductible
        FROM    AW_STG.actuarial.Sas_Policy spol
                INNER JOIN ( SELECT mpd.PLCY_NBR ,
                                    MAX(CAST(attp.PLCY_DEDUCTIBLE AS DECIMAL(20,
                                                              2))) AS PolicyDeductible ,
                                    MAX(CAST(attp.PLCY_DEDUCTIBLE_USD AS DECIMAL(20,
                                                              2))) AS PolicyDeductibleUSD --, ---XXX
                             FROM   EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                                    INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                             WHERE  1 = 1
                                    AND attp.POLICY_SOURCE = 'openbox'
                                    AND CAST((ISNULL(attp.PLCY_DEDUCTIBLE_USD, '0')) AS DECIMAL(20,2)) <> 0
                             GROUP BY mpd.PLCY_NBR
                           ) ded ON ded.PLCY_NBR = spol.PlcyNbr COLLATE Latin1_General_CI_AI
        WHERE   1 = 1
                AND spol.PlcySrc = 'OPENBOX'
                AND spol.AGGLIABPARTOFUSD IS NOT NULL;

		-- Request #5 INC0167606 Add ÃƒÂ¢Ã¢â€šÂ¬Ã‹Å“Policy TypeÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ to SAS_Policy table (declaration type)
        UPDATE  spol
        SET     DeclarationType = lkb.policytype
        FROM    AW_STG.actuarial.SAS_Policy spol
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_BINDER lkb ON lkb.policynumber COLLATE Latin1_General_CI_AI = spol.PlcyNbr; 

		-- Request #6 INC0071591 ÃƒÂ¢Ã¢â€šÂ¬Ã¢â‚¬Å“ Add Aggregate Deductible and Maintenance Deductible usd and OC fields
-- AggregatedDeductible AND MaintenanceDeductible
-- SD level
		IF EXISTS ( SELECT  *
                      FROM    tempdb.dbo.sysobjects
                      WHERE   id = OBJECT_ID('tempdb.dbo.#tmpSAS_Policy_MaintDed') )
          DROP TABLE #tmpSAS_Policy_MaintDed;

        SELECT  PolicyNumber ,
                SDCode ,
--ORIG_CURR_CD,
--OCC_EXCH_RT,
                AggregatedDeductible ,
                MaintenanceDeductible ,
                AggregatedDeductible * OCC_EXCH_RT AggregatedDeductibleUSD ,
                MaintenanceDeductible * OCC_EXCH_RT MaintenanceDeductibleUSD
		    INTO    #tmpSAS_Policy_MaintDed
        FROM    EDW_PREPROD.dbo.LOOKUP_GENIUS_MAINT_DEDUCTIBLE mdd
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd ON sd.PLCY_SECT_DET_CD = SDCode
                                                              AND sd.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY moc ON moc.OLD_ORIG_CURR_CD = SD_ORIG_CURR
                                                              AND moc.END_DATE = '12/31/9999'
        WHERE   AggregatedDeductible + MaintenanceDeductible <> 0;

        UPDATE  spol
        SET     AggregatedDeductible = lkb.AggregatedDeductible ,
                MaintenanceDeductible = lkb.MaintenanceDeductible ,
                AggregatedDeductibleUSD = lkb.AggregatedDeductibleUSD ,
                MaintenanceDeductibleUSD = lkb.MaintenanceDeductibleUSD                 
        FROM    AW_STG.actuarial.SAS_Policy spol
                INNER JOIN #tmpSAS_Policy_MaintDed lkb ON lkb.policynumber COLLATE Latin1_General_CI_AI = spol.PlcyNbr; 

		-- New Request Add Genius Deductible field
		IF EXISTS ( SELECT  *
                      FROM    tempdb.dbo.sysobjects
                      WHERE   id = OBJECT_ID('tempdb.dbo.#tmpSAS_Policy_GeniusDeductible') )
          DROP TABLE #tmpSAS_Policy_GeniusDeductible;


        SELECT DISTINCT
                zuma.MAPORF AS PolicyNumber,
                comanu + comase + zuco.CORKRS + zuco.COSDSQ AS SDCode,
                zuco.COCVLA AS Deductible,
                zuco.COEAEA AS Rate,
                zuco.COCVLA * zuco.COEAEA AS DeductibleUSD
        INTO #tmpSAS_Policy_GeniusDeductible
        FROM SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco
        INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
         ON zuma.MAMANU = zuco.COMANU
         AND zuma.MAMASE = zuco.COMASE
        WHERE 1=1
        AND zuco.COCTCO = 'aap'

        UPDATE  pol
        SET     pol.Deductible = gd.Deductible ,
                pol.DeductibleUSD = gd.DeductibleUSD
        FROM    AW_STG.actuarial.SAS_Policy pol
                INNER JOIN #tmpSAS_Policy_GeniusDeductible gd ON gd.PolicyNumber = pol.PlcyNbr COLLATE DATABASE_DEFAULT

        --
        -- EDW-3142 Websure LR and Rate Change Mapping
        --

        -- update some fields in the websure records 
        -- get these values from websure src, load them into a temporary table, then update SAS_Policy
        IF EXISTS ( SELECT  *
                      FROM    tempdb.dbo.sysobjects
                      WHERE   id = OBJECT_ID('tempdb.dbo.#WebsureSrcValues') )
          DROP TABLE #WebsureSrcValues;

        SELECT level1.RecordID,
         (LTRIM(RTRIM((CAST(ISNULL((NULLIF(pol.CertificateNumber, '')), '-9999') AS  VARCHAR(15)) + '/' + CAST(ISNULL(pol.PolicyCode, '-9999') AS  VARCHAR(10)))))) AS PlcyNbr
        , pol.PolicyStatus
        , level1.TabName, level1.FormName
        , level1.ExtraInfo1 AS WebsureSectionCode -- these fields tell us what section detail or LOB to use.
        --, level1.ExtraInfo2
        , level1.ExtraNumeric1 AS Expected_Loss_Ratio_Perc
        , level1.ExtraNumeric2 AS Deductibles_Limits_Perc
        , level1.ExtraNumeric3 AS Breadth_of_Cover_Perc
        , level1.ExtraNumeric4 AS All_Other_Factors_Perc
        , level1.ExtraNumeric5 AS Pure_Rate_Change_Perc
        , level1.ExtraNumeric6 AS Corporate_Rate_Change_Perc
        , CASE level1.ExtraNumeric10
                  WHEN 1 THEN 'N'
                  ELSE 'Y'
                END AS is_pmd_renewal
        --, level1.ExtraNumeric10 AS is_pmd_renewal
        INTO #WebsureSrcValues
        FROM aw_stg.websure.qryEDW_Policy pol
        LEFT JOIN aw_stg.websure.tblExtraInfo level1
        ON pol.PolicyCode = level1.RecordID
        WHERE 1 = 1
        AND pol.SchemeCode IN (612, 672, 692)
        AND pol.CoverFrom >= '2017-12-16' --  we only want to count 2018/01 values
        --AND level1.RecordID = 399713
        --AND level1.RecordID = 378433
        AND level1.TabName = 'Rate Change'
        AND (NULLIF(level1.ExtraNumeric1, 0) IS NOT NULL
         OR NULLIF(level1.ExtraNumeric2, 0) IS NOT NULL
        OR NULLIF(level1.ExtraNumeric3, 0) IS NOT NULL
        OR NULLIF(level1.ExtraNumeric4, 0)IS NOT NULL
        OR NULLIF(level1.ExtraNumeric5, 0) IS NOT NULL
        OR NULLIF(level1.ExtraNumeric6, 0)  IS NOT NULL
        OR NULLIF(level1.ExtraNumeric10, 0)  IS NOT NULL
  )


        UPDATE  pol
        SET     pol.Expected_Loss_Ratio_Perc = ws.Expected_Loss_Ratio_Perc ,
                pol.Deductibles_Limits_Perc = ws.Deductibles_Limits_Perc ,
                pol.Breadth_of_Cover_Perc = ws.Breadth_of_Cover_Perc ,
                pol.All_Other_Factors_Perc = ws.All_Other_Factors_Perc ,
                pol.Pure_Rate_Change_Perc = ws.Pure_Rate_Change_Perc ,
                pol.Corporate_Rate_Change_Perc = ws.Corporate_Rate_Change_Perc ,
                pol.is_pmd_renewal = ws.is_pmd_renewal
        --SELECT pol.PlcyNbr, pol.LOB, ws.PlcyNbr, ws.WebsureSectionCode
        FROM AW_STG.actuarial.SAS_Policy pol
        JOIN #WebsureSrcValues ws
        ON ws.PlcyNbr = pol.PlcyNbr COLLATE DATABASE_DEFAULT -- this needs to be at a lower level than policy.
        JOIN DM_DataStandard.websure.PolicyLOB map
        ON ws.WebsureSectionCode = map.WebsureSectionCode
        AND pol.LOB = map.SectionName

        --
        -- END EDW-3142
        --

		-- update stats on table
        UPDATE STATISTICS AW_STG.actuarial.SAS_Policy;
	



 					
		/*Gather info for etl_controller*/

  SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY();
        SET @v_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id);

		/*Update etl_controller:*/
                       
        exec ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = null,
            @pn_max_processed_event_id = @v_max_event_id;						
						
	commit transaction 

    end try

    begin catch
        
     if @@trancount > 0 
            begin
                rollback transaction ;
            end

        set @v_process_end_datetime = current_timestamp;

        set @v_user_message = 'Error: Loading fact table dbo.SAS_Policy for SAS Reporting';

		/*Update etl_controller:*/

        exec ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id;
            
		/*Log error in error_log table */

        exec ETL.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact Tom Quinn and Guido Govers';

		/*Raise error to SQL Agent*/

        set @v_user_message = error_message();
        set @v_error_severity = error_severity();
        set @v_error_state = error_state();

        raiserror ( @v_user_message, @v_error_severity, @v_error_state );

    end catch	



