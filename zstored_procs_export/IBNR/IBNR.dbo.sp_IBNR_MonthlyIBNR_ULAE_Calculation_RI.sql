-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_MonthlyIBNR_ULAE_Calculation_RI

-- [sp_IBNR_MonthlyIBNR_ULAE_Calculation_RI] '2018011'
CREATE PROC [dbo].sp_IBNR_MonthlyIBNR_ULAE_Calculation_RI
	@Period VARCHAR(10),
	@AdhocAllocationFlag SMALLINT=0
AS 
BEGIN

			/*****************************************************************************
			**		Name:	dbo.sp_IBNR_Load_SunGL_Staging_ULAE_Monthly_RI
			**
			**		Date:		Author:						Description:
			**		----------	------------				------------------------------
			**		02/05/2014	Gray Eastaugh/Max Gluzman	Initial verstion
			**		2018-10-22	Maxwell Hill				Exclude FIRV
			**		2018-12-30	Maxwell Hill				Bugfix LossPick L06 join
			**		2019-05-29	Maxwell Hill				Exclude FIRV from monthly IBNR
			******************************************************************************/


		/*
		o	Entity
		o	Business Type (US Only)									(Always Re-Insurance)
		o	Year of Account (Lloyds only)							UNDERWRITING_YEAR
		o	Line of Business										FINANCIAL_LOB
		o	Branch Office (US and Lloyds)							RPT_OFFICE		
		o	Assumed / Direct					
		o	MAS IE SPLIT (Asian branches only)						(On shore/off shore flag in TIRS)
		o	Property Casualty Treaty Segment (Lloyds only)	
		o	ASLOB (Annual Statement Line of Business â€“ US Only)		(Jim or Bob can answer as to where this is)

		*/
			--DECLARE @Period VARCHAR(10) ='2016009'
			--DECLARE @AdhocAllocationFlag SMALLINT=0


			DECLARE @Reg_Date SMALLDATETIME=CAST(LEFT(@Period,4) as VARCHAR(4)) + '-' +  CAST(RIGHT(@Period,2) as VARCHAR(2)) + '-01'
	
			--Logic below determines the correct prior quarter to later determine the difference when the period does not fall on a quarter.  E.g.  July/August is converted to June
			DECLARE @Prior_Quarter_Period VARCHAR(10)  =DATENAME(year,dateadd(month,-1, DATEADD(quarter,  DATEDIFF(quarter, 0,dateadd(month,1,@Reg_Date) ), 0)) ) + '0' + 
														right('00' + cast(datepart(m, dateadd(month,-1, DATEADD(quarter,  DATEDIFF(quarter, 0,dateadd(month,1,@Reg_Date) ), 0))   ) as varchar),2)


		DELETE  FROM  [dbo].[IBNR_Monthly_Final_ULAE_RI] where SUNPERIOD=@Period and adhocallocationflag=@AdhocAllocationFlag


