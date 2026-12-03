-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyAllocation_RI_SUN4


CREATE PROC [dbo].[sp_IBNR_QuarterlyAllocation_RI_SUN4]
	@Period VARCHAR(7), -- Expects format of 'YYYY/MM' as input
	@LloydsFlag bit,  -- Expects 0 for non lloyds and 1 for lloyds
	@TableOption VARCHAR(50), -- CAT, Non CAT
	@AdhocAllocationFlag SMALLINT=0
AS 
BEGIN



	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyAllocation_RI
	**
	**		Date:		Author:						Description:
	**		----------	------------				------------------------------
	**		01/10/2014	Gray Eastaugh				Initial verstion
	******************************************************************************/

	--DECLARE @PERIOD VARCHAR(10) ='2013006'
	--DECLARE @LloydsFlag bit =0
	--DECLARE @TableOption VARCHAR(50) = 'CAT'
	DECLARE @Reg_Date SMALLDATETIME=	CAST(LEFT(@Period,4) as VARCHAR(4)) + '-' +  CAST(RIGHT(@Period,2) as VARCHAR(2)) + '-01'

	IF  @TableOption='NON CAT'
	BEGIN
		DELETE FROM IBNR.dbo.IBNR_History_RI_Detail where SunPeriod=@Period and CatCode IN ('-9999','') and lloydsflag=@LloydsFlag and ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag;
	END 

	IF  @TableOption='CAT'
	BEGIN
		DELETE FROM IBNR.dbo.IBNR_History_RI_Detail where SunPeriod=@Period and CatCode NOT IN ('-9999','') and lloydsflag=@LloydsFlag and ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag;;
	END 


	;with Mapping as (
		SELECT distinct 
		[RPT_OFF_NAME] as ReportingOffice
		,DIV_NAME
		,DEPT_NAME
		,SUB_DEPT_NAME
		,CONTRACT_NBR
		,isnull(actuarialLOB,'Uncoded') as actuariallob
		,isnull(FINANCIAL_LOB,'Uncoded') as Sun_T2_Code
		,isnull(InsurerCode,'Uncoded') as TransactionInsurerCode
		,isnull(nullif(SunBranchCode,''),'Uncoded')  as TransactionBranchCode
		,premiumICP
		,lossICP
		,ISNULL(SIF_OIF,'Uncoded') as OnShoreFlag
		,T9_CODE as T9_PropCasualtyFlag
		,lloydsflag
		FROM EDW_PREPROD.dbo.MAP_CONTRACT_EDW 
		where 
		DIV_NAME<>'Not classified at this level'  
	)
		


	,EarningsQRY as (
		SELECT 
			ActuarialLob,
			RB.CONTRACT_NBR as ContractNumber,
			TransactionInsurerCode,
			TransactionBranchCode,
			Sun_T2_Code,
			cast(YEAR(reg_date)as varchar(4)) as AccidentYear,
			UNDERWRITING_YEAR as YearOfAccount,
			PremiumICP as TransactionICP,
			Aslob as TransactionASLOB,
			OnShoreFlag,
			T9_PropCasualtyFlag,
			ReportingOffice,
			lloydsflag,
			lob_name,
			RB.Source as PolicySource,
			RB.solvency_II_regulatory_key,
			SUM(ISNULL(Summable_WRTN_PREM_ALL_DOC_TYPES_USD,0) -  ISNULL(Summable_WRTN_PREM_Reinstatement_Premium_USD,0)) as WrittenPremUSD,
			SUM(ISNULL(SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD,0) -  ISNULL(Summable_CEDED_WRTN_PREM_Reinstatement_Premium_USD,0)) as WrittenCededPremUSD,
			SUM(ISNULL(SUMMABLE_UEPR_USD,0)) as UeprUSD,
			SUM(ISNULL(SUMMABLE_CEDED_UEPR_USD,0)) as UeprCededUSD,
			SUM(ISNULL(Summable_WRTN_PREM_ALL_DOC_TYPES_USD,0) -  ISNULL(Summable_WRTN_PREM_Reinstatement_Premium_USD,0) - ISNULL(SUMMABLE_UEPR_USD,0)) as EarnedPremUSD,
			SUM(ISNULL(SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD,0) -  ISNULL(Summable_CEDED_WRTN_PREM_Reinstatement_Premium_USD,0) - ISNULL(SUMMABLE_CEDED_UEPR_USD,0)) as EarnedCededPremUSD
		FROM
			EDW_PREPROD.dbo.RS_TIRS_UNDERWRITING_SUN4 RB LEFT JOIN 
			mapping M on RB.CONTRACT_NBR=M.CONTRACT_NBR 
		WHERE 
			reg_date <= @Reg_Date 	
		GROUP BY
			ActuarialLob,
			RB.CONTRACT_NBR,
			TransactionInsurerCode,
			TransactionBranchCode,
			Sun_T2_Code ,
			YEAR(reg_date) ,
			UNDERWRITING_YEAR,
			PremiumICP,
			aslob ,
			OnShoreFlag ,	-- Onshore/offshore flag
			T9_PropCasualtyFlag,	-- Property or Casualty flag
			ReportingOffice,
			lloydsflag,
			lob_name,
			RB.Source,
			RB.solvency_II_regulatory_key
		HAVING 
			SUM(ISNULL(Summable_WRTN_PREM_ALL_DOC_TYPES_USD,0) -  ISNULL(Summable_WRTN_PREM_Reinstatement_Premium_USD,0) - ISNULL(SUMMABLE_UEPR_USD,0)) <> 0 
			or 
			SUM(ISNULL(SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD,0) -  ISNULL(Summable_CEDED_WRTN_PREM_Reinstatement_Premium_USD,0) - ISNULL(SUMMABLE_CEDED_UEPR_USD,0)) <> 0 
		)
			
	,PremRebateQRY as (
		SELECT  
			ActuarialLob,
			RC.CONTRACT_NBR as ContractNumber,
			TransactionInsurerCode,
			TransactionBranchCode,
			Sun_T2_Code,
			AccidentYear,
			UNDERWRITING_YEAR as YearOfAccount,
			LossICP as TransactionICP,
			Aslob TransactionASLOB,
			OnShoreFlag,
			T9_PropCasualtyFlag,
			ReportingOffice,
			lloydsflag,
			lob_name,
			RC.Source as PolicySource,
			RC.solvency_II_regulatory_key,
			SUM(ISNULL(SUMMABLE_NO_CLM_RBT_USD,0)) as NoClaimRebatePremCreditUSD,
			SUM(ISNULL(SUMMABLE_Ceded_NO_CLM_RBT_USD,0)) as NoClaimRebatePremCreditCededUSD
		FROM 
			EDW_PREPROD.dbo.RS_TIRS_CLAIMS_SUN4 RC LEFT JOIN 
			mapping M on RC.CONTRACT_NBR=M.CONTRACT_NBR 
		WHERE
			reg_date <= @Reg_Date
		GROUP BY 			
			ActuarialLob,
			RC.CONTRACT_NBR,
			TransactionInsurerCode,
			TransactionBranchCode,
			Sun_T2_Code,
			AccidentYear,
			UNDERWRITING_YEAR, -- YearOfAccount,
			LossICP,
			Aslob,
			OnShoreFlag,
			T9_PropCasualtyFlag,
			ReportingOffice,
			lloydsflag,
			lob_name,
			RC.Source,
			RC.solvency_II_regulatory_key
		HAVING
			SUM(ISNULL(SUMMABLE_NO_CLM_RBT_USD,0)) <>0 or SUM(ISNULL(SUMMABLE_Ceded_NO_CLM_RBT_USD,0)) <>0
	) 


	, EarningMinusRebate as (
		-- Merge the earned and claim data for final Quarterly Earned data
		SELECT 
			@Period  COLLATE DATABASE_DEFAULT as SunPeriod,
			COALESCE(T1.ActuarialLob ,T2.ActuarialLob )    as ActuarialLob,
			COALESCE(T1.ContractNumber ,T2.ContractNumber )   as ContractNumber,
			COALESCE(T1.TransactionInsurerCode ,T2.TransactionInsurerCode ) as TransactionInsurerCode,
			COALESCE(T1.TransactionBranchCode ,T2.TransactionBranchCode )   as TransactionBranchCode,
			COALESCE(T1.ReportingOffice ,T2.ReportingOffice )  as ReportingOffice,
			COALESCE(T1.Sun_T2_Code ,T2.Sun_T2_Code )  as Sun_T2_Code,
			COALESCE(T1.AccidentYear,T2.AccidentYear)  as AccidentYear,
			COALESCE(T1.YearOfAccount,T2.YearOfAccount)  as YearOfAccount,
			COALESCE(T1.TransactionICP ,T2.TransactionICP )   as TransactionICP,
			COALESCE(T1.Transactionaslob ,T2.Transactionaslob )  as TransactionASLOB,
			COALESCE(T1.OnShoreFlag ,T2.OnShoreFlag )    as OnShoreFlag,
			COALESCE(T1.T9_PropCasualtyFlag ,T2.T9_PropCasualtyFlag )   as T9_PropCasualtyFlag,
			COALESCE(T1.solvency_II_regulatory_key,t2.solvency_II_regulatory_key) as sol2key,
			CAST('-9999' as varchar(25))  as  CatCode,
		--	CAST (CASE WHEN COALESCE(T1.TransactionInsurerCode ,T2.TransactionInsurerCode )in ('LSL','LSS') then 1 else 0 END as BIT) as Lloydsflag,
			COALESCE(T1.lloydsflag ,T2.lloydsflag ) as lloydsflag,
			COALESCE(t1.lob_name, t2.lob_name) as lob_name,
			COALESCE(T1.PolicySource ,T2.PolicySource ) as PolicySource,
			SUM(ISNULL(T1.WrittenPremUSD,0)) as WrittenPremUSD,
			SUM(ISNULL(T1.UeprUSD,0)) as UeprUSD,
			SUM(ISNULL(T1.EarnedPremUSD,0) - ISNULL(T2.NoClaimRebatePremCreditUSD,0)) as EarnedPremUSD,
			SUM(ISNULL(T1.WrittenCededPremUSD,0)) as WrittenCededPremUSD,
			SUM(ISNULL(T1.UeprCededUSD,0)) as UeprCededUSD,
			SUM(ISNULL(T1.EarnedCededPremUSD,0) - ISNULL(T2.NoClaimRebatePremCreditCededUSD,0)) as EarnedCededPremUSD,
			SUM(ISNULL(T2.NoClaimRebatePremCreditUSD,0)) as NoClaimRebatePremCreditUSD,
			CAST(NULL as FLOAT) as EarnGroupTotal,
			CAST(NULL as FLOAT) as EarnCededGroupTotal,
			CAST(NULL as FLOAT) as GrossIBNR,
			CAST(NULL as FLOAT) as CededIBNR,
			CAST(NULL as FLOAT) as GrossAllocationPercent,
			CAST(NULL as FLOAT) as CededAllocationPercent,
			CAST(NULL as FLOAT) as GrossIBNRGroupTotal,
			CAST(NULL as FLOAT) as CededIBNRGroupTotal
		FROM
			EarningsQRY T1 FULL OUTER JOIN
			PremRebateQRY T2 on
				T1.ActuarialLob=T2.ActuarialLob AND
				T1.ContractNumber=T2.ContractNumber AND
				T1.TransactionInsurerCode=T2.TransactionInsurerCode  AND
				T1.AccidentYear=T2.AccidentYear  AND
				T1.ReportingOffice=T2.ReportingOffice  AND
				T1.TransactionBranchCode=T2.TransactionBranchCode  AND
				T1.Sun_T2_Code=T2.Sun_T2_Code  AND
				T1.YearOfAccount=T2.YearOfAccount  AND
				T1.TransactionICP=T2.TransactionICP  AND
				T1.TransactionASLOB=T2.TransactionASLOB  AND
				T1.OnShoreFlag=T2.OnShoreFlag  AND
				T1.T9_PropCasualtyFlag=T2.T9_PropCasualtyFlag AND
				T1.solvency_II_regulatory_key=T2.solvency_II_regulatory_key AND
				T1.lob_name=t2.lob_name
		--where CAST (CASE WHEN COALESCE(T1.TransactionInsurerCode ,T2.TransactionInsurerCode )='LSL' then 1 else 0 END as BIT) = @LloydsFlag
		where COALESCE(T1.lloydsflag ,T2.lloydsflag ) = @LloydsFlag
		GROUP BY 
			COALESCE(T1.ActuarialLob ,T2.ActuarialLob ),
			COALESCE(T1.ContractNumber ,T2.ContractNumber ),
			COALESCE(T1.TransactionInsurerCode ,T2.TransactionInsurerCode ) ,
			COALESCE(T1.TransactionBranchCode ,T2.TransactionBranchCode ),
			COALESCE(T1.ReportingOffice ,T2.ReportingOffice ),
			COALESCE(T1.Sun_T2_Code ,T2.Sun_T2_Code ),
			COALESCE(T1.AccidentYear,T2.AccidentYear),
			COALESCE(T1.YearOfAccount,T2.YearOfAccount),
			COALESCE(T1.TransactionICP ,T2.TransactionICP) ,
			COALESCE(T1.Transactionaslob ,T2.Transactionaslob ) ,
			COALESCE(T1.OnShoreFlag ,T2.OnShoreFlag ),
			COALESCE(T1.T9_PropCasualtyFlag ,T2.T9_PropCasualtyFlag ),
			COALESCE(T1.lloydsflag ,T2.lloydsflag ),
			COALESCE(t1.lob_name, t2.lob_name) ,
			COALESCE(T1.PolicySource ,T2.PolicySource ) ,
			COALESCE(T1.solvency_II_regulatory_key,t2.solvency_II_regulatory_key)
	)

	,AllEarnings as (
		--CAT DATA
		SELECT
			E.SunPeriod,
			E.ActuarialLob,
			E.ContractNumber,
			E.TransactionInsurerCode,
			E.TransactionBranchCode,
			E.ReportingOffice,
			E.Sun_T2_Code,
			E.AccidentYear,
			E.YearOfAccount,
			E.TransactionICP,
			E.TransactionASLOB,
			E.OnShoreFlag,
			E.T9_PropCasualtyFlag,
			C.CatCode,
			E.Lloydsflag,
			E.lob_name,
			E.PolicySource,
			E.sol2key,
			E.WrittenPremUSD,
			E.UeprUSD,
			E.EarnedPremUSD,
			E.WrittenCededPremUSD,
			E.UeprCededUSD,
			E.EarnedCededPremUSD,
			E.NoClaimRebatePremCreditUSD,
			E.EarnGroupTotal,
			E.EarnCededGroupTotal,
			E.GrossIBNR,
			E.CededIBNR,
			E.GrossAllocationPercent,
			E.CededAllocationPercent,
			E.GrossIBNRGroupTotal,
			E.CededIBNRGroupTotal
		FROM EarningMinusRebate E 
		inner join [dbo].[Adjustments_Qtr_RI_CAT] C 
		on E.ActuarialLob collate database_Default=C.ActuarialLob 
		and E.AccidentYear collate database_default   = isnull(C.AccidentYear,E.AccidentYear)
		and E.YearOfAccount collate database_default = isnull(C.YearOfAccount,E.YearOfAccount)
		and E.TransactionInsurerCode  collate database_default = C.Insurer
		and E.TransactionBranchCode  collate database_default = isnull(nullif(C.Branch,'Uncoded'),E.TransactionBranchCode)
		where C.SUNPeriod=@PERIOD 

		-- NON CAT DATA
		UNION ALL
		SELECT
			E.SunPeriod,
			E.ActuarialLob,
			E.ContractNumber,
			E.TransactionInsurerCode,
			E.TransactionBranchCode,
			E.ReportingOffice,
			E.Sun_T2_Code,
			E.AccidentYear,
			E.YearOfAccount,
			E.TransactionICP,
			E.TransactionASLOB,
			E.OnShoreFlag,
			E.T9_PropCasualtyFlag,
			'-9999' as CatCode,
			E.Lloydsflag,
			E.lob_name,
			E.PolicySource,
			E.sol2key,
			E.WrittenPremUSD,
			E.UeprUSD,
			E.EarnedPremUSD,
			E.WrittenCededPremUSD,
			E.UeprCededUSD,
			E.EarnedCededPremUSD,
			E.NoClaimRebatePremCreditUSD,
			E.EarnGroupTotal,
			E.EarnCededGroupTotal,
			E.GrossIBNR,
			E.CededIBNR,
			E.GrossAllocationPercent,
			E.CededAllocationPercent,
			E.GrossIBNRGroupTotal,
			E.CededIBNRGroupTotal
		FROM EarningMinusRebate E 
	)

	
	INSERT INTO IBNR.dbo.IBNR_History_RI_Detail
	(
		SunPeriod, ActuarialLob, ContractNumber, TransactionInsurerCode, TransactionBranchCode, ReportingOffice, Sun_T2_Code, AccidentYear, 
		YearOfAccount, TransactionICP, TransactionASLOB, OnShoreFlag, T9_PropCasualtyFlag,CatCode ,Lloydsflag, lob_name,PolicySource, CatAllocation, sol2key, 
		 WrittenPremUSD, UeprUSD, EarnedPremUSD, WrittenCededPremUSD, UeprCededUSD, EarnedCededPremUSD,
		  NoClaimRebatePremCreditUSD, EarnGroupTotal, EarnCededGroupTotal, GrossIBNR, CededIBNR, GrossAllocationPercent, CededAllocationPercent, GrossIBNRGroupTotal, CededIBNRGroupTotal,AdhocAllocationFlag 
	)

	SELECT 
	SunPeriod, ActuarialLob, ContractNumber, TransactionInsurerCode, TransactionBranchCode, ReportingOffice, Sun_T2_Code, AccidentYear, YearOfAccount,
	 TransactionICP, TransactionASLOB, OnShoreFlag, 
	T9_PropCasualtyFlag ,CatCode,Lloydsflag,lob_name,PolicySource,case when catcode='-9999' then 'N' else 'Y' END,sol2key,
	 WrittenPremUSD, UeprUSD, EarnedPremUSD, WrittenCededPremUSD, UeprCededUSD, EarnedCededPremUSD, 
	NoClaimRebatePremCreditUSD, EarnGroupTotal, EarnCededGroupTotal, GrossIBNR, CededIBNR, GrossAllocationPercent, CededAllocationPercent, GrossIBNRGroupTotal, CededIBNRGroupTotal,@AdhocAllocationFlag
	FROM AllEarnings
	where  LloydsFlag= @LloydsFlag
	and case when catcode='-9999' then 'NON CAT' else 'CAT' END = @TableOption


	IF @TableOption='NON CAT'  and  @LloydsFlag=0  
	BEGIN
		UPDATE IBNR.dbo.IBNR_History_RI_Detail
		SET 
		EarnGroupTotal			= A.EarnGroupTotal
		,EarnCededGroupTotal		= A.EarnCededGroupTotal
		,GrossIBNRGroupTotal		= A.GrossIBNRGroupTotal
		,CededIBNRGroupTotal		= A.CededIBNRGroupTotal
		,GrossAllocationPercent		= EarnedPremUSD/A.EarnGroupTotal
		--,CededAllocationPercent	= EarnedCededPremUSD/A.EarnCededGroupTotal
		,GrossIBNR					= (CAST(EarnedPremUSD as FLOAT)/CAST(A.EarnGroupTotal as FLOAT)) * CAST(A.GrossIBNRGroupTotal as FLOAT)
		--,CededIBNR					= (EarnedCededPremUSD/A.EarnCededGroupTotal) * A.CededIBNRGroupTotal
		FROM IBNR.dbo.IBNR_History_RI_Detail H INNER JOIN 
		 (
			SELECT H.SunPeriod	,H.YearOfAccount,H.Lloydsflag,H.Actuariallob,H.AdhocAllocationFlag,
			SUM(EarnedPremUSD) as EarnGroupTotal, 
			SUM(EarnedCededPremUSD) as EarnCededGroupTotal,
			MAX(Q.GrossIBNR) as GrossIBNRGroupTotal,
			MAX(Q.CededIBNR) as CededIBNRGroupTotal
			 FROM [dbo].[Adjustments_Qtr_RI] Q
			INNER JOIN   IBNR.dbo.IBNR_History_RI_Detail H 
			on  Q.SunPeriod				=	H.sunperiod
			and Q.YearOfAccount			=	H.YearOfAccount
			and Q.Lloydsflag			=	H.Lloydsflag
			and Q.Actuariallob			=	H.Actuariallob
			and Q.AdhocAllocationFlag	=	H.AdhocAllocationFlag
			where Q.SunPeriod=@Period and Q.LloydsFlag=@LloydsFlag  and H.CatCode='-9999'
			group by H.SUNPeriod, H.Actuariallob, H.YearOfAccount,H.Lloydsflag, H.AdhocAllocationFlag
		 ) a on  a.SunPeriod			=	H.sunperiod
			and a.YearOfAccount			=	H.YearOfAccount
			and a.Lloydsflag			=	H.Lloydsflag
			and a.Actuariallob			=	H.Actuariallob
			and a.AdhocAllocationFlag	=	H.AdhocAllocationFlag
		where A.EarnGroupTotal <> 0  and H.CatCode='-9999' and H.AdhocAllocationFlag=@AdhocAllocationFlag
	end 

	IF @TableOption='NON CAT'  and  @LloydsFlag=1  
	BEGIN
		UPDATE IBNR.dbo.IBNR_History_RI_Detail
		SET 
		EarnGroupTotal			= A.EarnGroupTotal
		,EarnCededGroupTotal		= A.EarnCededGroupTotal
		,GrossIBNRGroupTotal		= A.GrossIBNRGroupTotal
		,CededIBNRGroupTotal		= A.CededIBNRGroupTotal
		,GrossAllocationPercent		= EarnedPremUSD/A.EarnGroupTotal
		--,CededAllocationPercent	= EarnedCededPremUSD/A.EarnCededGroupTotal
		,GrossIBNR					= (CAST(EarnedPremUSD as float) /CAST(A.EarnGroupTotal as float) ) *  CAST(A.GrossIBNRGroupTotal as float)
		--,CededIBNR					= (EarnedCededPremUSD/A.EarnCededGroupTotal) * A.CededIBNRGroupTotal
		FROM IBNR.dbo.IBNR_History_RI_Detail H INNER JOIN 
		 (
			SELECT H.SunPeriod	,H.YearOfAccount/*,H.AccidentYear*/ , H.Lloydsflag,H.Actuariallob,H.AdhocAllocationFlag,
			SUM(EarnedPremUSD) as EarnGroupTotal, 
			SUM(EarnedCededPremUSD) as EarnCededGroupTotal,
			MAX(Q.GrossIBNR) as GrossIBNRGroupTotal,
			MAX(Q.CededIBNR) as CededIBNRGroupTotal
			 FROM [dbo].[Adjustments_Qtr_RI] Q
			INNER JOIN   IBNR.dbo.IBNR_History_RI_Detail H 
			on  Q.SunPeriod				=	H.sunperiod
			and Q.YearOfAccount			=	H.YearOfAccount
			--and Q.AccidentYear		=   H.AccidentYear	
			and Q.Lloydsflag			=	H.Lloydsflag
			and Q.Actuariallob			=	H.Actuariallob
			and Q.AdhocAllocationFlag	=	H.AdhocAllocationFlag
			where Q.SunPeriod=@Period and Q.LloydsFlag=@LloydsFlag  and H.CatCode='-9999'
			group by H.SUNPeriod, H.Actuariallob, H.YearOfAccount,/* H.AccidentYear,*/H.Lloydsflag,H.AdhocAllocationFlag
		 ) a on  a.SunPeriod	=	H.sunperiod
			and a.YearOfAccount	=	H.YearOfAccount
			--and a.accidentyear	=	H.AccidentYear	
			and a.Lloydsflag	=	H.Lloydsflag
			and a.Actuariallob	=	H.Actuariallob
			and a.AdhocAllocationFlag=H.AdhocAllocationFlag
		where A.EarnGroupTotal <> 0 and H.CatCode='-9999' and H.AdhocAllocationFlag=@AdhocAllocationFlag
	end 

	IF @TableOption='CAT'  and  @LloydsFlag=0  
	BEGIN
	UPDATE IBNR.dbo.IBNR_History_RI_Detail
		SET 
		EarnGroupTotal			= A.EarnGroupTotal
		,EarnCededGroupTotal		= A.EarnCededGroupTotal
		,GrossIBNRGroupTotal		= A.GrossIBNRGroupTotal
		,CededIBNRGroupTotal		= A.CededIBNRGroupTotal
		,GrossAllocationPercent		= EarnedPremUSD/A.EarnGroupTotal
		--,CededAllocationPercent	= EarnedCededPremUSD/A.EarnCededGroupTotal
		,GrossIBNR					= (CAST(EarnedPremUSD as FLOAT)/CAST(A.EarnGroupTotal as FLOAT)) * CAST(A.GrossIBNRGroupTotal as FLOAT)
		--,CededIBNR					= (EarnedCededPremUSD/A.EarnCededGroupTotal) * A.CededIBNRGroupTotal
		FROM IBNR.dbo.IBNR_History_RI_Detail H INNER JOIN 
		 (
			SELECT H.SunPeriod	,H.AccidentYear, H.YearOfAccount, H.Lloydsflag,H.Actuariallob,H.TransactionBranchCode,H.TransactionInsurerCode,H.CatCode,H.AdhocAllocationFlag,
			SUM(EarnedPremUSD) as EarnGroupTotal, 
			SUM(EarnedCededPremUSD) as EarnCededGroupTotal,
			MAX(Q.GrossIBNR) as GrossIBNRGroupTotal,
			MAX(Q.CededIBNR) as CededIBNRGroupTotal
			 FROM [dbo].[Adjustments_Qtr_RI_CAT] Q
			INNER JOIN   IBNR.dbo.IBNR_History_RI_Detail H 
			on  Q.SunPeriod				=	H.sunperiod
			and Q.Actuariallob			=	H.Actuariallob
			and Q.YearofAccount			=   H.YearofAccount
			and Q.AccidentYear			=	H.AccidentYear
			and Q.Insurer				=	H.TransactionInsurerCode
			and Q.Branch				=	H.TransactionBranchCode
			and Q.Lloydsflag			=	H.Lloydsflag
			and Q.CatCode				=	H.CatCode
			and Q.AdhocAllocationFlag	=	H.AdhocAllocationFlag
			where Q.SunPeriod=@Period and Q.LloydsFlag=@LloydsFlag  and H.CatCode<>'-9999'
			group by H.SUNPeriod, H.Actuariallob,H.YearOfAccount, H.AccidentYear,H.Lloydsflag,H.TransactionBranchCode,H.TransactionInsurerCode, H.CatCode,H.AdhocAllocationFlag
		 ) a on a.SunPeriod				=	H.sunperiod
	 		and a.Actuariallob			=	H.Actuariallob
			and a.AccidentYear			=	H.AccidentYear
			and A.YearofAccount			=   H.YearofAccount
			and a.TransactionInsurerCode=	H.TransactionInsurerCode
			and a.TransactionBranchCode	=	H.TransactionBranchCode
			and a.Lloydsflag			=	H.Lloydsflag
			and a.CatCode				=	H.CatCode
			and a.AdhocAllocationFlag	=	H.AdhocAllocationFlag
		where A.EarnGroupTotal <> 0  and H.AdhocAllocationFlag=@AdhocAllocationFlag
	end 

	IF @TableOption='CAT'  and  @LloydsFlag=1  
	BEGIN
		UPDATE IBNR.dbo.IBNR_History_RI_Detail
		SET 
		EarnGroupTotal			= A.EarnGroupTotal
		,EarnCededGroupTotal		= A.EarnCededGroupTotal
		,GrossIBNRGroupTotal		= A.GrossIBNRGroupTotal
		,CededIBNRGroupTotal		= A.CededIBNRGroupTotal
		,GrossAllocationPercent		= EarnedPremUSD/A.EarnGroupTotal
		--,CededAllocationPercent	= EarnedCededPremUSD/A.EarnCededGroupTotal
		,GrossIBNR					= (CAST(EarnedPremUSD as FLOAT)/CAST(A.EarnGroupTotal as FLOAT)) * CAST(A.GrossIBNRGroupTotal as FLOAT)
		--,CededIBNR					= (EarnedCededPremUSD/A.EarnCededGroupTotal) * A.CededIBNRGroupTotal
		FROM IBNR.dbo.IBNR_History_RI_Detail H INNER JOIN 
		 (
			SELECT H.SunPeriod,H.YearOfAccount,H.AccidentYear,H.Lloydsflag,H.Actuariallob,H.TransactionBranchCode,H.TransactionInsurerCode,H.CatCode,H.AdhocAllocationFlag,
			SUM(EarnedPremUSD) as EarnGroupTotal, 
			SUM(EarnedCededPremUSD) as EarnCededGroupTotal,
			MAX(Q.GrossIBNR) as GrossIBNRGroupTotal,
			MAX(Q.CededIBNR) as CededIBNRGroupTotal
			 FROM [dbo].[Adjustments_Qtr_RI_CAT] Q
			INNER JOIN   IBNR.dbo.IBNR_History_RI_Detail H 
			on  Q.SunPeriod				=	H.sunperiod
			and Q.Actuariallob			=	H.Actuariallob
			and Q.YearOfAccount			=	H.YearOfAccount
			and Q.AccidentYear			=	H.AccidentYear
			and Q.Insurer				=	H.TransactionInsurerCode
			and Q.Branch				=	H.TransactionBranchCode
			and Q.Lloydsflag			=	H.Lloydsflag
			and Q.CatCode				=	H.CatCode
			and Q.AdhocAllocationFlag	=	H.AdhocAllocationFlag
			where Q.SunPeriod=@Period and Q.LloydsFlag=@LloydsFlag  and H.CatCode<>'-9999'
			group by H.SUNPeriod, H.Actuariallob,H.YearOfAccount, H.AccidentYear,H.Lloydsflag,H.TransactionBranchCode,H.TransactionInsurerCode, H.CatCode,H.AdhocAllocationFlag
		 ) a on a.SunPeriod					=	H.sunperiod
	 		and a.Actuariallob				=	H.Actuariallob
			and a.YearOfAccount				=	H.YearOfAccount
			and a.AccidentYear				=	H.AccidentYear
			and a.TransactionInsurerCode	=	H.TransactionInsurerCode
			and a.TransactionBranchCode		=	H.TransactionBranchCode
			and a.Lloydsflag				=	H.Lloydsflag
			and a.CatCode					=	H.CatCode
			and a.AdhocAllocationFlag		=	H.AdhocAllocationFlag
		where A.EarnGroupTotal <> 0  and H.AdhocAllocationFlag=@AdhocAllocationFlag
	end 
	
	
	IF  @AdhocAllocationFlag=1
	BEGIN
			DELETE FROM IBNR.dbo.IBNR_History_RI_Detail where  ISNULL(AdhocAllocationFlag,0)=1 and isnull(GrossIBNR,0)=0 and sunperiod=@Period
	END 




END 