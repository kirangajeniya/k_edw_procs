-- Database: IBNR
-- Schema: dbo
-- Procedure: spDashboard_IBNR_AccidentYearNet

-- spDashboard_IBNR_AccidentYearNet '2020012'
CREATE PROCEDURE dbo.spDashboard_IBNR_AccidentYearNet @Period_Current VARCHAR(10)
AS 

	/********************************************************************************************************
	**		Name:	dbo.spDashboard_IBNR_AccidentYearNet
	**		Desc:	Generate NET Accident Year data for a given quarter for use in the Dashboard
	**		Tables:  
	**			dashboard.dbo.StageIBNRCeded
	**	 			Staging table for NET Accident Year data 
	**
	**		Date:		Author:         Description:
	**		----------	------------	---------------------------------------
	**		08/02/2012	Brent Dej	Initial Version
        **              09/12/2012      Brent Dej       Fix issue with NULL OpenBox reserve data
        **              09/12/2012      Brent Dej       Adjust swing rated adjustment logic
        **              09/21/2012      Brent Dej       Change OpenBox currency join
	**              09/24/2012      Brent Dej       Include Ceding Commission in calc
        **              10/29/2012      Brent Dej       Use new mapping table for Dragon actuarial LOB
        **              11/19/2012      Brent Dej       Workaround for Lexington/Chubb ceded EP issue
        **              11/23/2012      Brent Dej       Fix to curr code join
        **              12/17/2012      Brent Dej       Data fix for bad Lexington/Chubb data and pre-2002 US AY
	**		12/26/2012	rmm		tuning
        **              02/12/2012      Brent Dej       T2 code map: P1 becomes RET
        **              08/19/2013      Brent Dej       Incorporate new business types for AWW
        **              04/17/2014      Brent Dej       Incorporate transactional LOB
        **              05/23/2014      Brent Dej       Clean up DROP/INSERT INTO statements
						07/23/2014		Gray Eastaugh	Update cededswing code to only refer to IBNR_History_Worktable_Ceded_Dragon (EDW_ALLOC_HISTORY table no longer in use after 2014 Q1)
						04/20/2015		Gray Eastaugh	Update to include new Dragon energy lob codes
						08/04/2015		Gray Eastaugh	Update to use combined history table for IBNR
						08/10/2015		Gray Eastaugh	Update to include Lloyds direct IBNR
						07/06/2016		Gray Eastaugh	Update to use L-Codes instead of T-codes
						2017-08-14		Gray Eastaugh	Update to exclude Premium/FirstGen data (for now as we don't have IBNR for it).
						2018-10-17		Gray Eastaugh	Update to correct issues with orphaned policies and nulls failing inserts
						2020-01-18		Gray Eastaugh	Update to fix the L02 processing since the addition of FFWW mappings 
	**

	********************************************************************************************************/

    SET NOCOUNT ON
    --SET ANSI_WARNINGS OFF 


	DECLARE @Period_Format VARCHAR(10)
	SET @Period_Format=LEFT(@Period_Current,4) + 'M' + RIGHT(@Period_Current,2)

	DECLARE @Period_Current_Formatted VARCHAR(10)		
	SET @Period_Current_Formatted =LEFT(@Period_Current,4) + '/' + RIGHT(@Period_Current,2)
	
	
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
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

        -- Pre-build EP/GWP table
        TRUNCATE TABLE IBNR.dbo.Dashboard_IBNR_EarnBase

        TRUNCATE TABLE IBNR.dbo.Dashboard_IBNR_Policy

        TRUNCATE TABLE IBNR.dbo.Dashboard_IBNR
        
        TRUNCATE TABLE IBNR.dbo.Dashboard_IBNR_Incurred
        

        INSERT IBNR.dbo.Dashboard_IBNR_EarnBase (
           [PolicyNumber],
           [AccidentYear],
           [ActuarialLob],
           [Sun_T2_Code],
           [EarnPremUSD],
           [PremiumUSD],
           [AcquisitionCostUSD],
           [CommissionUSD],
           [LobName]
           ) 
        SELECT 
			[Policy Number] collate database_default as PolicyNumber,
			LEFT(T1.AdjAccountPeriod,4) as AccidentYear,
			CASE 
				WHEN PolicySource='DRAGON' THEN T2.ReserveGroup collate database_default 
			ELSE ActuarialLob 
			END as ActuarialLob,
			L03 AS Sun_T2_Code,
			SUM(CASE WHEN Branch IN ('AWAC San Francisco','AWAC Chicago','AWAC Boston','AWAC New York')
			AND PolicySource = 'GENIUS'
			AND [Product Department Code] IN ('C1LX','C2LX','C3LX','CASCHUB','CHP','CHUB','P1LX')
			AND USBusinessType = 'Runoff' THEN T1.[Earned Premium (USD)]
			ELSE T1.[Earned Premium (USD)] + T1.[Earned Ceded Premium (USD)] 
			END) AS EarnPremUSD,
			SUM(CASE WHEN Branch IN ('AWAC San Francisco','AWAC Chicago','AWAC Boston','AWAC New York')
			AND PolicySource = 'GENIUS'
			AND [Product Department Code] IN ('C1LX','C2LX','C3LX','CASCHUB','CHP','CHUB','P1LX')
			AND USBusinessType = 'Runoff' THEN T1.[Premium (USD)]
			ELSE T1.[Premium (USD)] + T1.[Ceded Premium (USD)] 
			END) AS PremiumUSD, 
			SUM(T1.[Acquisition Cost (USD)] + T1.[Ceded Acquisition Cost (USD)]) AS AcquisitionCostUSD,
			SUM(T1.[Commission (USD)] + T1.[Brokerage (USD)] + T1.[Ceded Commission (USD)] + T1.[Ceded Brokerage (USD)] + T1.[Ceding Commission (USD)]) AS CommissionUSD,
			T1.LOB_CD COLLATE database_default AS LobName
        FROM EARNINGS.dbo.TBL_EP_GP T1 
             LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE T2 
                  ON T1.FinProdGroup=T2.FINANCIAL_PRODUCT_GRP COLLATE database_default
        WHERE
           T1.AdjAccountPeriod<=@Period_Current_Formatted
			AND PolicySource NOT IN ('PREMIUM','FIRSTGEN')
        GROUP BY 
           [Policy Number],
           LEFT(T1.AdjAccountPeriod,4),
           CASE WHEN PolicySource='DRAGON' THEN T2.ReserveGroup COLLATE database_default ELSE ActuarialLob END,
           T1.LOB_CD,
		   L03
		   
					