IF @AdhocAllocationFlag =0 
	BEGIN  

		;with Mapping as (
			SELECT distinct 
			--[RPT_OFF_NAME]  COLLATE DATABASE_DEFAULT as ReportingOffice
			--,DIV_NAME  COLLATE DATABASE_DEFAULT as DIV_NAME
			--,DEPT_NAME  COLLATE DATABASE_DEFAULT as DEPT_NAME
			--,SUB_DEPT_NAME  COLLATE DATABASE_DEFAULT as SUB_DEPT_NAME
			CONTRACT_NBR  COLLATE DATABASE_DEFAULT as CONTRACT_NBR
			--,actuarialLOB  COLLATE DATABASE_DEFAULT as actuarialLOB
			--,FINANCIAL_LOB  COLLATE DATABASE_DEFAULT as Sun_T2_Code
			--,InsurerCode  COLLATE DATABASE_DEFAULT as InsurerCode
			--,isnull(nullif(SunBranchCode,''),'Uncoded')  COLLATE DATABASE_DEFAULT as SunBranchCode
			--,premiumICP  as premiumICP
			--,lossICP   as lossICP
			,ISNULL(SIF_OIF,'Uncoded') as OnShoreFlag
			--,T9_CODE  COLLATE DATABASE_DEFAULT as  T9_PropCasualtyFlag
		--	,Lloydsflag  as Lloydsflag
			FROM EDW_PREPROD.dbo.MAP_CONTRACT_EDW 
			where-- PLCY_SRC='TIRS' and CNTRCT_SEC='$NOOID' and
			DIV_NAME<>'Not classified at this level'  
		)
		

		--SELECT DISTINCT Sun_T2_Code,  SunBranchCode,ReportingOffice,InsurerCode FROM MAPPING 
		
		-- GET THE RESERVES ITD		
		SELECT  
			ISNULL(RSC.ActuarialLob,'Uncoded') as ActuarialLob,
			RSC.contract_NBR,
			RSC.T7_CODE TransactionBranchCode,
			RSC.InsurerCode as TransactionInsurerCode,
			RSC.FINANCIAL_LOB AS Sun_T2_Code,
			RSC.AccidentYear COLLATE database_default as AccidentYear,
			RSC.UNDERWRITING_YEAR  COLLATE database_default as YearOfAccount,
			CASE WHEN Year(RSC.UNDERWRITING_YEAR) >=2025 AND RSC.RPT_OFC_NM IN ('Swiss Operating Co.') AND RSC.MBU= 'SWC' AND RSC.L01= 'SOC' AND RSC.L03 <> 'RPR0203' THEN CONVERT(NUMERIC(18,4), 0)
				ELSE ISNULL(ICP.LossICP, 0.0) END as TransactionICP,  --M.LossICP as TransactionICP, 
			RSC.aslob  COLLATE database_default as TransactionASLOB,
			M.OnShoreFlag,
			RSC.T9_CODE as T9_PropCasualtyFlag,
			Rsc.RPT_OFC_NM as ReportingOffice,
			IIF(RSC.InsurerCode IN ('LSL','LSS'),1,0) AS lloydsflag,
			RSC.Source,
			RSC.solvency_II_regulatory_key as sol2key,
			R.K1CURRENCY_CODE AS OrigCurCode,
			RSC.MBU,
			RSC.l01,
			RSC.l02,
			RSC.l03,
			RSC.l04,
			RSC.l06,
			RSC.l07,
			RSC.l10,
			rsc.gd1,
			SUM(ISNULL(SUMMABLE_OS_LOSS,0))					as ITD_ReserveOrig,
			SUM(ISNULL(SUMMABLE_OS_LOSS_EXP,0))				as ITD_ReserveExpOrig,
			cast(SUM(ISNULL(SUMMABLE_OS_LOSS_USD,0))as float)				as ITD_ReserveUSD,
			cast(SUM(ISNULL(SUMMABLE_OS_LOSS_EXP_USD,0))as float)			as ITD_ReserveExpUSD,
			SUM(ISNULL(SUMMABLE_CEDED_OS_LOSS,0))			as ITD_CededReserveOrig,
			SUM(ISNULL(SUMMABLE_CEDED_OS_LOSS_EXP,0))		as ITD_CededReserveExpOrig,
			SUM(ISNULL(SUMMABLE_CEDED_OS_LOSS_USD,0))		as ITD_CededReserveUSD,
			SUM(ISNULL(SUMMABLE_CEDED_OS_LOSS_EXP_USD,0))	as ITD_CededReserveExpUSD
		INTO #Reserves
		FROM 
			EDW_PREPROD.dbo.RS_TIRS_CLAIMS RSC LEFT JOIN 
			Mapping M on RSC.CONTRACT_NBR=M.CONTRACT_NBR COLLATE DATABASE_DEFAULT
              LEFT JOIN ( SELECT  distinct TIRS_CURRENCY_CODE, K1CURRENCY_CODE  FROM  EDW_PREPROD.dbo.EDW_TIRS_ROE  )  R ON RSC.TIRS_ORIG_CURR_CD COLLATE DATABASE_DEFAULT =R.TIRS_CURRENCY_CODE COLLATE DATABASE_DEFAULT 
			   LEFT JOIN DM_DataStandard.tirs.LegalEntity L ON RSC.RPT_OFC_NM=L.rpt_ofc_nm AND RSC.Source='TIRS'
			 outer APPLY EDW_PREPROD..GET_TIRS_ICP (IIF(RSC.source='openbox','AWAL',L.insurercode),RSC.RPT_OFC_NM,RSC.UNDERWRITING_YEAR, RSC.ICP_CEDED_FLG) ICP
				WHERE
			--reg_date between @Reg_Date_Year_Start and @Reg_Date
			reg_Date <= @Reg_date
		AND NOT	RSC.[RPT_OFC_NM] = 'FIRV'
		GROUP BY
			ISNULL(RSC.ActuarialLob,'Uncoded'),
			RSC.contract_NBR,
			RSC.T7_CODE ,
			RSC.InsurerCode  ,
			RSC.FINANCIAL_LOB ,
			RSC.AccidentYear ,
			RSC.UNDERWRITING_YEAR ,
			CASE WHEN Year(RSC.UNDERWRITING_YEAR) >=2025 AND RSC.RPT_OFC_NM IN ('Swiss Operating Co.') AND RSC.MBU= 'SWC' AND RSC.L01= 'SOC' AND RSC.L03 <> 'RPR0203' THEN CONVERT(NUMERIC(18,4), 0)
				ELSE ISNULL(ICP.LossICP, 0.0) END ,
			RSC.aslob ,
			M.OnShoreFlag,
			rsc.T9_CODE,
			RSC.RPT_OFC_NM,
			IIF(RSC.InsurerCode IN ('LSL','LSS'),1,0),
			RSC.Source,
			RSC.solvency_II_regulatory_key,
			R.K1CURRENCY_CODE,
			RSC.MBU,
			RSC.l01,
			RSC.l02,
			RSC.l03,
			RSC.l04,
			RSC.l06,
			RSC.l07,
			RSC.l10,
			rsc.GD1


		;with IBNR AS (
			SELECT 
				 H.ContractNumber
				,H.ActuarialLob
				,H.TransactionInsurerCode 
				,H.TransactionBranchCode
				,H.Sun_T2_Code
				,H.AccidentYear
				,CAST(H.YearOfAccount AS CHAR(4)) YearOfAccount
				,CONVERT (NUMERIC(18,4),H.TransactionICP ) TransactionICP
				,H.TransactionASLOB
				,H.OnShoreFlag
				,H.T9_PropCasualtyFlag
				,H.ReportingOffice
				,H.Lloydsflag
				,H.PolicySource
				,H.sol2key
				,H.OrigCurCode
				,H.mbu
				,h.L01
				,h.L02
				,h.L03
				,h.L04
				,h.L06
				,h.l07
				,h.L10
				,H.GD1
				,cast(SUM(isnull(GrossIBNR,0))as float) as GrossIBNR_ITD 
				,cast(SUM(isnull(H.GrossIBNROrig,0))as float) as GrossIBNR_ITD_Orig 
			FROM 
				[dbo].[IBNR_History_RI_Detail] H 
				where sunperiod =@Prior_Quarter_Period
				--AND H.AdhocAllocationFlag=@AdhocAllocationFlag
				AND NOT (H.AdhocAllocationFlag =1 AND @Period=@Prior_Quarter_Period)  -- only run for non adhoc if current period is quarter end period.  The adhoc is left for the adhoc flag on quarter end periods
				AND NOT	H.ReportingOffice = 'FIRV'
			group by 
				 H.ContractNumber
				,H.ActuarialLob
				,H.TransactionInsurerCode 
				,H.TransactionBranchCode
				,H.Sun_T2_Code
				,H.AccidentYear
				,CAST(H.YearOfAccount AS CHAR(4))
				,CONVERT (NUMERIC(18,4),H.TransactionICP )
				,H.TransactionASLOB
				,H.OnShoreFlag
				,H.T9_PropCasualtyFlag
				,H.ReportingOffice
				,H.Lloydsflag
				,H.PolicySource
				,H.sol2key
				,H.OrigCurCode
				,H.mbu
				,h.L01
				,h.L02
				,h.L03
				,h.L04
				,h.L06
				,h.l07
				,h.L10
				,H.GD1
		)



		,IBNR_YTD_Current_Month as (
			SELECT  
				 M.ContractNumber
				,M.ActuarialLob
				,M.TransactionInsurerCode
				,isnull(nullif(M.TransactionBranchCode,'-9999'),'Uncoded') as TransactionBranchCode
				,M.Sun_T2_Code
				,M.AccidentYear
				,CAST(M.YearOfAccount AS CHAR(4))YearOfAccount
				,CONVERT (NUMERIC(18,4),M.TransactionICP )TransactionICP
				,M.TransactionASLOB
				,M.OnShoreFlag
				,M.T9_PropCasualtyFlag
				,M.ReportingOffice 	
				,M.SunPeriod
				,M.Lloydsflag
				,M.PolicySource
				,M.sol2key
				,M.OrigCurCode
				,M.mbu
				,m.L01
				,M.L02
				,m.L03
				,M.L04
				,M.L06
				,M.l07
				,M.L10
				,M.GD1
				,SUM(GrossIBNRChange) GrossIBNRChange
				,SUM(GrossIBNRChangeOrig) GrossIBNRChangeOrig
			FROM IBNR.dbo.[IBNR_WorkTable_Monthly_Final_RI] M
			where SunPeriod=@Period
			AND NOT	M.ReportingOffice = 'FIRV'
			group by 
				M.ContractNumber,M.ActuarialLob,M.TransactionInsurerCode,M.TransactionBranchCode,M.Sun_T2_Code,M.AccidentYear,CAST(M.YearOfAccount AS CHAR(4)),CONVERT (NUMERIC(18,4),M.TransactionICP ),M.TransactionASLOB,M.OnShoreFlag,M.T9_PropCasualtyFlag,M.ReportingOffice,M.SunPeriod ,M.Lloydsflag,M.PolicySource,M.sol2key
				,M.OrigCurCode,M.mbu,m.L01,M.L02,m.L03,M.L04,M.L06,M.l07,M.L10,M.GD1
		)


		,IBNR_YTD_Prior_Quarter as (
			SELECT 
				 M.ContractNumber
				,M.ActuarialLob
				,M.TransactionInsurerCode
				,isnull(nullif(M.TransactionBranchCode,'-9999'),'Uncoded') as TransactionBranchCode
				,M.Sun_T2_Code
				,M.AccidentYear
				,CAST(M.YearOfAccount AS CHAR(4))YearOfAccount
				,CONVERT (NUMERIC(18,4),M.TransactionICP ) TransactionICP
				,M.TransactionASLOB
				,M.OnShoreFlag
				,M.T9_PropCasualtyFlag
				,M.ReportingOffice
				,M.SunPeriod
				,M.Lloydsflag
				,M.PolicySource
				,M.sol2key
				,M.OrigCurCode
				,M.mbu
				,m.L01
				,M.L02
				,m.L03
				,M.L04
				,M.L06
				,M.l07
				,M.L10
				,M.GD1
				,SUM(GrossIBNRChange) GrossIBNRChange
				,SUM(GrossIBNRChangeOrig) GrossIBNRChangeOrig
			FROM IBNR.dbo.[IBNR_WorkTable_Monthly_Final_RI] M
			where SunPeriod=@Prior_Quarter_Period
			AND NOT	M.ReportingOffice = 'FIRV'
			group by 
				M.ContractNumber,M.ActuarialLob,M.TransactionInsurerCode,M.TransactionBranchCode,M.Sun_T2_Code,M.AccidentYear,CAST(M.YearOfAccount AS CHAR(4))
				,CONVERT (NUMERIC(18,4),M.TransactionICP ),M.TransactionASLOB,M.OnShoreFlag,M.T9_PropCasualtyFlag,M.ReportingOffice,M.SunPeriod,M.Lloydsflag,M.PolicySource,M.sol2key
				,M.OrigCurCode,M.mbu,m.L01,M.L02,m.L03,M.L04,M.L06,M.l07,M.L10,M.GD1

		)

		, IBNR_Delta_From_Recent_Quarter as (
			SELECT 
				 COALESCE (Q.ContractNumber, M.ContractNumber) as ContractNumber
				,COALESCE (Q.ActuarialLob, M.ActuarialLob  )  as ActuarialLob
				,COALESCE (Q.TransactionInsurerCode, M.TransactionInsurerCode)  as TransactionInsurerCode
				,COALESCE (Q.TransactionBranchCode, M.TransactionBranchCode)  as TransactionBranchCode
				,COALESCE (Q.Sun_T2_Code, M.Sun_T2_Code)  as Sun_T2_Code
				,COALESCE (Q.AccidentYear, M.AccidentYear)  as AccidentYear 
				,COALESCE (Q.YearOfAccount, M.YearOfAccount)  as YearOfAccount
				,COALESCE (Q.TransactionICP, M.TransactionICP)  as TransactionICP
				,COALESCE (Q.TransactionASLOB, M.TransactionASLOB)  as TransactionASLOB
				,COALESCE (Q.OnShoreFlag, M.OnShoreFlag)  as OnShoreFlag
				,COALESCE (Q.T9_PropCasualtyFlag, M.T9_PropCasualtyFlag )  as T9_PropCasualtyFlag
				,COALESCE (Q.ReportingOffice, M.ReportingOffice )  as ReportingOffice
				,COALESCE (Q.Lloydsflag,M.Lloydsflag) as Lloydsflag
				,COALESCE (Q.PolicySource,M.PolicySource) as PolicySource
				,COALESCE (Q.sol2key,M.sol2key) as sol2key
				,COALESCE (Q.OrigCurCode,M.OrigCurCode) as OrigCurCode
				,COALESCE (Q.MBU,M.mbu) as mbu
				,COALESCE (Q.l01,M.l01) as l01
				,COALESCE (Q.l02,M.l02) as l02
				,COALESCE (Q.L03,M.L03) as L03
				,COALESCE (Q.l04,M.l04) as l04
				,COALESCE (Q.L06,M.L06) as L06
				,COALESCE (Q.L07,M.L07) as L07
				,COALESCE (Q.l10,M.l10) as l10
				,COALESCE (Q.gd1,M.gd1) as gd1
				,M.SunPeriod
				,CASE 
					WHEN Q.sunperiod = M.sunperiod THEN 0 
					WHEN (RIGHT(ISNULL(M.sunperiod,''),2) IN ('01','02') OR RIGHT(ISNULL(Q.sunperiod,''),2) IN ('12')  )  THEN isnull(M.GrossIBNRChange,0)
					else isnull(M.GrossIBNRChange,0) -isnull(Q.GrossIBNRChange,0) 
				END as GrossIBNRChange
				,CASE 
					WHEN Q.sunperiod = M.sunperiod THEN 0 
					WHEN (RIGHT(ISNULL(M.sunperiod,''),2) IN ('01','02') OR RIGHT(ISNULL(Q.sunperiod,''),2) IN ('12')  )  THEN isnull(M.GrossIBNRChangeOrig,0)
					else isnull(M.GrossIBNRChangeOrig,0) -isnull(Q.GrossIBNRChangeOrig,0) 
				END as GrossIBNRChangeOrig
			FROM IBNR_YTD_Prior_Quarter Q
			FULL OUTER JOIN IBNR_YTD_Current_Month M on
				ISNULL(M.ContractNumber,'')			= ISNULL(Q.ContractNumber,'')
			and ISNULL(M.ActuarialLob,'')			= ISNULL(Q.ActuarialLob,'')
			and ISNULL(M.TransactionInsurerCode,'')	= ISNULL(Q.TransactionInsurerCode,'')
			and ISNULL(M.TransactionBranchCode,'')	= ISNULL(Q.TransactionBranchCode,'')
			and ISNULL(M.Sun_T2_Code,'')			= ISNULL(Q.Sun_T2_Code,'')
			and ISNULL(M.AccidentYear,'')			= ISNULL(Q.AccidentYear,'')
			and ISNULL(M.YearOfAccount,'')			= ISNULL(Q.YearOfAccount,'')
			and ISNULL(M.TransactionICP,0)			= ISNULL(Q.TransactionICP,0)
			and ISNULL(M.TransactionASLOB,'')		= ISNULL(Q.TransactionASLOB,'')
			and ISNULL(M.OnShoreFlag,'')			= ISNULL(Q.OnShoreFlag,'')
			and ISNULL(M.T9_PropCasualtyFlag,'')	= ISNULL(Q.T9_PropCasualtyFlag,'')
			and ISNULL(M.ReportingOffice,'')	 	= ISNULL(Q.ReportingOffice,'')
			and ISNULL(M.sol2key,0)					= ISNULL(Q.sol2key,0)
			and ISNULL(M.OrigCurCode,'')			= ISNULL(Q.OrigCurCode,'')
			and ISNULL(M.MBU,'')					= ISNULL(Q.MBU,'')
			and ISNULL(M.l01,'')					= ISNULL(Q.l01,'')
			and ISNULL(M.l02,'')					= ISNULL(Q.l02,'')
			and ISNULL(M.L03,'')					= ISNULL(Q.L03,'')
			and ISNULL(M.l04,'')					= ISNULL(Q.l04,'')
			and ISNULL(M.L06,'')					= ISNULL(Q.L06,'')
			and ISNULL(M.L07,'')					= ISNULL(Q.L07,'')
			and ISNULL(M.l10,'')					= ISNULL(Q.l10,'')
			and ISNULL(M.GD1,'')					= ISNULL(Q.GD1,'')

		)


		--, IBNR_with_Monthly as ( 
		SELECT 
			 COALESCE (I.ContractNumber, D.ContractNumber)						ContractNumber
			,COALESCE (I.ActuarialLob, D.ActuarialLob)							ActuarialLob
			,COALESCE (I.TransactionInsurerCode, D.TransactionInsurerCode)		TransactionInsurerCode
			,COALESCE (I.TransactionBranchCode, D.TransactionBranchCode)		TransactionBranchCode
			,COALESCE (I.Sun_T2_Code, D.Sun_T2_Code)							Sun_T2_Code
			,COALESCE (I.AccidentYear, D.AccidentYear) 							AccidentYear		
			,COALESCE (I.YearOfAccount, D.YearOfAccount)						YearOfAccount
			,COALESCE (I.TransactionICP, D.TransactionICP) 						TransactionICP				
			,COALESCE (I.TransactionASLOB, D.TransactionASLOB) 					TransactionASLOB		
			,COALESCE (I.OnShoreFlag, D.OnShoreFlag) 							OnShoreFlag	
			,COALESCE (I.T9_PropCasualtyFlag, D.T9_PropCasualtyFlag)			T9_PropCasualtyFlag 
			,COALESCE (I.ReportingOffice, D.ReportingOffice)					ReportingOffice
			,COALESCE (I.Lloydsflag, D.Lloydsflag)  							Lloydsflag
			,COALESCE (I.PolicySource,D.PolicySource)							PolicySource
			,COALESCE (I.sol2key,D.sol2key)										sol2key
			
			,COALESCE (I.OrigCurCode,D.OrigCurCode)								OrigCurCode
			,COALESCE (I.MBU,D.mbu)												mbu
			,COALESCE (I.l01,D.l01)												l01
			,COALESCE (I.l02,D.l02)												l02
			,COALESCE (I.L03,D.L03)												L03
			,COALESCE (I.l04,D.l04)												l04
			,COALESCE (I.L06,D.L06)												L06
			,COALESCE (I.L07,D.L07)												L07
			,COALESCE (I.l10,D.l10)												l10
			,COALESCE (I.gd1,D.gd1)												gd1

			,isnull(I.GrossIBNR_ITD,0) + isnull(D.GrossIBNRChange,0)			GrossIBNR_ITD
			,isnull(I.GrossIBNR_ITD_Orig,0) + isnull(D.GrossIBNRChangeOrig,0)	GrossIBNR_ITD_Orig
		into #IBNR_with_Monthly
		 FROM IBNR I 
		FULL OUTER join IBNR_Delta_From_Recent_Quarter D 
		on
			ISNULL(I.ContractNumber,'')				= isnull(D.ContractNumber,'')	
		and isnull(I.ActuarialLob,'')				= isnull(D.ActuarialLob,'')	
		and isnull(I.TransactionInsurerCode,'')		= isnull(D.TransactionInsurerCode,'')	
		and isnull(I.TransactionBranchCode,'')		= isnull(D.TransactionBranchCode,'')	
		and isnull(I.Sun_T2_Code,'')				= isnull(D.Sun_T2_Code,'')	
		and isnull(I.AccidentYear,'')				= isnull(D.AccidentYear,'')	
		and isnull(I.YearOfAccount,'')				= isnull(D.YearOfAccount,'')	
		and isnull(I.TransactionICP,0)				= isnull(D.TransactionICP,0)	
		and isnull(I.TransactionASLOB,'')			= isnull(D.TransactionASLOB,'')	
		and isnull(I.OnShoreFlag,'')				= isnull(D.OnShoreFlag,'')	
		and isnull(I.T9_PropCasualtyFlag,'')		= isnull(D.T9_PropCasualtyFlag,'')	
		and isnull(I.ReportingOffice,'')			= isnull(D.ReportingOffice,'')	
		and isnull(I.sol2key,0)						= isnull(D.sol2key,0)	
		and isnull(I.OrigCurCode,'')				= isnull(D.OrigCurCode,'')	
		and isnull(I.MBU,'')						= isnull(D.MBU,'')	
		and isnull(I.l01,'')						= isnull(D.l01,'')	
		and isnull(I.l02,'')						= isnull(D.l02,'')	
		and isnull(I.L03,'')						= isnull(D.L03,'')	
		and isnull(I.l04,'')						= isnull(D.l04,'')	
		and isnull(I.L06,'')						= isnull(D.L06,'')	
		and isnull(I.L07,'')						= isnull(D.L07,'')	
		and isnull(I.l10,'')						= isnull(D.l10,'')	
		and isnull(I.GD1,'')						= isnull(D.GD1,'')	
		--)

		

		INSERT INTO [dbo].[IBNR_Monthly_Final_ULAE_RI]
				   ([SunPeriod]
				   ,[PolicySource]
				   ,[ContractNumber]
				   ,[ReportingOffice]
				   ,[ActuarialLob]
				   ,[Sun_T1_Code]
				   ,[Sun_T2_Code]
				   ,[Sun_T8_Code]
				   ,[T9_PropCasualtyFlag]
				   ,[TransactionInsurerCode]
				   ,[TransactionBranchCode]
				   ,[AccidentYear]
				   ,[YearOfAccount]
				   ,[TransactionICP]
				   ,[TransactionASLOB]
				   ,[OnShoreFlag]
				   ,[Sol2Key]
				   ,[LloydsFlag]
				   ,[GrossIBNR_ITD]
				   ,[ITD_ReserveUSD]
				   ,[ITD_ReserveExpUSD]
				   ,[Adhocallocationflag]

					, [GrossIBNR_ITD_Orig] 
					, [ITD_ReserveOrig] 
					, [ITD_ReserveExpOrig]  

				   ,[origCurCode]
				   ,[MBU]
				   ,[L01]
				   ,[L02]
				   ,[L03]
				   ,[L04]
				   ,[L06]
				   ,[L07]
				   ,[L10]
				   ,[GD1]
				   )
		SELECT 
		@Period,
		COALESCE(I.PolicySource  COLLATE DATABASE_DEFAULT    ,R.Source) as PolicySource
		,COALESCE(I.ContractNumber  COLLATE DATABASE_DEFAULT  ,R.CONTRACT_NBR) as ContractNumber
		,COALESCE(I.ReportingOffice  COLLATE DATABASE_DEFAULT,R.ReportingOffice) ReportingOffice
		,COALESCE(I.ActuarialLob    COLLATE DATABASE_DEFAULT ,R.ActuarialLob)
		,'R' as Sun_T1_Code
		,COALESCE(I.Sun_T2_Code    COLLATE DATABASE_DEFAULT  ,R.Sun_T2_Code) as Sun_T2_Code
		,CASE 
		WHEN COALESCE(I.ReportingOffice COLLATE DATABASE_DEFAULT ,R.ReportingOffice COLLATE DATABASE_DEFAULT)  IN ('Singapore','Labuan','Lloyds','Lloyds China') THEN COALESCE(I.OnShoreFlag COLLATE DATABASE_DEFAULT		,R.OnShoreFlag COLLATE DATABASE_DEFAULT)
		ELSE 'A' -- AssumedDirectFlag
		END as Sun_T8_Code
		,COALESCE(I.T9_PropCasualtyFlag COLLATE DATABASE_DEFAULT, R.T9_PropCasualtyFlag) as T9_PropCasualtyFlag
		,COALESCE(I.TransactionInsurerCode COLLATE DATABASE_DEFAULT   ,R.TransactionInsurerCode) as TransactionInsurerCode
		,COALESCE(I.TransactionBranchCode  COLLATE DATABASE_DEFAULT    ,R.TransactionBranchCode) as TransactionBranchCode
		,COALESCE(I.AccidentYear		  ,R.AccidentYear) as AccidentYear
		,COALESCE(I.YearOfAccount     ,R.YearOfAccount) as YearOfAccount
		,COALESCE(I.TransactionICP     ,R.TransactionICP) as TransactionICP
		,COALESCE(I.TransactionASLOB  COLLATE DATABASE_DEFAULT    ,R.TransactionASLOB) as TransactionASLOB
		,COALESCE(I.OnShoreFlag  COLLATE DATABASE_DEFAULT 		,R.OnShoreFlag) as  OnShoreFlag
		,COALESCE(I.Sol2Key	 		,R.sol2key) as sol2key
		,COALESCE(I.Lloydsflag       ,R.Lloydsflag) as Lloydsflag
		,isnull(I.GrossIBNR_ITD, 0) as  GrossIBNR_ITD   
		,isnull(R.ITD_ReserveUSD,0) as ITD_ReserveUSD
		,isnull(R.ITD_ReserveExpUSD,0) as  ITD_ReserveExpUSD  
		,0 as Adhocallocationflag
		,isnull(I.GrossIBNR_ITD_Orig, 0) as  GrossIBNR_ITD_Orig  
		,isnull(R.ITD_ReserveOrig,0) as ITD_ReserveOrig
		,isnull(R.ITD_ReserveExpOrig,0) as  ITD_ReserveExpOrig
		,COALESCE(i.OrigCurCode  COLLATE DATABASE_DEFAULT,R.OrigCurCode  COLLATE DATABASE_DEFAULT) AS  OrigCurCode
		,COALESCE(i.[MBU]  COLLATE DATABASE_DEFAULT,R.[MBU]  COLLATE DATABASE_DEFAULT) AS [MBU]
		,COALESCE(i.[L01]  COLLATE DATABASE_DEFAULT,R.[L01]  COLLATE DATABASE_DEFAULT) AS [L01]
		,COALESCE(i.[L02]  COLLATE DATABASE_DEFAULT,R.[L02]  COLLATE DATABASE_DEFAULT) AS [L02]
		,COALESCE(i.[L03]  COLLATE DATABASE_DEFAULT,R.[L03]  COLLATE DATABASE_DEFAULT) AS [L03]
		,COALESCE(i.[L04]  COLLATE DATABASE_DEFAULT,R.[L04]  COLLATE DATABASE_DEFAULT) AS [L04]
		,COALESCE(i.[L06]  COLLATE DATABASE_DEFAULT,R.[L06]  COLLATE DATABASE_DEFAULT) AS [L06]
		,COALESCE(i.[L07]  COLLATE DATABASE_DEFAULT,R.[L07]  COLLATE DATABASE_DEFAULT) AS [L07]
		,COALESCE(i.[l10]  COLLATE DATABASE_DEFAULT,R.[l10]  COLLATE DATABASE_DEFAULT) AS [l10]
		,COALESCE(i.[GD1]  COLLATE DATABASE_DEFAULT,R.[GD1]  COLLATE DATABASE_DEFAULT) AS [GD1]
		FROM #RESERVES R 
		FULL OUTER join #IBNR_with_Monthly I on
				isnull(R.CONTRACT_NBR,'')			= isnull(I.ContractNumber,'') COLLATE DATABASE_DEFAULT
			and	isnull(R.ActuarialLob,'')			= isnull(I.ActuarialLob,'') COLLATE DATABASE_DEFAULT
			and	isnull(R.TransactionInsurerCode,'')	= isnull(I.TransactionInsurerCode,'') COLLATE DATABASE_DEFAULT
			and	isnull(R.TransactionBranchCode,'')	= isnull(I.TransactionBranchCode,'') COLLATE DATABASE_DEFAULT
			and	isnull(R.Sun_T2_Code,'')			= isnull(I.Sun_T2_Code,'') COLLATE DATABASE_DEFAULT
			and	isnull(R.AccidentYear,'')			= isnull(I.AccidentYear,'') COLLATE DATABASE_DEFAULT
			and	isnull(R.YearOfAccount,'')			= isnull(I.YearOfAccount,'')
			and	isnull(R.TransactionICP,0)			= isnull(I.TransactionICP,0) 
			and	isnull(R.TransactionASLOB,'')		= isnull(I.TransactionASLOB,'')
			and	isnull(R.OnShoreFlag,'')			= isnull(I.OnShoreFlag,'') COLLATE DATABASE_DEFAULT
			and	isnull(R.T9_PropCasualtyFlag,'')		= isnull(I.T9_PropCasualtyFlag,'') COLLATE DATABASE_DEFAULT
			and	isnull(R.ReportingOffice,'')			= isnull(I.ReportingOffice,'') COLLATE DATABASE_DEFAULT
			and isnull(R.sol2key,0)					= isnull(I.sol2key,0) 
			AND isnull(R.OrigCurCode,'') COLLATE DATABASE_DEFAULT			= isnull(I.OrigCurCode,'') COLLATE DATABASE_DEFAULT
			AND isnull(R.MBU,'')	 COLLATE DATABASE_DEFAULT				= isnull(I.MBU,'') COLLATE DATABASE_DEFAULT
			AND isnull(R.L01,'')	 COLLATE DATABASE_DEFAULT				= isnull(I.L01,'') COLLATE DATABASE_DEFAULT
			AND isnull(R.L02,'')	 COLLATE DATABASE_DEFAULT				= isnull(I.L02,'') COLLATE DATABASE_DEFAULT
			AND isnull(R.L03,'')	 COLLATE DATABASE_DEFAULT				= isnull(I.L03,'') COLLATE DATABASE_DEFAULT
			AND isnull(R.L04,'')	 COLLATE DATABASE_DEFAULT				= isnull(I.L04,'') COLLATE DATABASE_DEFAULT
			AND isnull(R.L06,'')	 COLLATE DATABASE_DEFAULT				= isnull(I.L06,'') COLLATE DATABASE_DEFAULT
			AND isnull(R.L07,'')	 COLLATE DATABASE_DEFAULT				= isnull(I.L07,'') COLLATE DATABASE_DEFAULT
			AND isnull(R.L10,'')	 COLLATE DATABASE_DEFAULT				= isnull(I.L10,'') COLLATE DATABASE_DEFAULT
			AND isnull(r.GD1,'')    COLLATE DATABASE_DEFAULT				= isnull(I.gd1,'') COLLATE DATABASE_DEFAULT
			WHERE GrossIBNR_ITD <> 0 or R.ITD_ReserveUSD <> 0 or R.ITD_ReserveExpUSD <> 0



		DROP TABLE #IBNR_with_Monthly
		DROP TABLE #Reserves
