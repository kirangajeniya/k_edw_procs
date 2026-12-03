-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_MonthlyIBNR_ULAE_Calculation_RI_SUN4

CREATE PROC [dbo].[sp_IBNR_MonthlyIBNR_ULAE_Calculation_RI_SUN4]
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
			--DECLARE @Period VARCHAR(10) ='2013008'

			DECLARE @Reg_Date SMALLDATETIME=CAST(LEFT(@Period,4) as VARCHAR(4)) + '-' +  CAST(RIGHT(@Period,2) as VARCHAR(2)) + '-01'
	
			--Logic below determines the correct prior quarter to later determine the difference when the period does not fall on a quarter.  E.g.  July/August is converted to June
			DECLARE @Prior_Quarter_Period VARCHAR(10)  =DATENAME(year,dateadd(month,-1, DATEADD(quarter,  DATEDIFF(quarter, 0,dateadd(month,1,@Reg_Date) ), 0)) ) + '0' + 
														right('00' + cast(datepart(m, dateadd(month,-1, DATEADD(quarter,  DATEDIFF(quarter, 0,dateadd(month,1,@Reg_Date) ), 0))   ) as varchar),2)


		DELETE  FROM  [dbo].[IBNR_Monthly_Final_ULAE_RI_SUN4] where SUNPERIOD=@Period and adhocallocationflag=@AdhocAllocationFlag