--	Build a temp table to store the required fields to decode the policy level L-codes
        SELECT 	
			CAST(T1.PLCY_NBR as VARCHAR(25)) collate database_default as PolicyNumber,
			CAST(T2.POLICY_SOURCE as VARCHAR(25)) collate database_default as PolicySource,
			CAST(MIN(T1.PLCY_LOB_CD) AS varchar(30)) collate database_default as LobName, -- LOB is now transactional
			CAST(T1.ASSRD_ST as varchar(50)) collate database_default as AssuredState,
			Cast(T1.BRKR_LEGAL_NM as varchar(50)) collate database_default as BrokerName,
			CAST(T1.BRKRGRP_NAME as varchar(75)) collate database_default as BrokerGroup,
			CAST(T2.DR_GoalGroup as varchar(75)) collate database_default as GoalGroup,
			CAST(T2.DR_PlanGroup as varchar(75)) collate database_default as PlanGroup,
			CASE T2.PGM_PROGRAM_MANAGER
				WHEN null THEN ISNULL(T2.DR_SUBPROGRAM,'Not Coded')
				ELSE ISNULL(T2.PGM_PROGRAM_MANAGER,'Not Coded') 
			END as Program,
			CAST(ISNULL(naic.Sector,'Not Coded') as varchar(125)) collate database_default as Industry,
			CAST('ZZZ' AS VARCHAR(3)) AS L02,
--			CAST('ZZZ' AS VARCHAR(7)) AS L03,
			ISNULL(D6.l6,'ZZZ') collate database_default as L06,
			T1.ASSMD_DIRECT_CD,
			T2.AwwFlag,
			T1.PLCY_PROD_DEPT_CD,
			T1.INSRD_CD,
			T2.US_BUSINESS_TYPE_FLAG,
			T1.BRANCH_CD
	INTO #TmpPolicy
	FROM 
		EDW_PREPROD.dbo.MAP_POLICY_DIRECT T1 INNER JOIN 
		EDW_PREPROD.dbo.ATT_PLCY_EDW T2 
			ON T1.PLCY_NBR=T2.PLCY_NBR 	LEFT OUTER JOIN 
		EDW_PREPROD.dbo.NAIC_2007 naic 
			ON T1.ASSRD_NAIC = naic.NAIC_Code LEFT JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE 
				ON APAE.PLCY_NBR= T1.PLCY_NBR
		LEFT JOIN DM_DataStandard.dbo.DirectL6Mapping D6 ON T1.BRANCH_CD= D6.branchcode
	WHERE 
		T2.POLICY_SOURCE NOT IN ('PREMIUM','FIRSTGEN')
    GROUP BY T1.PLCY_NBR,
            T2.POLICY_SOURCE,
            T1.ASSRD_ST,
            T1.BRKR_LEGAL_NM,
            T1.BRKRGRP_NAME,
            T2.DR_GoalGroup,
            T2.DR_PlanGroup,
            CASE T2.PGM_PROGRAM_MANAGER
	        WHEN NULL 
	            THEN ISNULL(T2.DR_SUBPROGRAM,'Not Coded')
	        ELSE ISNULL(T2.PGM_PROGRAM_MANAGER,'Not Coded') 
            END,
            naic.Sector,
		ISNULL(D6.l6,'ZZZ') collate database_default,
		T1.ASSMD_DIRECT_CD,
		T2.AwwFlag,
		T1.PLCY_PROD_DEPT_CD,
		T1.INSRD_CD,
		T2.US_BUSINESS_TYPE_FLAG,
		T1.BRANCH_CD

	UPDATE #TmpPolicy -- drop table #TmpPolicy
	SET
		L02=DL2M.L2
	FROM
		#TmpPolicy T1
			OUTER APPLY (SELECT TOP 1 * FROM DM_DataStandard.dbo.DirectL2Mapping DL2M WHERE 1=1
				AND ISNULL(NULLIF(CAST(DL2M.BranchCode       AS VARCHAR(100)),'%') ,ISNULL(T1.BRANCH_CD COLLATE DATABASE_DEFAULT,''))				 = ISNULL(T1.BRANCH_CD COLLATE DATABASE_DEFAULT,'')
				AND ISNULL(NULLIF(CAST(DL2M.awwflag       AS VARCHAR(100)),'%') ,ISNULL(T1.AwwFlag,''))				 = ISNULL(T1.AwwFlag,'')
				AND ISNULL(NULLIF(CAST(DL2M.ASSMD_DIRECT_CD  AS VARCHAR(100)),'%') ,ISNULL(T1.ASSMD_DIRECT_CD,''))				 = ISNULL(T1.ASSMD_DIRECT_CD,'')
				AND ISNULL(NULLIF(CAST(DL2M.prod_dept_cd   AS VARCHAR(100)),'%') ,ISNULL( T1.PLCY_PROD_DEPT_CD ,''))				 = ISNULL(T1.PLCY_PROD_DEPT_CD ,'')
				AND ISNULL(NULLIF(CAST(DL2M.fwwflag   AS VARCHAR(100)),'%') ,'') = ''  COLLATE DATABASE_DEFAULT
				AND ISNULL(NULLIF(CAST(DL2M.RD1   AS VARCHAR(100)),'%') ,'') =  '' COLLATE DATABASE_DEFAULT
				  ORDER BY Priority_Key DESC  ) DL2M
				


        --Pre-build Policy Info table
        INSERT IBNR.dbo.Dashboard_IBNR_Policy (
          [PolicyNumber],
          [PolicySource],
          [BranchCode],
          [BranchName],
          [BranchGroup],
          [Sun_T1_Code],
          [LobName],
          [AssuredState],
          [BrokerName],
          [BrokerGroup],
          [GoalGroup],
          [PlanGroup],
          [Program],
          [Industry],
		  L02,
--		  L03,
		  L06
        )
        SELECT 
			PolicyNumber,
			PolicySource,
			'-' AS BranchCode,
			'-' AS BranchName, 
			'-' AS BranchGroup,
			'-' AS Sun_T1_Code, 
			MIN(LobName) as LobName, -- LOB is now transactional
			AssuredState,
			BrokerName,
			BrokerGroup,
			GoalGroup,
			PlanGroup,
			Program,
			Industry,
			L02,