END 


IF @AdhocAllocationFlag =1 AND @Period=@Prior_Quarter_Period -- only run for quarter end periods
BEGIN  

		INSERT INTO [dbo].[IBNR_Monthly_Final_ULAE_RI]
				   ([SunPeriod]
				   ,[PolicySource]
				   ,[ContractNumber]
				   ,[ReportingOffice]
				   ,[ActuarialLob]
				   ,[Sun_T1_Code]
				   ,[Sun_T2_Code]
				   ,[Sun_T8_Code]
				   ,[T9_PropCasualtyFlag]
				   ,[TransactionInsurerCode]
				   ,[TransactionBranchCode]
				   ,[AccidentYear]
				   ,[YearOfAccount]
				   ,[TransactionICP]
				   ,[TransactionASLOB]
				   ,[OnShoreFlag]
				   ,[Sol2Key]
				   ,[LloydsFlag]
				   ,[GrossIBNR_ITD]
				   ,[ITD_ReserveUSD]
				   ,[ITD_ReserveExpUSD]
				   ,[Adhocallocationflag]	
			       ,[GrossIBNR_ITD_Orig] 
				   ,[ITD_ReserveOrig] 
				   ,[ITD_ReserveExpOrig]  
				   ,[origCurCode]
				   ,[MBU]
				   ,[L01]
				   ,[L02]
				   ,[L03]
				   ,[L04]
				   ,[L06]
				   ,[L07]
				   ,[L10]
				   ,GD1   
				   )
   
		SELECT 
		 @Period
		,PolicySource
		,ContractNumber
		,[ReportingOffice]
		,[ActuarialLob]
		,'R' as  [Sun_T1_Code]
		,[Sun_T2_Code]
		,CASE 
			WHEN ReportingOffice  IN ('Singapore','Labuan','Lloyds','Lloyds China') THEN OnShoreFlag
			ELSE 'A' -- AssumedDirectFlag
		END as Sun_T8_Code
		,[T9_PropCasualtyFlag]
		,[TransactionInsurerCode]
		,[TransactionBranchCode]
		,[AccidentYear]
		,[YearOfAccount]
		,[TransactionICP]
		,[TransactionASLOB]
		,[OnShoreFlag]
		,[Sol2Key]
		,[LloydsFlag]
		,cast(SUM(isnull(GrossIBNR,0))as float) as GrossIBNR_ITD 
		, 0 as [ITD_ReserveUSD]
		, 0 as [ITD_ReserveExpUSD]
		, 1 as [Adhocallocationflag]
		,cast(SUM(isnull(GrossIBNROrig,0))as float) as GrossIBNR_ITD 	 
		, 0 as [ITD_ReserveOrig]
		, 0 as [ITD_ReserveExpOrig]
		,[OrigCurCode]
		,[MBU]
		,[L01]
		,[L02]
		,[L03]
		,[L04]
		,[L06]
		,[L07]
		,[L10]
		,H.GD1
		FROM 
		[dbo].[IBNR_History_RI_Detail] H 
		where adhocallocationflag=1
		and sunperiod=@Period
		group by 
		PolicySource
		,ContractNumber
		,[ReportingOffice]
		,[ActuarialLob]
		,[Sun_T2_Code]
		,H.GD1
		,CASE 
			WHEN ReportingOffice  IN ('Singapore','Labuan','Lloyds','Lloyds China') THEN OnShoreFlag
			ELSE 'A' -- AssumedDirectFlag
		END 
		,[T9_PropCasualtyFlag]
		,[TransactionInsurerCode]
		,[TransactionBranchCode]
		,[AccidentYear]
		,[YearOfAccount]
		,[TransactionICP]
		,[TransactionASLOB]
		,[OnShoreFlag]
		,[Sol2Key]
		,[LloydsFlag]
		,[OrigCurCode]
		,[MBU]
		,[L01]
		,[L02]
		,[L03]
		,[L04]
		,[L06]
		,[L07]
		,[L10]	   