IF @AdhocAllocationFlag =0 
	BEGIN  

		;with Mapping as (
			SELECT distinct 
			[RPT_OFF_NAME]  COLLATE DATABASE_DEFAULT as ReportingOffice
			,DIV_NAME  COLLATE DATABASE_DEFAULT as DIV_NAME
			,DEPT_NAME  COLLATE DATABASE_DEFAULT as DEPT_NAME
			,SUB_DEPT_NAME  COLLATE DATABASE_DEFAULT as SUB_DEPT_NAME
			,CONTRACT_NBR  COLLATE DATABASE_DEFAULT as CONTRACT_NBR
			,actuarialLOB  COLLATE DATABASE_DEFAULT as actuarialLOB
			,FINANCIAL_LOB  COLLATE DATABASE_DEFAULT as Sun_T2_Code
			,InsurerCode  COLLATE DATABASE_DEFAULT as InsurerCode
			,isnull(nullif(SunBranchCode,''),'Uncoded')  COLLATE DATABASE_DEFAULT as SunBranchCode
			,premiumICP  as premiumICP
			,lossICP   as lossICP
			,ISNULL(SIF_OIF,'Uncoded')  COLLATE DATABASE_DEFAULT  as OnShoreFlag
			,T9_CODE  COLLATE DATABASE_DEFAULT as  T9_PropCasualtyFlag
			,Lloydsflag  as Lloydsflag
			FROM EDW_PREPROD.dbo.MAP_CONTRACT_EDW 
			where-- PLCY_SRC='TIRS' and CNTRCT_SEC='$NOOID' and
			DIV_NAME<>'Not classified at this level'  
		)
		

		--SELECT DISTINCT Sun_T2_Code,  SunBranchCode,ReportingOffice,InsurerCode FROM MAPPING 
		
		-- GET THE RESERVES ITD		
		SELECT  
			ISNULL(M.ActuarialLob,'Uncoded') as ActuarialLob,
			RSC.contract_NBR,
			M.SunBranchCode as TransactionBranchCode,
			M.InsurerCode  as TransactionInsurerCode,
			M.Sun_T2_Code,
			RSC.AccidentYear COLLATE database_default as AccidentYear,
			RSC.UNDERWRITING_YEAR as YearOfAccount,
			M.LossICP as TransactionICP,
			RSC.aslob  COLLATE database_default as TransactionASLOB,
			M.OnShoreFlag,
			M.T9_PropCasualtyFlag,
			M.ReportingOffice,
			M.lloydsflag,
			RSC.Source,
			RSC.solvency_II_regulatory_key as sol2key,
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
			EDW_PREPROD.dbo.RS_TIRS_CLAIMS_SUN4 RSC LEFT JOIN 
			Mapping M on RSC.CONTRACT_NBR=M.CONTRACT_NBR COLLATE database_default
		WHERE
			--reg_date between @Reg_Date_Year_Start and @Reg_Date
			reg_Date <= @Reg_date
		GROUP BY
			RSC.CONTRACT_NBR,			
			ISNULL(M.ActuarialLob,'Uncoded'),
			M.InsurerCode,
			M.SunBranchCode,
			M.Sun_T2_Code,
			RSC.AccidentYear,
			RSC.UNDERWRITING_YEAR, -- YearOfAccount,
			M.LossICP,
			RSC.aslob COLLATE database_default ,
			M.OnShoreFlag,
			T9_PropCasualtyFlag  ,
			M.ReportingOffice ,
			M.lloydsflag,
			RSC.Source,
			RSC.solvency_II_regulatory_key 



		;with IBNR AS (
			SELECT 
				 H.ContractNumber
				,H.ActuarialLob
				,H.TransactionInsurerCode 
				,H.TransactionBranchCode
				,H.Sun_T2_Code
				,H.AccidentYear
				,H.YearOfAccount
				,H.TransactionICP
				,H.TransactionASLOB
				,H.OnShoreFlag
				,H.T9_PropCasualtyFlag
				,H.ReportingOffice
				,H.Lloydsflag
				,H.PolicySource
				,H.sol2key
				,cast(SUM(isnull(GrossIBNR,0))as float) as GrossIBNR_ITD 
			FROM 
				[dbo].[IBNR_History_RI_Detail] H 
				where sunperiod =@Prior_Quarter_Period
			group by 
				 H.ContractNumber
				,H.ActuarialLob
				,H.TransactionInsurerCode 
				,H.TransactionBranchCode
				,H.Sun_T2_Code
				,H.AccidentYear
				,H.YearOfAccount
				,H.TransactionICP
				,H.TransactionASLOB
				,H.OnShoreFlag
				,H.T9_PropCasualtyFlag
				,H.ReportingOffice
				,H.Lloydsflag
				,H.PolicySource
				,H.sol2key
		)



		,IBNR_YTD_Current_Month as (
			SELECT  
				 M.ContractNumber
				,M.ActuarialLob
				,M.TransactionInsurerCode
				,isnull(nullif(M.TransactionBranchCode,'-9999'),'Uncoded') as TransactionBranchCode
				,M.Sun_T2_Code
				,M.AccidentYear
				,M.YearOfAccount
				,M.TransactionICP
				,M.TransactionASLOB
				,M.OnShoreFlag
				,M.T9_PropCasualtyFlag
				,M.ReportingOffice 	
				,M.SunPeriod
				,M.Lloydsflag
				,M.PolicySource
				,M.sol2key
				,SUM(GrossIBNRChange) GrossIBNRChange
			FROM IBNR.dbo.[IBNR_WorkTable_Monthly_Final_RI] M
			where SunPeriod=@Period
			group by 
				M.ContractNumber,M.ActuarialLob,M.TransactionInsurerCode,M.TransactionBranchCode,M.Sun_T2_Code,M.AccidentYear,M.YearOfAccount,M.TransactionICP,M.TransactionASLOB,M.OnShoreFlag,M.T9_PropCasualtyFlag,M.ReportingOffice,M.SunPeriod ,M.Lloydsflag,M.PolicySource,M.sol2key
		)


		,IBNR_YTD_Prior_Quarter as (
			SELECT 
				 M.ContractNumber
				,M.ActuarialLob
				,M.TransactionInsurerCode
				,isnull(nullif(M.TransactionBranchCode,'-9999'),'Uncoded') as TransactionBranchCode
				,M.Sun_T2_Code
				,M.AccidentYear
				,M.YearOfAccount
				,M.TransactionICP
				,M.TransactionASLOB
				,M.OnShoreFlag
				,M.T9_PropCasualtyFlag
				,M.ReportingOffice
				,M.SunPeriod
				,M.Lloydsflag
				,M.PolicySource
				,M.sol2key
				,SUM(GrossIBNRChange) GrossIBNRChange
			FROM IBNR.dbo.[IBNR_WorkTable_Monthly_Final_RI] M
			where SunPeriod=@Prior_Quarter_Period
			group by 
				M.ContractNumber,M.ActuarialLob,M.TransactionInsurerCode,M.TransactionBranchCode,M.Sun_T2_Code,M.AccidentYear,M.YearOfAccount,M.TransactionICP,M.TransactionASLOB,M.OnShoreFlag,M.T9_PropCasualtyFlag,M.ReportingOffice,M.SunPeriod,M.Lloydsflag,M.PolicySource,M.sol2key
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
				,M.SunPeriod
			--	,CASE WHEN Q.sunperiod = M.sunperiod then 0 else isnull(M.GrossIBNRChange,0) -isnull(Q.GrossIBNRChange,0) end as GrossIBNRChange
				,CASE 
					WHEN Q.sunperiod = M.sunperiod THEN 0 
					WHEN (RIGHT(ISNULL(M.sunperiod,''),2) IN ('01','02') OR RIGHT(ISNULL(Q.sunperiod,''),2) IN ('12')  )  THEN isnull(M.GrossIBNRChange,0)
					else isnull(M.GrossIBNRChange,0) -isnull(Q.GrossIBNRChange,0) 
				END as GrossIBNRChange
			FROM IBNR_YTD_Prior_Quarter Q
			FULL OUTER JOIN IBNR_YTD_Current_Month M on
				M.ContractNumber			= Q.ContractNumber
			and M.ActuarialLob				= Q.ActuarialLob
			and M.TransactionInsurerCode	= Q.TransactionInsurerCode
			and M.TransactionBranchCode		= Q.TransactionBranchCode
			and M.Sun_T2_Code				= Q.Sun_T2_Code
			and M.AccidentYear				= Q.AccidentYear
			and M.YearOfAccount				= Q.YearOfAccount
			and M.TransactionICP			= Q.TransactionICP
			and M.TransactionASLOB			= Q.TransactionASLOB
			and M.OnShoreFlag				= Q.OnShoreFlag
			and M.T9_PropCasualtyFlag		= Q.T9_PropCasualtyFlag
			and M.ReportingOffice 			= Q.ReportingOffice
			and M.sol2key					= Q.sol2key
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
			,isnull(I.GrossIBNR_ITD,0) + isnull(D.GrossIBNRChange,0)			GrossIBNR_ITD
		into #IBNR_with_Monthly
		 FROM IBNR I 
		FULL OUTER join IBNR_Delta_From_Recent_Quarter D 
		on
		I.ContractNumber			= D.ContractNumber
		and I.ActuarialLob			= D.ActuarialLob
		and I.TransactionInsurerCode= D.TransactionInsurerCode
		and I.TransactionBranchCode	= D.TransactionBranchCode
		and I.Sun_T2_Code			= D.Sun_T2_Code
		and I.AccidentYear			= D.AccidentYear
		and I.YearOfAccount			= D.YearOfAccount
		and I.TransactionICP		= D.TransactionICP
		and I.TransactionASLOB		= D.TransactionASLOB
		and I.OnShoreFlag			= D.OnShoreFlag
		and I.T9_PropCasualtyFlag	= D.T9_PropCasualtyFlag
		and I.ReportingOffice		= D.ReportingOffice
		and I.sol2key				= D.sol2key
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
				   --,[ULAEPercent]
				   --,[ULAE_AMT]
				   --,[ULAE_AMT_ICP_VERSION]
				   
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
		WHEN COALESCE(I.ReportingOffice ,R.ReportingOffice)  IN ('Singapore','Labuan','Lloyds') THEN COALESCE(I.OnShoreFlag		,R.OnShoreFlag)
		ELSE 'A' -- AssumedDirectFlag
		END as Sun_T8_Code
		,COALESCE(I.T9_PropCasualtyFlag, R.T9_PropCasualtyFlag) as T9_PropCasualtyFlag
		,COALESCE(I.TransactionInsurerCode    ,R.TransactionInsurerCode) as TransactionInsurerCode
		,COALESCE(I.TransactionBranchCode    ,R.TransactionBranchCode) as TransactionBranchCode
		,COALESCE(I.AccidentYear		  ,R.AccidentYear) as AccidentYear
		,COALESCE(I.YearOfAccount     ,R.YearOfAccount) as YearOfAccount
		,COALESCE(I.TransactionICP     ,R.TransactionICP) as TransactionICP
		,COALESCE(I.TransactionASLOB    ,R.TransactionASLOB) as TransactionASLOB
		,COALESCE(I.OnShoreFlag		,R.OnShoreFlag) as  OnShoreFlag
		,COALESCE(I.Sol2Key			,R.sol2key) as sol2key
		,COALESCE(I.Lloydsflag     ,R.Lloydsflag) as Lloydsflag
		,isnull(I.GrossIBNR_ITD, 0) as  GrossIBNR_ITD   
		,isnull(R.ITD_ReserveUSD,0) as ITD_ReserveUSD
		,isnull(R.ITD_ReserveExpUSD,0) as  ITD_ReserveExpUSD  
		,0 as Adhocallocationflag
		--,LP.ULAEPercent
		--,ULAE_AMT = (LP.ULAEPercent * I.GrossIBNR_ITD) + ((LP.ULAEPercent/2) * R.ITD_ReserveUSD)
		--,ULAE_AMT_ICP_VERSION= CASE WHEN ISNUMERIC(R.TransactionICP)=1 THEN (LP.ULAEPercent * (I.GrossIBNR_ITD * CAST(R.TransactionICP as FLOAT))) + ((ULAEPercent /2) * (ITD_ReserveUSD * CAST(R.TransactionICP as FLOAT))) ELSE 0 END
		FROM #RESERVES R 
		FULL OUTER join #IBNR_with_Monthly I on
				R.CONTRACT_NBR			= I.ContractNumber COLLATE DATABASE_DEFAULT
			and	R.ActuarialLob			= I.ActuarialLob COLLATE DATABASE_DEFAULT
			and	R.TransactionInsurerCode= I.TransactionInsurerCode COLLATE DATABASE_DEFAULT
			and	R.TransactionBranchCode	= I.TransactionBranchCode COLLATE DATABASE_DEFAULT
			and	R.Sun_T2_Code			= I.Sun_T2_Code COLLATE DATABASE_DEFAULT
			and	R.AccidentYear			= I.AccidentYear COLLATE DATABASE_DEFAULT
			and	R.YearOfAccount			= I.YearOfAccount
			and	R.TransactionICP		= I.TransactionICP 
			and	R.TransactionASLOB		= I.TransactionASLOB
			and	R.OnShoreFlag			= I.OnShoreFlag COLLATE DATABASE_DEFAULT
			and	R.T9_PropCasualtyFlag	= I.T9_PropCasualtyFlag COLLATE DATABASE_DEFAULT
			and	R.ReportingOffice		= I.ReportingOffice COLLATE DATABASE_DEFAULT
			and R.sol2key				= I.sol2key
		 --INNER JOIN IBNR.dbo.LossPick LP
			--ON I.TransactionInsurerCode=LP.Insurercode		
			--AND I.Sun_T2_Code=LP.LossPickT2Code
		WHERE GrossIBNR_ITD <> 0 or R.ITD_ReserveUSD <> 0 or R.ITD_ReserveExpUSD <> 0



		DROP TABLE #IBNR_with_Monthly
		DROP TABLE #Reserves
END 


IF @AdhocAllocationFlag =1 
BEGIN  

		INSERT INTO [dbo].[IBNR_Monthly_Final_ULAE_RI_SUN4]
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
			WHEN ReportingOffice  IN ('Singapore','Labuan','Lloyds') THEN OnShoreFlag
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
		,CASE 
			WHEN ReportingOffice  IN ('Singapore','Labuan','Lloyds') THEN OnShoreFlag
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
END 

		-- Apply the current loss picks
		UPDATE 
			[IBNR_Monthly_Final_ULAE_RI_SUN4]
		SET
		  ULAEPercent=	T2.ULAEPercent
			,ULAE_AMT = (T2.ULAEPercent * T1.GrossIBNR_ITD) + ((T2.ULAEPercent/2) * (T1.ITD_ReserveUSD+T1.ITD_ReserveExpUSD))
			,ULAE_AMT_ICP_VERSION= CASE WHEN ISNUMERIC(T1.TransactionICP)=1 THEN (T2.ULAEPercent * (T1.GrossIBNR_ITD * CAST(T1.TransactionICP as FLOAT))) + ((T2.ULAEPercent /2) * ((T1.ITD_ReserveUSD+T1.ITD_ReserveExpUSD) * CAST(T1.TransactionICP as FLOAT))) ELSE 0 END
	
		FROM
			[IBNR_Monthly_Final_ULAE_RI_SUN4] T1 INNER JOIN
			IBNR.dbo.LossPick T2
				ON T1.TransactionInsurerCode=T2.InsurerCode	collate database_default			
				AND T1.TransactionBranchCode=T2.LossPickT7Code	collate database_default			
				AND T1.Sun_T2_Code=T2.LossPickT2Code collate database_default
		WHERE
			T2.LossPickSource='TIRS'	
			AND @Period BETWEEN REPLACE(T2.LossPickStartPeriod,'/','0') and REPLACE(T2.LossPickEndPeriod,'/','0')
			AND T1.LloydsFlag=0
			and  T1.sunperiod=@Period
			and T1.AdhocAllocationFlag =@AdhocAllocationFlag


		-- Lloyds
		UPDATE 
			[IBNR_Monthly_Final_ULAE_RI_SUN4]
		SET
		  ULAEPercent=	T2.ULAEPercent
			,ULAE_AMT = (T2.ULAEPercent * T1.GrossIBNR_ITD) + ((T2.ULAEPercent/2) * (T1.ITD_ReserveUSD+T1.ITD_ReserveExpUSD))
			,ULAE_AMT_ICP_VERSION= CASE WHEN ISNUMERIC(T1.TransactionICP)=1 THEN (T2.ULAEPercent * (T1.GrossIBNR_ITD * CAST(T1.TransactionICP as FLOAT))) + ((T2.ULAEPercent /2) * ((ITD_ReserveUSD+ITD_ReserveExpUSD) * CAST(T1.TransactionICP as FLOAT))) ELSE 0 END
		FROM
			[IBNR_Monthly_Final_ULAE_RI_SUN4] T1 INNER JOIN
			IBNR.dbo.LossPick T2
				ON T1.YearOfAccount=T2.YearOfAccount
				AND T1.Sun_T2_Code=T2.LossPickT2Code collate database_default
				AND T1.T9_PropCasualtyFlag=T2.PropCasFlag collate database_default
				AND T1.TransactionInsurerCode=T2.InsurerCode
				and T1.TransactionBranchCode=T2.Losspickt7code
		WHERE
			T2.LossPickSource='LLOYDS'		
			AND T2.LossPickEndPeriod='9999/12'  -- (Just filter on end period since the loss picks use year of account and shouldn't 'expire'
			AND T1.LloydsFlag=1			
			and  T1.sunperiod=@Period	
			and T1.AdhocAllocationFlag =@AdhocAllocationFlag


	   -- ALAE 
		UPDATE 	  ibnr.[dbo].[IBNR_Monthly_Final_ULAE_RI_SUN4] 
		set 
		GROSS_ALAE_AMT_ITD  = GrossIBNR_ITD * P.AlaePercent,
		GROSS_NON_ALAE_AMT_ITD= 	GrossIBNR_ITD *  P.LossPercent ,
		AlaePercent =P.AlaePercent
		FROM  ibnr.[dbo].[IBNR_Monthly_Final_ULAE_RI_SUN4]  U
		LEFT JOIN  IBNR.dbo.LossPickTirsASLOB P 
		   ON U.transactionaslob=P.ASLOB   --COLLATE database_default
			 and P.EndPeriod='9999/12'
		where U.sunperiod=@Period
		and  U.AdhocAllocationFlag =@AdhocAllocationFlag



END