--			MIN(L03) AS L03,
			L06
		FROM
			#TmpPolicy
		GROUP BY 
			PolicyNumber,
			PolicySource,
			AssuredState,
			BrokerName,
			BrokerGroup,
			GoalGroup,
			PlanGroup,
			Program,
			Industry,
			L02,
			L06



		SELECT 
				CAST (NULL AS VARCHAR(25)) AS PolicySource,
				CAST (NULL AS VARCHAR(50)) AS AssuredState,
				CAST (NULL AS VARCHAR(50)) AS BrokerName,
				CAST (NULL AS VARCHAR(75)) AS BrokerGroup,
				CAST (NULL AS VARCHAR(75)) AS GoalGroup,
				CAST (NULL AS VARCHAR(75)) AS PlanGroup,
				CAST (NULL AS VARCHAR(255)) AS Program,
				CAST (NULL AS VARCHAR(125)) AS Industry,
				PolicyNumber,
				AccidentYear,
				ActuarialLob,
                LobName,
				CAST('ZZZ'AS VARCHAR(3)) AS L02,
				CAST(L03 AS VARCHAR(7)) AS L03,
				CAST('ZZZ' AS VARCHAR(4)) AS L06, 
				SUM(IBNR) as GrossIBNR,
				SUM(EarnPremUSD) as EarnPremUSD,
				SUM(PremiumUSD) as PremiumUSD,
				SUM(AcquisitionCostUSD) as AcquisitionCostUSD,
				SUM(CommissionUSD) as CommissionUSD 
		INTO #Final_EP_IBNR 
	FROM
		(
		SELECT 
				PolicyNumber, 
				AccidentYear,
				ActuarialLob,
				LobName,				
				L03,
				SUM(ISNULL(IBNR,0)) as IBNR,
				SUM(ISNULL(EarnPremUSD,0) ) as EarnPremUSD,
				SUM(ISNULL(PremiumUSD,0)) as PremiumUSD,
				SUM(ISNULL(AcquisitionCostUSD,0)) as AcquisitionCostUSD,
				SUM(ISNULL(CommissionUSD,0)) as CommissionUSD
		FROM
			( 	
					SELECT	
						Main.PolicyNumber,
						AccidentYear,
						ActuarialLob,
						IsNull(POL.LobName,'Not Coded') collate database_default LobName,
						Main.L03,
						SUM(ISNULL(GrossIBNR,0) - ISNULL(CededIBNR,0)) as IBNR,
						CAST(0 AS MONEY) AS EarnPremUSD,
						CAST(0 AS MONEY) as PremiumUSD,
						CAST(0 AS MONEY) AS AcquisitionCostUSD,
						CAST(0 AS MONEY) AS CommissionUSD
					FROM
						IBNR.dbo.IBNR_History_Direct_Detail_Key Main  INNER JOIN
						IBNR.map.AllocationSource MapAlloc ON Main.AllocationSourceID=MapAlloc.AllocationSourceID  INNER JOIN
						IBNR.map.ActuarialLob MapActLob ON Main.ActuarialLOBID=MapActLob.ActuarialLobID LEFT OUTER JOIN 
						IBNR.dbo.Dashboard_IBNR_Policy POL ON Main.PolicyNumber = POL.PolicyNumber collate database_default
					WHERE
						MapAlloc.AllocationSource='Dragon Ced'
						AND SunPeriod=@Period_Current					
					GROUP BY 
						Main.PolicyNumber,
						AccidentYear,
						ActuarialLob,
						IsNull(POL.LobName,'Not Coded') collate database_default ,
						Main.L03
				UNION ALL
						-- Transaction Lob exists for everything else except Dragon Ced so we can drop the join to get it and use TransactionLob
					SELECT	
						PolicyNumber,
						AccidentYear,
						ActuarialLob,
						IsNull(MapLob.TransactionLob,'Not Coded') LobName,
						L03,
						SUM(ISNULL(GrossIBNR,0) - ISNULL(CededIBNR,0)) as IBNR,
						CAST(0 AS MONEY) AS EarnPremUSD,
						CAST(0 AS MONEY) as PremiumUSD,
						CAST(0 AS MONEY) AS AcquisitionCostUSD,
						CAST(0 AS MONEY) AS CommissionUSD
					FROM
						IBNR.dbo.IBNR_History_Direct_Detail_Key Main  INNER JOIN
						IBNR.map.AllocationSource MapAlloc ON Main.AllocationSourceID=MapAlloc.AllocationSourceID  INNER JOIN
						IBNR.map.ActuarialLob MapActLob ON Main.ActuarialLOBID=MapActLob.ActuarialLobID LEFT OUTER JOIN
						IBNR.map.TransactionLob MapLob ON Main.TransactionLobID=MapLob.TransactionLobID
					WHERE
						MapAlloc.AllocationSource <> 'Dragon Ced'
						AND SunPeriod=@Period_Current					
					GROUP BY 
						Main.PolicyNumber,
						AccidentYear,
						ActuarialLob,
						IsNull(MapLob.TransactionLob,'Not Coded') ,
						L03
				UNION ALL
					SELECT	
						Main.PolicyNumber,
						AccidentYear,
						ActuarialLob,
						IsNull(POL.LobName,'Not Coded') collate database_default LobName,
						Main.L03,
						0 as IBNR,
						SUM(CededPremiumChange * -1) as EarnPremUSD,
						SUM(CededPremiumChange * -1) as PremiumUSD,
						CAST(0 AS MONEY) AS AcquisitionCostUSD,
						CAST(0 AS MONEY) AS CommissionUSD
					FROM
						IBNR.dbo.IBNR_History_SwingRated_Key Main  INNER JOIN
						IBNR.map.ActuarialLob MapActLob ON Main.ActuarialLOBID=MapActLob.ActuarialLobID LEFT OUTER JOIN
						IBNR.dbo.Dashboard_IBNR_Policy POL ON Main.PolicyNumber = POL.PolicyNumber collate database_default
					WHERE
						SunPeriod<=@Period_Current					
					GROUP BY 
						Main.PolicyNumber,
						AccidentYear,
						ActuarialLob,
						 IsNull(POL.LobName,'Not Coded') collate database_default,
						Main.L03
					HAVING SUM(CededPremiumChange)<>0
			UNION ALL
				SELECT	
					PolicyNumber,
					AccidentYear,
					ActuarialLob,
					LobName,
					Sun_T2_Code AS L03,
					0 AS GrossIBNR,
					SUM(EarnPremUSD) as EarnPremUSD,
					SUM(PremiumUSD) as PremiumUSD,
					SUM(AcquisitionCostUSD) as AcquisitionCostUSD,
					SUM(CommissionUSD) as CommissionUSD 
				FROM
					IBNR.dbo.Dashboard_IBNR_EarnBase
				GROUP BY 
					PolicyNumber,
					AccidentYear,
					ActuarialLob,
					LobName,
					Sun_T2_Code
				) T1_UNION_ALL
		GROUP BY
				PolicyNumber, 
				AccidentYear,
				ActuarialLob,
				LobName,				
				L03
	)	IBNR_EP_Measures
	GROUP BY 
					PolicyNumber,
					AccidentYear,
					ActuarialLob,
					LobName,
					L03


	UPDATE 
		#Final_EP_IBNR
	SET
		PolicySource=Pol.PolicySource,
		AssuredState=Pol.AssuredState,
		BrokerName=Pol.BrokerName,
		BrokerGroup=Pol.BrokerGroup,
		GoalGroup=Pol.GoalGroup,
		PlanGroup=Pol.PlanGroup,
		Program=Pol.Program,
		Industry=Pol.Industry,
		L02=Pol.L02,