END 

		-- Apply the current loss picks
		UPDATE 
			[IBNR_Monthly_Final_ULAE_RI]
		SET
		  ULAEPercent=	T2.ULAEPercent
			,ULAE_AMT = (T2.ULAEPercent * T1.GrossIBNR_ITD) + ((T2.ULAEPercent/2) * (T1.ITD_ReserveUSD+T1.ITD_ReserveExpUSD))
			,ULAE_AMT_ICP_VERSION= CASE WHEN ISNUMERIC(T1.TransactionICP)=1 THEN (T2.ULAEPercent * (T1.GrossIBNR_ITD * CAST(T1.TransactionICP as FLOAT))) + ((T2.ULAEPercent /2) * ((T1.ITD_ReserveUSD+T1.ITD_ReserveExpUSD) * CAST(T1.TransactionICP as FLOAT))) ELSE 0 END
	
			,ULAE_AMT_Orig = (T2.ULAEPercent * T1.GrossIBNR_ITD_Orig) + ((T2.ULAEPercent/2) * (T1.ITD_ReserveOrig+T1.ITD_ReserveExpOrig))
			,ULAE_AMT_ICP_VERSION_Orig= CASE WHEN ISNUMERIC(T1.TransactionICP)=1 THEN (T2.ULAEPercent * (T1.GrossIBNR_ITD_Orig * CAST(T1.TransactionICP as FLOAT))) + ((T2.ULAEPercent /2) * ((T1.ITD_ReserveOrig+T1.ITD_ReserveExpOrig) * CAST(T1.TransactionICP as FLOAT))) ELSE 0 END
	
		FROM
			[IBNR_Monthly_Final_ULAE_RI] T1
			-- INNER JOIN
			--IBNR.dbo.LossPick T2
			--	ON T1.TransactionInsurerCode=T2.InsurerCode	collate database_default			
			--	AND T1.TransactionBranchCode=T2.LossPickT7Code	collate database_default			
			--	AND T1.Sun_T2_Code=T2.LossPickT2Code collate database_default
				CROSS APPLY (SELECT TOP 1 * FROM IBNR.dbo.LossPick T2 WHERE 
				T2.LossPickSource='TIRS'	 
				AND @Period BETWEEN REPLACE(T2.LossPickStartPeriod,'/','0') and REPLACE(T2.LossPickEndPeriod,'/','0')
				AND 
				(
						(
								T1.TransactionInsurerCode=T2.InsurerCode	collate database_default			
							AND T1.TransactionBranchCode=T2.LossPickT7Code	collate database_default			
							AND T1.Sun_T2_Code=T2.LossPickT2Code collate DATABASE_DEFAULT
						)
						OR
						(
								t1.L01=T2.L01 COLLATE DATABASE_DEFAULT
							AND	t1.l03=T2.L03 COLLATE DATABASE_DEFAULT
							AND t1.L06=t2.L06 COLLATE DATABASE_DEFAULT
						)
				)

		)T2
		WHERE
				 T1.LloydsFlag=0
			and  T1.sunperiod=@Period
			and T1.AdhocAllocationFlag =@AdhocAllocationFlag


		-- Lloyds
		UPDATE 
			[IBNR_Monthly_Final_ULAE_RI]
		SET
		  ULAEPercent=	T2.ULAEPercent
			,ULAE_AMT = (T2.ULAEPercent * T1.GrossIBNR_ITD) + ((T2.ULAEPercent/2) * (T1.ITD_ReserveUSD+T1.ITD_ReserveExpUSD))
			,ULAE_AMT_ICP_VERSION= CASE WHEN ISNUMERIC(T1.TransactionICP)=1 THEN (T2.ULAEPercent * (T1.GrossIBNR_ITD * CAST(T1.TransactionICP as FLOAT))) + ((T2.ULAEPercent /2) * ((ITD_ReserveUSD+ITD_ReserveExpUSD) * CAST(T1.TransactionICP as FLOAT))) ELSE 0 END

			,ULAE_AMT_Orig = (T2.ULAEPercent * T1.GrossIBNR_ITD_Orig) + ((T2.ULAEPercent/2) * (T1.ITD_ReserveOrig+T1.ITD_ReserveExpOrig))
			,ULAE_AMT_ICP_VERSION_Orig= CASE WHEN ISNUMERIC(T1.TransactionICP)=1 THEN (T2.ULAEPercent * (T1.GrossIBNR_ITD_Orig * CAST(T1.TransactionICP as FLOAT))) + ((T2.ULAEPercent /2) * ((ITD_ReserveOrig+ITD_ReserveExpOrig) * CAST(T1.TransactionICP as FLOAT))) ELSE 0 END
		FROM
			[IBNR_Monthly_Final_ULAE_RI] T1
			-- INNER JOIN
			--IBNR.dbo.LossPick T2
			--	ON T1.YearOfAccount=T2.YearOfAccount
			--	AND T1.Sun_T2_Code=T2.LossPickT2Code collate database_default
			--	AND T1.T9_PropCasualtyFlag=T2.PropCasFlag collate database_default
			--	AND T1.TransactionInsurerCode=T2.InsurerCode
			--	and T1.TransactionBranchCode=T2.Losspickt7code
			CROSS APPLY (SELECT TOP 1 * FROM IBNR.dbo.LossPick T2 WHERE 
				T2.LossPickSource='LLOYDS'		
				AND @Reg_Date BETWEEN t2.LossPickStartDate AND t2.LossPickEndDate -- find the active loss pick for the period the AT is being run for
			AND 
				(
						(
								T1.YearOfAccount=T2.YearOfAccount
							AND T1.Sun_T2_Code=T2.LossPickT2Code collate database_default
							AND T1.T9_PropCasualtyFlag=T2.PropCasFlag collate database_default
							AND T1.TransactionInsurerCode=T2.InsurerCode
							and T1.TransactionBranchCode=T2.Losspickt7code
						)
						OR
						(
								T1.YearOfAccount=T2.YearOfAccount
							AND t1.L01=T2.L01 collate database_default
							AND	t1.l03=T2.L03 collate database_default
							AND t1.L06=t2.L06 COLLATE DATABASE_DEFAULT
						)
				)

		)T2
		WHERE	
				 T1.LloydsFlag=1			
			and  T1.sunperiod=@Period	
			and T1.AdhocAllocationFlag =@AdhocAllocationFlag


	   -- ALAE 
		UPDATE 	  ibnr.[dbo].[IBNR_Monthly_Final_ULAE_RI] 
		set 
		GROSS_ALAE_AMT_ITD  = GrossIBNR_ITD * P.AlaePercent,
		GROSS_NON_ALAE_AMT_ITD= 	GrossIBNR_ITD *  P.LossPercent ,

		GROSS_ALAE_AMT_ITD_Orig  = GrossIBNR_ITD_Orig * P.AlaePercent,
		GROSS_NON_ALAE_AMT_ITD_Orig= 	GrossIBNR_ITD_Orig *  P.LossPercent ,

		AlaePercent =P.AlaePercent
		FROM  ibnr.[dbo].[IBNR_Monthly_Final_ULAE_RI]  U
		LEFT JOIN  IBNR.dbo.LossPickTirsASLOB P 
		   ON U.L10 COLLATE DATABASE_DEFAULT=P.ASLOB   --COLLATE database_default
			 and P.EndPeriod='9999/12'
			 AND U.MBU='USC'
		where U.sunperiod=@Period
		and  U.AdhocAllocationFlag =@AdhocAllocationFlag

		
		

END