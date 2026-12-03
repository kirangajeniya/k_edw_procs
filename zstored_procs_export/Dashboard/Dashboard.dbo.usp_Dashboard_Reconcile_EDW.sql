-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Reconcile_EDW


CREATE	PROCEDURE dbo.usp_Dashboard_Reconcile_EDW
AS 

	--	Get rid of performance killing displays
    SET		nocount ON


      -- get starting point for Dashboard build
      DECLARE @StartYear int
      SELECT @StartYear = CONVERT(int,ParameterValue)
         FROM admin.BuildParameters
         WHERE ParameterName = 'BuildStart'


	-- This bit calculates "Kalido" side of EDW
	SELECT
		replace(mta.MONTH_CODE, 'M', '0') AS Period, 
		pol.BRCH_GRP_NAME AS Region, 
		txnbranch.TXN_BRCH_NAME AS Office, 
		pol.PLCY_PROD_DEPT_NAME AS LineOfBusiness, 
		ISNULL(REPLACE(st.Abbreviation,'-9999','Not Coded'), 'Not Coded') as State, 
		sum(rs.PREMIUMUSD) AS PremiumByPolicy,
		pol.PLCY_NBR AS PolicyNumber, 
		txnlob.TRANSACTION_LOB_NAME AS SubLineOfBusiness, 
		attp.US_BUSINESS_TYPE,
		pol.BRKRGRP_NAME AS BrokerGroup, 
		pol.BRKR_LEGAL_NM AS Broker
	INTO #EdwPolicy
	FROM
		EDW_PREPROD.dbo.MAP_TIME mta, 
		EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol, 
		EDW_PREPROD.dbo.ATT_PLCY_EDW attp, 
		EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs,
		DM_DataStandard.dbo.vwState st,
		EDW_PREPROD.dbo.MAP_TRX_BRCH txnbranch, 
		EDW_PREPROD.dbo.MAP_TRANSACTION_LOB txnlob
	WHERE
		rs.ADJ_ACCT_PERIOD_MONTH__OI = mta.BE_ID and
		pol.BE_ID = rs.DIRECT_MSTR_PLCY_OID and 
		attp.MSTR_PLCY_CD = pol.MSTR_PLCY_CD and
		pol.RISK_LOC_ST_NAME = st.State collate database_default and
		txnbranch.END_DATE = '12/31/9999' and 
		txnlob.END_DATE = '12/31/9999' and
		txnbranch.BE_ID = rs.TXN_BRCH_OID and 
		txnlob.BE_ID = rs.TRANSACTION_LOB_OID
	GROUP BY
		replace(mta.MONTH_CODE, 'M', '0'), 
		pol.BRCH_GRP_NAME, 
		txnbranch.TXN_BRCH_NAME, 
		pol.PLCY_PROD_DEPT_NAME, 
		ISNULL(REPLACE(st.Abbreviation,'-9999','Not Coded'), 'Not Coded'), 
		pol.PLCY_NBR, 
		txnlob.TRANSACTION_LOB_NAME , 
		attp.US_BUSINESS_TYPE,
		pol.PLCY_PROD_GRP_NAME, 
		pol.BRKRGRP_NAME, 
		pol.BRKR_LEGAL_NM
	 HAVING 
		SUM(rs.PREMIUMUSD) <>0


	-- This only deals with earnings
	SELECT 
		REPLACE(AdjAccountPeriod,'/','0') as Period,
		ISNULL(REPLACE (BranchGroup,'USA','US'),'Not Coded') as Region,
		earn.Branch as OFfice,
		ISNULL(lob.LineOfBusiness,'Not Coded') as LineOfBusiness,
		ISNULL(REPLACE(st.Abbreviation,'-9999','Not Coded'), 'Not Coded') as State,
		CONVERT(decimal(20, 2), SUM([Premium (USD)])) as PremiumByPolicy,
		[Policy Number] as PolicyNumber,
		earn.lob_name as SubLineOfBusiness,
		earn.USBusinessType,
		BRKRGRP_NAME as BrokerGroup,
		CONVERT(varchar(100),[Broker Name]) as Broker
	INTO #EarnPolicy
	FROM EARNINGS.dbo.TBL_EP_GP earn
		LEFT JOIN map.EdwUsBUsinessType usbiz
			on earn.[Product Department Name] = usbiz.EdwProductDepartment  COLLATE DATABASE_DEFAULT
		LEFT JOIN map.EdwLineOfBusiness lob
			on earn.[Product Department Name] = lob.EDWLineOfBusiness COLLATE DATABASE_DEFAULT
			AND earn.lob_name = lob.EDWSubLineOfBusiness COLLATE DATABASE_DEFAULT
		LEFT JOIN DM_DataStandard.dbo.vwState st
			on earn.RiskLocationState = st.State
	WHERE
		CONVERT(INT,(LEFT(earn.AccountingPeriod,4))) >= @StartYear
		AND ([Premium (USD)] <> 0) -- Ignore transactions where we have no premium
	GROUP BY
		AdjAccountPeriod,BranchGroup,
		usbiz.NewBusinessType, Branch,
		USBusinessType,lob.LineOfBusiness,
		lob.SubLineOfBusiness,st.Abbreviation,
		[Policy Number],
		[Product Group Name],
		[Product Department Name],
		Lob_Name,
		[Policy Coverage Type],
		BRKRGRP_NAME,[Broker Name],[Assured Name]
		
		
	-- This provides us with all possible combinations
	SELECT Period,PolicyNumber,Office,LineOfBusiness,State
	INTO #Dims
	FROM (
		select distinct Period,PolicyNumber,Office,LineOfBusiness,State From #EdwPolicy 
			UNION
		select distinct Period COLLATE DATABASE_DEFAULT,PolicyNumber COLLATE DATABASE_DEFAULT, Office COLLATE DATABASE_DEFAULT, LineOfBusiness  COLLATE DATABASE_DEFAULT, State COLLATE DATABASE_DEFAULT from #EarnPolicy 
	) sub


	-- This produces the final report comparing both sides of the EDW
	SELECT
		dim.Period,
		dim.PolicyNumber,
		dim.Office,
		dim.LineOfBusiness,
		dim.State,
		edwPremium as EDW,
		earnPremium as Earning,
		edwPremium - earnPremium as Diff
	FROM
		#Dims dim
	LEFT JOIN
		(SELECT Period,PolicyNumber,Office,LineOfBusiness,State,SUM(PremiumByPolicy) as EdwPremium FROM #EdwPolicy GROUP BY Period,PolicyNumber,Office,LineOfBusiness,State) edw
	ON dim.Period = edw.Period COLLATE DATABASE_DEFAULT
		AND dim.PolicyNumber = edw.PolicyNumber COLLATE DATABASE_DEFAULT
		AND dim.Office = edw.Office COLLATE DATABASE_DEFAULT
		AND dim.LineOfBusiness = edw.LineOfBusiness COLLATE DATABASE_DEFAULT
		AND dim.State = edw.State COLLATE DATABASE_DEFAULT
	LEFT JOIN
		(SELECT Period,PolicyNumber,Office,LineOfBusiness,State,SUM(PremiumByPolicy) as EarnPremium FROM #EarnPolicy GROUP BY Period,PolicyNumber,Office,LineOfBusiness,State) earn
	ON dim.Period = earn.Period COLLATE DATABASE_DEFAULT
		AND dim.PolicyNumber = earn.PolicyNumber COLLATE DATABASE_DEFAULT
		AND dim.Office = earn.Office COLLATE DATABASE_DEFAULT
		AND dim.LineOfBusiness = earn.LineOfBusiness COLLATE DATABASE_DEFAULT
		AND dim.State = earn.State COLLATE DATABASE_DEFAULT
	WHERE 
		edwPremium - earnPremium <> 0
	ORDER BY 
		1,2,3,4,5

	
	-- Clean up our temp tables
	drop table #Dims
	drop table #EdwPolicy
	drop table #EarnPolicy
		
    SET		nocount OFF