--		L03=Pol.L03,
		L06=Pol.L06
	FROM 
		#Final_EP_IBNR T_IBNR LEFT OUTER JOIN
		IBNR.dbo.Dashboard_IBNR_Policy Pol
			ON T_IBNR.PolicyNumber=Pol.PolicyNumber

-- Need to update the nulls for policies that have allocations based on losses and have no earnings.
-- Or policies that have since changed policy numbers after IBNR was run (no longer exist in EPGP or MPD) and will have nulls

SELECT DISTINCT PolicyNumber INTO #PolFail FROM #Final_EP_IBNR WHERE L02 IS NULL OR L06 IS null

SELECT 	DISTINCT
	PF.PolicyNumber,
	ISNULL(Pol.policy_source,'Not Coded') AS PolicySource,
	ISNULL(Pol.ASSRD_ST,'Not Coded') AS AssuredState,
	ISNULL(pol.BRKR_NAME,'Not Coded') AS BrokerName,
	ISNULL(pol.BRKRGRP_NAME,'Not Coded') AS BrokerGroup,
	'Not Coded' AS GoalGroup,
	'Not Coded' AS PlanGroup,
	'Not Coded' AS Program,
	'Not Coded' AS Industry,
	ISNULL(RSC.L02,'ZZZ') AS L02,
	ISNULL(RSC.L06,'ZZZ') AS L06
INTO
	#PF_Details
FROM 
	#PolFail PF LEFT JOIN
	EDW_PREPROD.dbo.map_policy_direct pol
		ON pf.PolicyNumber=pol.plcy_nbr COLLATE DATABASE_DEFAULT LEFT JOIN
	EDW_PREPROD.whsusr.rs_direct_claim rsc 
		ON rsc.direct_mstr_plcy_oid=pol.be_id 
	
UPDATE 
	Final
SET
	PolicySource=PF.PolicySource,
	AssuredState=PF.AssuredState,
	BrokerName=PF.BrokerName,
	BrokerGroup=PF.BrokerGroup,
	GoalGroup=PF.GoalGroup,
	PlanGroup=PF.PlanGroup,
	Program=PF.Program,
	Industry=PF.Industry,
	L02=PF.L02,
	L06=PF.L06
FROM 
	#Final_EP_IBNR Final JOIN
	#PF_Details PF	
		ON Final.PolicyNumber=PF.PolicyNumber

	
	



-- IBNR and Earnings merge data
        INSERT IBNR.dbo.Dashboard_IBNR (
          [PolicySource],
          [ActuarialLOB],
          [BranchCode],
          [BranchName],
          [BranchGroup],
          [Sun_T1_Code],
          [Sun_T2_Code],
          [LobName],
          [AssuredState],
          [BrokerName],
          [BrokerGroup],
          [GoalGroup],
          [PlanGroup],
          [Program],
          [Industry],
          [AccidentYear],
          [IBNR],
          [EarnPremUSD],
          [PremiumUSD],
          [AcquisitionCostUSD],
          [CommissionUSD]
        )
		SELECT
			PolicySource,
			ActuarialLOB,
			L06 AS BranchCode,
			'' AS BranchName,
			'' AS BranchGroup,
			L02 AS Sun_T1_Code,
			L03 AS Sun_T2_Code,
			LobName,
			AssuredState,
			BrokerName,
			BrokerGroup,
			GoalGroup,
			PlanGroup,
			Program,
			Industry,
			AccidentYear,
			GrossIBNR AS IBNR,
			EarnPremUSD,
			PremiumUSD,
			AcquisitionCostUSD,
			CommissionUSD
		FROM
			 #Final_EP_IBNR
	


        -- Claim reserve ITD using FX rate calculation
        SELECT 
			CASE WHEN CLAIM_SOURCE='iVOS' THEN 'DRAGON' ELSE CLAIM_SOURCE END collate database_default as PolicySource,
			CASE WHEN CLAIM_SOURCE='iVOS' THEN MAP.RESERVEGROUP collate database_default ELSE ATT_POL.ACTUARIAL_LOB END collate database_default  as ActuarialLOB,
                CASE 
                   WHEN ATT_POL.PLCY_NBR IN ('C000967/006','U005812308/001','C007794/001','C006630/001','C009075/001','U003259190/001','U007184125/001') 
		      THEN 'B' 
                   WHEN (ATT_POL.US_BUSINESS_TYPE_FLAG='-9999' OR POL.BRCHGRP_CD<>'USA') AND ATT_POL.AwwFlag = 'Y' 
                      THEN 'IM' 
                   WHEN (ATT_POL.US_BUSINESS_TYPE_FLAG='-9999' OR POL.BRCHGRP_CD<>'USA') 
                      THEN 'I'
                   WHEN (ATT_POL.US_BUSINESS_TYPE_FLAG='B') AND ATT_POL.AwwFlag = 'Y' 
                      THEN 'BM'
                   WHEN (ATT_POL.US_BUSINESS_TYPE_FLAG='B')  
                      THEN 'B'
                   WHEN (ATT_POL.US_BUSINESS_TYPE_FLAG='S') AND ATT_POL.AwwFlag = 'Y' 
                      THEN 'SM'
                   WHEN (ATT_POL.US_BUSINESS_TYPE_FLAG='S')
                      THEN 'S'
                   ELSE ISNULL(ATT_POL.US_BUSINESS_TYPE_FLAG,'X')
                END as Sun_T1_Code,                --
                CASE WHEN POL.PLCY_NBR='P000075' THEN 'GEN'
                     WHEN POL.PLCY_NBR IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
                     WHEN POL.PLCY_PROD_DEPT_CD = 'P1' AND POL.LOB_CD IN ('GEN','INT') THEN 'GEN'
                     WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
                     WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.LOB_CD ='TRSM' THEN 'TRSM'
                     WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.LOB_CD ='FGP' THEN 'FGP'
                     WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.LOB_CD ='RET' THEN 'RET'
                     WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.POLICY_SOURCE='DRAGON' THEN 'GEN'
                     WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.ACTUARIAL_LOB LIKE '%Property%' THEN 'GEN'
                     WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.ACTUARIAL_LOB LIKE '% GP%' THEN 'GEN'
                     WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.ACTUARIAL_LOB LIKE '%Energy%' THEN 'ENER'
                     ELSE POL.PLCY_PROD_DEPT_CD collate database_default END AS Sun_T2_Code,
		CAST(POL.BRANCH_CD as VARCHAR(10)) collate database_default  as BranchCode,
		'-' AS BranchName,--CAST(POL.BRANCH_NAME as VARCHAR(100)) collate database_default  as BranchName,
		'-' AS BranchGroup,--CAST(POL.BRCH_GRP_NAME as VARCHAR(10)) collate database_default as BranchGroup,
		CAST(POL.PLCY_LOB_CD as varchar(30)) collate database_default  as LobName,
		CAST(POL.ASSRD_ST as varchar(50)) collate database_default as AssuredState,
		Cast(POL.BRKR_NAME as varchar(50)) collate database_default as BrokerName,
		CAST(POL.BRKRGRP_NAME as varchar(75)) collate database_default as BrokerGroup,
		CAST(ATT_POL.DR_GoalGroup as varchar(75)) collate database_default as GoalGroup,
		CAST(ATT_POL.DR_PlanGroup as varchar(75)) collate database_default as PlanGroup,
		CASE ATT_POL.PGM_PROGRAM_MANAGER
			WHEN null THEN ISNULL(ATT_POL.DR_SUBPROGRAM,'Not Coded')
			ELSE ISNULL(ATT_POL.PGM_PROGRAM_MANAGER,'Not Coded')
		END as Program,
                CAST(ISNULL(naic.Sector,'Not Coded') as varchar(125)) collate database_default as Industry,
		ISNULL(CAST(YEAR(CLM.DT_LOSS_FROM) as VARCHAR(10)),'1900') as AccidentYear,
		SUM(RSC.CLM_RES_USD) as ClaimReserveUSD,
		SUM(RSC.CLM_RES_ORIG * FX.ExchangeRate) as ClaimReserveUSD_FX,
		SUM(RSC.CLM_PD_USD) as PaidClaimUSD,
		SUM(RSC.CLM_RES_RI_USD) as ClaimReserveRIUSD,
		SUM(RSC.CLM_RES_RI_ORIG * FX.ExchangeRate) as ClaimReserveRIUSD_FX,
		SUM(RSC.CLM_PD_RI_USD) as PaidClaimRIUSD,
		RSC.L02,
		RSC.L03,
		RSC.L06
	INTO
		#TMP_Incurred
	FROM 
		EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RSC INNER JOIN 
		EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON CLM.BE_ID=RSC.CLM_SECT_OID INNER JOIN
		EDW_PREPROD.dbo.MAP_TIME CLM_PERIOD ON RSC.REPORTING_DAY__OID=CLM_PERIOD.BE_ID INNER JOIN
		EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON RSC.DIRECT_MSTR_PLCY_OID=POL.BE_ID INNER JOIN
		EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_POL ON POL.MSTR_PLCY_CD=ATT_POL.MSTR_PLCY_CD INNER JOIN 
		EDW_PREPROD.dbo.ATT_AMOUNT_RETAINED_FLAG RET ON RSC.AMOUNT_RETAINED_FLAG_OID=RET.BE_ID AND RET.END_DATE='12/31/9999' INNER JOIN
		EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY CURR ON RSC.ORIG_ORIG_CURR_OID=CURR.BE_ID AND CURR.END_DATE='12/31/9999' LEFT OUTER JOIN
		EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES FX ON REPLACE(CLM_PERIOD.MONTH_CODE,'M','/')=FX.JoinMonth collate DATABASE_DEFAULT AND CURR.OLD_ORIG_CURR_CD=CASE WHEN CLAIM_SOURCE = 'OPENBOX' THEN FX.ISOCode ELSE FX.CurrencyCode END   collate DATABASE_DEFAULT  LEFT OUTER JOIN
		EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE MAP ON RSC.FINPRODGROUP=MAP.FINANCIAL_PRODUCT_GRP COLLATE DATABASE_DEFAULT
	        LEFT OUTER JOIN EDW_PREPROD.dbo.NAIC_2007 naic ON POL.ASSRD_NAIC = naic.NAIC_Code LEFT OUTER JOIN
		insight.dbo.sources s ON s.source_key = RSC.source_key
	WHERE
			CLM_PERIOD.MONTH_CODE <=@Period_Format 
			AND RET.BE_NAME='Not Retained'
			AND POL.policy_source NOT IN ('PREMIUM','FIRSTGEN')
	GROUP BY 
		CASE WHEN CLAIM_SOURCE='iVOS' THEN 'DRAGON' ELSE CLAIM_SOURCE END,
		CASE WHEN CLAIM_SOURCE='iVOS' THEN MAP.RESERVEGROUP collate database_default  ELSE ATT_POL.ACTUARIAL_LOB END,
		CASE 
                   WHEN ATT_POL.PLCY_NBR IN ('C000967/006','U005812308/001','C007794/001','C006630/001','C009075/001','U003259190/001','U007184125/001') 
		      THEN 'B' 
                   WHEN (ATT_POL.US_BUSINESS_TYPE_FLAG='-9999' OR POL.BRCHGRP_CD<>'USA') AND ATT_POL.AwwFlag = 'Y' 
                      THEN 'IM' 
                   WHEN (ATT_POL.US_BUSINESS_TYPE_FLAG='-9999' OR POL.BRCHGRP_CD<>'USA') 
                      THEN 'I'
                   WHEN (ATT_POL.US_BUSINESS_TYPE_FLAG='B') AND ATT_POL.AwwFlag = 'Y' 
                      THEN 'BM'
                   WHEN (ATT_POL.US_BUSINESS_TYPE_FLAG='B')  
                      THEN 'B'
                   WHEN (ATT_POL.US_BUSINESS_TYPE_FLAG='S') AND ATT_POL.AwwFlag = 'Y' 
                      THEN 'SM'
                   WHEN (ATT_POL.US_BUSINESS_TYPE_FLAG='S')
                      THEN 'S'
                   ELSE ISNULL(ATT_POL.US_BUSINESS_TYPE_FLAG,'X')
                END,               
                CASE WHEN POL.PLCY_NBR='P000075' THEN 'GEN'
                     WHEN POL.PLCY_NBR IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
                     WHEN POL.PLCY_PROD_DEPT_CD = 'P1' AND POL.LOB_CD IN ('GEN','INT') THEN 'GEN'
                     WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
                     WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.LOB_CD ='TRSM' THEN 'TRSM'
                     WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.LOB_CD ='FGP' THEN 'FGP'
                     WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.LOB_CD ='RET' THEN 'RET'
                     WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.POLICY_SOURCE='DRAGON' THEN 'GEN'
                     WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.ACTUARIAL_LOB LIKE '%Property%' THEN 'GEN'
                     WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.ACTUARIAL_LOB LIKE '% GP%' THEN 'GEN'
                     WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.ACTUARIAL_LOB LIKE '%Energy%' THEN 'ENER'
                     ELSE POL.PLCY_PROD_DEPT_CD collate database_default END,
		POL.BRANCH_CD,
--		POL.BRANCH_NAME,
--		POL.BRCH_GRP_NAME,
		POL.PLCY_LOB_CD,
		POL.ASSRD_ST,
		POL.BRKR_NAME,
		POL.BRKRGRP_NAME,
		ATT_POL.DR_GoalGroup,
		ATT_POL.DR_PlanGroup,
		ISNULL(CAST(YEAR(CLM.DT_LOSS_FROM) as VARCHAR(10)),'1900'),
		CASE ATT_POL.PGM_PROGRAM_MANAGER
			WHEN null THEN ISNULL(ATT_POL.DR_SUBPROGRAM,'Not Coded')
			ELSE ISNULL(ATT_POL.PGM_PROGRAM_MANAGER,'Not Coded')
		END,
                ISNULL(naic.Sector,'Not Coded') ,
		RSC.L02,
		RSC.L03,
		RSC.L06
						
	
	
	
	
	
	
	
	
	
	
	
	
	
	INSERT INTO #TMP_Incurred (
           PolicySource, 
           ActuarialLOB,	
           Sun_T1_Code,
           Sun_T2_Code,
           BranchCode,
           BranchName,
           BranchGroup,
           AccidentYear,
           LobName,
           AssuredState,
           BrokerName,
           BrokerGroup, 
           GoalGroup, 
           PlanGroup,
           Program,
           Industry,
           ClaimReserveUSD, 
           ClaimReserveUSD_FX,
           PaidClaimUSD,
           ClaimReserveRIUSD, 
           ClaimReserveRIUSD_FX,
           PaidClaimRIUSD,
	  	   L02,
		   L03,
		   L06
 )
	SELECT
		PolicySource, 
		ActuarialLOB,	
		Sun_T1_Code,
		Sun_T2_Code,
		T1.BranchCode,
		'-',--BranchName,
		'-',--BranchGroup,
		AccidentYear,
		'Manual Fix'	LobName,
		'Manual Fix'	AssuredState,
		'Manual Fix'	BrokerName,
		'Manual Fix'	BrokerGroup, 
		'Manual Fix'	GoalGroup, 
		'Manual Fix'	PlanGroup,
		'Manual Fix'	Program,
		'Manual Fix'	Industry,
		SUM(ClaimReserveUSD) as ClaimReserveUSD, 
		SUM(ClaimReserveUSD) as ClaimReserveUSD_FX,
		0 as PaidClaimUSD,
		SUM(ClaimReserveRIUSD) as ClaimReserveRIUSD,
		SUM(ClaimReserveRIUSD) as ClaimReserveRIUSD_FX,
		0 as PaidClaimRIUSD,
	  	L02,
		L03,
		L06
	FROM 
		IBNR.dbo.Claim_Reserve_Fix_SunGL T1 LEFT OUTER JOIN
		(SELECT DISTINCT SunBranch as BranchCode, BranchName, BranchGroup FROM EDW_Staging.dbo._USBranchMappings) T2 ON T1.BranchCode=T2.BranchCode
	GROUP BY
		PolicySource, 
		ActuarialLOB,	
		T1.BranchCode,
		BranchName,
		BranchGroup,
		AccidentYear,
		Sun_T1_Code,
		Sun_T2_Code,
	  	   L02,
		   L03,
		   L06



	INSERT IBNR.dbo.Dashboard_IBNR_Incurred (
           [PolicySource],
           [ActuarialLOB],
           [BranchCode],
           [BranchName],
           [BranchGroup],
           [Sun_T1_Code],
           [Sun_T2_Code],
           [AccidentYear],
           [LobName],
           [AssuredState],
           [BrokerName],
           [BrokerGroup],
           [GoalGroup],
           [PlanGroup],
           [Program],
           [Industry],
           [ClaimReserveUSD],
           [ClaimReserveUSD_FX],
           [PaidClaimUSD],
           [ClaimReserveRIUSD],
           [ClaimReserveRIUSD_FX],
           [PaidClaimRIUSD],
	  	   L02,
		   L03,
		   L06
        )
	SELECT
		PolicySource collate database_default as PolicySource, 
		ActuarialLOB collate database_default as ActuarialLOB, 
		BranchCode collate database_default as BranchCode,
		'-',--BranchName collate database_default as BranchName, 
		'-',--BranchGroup collate database_default as BranchGroup,
		Sun_T1_Code collate database_default as Sun_T1_Code, 
		Sun_T2_Code collate database_default as Sun_T2_Code, 
		AccidentYear ,
		LobName collate database_default as LobName,
		AssuredState collate database_default as AssuredState,
		BrokerName collate database_default as BrokerName,
		BrokerGroup collate database_default as BrokerGroup, 
		GoalGroup collate database_default as GoalGroup, 
		PlanGroup collate database_default as PlanGroup,
		Program collate database_default as Program,
		Industry collate database_default as Industry,
		SUM(ClaimReserveUSD) as ClaimReserveUSD, 
		SUM(ClaimReserveUSD_FX) as ClaimReserveUSD_FX, 
		SUM(PaidClaimUSD) as PaidClaimUSD,
		SUM(ClaimReserveRIUSD) as ClaimReserveRIUSD, 
		SUM(ClaimReserveRIUSD_FX) as ClaimReserveRIUSD_FX, 
		SUM(PaidClaimRIUSD) as PaidClaimRIUSD,
	  	L02  collate database_default AS L02 ,
		L03  collate database_default as L03,
		L06 collate database_default AS L06 
	FROM
		#TMP_Incurred
	GROUP BY
		POLICYSOURCE, 
		ActuarialLOB, 
		BranchCode,
		Sun_T1_Code, 
		Sun_T2_Code, 
		AccidentYear,
		LobName,		
		AssuredState,
		BrokerName,
		BrokerGroup,
		GoalGroup, 
		PlanGroup, 
		Program, 
		Industry,
		L02  collate database_default ,
		L03  collate database_default ,
		L06 collate database_default 





        -- NET Merge IBNR, Incurred loss, ep and gp, and ultimates
        TRUNCATE TABLE IBNR.dbo.Dashboard_AccidentYear

        INSERT INTO IBNR.dbo.Dashboard_AccidentYear (
           SunPeriod, 
           AccountPeriod, 
           PolicySource, 
           ActuarialLOB, 
           BranchCode, 
           BranchName, 
           BranchGroup, 
           Sun_T1_Code, 
           Sun_T2_Code, 
           AccidentYear, 
           LobName, 
           AssuredState, 
           BrokerName, 
           BrokerGroup, 
           GoalGroup, 
           PlanGroup, 
           PremUSD, 
           EarnPremUSD, 
           AcquisitionCostUSD, 
           CommissionUSD,
           PaidLossUSD, 
           IncurredLossUSD, 
           IbnrUSD, 
           Program, 
           Industry)
SELECT 
		@Period_Current  as SunPeriod, 
		@Period_Current_Formatted as AccountPeriod,
		PolicySource COLLATE DATABASE_DEFAULT as PolicySource,	
		ActuarialLOB COLLATE DATABASE_DEFAULT as ActuarialLOB,	
		BranchCode COLLATE DATABASE_DEFAULT as BranchCode,	
		'-' as BranchName,	
		'-' as BranchGroup,	
		Sun_T1_Code COLLATE DATABASE_DEFAULT as Sun_T1_Code,	
		Sun_T2_Code COLLATE DATABASE_DEFAULT as Sun_T2_Code,	
		AccidentYear as AccidentYear,	
		LobName COLLATE DATABASE_DEFAULT as LobName,	
		AssuredState COLLATE DATABASE_DEFAULT as AssuredState,	
		BrokerName COLLATE DATABASE_DEFAULT as BrokerName,	
		BrokerGroup COLLATE DATABASE_DEFAULT as BrokerGroup,	
		GoalGroup COLLATE DATABASE_DEFAULT as GoalGroup,	
		PlanGroup COLLATE DATABASE_DEFAULT as PlanGroup,	
		SUM(ISNULL(PremUSD,0)) as PremUSD,
		SUM(ISNULL(EarnPremUSD,0)) AS EarnPremUSD,
		SUM(ISNULL(AcquisitionCostUSD,0)) as AcquisitionCostUSD,
		SUM(ISNULL(CommissionUSD,0)) as CommissionUSD,
		SUM(ISNULL(PaidLossUSD,0)) as PaidLossUSD,
		SUM(ISNULL(IncurredLossUSD,0)) as IncurredLossUSD,
		SUM(ISNULL(IbnrUSD,0)) as IbnrUSD,
		Program COLLATE DATABASE_DEFAULT as Program,
		Industry COLLATE DATABASE_DEFAULT as Industry
FROM
	(
	SELECT
		PolicySource COLLATE DATABASE_DEFAULT as PolicySource,	
		ActuarialLOB COLLATE DATABASE_DEFAULT as ActuarialLOB,	
		L06 COLLATE DATABASE_DEFAULT as BranchCode,	
		L02 COLLATE DATABASE_DEFAULT as Sun_T1_Code,	
		L03 COLLATE DATABASE_DEFAULT as Sun_T2_Code,	
		AccidentYear as AccidentYear,	
		LobName COLLATE DATABASE_DEFAULT as LobName,	
		AssuredState COLLATE DATABASE_DEFAULT as AssuredState,	
		BrokerName COLLATE DATABASE_DEFAULT as BrokerName,	
		BrokerGroup COLLATE DATABASE_DEFAULT as BrokerGroup,	
		GoalGroup COLLATE DATABASE_DEFAULT as GoalGroup,	
		PlanGroup COLLATE DATABASE_DEFAULT as PlanGroup,	
		CAST(0 AS MONEY) as PremUSD,
		CAST(0 AS MONEY) as EarnPremUSD,
		CAST(0 AS MONEY) as AcquisitionCostUSD,
		CAST(0 AS MONEY) as CommissionUSD,
		ISNULL(PaidClaimUSD,0) + ISNULL(PaidClaimRIUSD,0)  as PaidLossUSD,
		ISNULL(ClaimReserveUSD_FX,0) + ISNULL(PaidClaimUSD,0) + ISNULL(ClaimReserveRIUSD_FX,0) + ISNULL(PaidClaimRIUSD,0) AS IncurredLossUSD,
		CAST(0 AS MONEY) as IbnrUSD,
		Program COLLATE DATABASE_DEFAULT as Program,
		Industry COLLATE DATABASE_DEFAULT as Industry
	FROM
		IBNR.dbo.Dashboard_IBNR_Incurred
UNION ALL
	SELECT
		PolicySource COLLATE DATABASE_DEFAULT as PolicySource,	
		ActuarialLOB COLLATE DATABASE_DEFAULT as ActuarialLOB,	
		BranchCode COLLATE DATABASE_DEFAULT as BranchCode,	
		Sun_T1_Code COLLATE DATABASE_DEFAULT as Sun_T1_Code,	
		Sun_T2_Code COLLATE DATABASE_DEFAULT as Sun_T2_Code,	
		AccidentYear as AccidentYear,	
		LobName COLLATE DATABASE_DEFAULT as LobName,	
		AssuredState COLLATE DATABASE_DEFAULT as AssuredState,	
		BrokerName COLLATE DATABASE_DEFAULT as BrokerName,	
		BrokerGroup COLLATE DATABASE_DEFAULT as BrokerGroup,	
		GoalGroup COLLATE DATABASE_DEFAULT as GoalGroup,	
		PlanGroup COLLATE DATABASE_DEFAULT as PlanGroup,	
		ISNULL(PremiumUSD,0) as PremUSD,
		ISNULL(EarnPremUSD,0) as EarnPremUSD,
		ISNULL(AcquisitionCostUSD,0) as AcquisitionCostUSD,
		ISNULL(CommissionUSD,0) as CommissionUSD,
		CAST(0 AS MONEY) as PaidLossUSD,
		CAST(0 AS MONEY) as IncurredLossUSD,
		ISNULL(IBNR,0) AS IbnrUSD,
		Program COLLATE DATABASE_DEFAULT as Program,
		Industry COLLATE DATABASE_DEFAULT as Industry
	FROM
		IBNR.dbo.Dashboard_IBNR T1
	) T1_UNION_FULL_SET

GROUP BY 
		PolicySource COLLATE DATABASE_DEFAULT,	
		ActuarialLOB COLLATE DATABASE_DEFAULT,	
		BranchCode COLLATE DATABASE_DEFAULT,	
		Sun_T1_Code COLLATE DATABASE_DEFAULT,	
		Sun_T2_Code COLLATE DATABASE_DEFAULT,	
		AccidentYear,	
		LobName COLLATE DATABASE_DEFAULT,	
		AssuredState COLLATE DATABASE_DEFAULT,	
		BrokerName COLLATE DATABASE_DEFAULT,	
		BrokerGroup COLLATE DATABASE_DEFAULT,	
		GoalGroup COLLATE DATABASE_DEFAULT,	
		PlanGroup COLLATE DATABASE_DEFAULT,	
		Program COLLATE DATABASE_DEFAULT,
		Industry COLLATE DATABASE_DEFAULT



        DELETE dashboard.dbo.StageIBNRCeded WHERE SunPeriod=@Period_Current

        INSERT INTO dashboard.dbo.StageIBNRCeded
		 (
			SunPeriod, 
			AccountPeriod, 
			PolicySource, 
			ActuarialLOB, 
			BranchCode, 
			BranchName, 
			BranchGroup,
			Sun_T1_Code, 
			Sun_T2_Code, 
			AccidentYear, 
			LobName, 
			AssuredState, 
			BrokerName, 
			BrokerGroup, 
			GoalGroup, 
			PlanGroup, 
			NetPremUSD, 
			NetEarnPremUSD, 
			NetCommissionUSD, 
			NetPaidLossUSD, 
			NetIncurredLossUSD, 
			NetIbnrUSD, 
			NetAcquisitionCostUSD, 
			Program, 
			Industry
		   )
        SELECT 
			SunPeriod, 
			AccountPeriod, 
			PolicySource, 
			ActuarialLOB, 
			ISNULL(BranchCode,'ZZZ') AS BranchCode, 
			BranchName, 
			BranchGroup,
			ISNULL(Sun_T1_Code,'ZZZ') AS Sun_T1_Code, 
			ISNULL(Sun_T2_Code,'ZZZ') AS Sun_T2_Code, 
			AccidentYear, 
			LEFT(IsNull(L.BE_NAME, A.LobName),50),  
			AssuredState, 
			BrokerName, 
			BrokerGroup, 
			GoalGroup, 
			PlanGroup, 
			PremUSD, 
			EarnPremUSD, 
			CommissionUSD, 
			PaidLossUSD, 
			IncurredLossUSD, 
			IbnrUSD, 
			AcquisitionCostUSD, 
			Program, 
			Industry
		FROM 
			IBNR.dbo.Dashboard_AccidentYear  A
				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_LOB L
		ON A.LobName = L.PLCY_LOB_CD  COLLATE DATABASE_DEFAULT
			AND L.END_DATE = '9999-12-31'
		WHERE 
			SunPeriod=@Period_Current
 

  
      /* 
         Data clean up - remove any Lexington/Chubb data invalidly falling under the Intl Insurance segment 
      */ 
      DELETE FROM dashboard.dbo.StageIBNRCeded
         WHERE SunPeriod=@Period_Current
         AND (Sun_T1_Code  LIKE  'GL%' OR Sun_T1_Code LIKE 'GM%')
         AND Sun_T2_Code IN ('XCS9901','XPL9901','XHC9902','XPR9901','XCS9903')

      /*
         Data clean up - move any pre-2002 US Insurance accident year data forward into the 2002 accident year
      */
	UPDATE dashboard.dbo.StageIBNRCeded
		SET AccidentYear = '2002'
		WHERE SunPeriod=@Period_Current
		AND AccidentYear BETWEEN '2000' and '2001'
		AND (Sun_T1_Code NOT LIKE  'GL%' OR Sun_T1_Code LIKE 'GM%')
					
	
	/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	


