-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_PreAllocation_Calculation_RI


CREATE PROC [dbo].sp_IBNR_PreAllocation_Calculation_RI
	@Period VARCHAR(7), -- Expects format of 'YYYY/MM' as input
	@LloydsFlag bit,  -- Expects 0 for non lloyds and 1 for lloyds
	@PolicySource VARCHAR(25), -- Expects RI
	@TableOption VARCHAR(50), -- CAT, Non CAT
	@AdhocAllocationFlag SMALLINT=0
AS 
BEGIN


	--DECLARE @PERIOD VARCHAR(7) ='2014/01'
	--DECLARE @PriorYearEndPeriod VARCHAR(7) =CAST(CAST(LEFT(@Period,4) as INT)-1 as VARCHAR(4)) +'012' --   '2012012'

	DECLARE @RegDatePeriod datetime
	DECLARE @CurrentDatePeriod VARCHAR(7)  -- This is the 'real' date to use for claim or earnings based calc

	SELECT @CurrentDatePeriod=  max(SUNPERIOD) from ibnr.[dbo].[IBNR_WorkTable_Monthly_Final_RI] -- The last month that we have run Monthly IBNR Process

	SET @CurrentDatePeriod=LEFT(@CurrentDatePeriod,4) + '/' + RIGHT(@CurrentDatePeriod,2)


	IF  convert (datetime, @Period+'/01',111) <  convert (datetime, @CurrentDatePeriod+'/01',111)  
	  BEGIN
		SET @CurrentDatePeriod=@Period	
	  END




	SET @RegDatePeriod= convert (datetime, @CurrentDatePeriod+'/01',111)
	SET @CurrentDatePeriod= REPLACE( @CurrentDatePeriod,'/','0')

	--Logic below determines the correct prior quarter to later determine the difference when the period does not fall on a quarter.  E.g.  July/August is converted to June
	DECLARE @Prior_Quarter_Period VARCHAR(10)  =DATENAME(year,dateadd(month,-1, DATEADD(quarter,  DATEDIFF(quarter, 0,@RegDatePeriod ), 0)) ) + '0' + 
											right('00' + cast(datepart(m, dateadd(month,-1, DATEADD(quarter,  DATEDIFF(quarter, 0,@RegDatePeriod ), 0))   ) as varchar),2)



	IF  @AdhocAllocationFlag=0
	BEGIN


	;with Mapping as (
		SELECT distinct 
		[RPT_OFF_NAME] as ReportingOffice
		,DIV_NAME
		,DEPT_NAME
		,SUB_DEPT_NAME
		,CONTRACT_NBR
		,isnull(actuarialLOB,'Uncoded') as actuarialLOB
		,ISNULL(FINANCIAL_LOB,'Uncoded') as Sun_T2_Code
		,isnull(InsurerCode,'Uncoded') as TransactionInsurerCode
		,isnull(nullif(SunBranchCode,''),'Uncoded')  as TransactionBranchCode
		,LossICP as TransactionICP
		,ISNULL(SIF_OIF,'Uncoded') as OnShoreFlag
		,T9_CODE as T9_PropCasualtyFlag
		,Lloydsflag
		FROM EDW_PREPROD.dbo.MAP_CONTRACT_EDW 
		where 
		DIV_NAME<>'Not classified at this level'
	)



	--, rate as (
	--SELECT * FROM 
	-- EDW_PREPROD.dbo.EDW_TIRS_ROE 
	-- where K1PERIOD_OF_TIME=@RegDatePeriod
	-- )



	,Claims as (
		SELECT 
		C.Contract_NBR,
		C.UNDERWRITING_YEAR , 
		C.AccidentYear,
		DATENAME(year,C.reg_DATE) + '0' +  right('00' + cast(datepart(m, dateadd(month,-1, DATEADD(quarter,  DATEDIFF(quarter, 0, C.reg_DATE )+1, 0))   ) as varchar),2)  as Period,
		isnull(CatCode.suncatcode,'-9999') as suncatcode,
		case isnull(CatCode.suncatcode,'-9999') when '-9999' then 'N' WHEN 'THL11' then 'D' else 'Y' END CAT,
		C.aslob as TransactionASLOB,
		M.ReportingOffice,
		M.actuarialLOB,
		M.TransactionBranchCode, 
		M.TransactionInsurerCode,
		M.TransactionICP,
		M.T9_PropCasualtyFlag,
		M.Sun_T2_Code,
		M.OnShoreFlag,
		M.Lloydsflag,
		C.[Source] as PolicySource,
		C.solvency_II_regulatory_key as sol2key,
		SUM(isnull(SUMMABLE_NO_CLM_RBT_USD,0)) as SUMMABLE_NO_CLM_RBT_USD,
		SUM(isnull(SUMMABLE_LOSS_PAID_USD,0)) as SUMMABLE_LOSS_PAID_USD,
		SUM(isnull(SUMMABLE_LAE_USD,0)) as SUMMABLE_LAE_USD, 
		SUM(SUMMABLE_CASH_LOSS_ADV_AMT_USD) as SUMMABLE_CASH_LOSS_ADV_AMT_USD ,  
		SUM(SUMMABLE_CASH_LOSS_REFUND_USD) as SUMMABLE_CASH_LOSS_REFUND_USD,
		SUM(isnull(SUMMABLE_OS_LOSS,0)) as SUMMABLE_OS_LOSS,
		SUM(ISNULL(SUMMABLE_OS_LOSS_EXP,0) ) as SUMMABLE_OS_LOSS_EXP,
		/* OLD Exchange Rate Method Actuarial use to calculate OSLR by multplying ITD by the current month exchange rate
			New method will calculate each summable delta to USD at the month the OSLR is posted*/ 
		--SUM(isnull(SUMMABLE_OS_LOSS * r.exchange_rate,0)) as SUMMABLE_OS_LOSS_USD,
		--SUM(isnull(SUMMABLE_OS_LOSS_EXP * r.exchange_rate,0)) as SUMMABLE_OS_LOSS_EXP_USD
		
		SUM(isnull(SUMMABLE_OS_LOSS_USD,0)) as SUMMABLE_OS_LOSS_USD,
		SUM(isnull(SUMMABLE_OS_LOSS_EXP_USD,0)) as SUMMABLE_OS_LOSS_EXP_USD

		 FROM  [EDW_PREPROD].[dbo].[RS_TIRS_CLAIMS] C
		-- left OUTER join rate R on C.TIRS_ORIG_CURR_CD=R.tirs_Currency_Code
		 LEFT JOIN Mapping M on C.contract_NBR=M.contract_NBR 
		 LEFT OUTER JOIN IBNR.dbo.CatCode_Mapping CatCode ON C.cat_key =CatCode.EDWCatCode collate DATABASE_DEFAULT
         AND C.Source=CatCode.PolicySource collate DATABASE_DEFAULT
		 	and M.ActuarialLob  in (	
			 SELECT DISTINCT actuarialLOB from Mapping
			where  actuarialLOB  like '%Property%'
			OR actuarialLOB  like	'%Marine & Aviation%'
			OR actuarialLOB  like	'%Specialty%'
			OR actuarialLOB  like	'%A&H%'
			OR actuarialLOB  like  'IPC Re'
		 )

		 where  
			reg_DATE <=@RegDatePeriod
		 group by C.contract_NBR,
		C.UNDERWRITING_YEAR, 
		C.AccidentYear,
		isnull(CatCode.suncatcode,'-9999'),
		case isnull(CatCode.suncatcode,'-9999') when '-9999' then 'N' WHEN 'THL11' then 'D' else 'Y' END,
		C.aslob,
		C.[Source],
		C.solvency_II_regulatory_key,
		M.ReportingOffice,
		M.actuarialLOB,
		M.TransactionBranchCode, 
		M.TransactionInsurerCode,
		M.TransactionICP,
		M.T9_PropCasualtyFlag,
		M.Sun_T2_Code,
		M.OnShoreFlag,
		M.Lloydsflag,
		DATENAME(year,C.reg_DATE) + '0' +  right('00' + cast(datepart(m, dateadd(month,-1, DATEADD(quarter,  DATEDIFF(quarter, 0, C.reg_DATE )+1, 0))   ) as varchar),2) 

	)

	--Only the below list needs to be included
		--SELECT DISTINCT actuarialLOB from Mapping
		--where actuarialLOB  like '%Property%'
		--OR actuarialLOB  like	'%Marine & Aviation%'
		--OR actuarialLOB  like	'%Specialty%'
		--OR actuarialLOB  like	'%A&H%'
		--OR actuarialLOB  like 'IPC Re'

	,Claims_Info as (
		SELECT 
		C.Contract_NBR,
		C.UNDERWRITING_YEAR , 
		C.AccidentYear,
		DATENAME(year,C.reg_DATE) + '0' +  right('00' + cast(datepart(m, dateadd(month,-1, DATEADD(quarter,  DATEDIFF(quarter, 0, C.reg_DATE )+1, 0))   ) as varchar),2)  as Period,
		isnull(CatCode.suncatcode,'-9999') as suncatcode,
		case isnull(CatCode.suncatcode,'-9999') when '-9999' then 'N' WHEN 'THL11' then 'D' else 'Y' END CAT,
		C.aslob as TransactionASLOB,
		M.ReportingOffice,
		M.actuarialLOB,
		M.TransactionBranchCode, 
		M.TransactionInsurerCode,
		M.TransactionICP,
		M.T9_PropCasualtyFlag,
		M.Sun_T2_Code,
		M.OnShoreFlag,
		M.Lloydsflag,
		C.[Source] as PolicySource,
		C.solvency_II_regulatory_key as sol2key,
		SUM(isnull(SUMMABLE_LOSS_PAID_USD,0)) as SUMMABLE_LOSS_PAID_USD,
		SUM(isnull(SUMMABLE_LAE_USD,0)) as SUMMABLE_LAE_USD, 
		SUM(isnull(SUMMABLE_OS_LOSS,0)) as SUMMABLE_OS_LOSS,
		SUM(ISNULL(SUMMABLE_OS_LOSS_EXP,0) ) as SUMMABLE_OS_LOSS_EXP,
		/* OLD Exchange Rate Method Actuarial use to calculate OSLR by multplying ITD by the current month exchange rate
			New method will calculate each summable delta to USD at the month the OSLR is posted*/ 
		--SUM(isnull(SUMMABLE_OS_LOSS * r.exchange_rate,0)) as SUMMABLE_OS_LOSS_USD,
		--SUM(isnull(SUMMABLE_OS_LOSS_EXP * r.exchange_rate,0)) as SUMMABLE_OS_LOSS_EXP_USD
		
		SUM(isnull(SUMMABLE_OS_LOSS_USD,0)) as SUMMABLE_OS_LOSS_USD,
		SUM(isnull(SUMMABLE_OS_LOSS_EXP_USD,0)) as SUMMABLE_OS_LOSS_EXP_USD
	FROM   
		[EDW_PREPROD].[dbo].[RS_TIRS_CLAIMS_INFORMATIONAL] C
		-- left OUTER join rate R on C.TIRS_ORIG_CURR_CD=R.tirs_Currency_Code
		 LEFT OUTER JOIN IBNR.dbo.CatCode_Mapping CatCode ON C.cat_key =CatCode.EDWCatCode collate DATABASE_DEFAULT
            AND C.Source=CatCode.PolicySource collate DATABASE_DEFAULT
		 LEFT JOIN Mapping M on C.contract_NBR=M.contract_NBR
	 WHERE 
		 C.reg_DATE <=@RegDatePeriod
		 and ISNULL(CatCode.SunCatCode,'-9999') <>'-9999'
		and M.ActuarialLob  in (	
			 SELECT DISTINCT actuarialLOB from Mapping
			where  actuarialLOB  like '%Property%'
			OR actuarialLOB  like	'%Marine & Aviation%'
			OR actuarialLOB  like	'%Specialty%'
			OR actuarialLOB  like	'%A&H%'
			OR actuarialLOB  like  'IPC Re'
		 )
		  and C.CLAIM_NBR not in (SELECT CLAIM_NBR FROM EDW_STAGING..[TIRS_Claim_Exceptions])
	group by C.contract_NBR,
		C.UNDERWRITING_YEAR, 
		C.AccidentYear,
		isnull(CatCode.suncatcode,'-9999'),
		case isnull(CatCode.suncatcode,'-9999') when '-9999' then 'N' WHEN 'THL11' then 'D' else 'Y' END,
		C.aslob,
		C.[Source],
		M.ReportingOffice,
		M.actuarialLOB,
		M.TransactionBranchCode, 
		M.TransactionInsurerCode,
		M.TransactionICP,
		M.T9_PropCasualtyFlag,
		M.Sun_T2_Code,
		M.OnShoreFlag,
		M.Lloydsflag,
		C.solvency_II_regulatory_key,
		DATENAME(year,C.reg_DATE) + '0' +  right('00' + cast(datepart(m, dateadd(month,-1, DATEADD(quarter,  DATEDIFF(quarter, 0, C.reg_DATE )+1, 0))   ) as varchar),2)
	)





	, Claims_Info_without_Cat_Codes  as (
		SELECT Contract_NBR,
		UNDERWRITING_YEAR, 
		AccidentYear,
		Period,
		TransactionASLOB,
		ReportingOffice,
		'N' as CAT,
		ActuarialLob,
		TransactionBranchCode,
		TransactionInsurerCode,
		TransactionICP,
		T9_PropCasualtyFlag,
		Sun_T2_Code,
		OnShoreFlag,
		PolicySource,
		Lloydsflag,
		sol2key,
		SUM(SUMMABLE_LOSS_PAID_USD) *-1 as SUMMABLE_LOSS_PAID_USD,
		SUM(SUMMABLE_LAE_USD) *-1 as SUMMABLE_LAE_USD,
		SUM(SUMMABLE_OS_LOSS) *-1 as SUMMABLE_OS_LOSS,
		SUM(SUMMABLE_OS_LOSS_EXP)*-1 as SUMMABLE_OS_LOSS_EXP,
		SUM(SUMMABLE_OS_LOSS_USD) *-1 as SUMMABLE_OS_LOSS_USD,
		SUM(SUMMABLE_OS_LOSS_EXP_USD) *-1 as SUMMABLE_OS_LOSS_EXP_USD
		FROM Claims_Info
		group by 
		Contract_NBR,
		UNDERWRITING_YEAR, 
		AccidentYear,
		Period,
		TransactionASLOB,
		ReportingOffice,
		ActuarialLob,
		TransactionBranchCode,
		TransactionInsurerCode,
		TransactionICP,
		T9_PropCasualtyFlag,
		Sun_T2_Code,
		OnShoreFlag,
		PolicySource,
		sol2key,
		Lloydsflag
	)
 

		SELECT 
		 COALESCE(C.Contract_NBR, C_info.Contract_NBR, C_info_WCC.Contract_NBR) Contract_NBR,
		 COALESCE(C.UNDERWRITING_YEAR, C_info.UNDERWRITING_YEAR, C_info_WCC.UNDERWRITING_YEAR) YearOfAccount,
		 COALESCE(C.AccidentYear, C_info.AccidentYear) AccidentYear,
		 COALESCE(C.Period, C_info.Period) Period,
		 COALESCE(C.suncatcode, C_info.suncatcode) SunCatCode,
		 COALESCE(C.CAT, C_info.CAT, C_info_WCC.CAT) CAT,
		 COALESCE(C.TransactionASLOB, C_info.TransactionASLOB,C_info_WCC.TransactionASLOB) TransactionASLOB,
		 COALESCE(C.ReportingOffice, C_info.ReportingOffice,C_info_WCC.ReportingOffice) ReportingOffice,
		 COALESCE(C.actuarialLOB, C_info.actuarialLOB, C_info_WCC.actuarialLOB,C_info_WCC.actuarialLOB)  actuarialLOB,
		 COALESCE(C.TransactionBranchCode, C_info.TransactionBranchCode,C_info_WCC.TransactionBranchCode) TransactionBranchCode,
		 COALESCE(C.TransactionInsurerCode, C_info.TransactionInsurerCode,C_info_WCC.TransactionInsurerCode) TransactionInsurerCode,
		 COALESCE(C.TransactionICP, C_info.TransactionICP,C_info_WCC.TransactionICP) TransactionICP,
		 COALESCE(C.T9_PropCasualtyFlag, C_info.T9_PropCasualtyFlag,C_info_WCC.T9_PropCasualtyFlag) T9_PropCasualtyFlag,
		 COALESCE(C.Sun_T2_Code, C_info.Sun_T2_Code,C_info_WCC.Sun_T2_Code) Sun_T2_Code,
		 COALESCE(C.OnShoreFlag, C_info.OnShoreFlag,C_info_WCC.OnShoreFlag) OnShoreFlag,
		 COALESCE(C.lloydsflag, C_info.lloydsflag,C_info_WCC.lloydsflag) lloydsflag,
		 COALESCE(C.PolicySource, C_info.PolicySource,C_info_WCC.PolicySource) PolicySource,
		 COALESCE(C.sol2key, C_info.sol2key,C_info_WCC.sol2key) sol2key,
		 SUM(isnull(C.SUMMABLE_LOSS_PAID_USD,0)) +SUM(isnull(C.SUMMABLE_LAE_USD,0)) + (SUM(isnull(C.SUMMABLE_CASH_LOSS_ADV_AMT_USD,0)) - SUM(isnull(C.SUMMABLE_CASH_LOSS_REFUND_USD,0)))
		 + 	SUM(isnull(C_info.SUMMABLE_LOSS_PAID_USD,0)) +SUM(isnull(C_info.SUMMABLE_LAE_USD,0)) 
		 +  SUM(isnull(C_info_WCC.SUMMABLE_LOSS_PAID_USD,0)) +SUM(isnull(C_info_WCC.SUMMABLE_LAE_USD,0))	  
			[Gross Paid Losses],
		 SUM(isnull(C.SUMMABLE_OS_LOSS_USD,0)) +SUM(isnull(C.SUMMABLE_OS_LOSS_EXP_USD,0))
		+ SUM(isnull(C_info.SUMMABLE_OS_LOSS_USD,0)) +SUM(isnull(C_info.SUMMABLE_OS_LOSS_EXP_USD,0))
		+ SUM(isnull(C_info_WCC.SUMMABLE_OS_LOSS_USD,0)) +SUM(isnull(C_info_WCC.SUMMABLE_OS_LOSS_EXP_USD,0))  [OSLR]
		into #Joined
		FROM  
		 Claims C
		FULL OUTER join Claims_info C_info  on
		 C.CONTRACT_NBR=C_info.CONTRACT_NBR and 
		 C.UNDERWRITING_YEAR= C_info.UNDERWRITING_YEAR and
		 C.AccidentYear	= C_info.AccidentYear and
		 C.suncatcode= C_info.suncatcode and
		 C.CAT= C_info.CAT and
		 C.TransactionASLOB= C_info.TransactionASLOB and
		 C.ReportingOffice= C_info.ReportingOffice and
		 C.actuarialLOB= C_info.actuarialLOB and
		 C.TransactionBranchCode= C_info.TransactionBranchCode and
		 C.TransactionInsurerCode= C_info.TransactionInsurerCode and
		 C.TransactionICP= C_info.TransactionICP and
		 C.T9_PropCasualtyFlag= C_info.T9_PropCasualtyFlag and
		 C.Sun_T2_Code= C_info.Sun_T2_Code and
		 C.OnShoreFlag= C_info.OnShoreFlag and
		 C.Period=C_info.Period AND
		 C.sol2key=C_info.sol2key and
		 c.CAT <>'N'
		FULL OUTER join Claims_Info_without_Cat_Codes C_info_WCC  on
		 C.CONTRACT_NBR=C_info_WCC.CONTRACT_NBR and 
		 C.UNDERWRITING_YEAR= C_info_WCC.UNDERWRITING_YEAR and
		 C.AccidentYear	= C_info_WCC.AccidentYear and
		 C.TransactionASLOB= C_info_WCC.TransactionASLOB and
		 C.ReportingOffice= C_info_WCC.ReportingOffice and
		 C.actuarialLOB= C_info_WCC.actuarialLOB and
		 C.TransactionBranchCode= C_info_WCC.TransactionBranchCode and
		 C.TransactionInsurerCode= C_info_WCC.TransactionInsurerCode and
		 C.TransactionICP= C_info_WCC.TransactionICP and
		 C.T9_PropCasualtyFlag= C_info_WCC.T9_PropCasualtyFlag and
		 C.Sun_T2_Code= C_info_WCC.Sun_T2_Code and
		 C.OnShoreFlag= C_info_WCC.OnShoreFlag and
		 C.Period=C_info_WCC.Period AND
		 C.sol2key=C_info_WCC.sol2key and
		 c.CAT= C_info_WCC.CAT
		group by 
		 COALESCE(C.Contract_NBR, C_info.Contract_NBR, C_info_WCC.Contract_NBR),
		 COALESCE(C.UNDERWRITING_YEAR, C_info.UNDERWRITING_YEAR, C_info_WCC.UNDERWRITING_YEAR),
		 COALESCE(C.AccidentYear, C_info.AccidentYear) ,
		 COALESCE(C.suncatcode, C_info.suncatcode) ,
		 COALESCE(C.CAT, C_info.CAT, C_info_WCC.CAT),
		 COALESCE(C.TransactionASLOB, C_info.TransactionASLOB,C_info_WCC.TransactionASLOB) ,
		 COALESCE(C.ReportingOffice, C_info.ReportingOffice,C_info_WCC.ReportingOffice) ,
		 COALESCE(C.actuarialLOB, C_info.actuarialLOB, C_info_WCC.actuarialLOB,C_info_WCC.actuarialLOB) ,
		 COALESCE(C.TransactionBranchCode, C_info.TransactionBranchCode,C_info_WCC.TransactionBranchCode) ,
		 COALESCE(C.TransactionInsurerCode, C_info.TransactionInsurerCode,C_info_WCC.TransactionInsurerCode) ,
		 COALESCE(C.TransactionICP, C_info.TransactionICP,C_info_WCC.TransactionICP) ,
		 COALESCE(C.T9_PropCasualtyFlag, C_info.T9_PropCasualtyFlag,C_info_WCC.T9_PropCasualtyFlag) ,
		 COALESCE(C.Sun_T2_Code, C_info.Sun_T2_Code,C_info_WCC.Sun_T2_Code) ,
		 COALESCE(C.OnShoreFlag, C_info.OnShoreFlag,C_info_WCC.OnShoreFlag),
		 COALESCE(C.PolicySource, C_info.PolicySource,C_info_WCC.PolicySource),
		 COALESCE(C.lloydsflag, C_info.lloydsflag,C_info_WCC.lloydsflag),
		 COALESCE(C.Period, C_info.Period),
         COALESCE(C.sol2key, C_info.sol2key,C_info_WCC.sol2key) 


	IF @TableOption='Non Cat' AND @PolicySource in ('RI') and @LloydsFlag=0
		BEGIN 
		INSERT INTO IBNR.dbo.Adjustments_Qtr_RI_Deleted
			 (
				[SubmitDate]
			   ,[ITDPeriod]
			   ,[SUNPeriod]
			   ,[YearOfAccount]
			   ,[LloydsFlag]
			   ,[ActuarialLob]
			   ,[GrossUltimate]
			   ,[CededUltimate]
			   ,[ClaimPaidUSD]
			   ,[CededClaimPaidUSD]
			   ,[ClaimReserveUSD]
			   ,[CededClaimReserveUSD]
			   ,[GrossIBNR]
			   ,[CededIBNR]
			   ,[AdhocAllocationFlag]
			)
			SELECT
				[SubmitDate]
			   ,[ITDPeriod]
			   ,[SUNPeriod]
			   ,[YearOfAccount]
			   ,[LloydsFlag]
			   ,[ActuarialLob]
			   ,[GrossUltimate]
			   ,[CededUltimate]
			   ,[ClaimPaidUSD]
			   ,[CededClaimPaidUSD]
			   ,[ClaimReserveUSD]
			   ,[CededClaimReserveUSD]
			   ,[GrossIBNR]
			   ,[CededIBNR]
			   ,[AdhocAllocationFlag]
			 FROM 
				IBNR.dbo.Adjustments_Qtr_RI 
			 WHERE
				Sunperiod=REPLACE(@Period,'/','0')  and LloydsFlag=0 

			 DELETE FROM IBNR.dbo.Adjustments_Qtr_RI where Sunperiod=REPLACE(@Period,'/','0')  and LloydsFlag=0 ;


	
			 with RI_non_cat as 
			 (
				SELECT
				 J.YearOfAccount
				,J.Actuariallob
				,SUM(isnull(J.[Gross Paid Losses],0)) as [Gross Paid Losses]
				,SUM(isnull(J.[OSLR],0)) as [OSLR] 
				FROM 
					#JOINED J
				where 
					J.CAT='N'  and J.lloydsflag=0 --and J.TransactionInsurerCode NOT IN  ('LSL','LSS')
				group by
				 J.YearOfAccount
				,J.Actuariallob
			 ),
			 
			PriorQuarterUltimateNonCatNonLloyds as  -- Get Ultimates from prior year end for the basis of the Ultimate calc
			(SELECT
				ActuarialLob,
				YearOfAccount,
				Sum(GrossUltimate) as GrossUltimate
			FROM		
				IBNR.dbo.Adjustments_Qtr_RI
			WHERE
				SUNPeriod=@Prior_Quarter_Period and ISNULL(LloydsFlag,0)=0
			group by 
				ActuarialLob,
					YearOfAccount
			) ,

			AccuredUltimateYTD as				-- Get Ultimates since prior year end YTD
				(SELECT
					ActuarialLOB,
					YearOfAccount,
					SUM(Accrued_GrossIBNR) as AccruedUltimate
				FROM
					ibnr.dbo.IBNR_WorkTable_Monthly_Final_RI 
				WHERE 
					SunPeriod=@CurrentDatePeriod
					AND ISNULL(LloydsFlag,0)=0
				GROUP BY
					ActuarialLOB, 
					YearOfAccount
				HAVING
					SUM(Accrued_GrossIBNR) <>0),

			AccuredUltimatePQTD as				-- Get Ultimates since prior year end to prior quarter
				(SELECT
					ActuarialLOB,
					YearOfAccount,
					SUM(Accrued_GrossIBNR) as AccruedUltimate
				FROM
					ibnr.dbo.IBNR_WorkTable_Monthly_Final_RI 
				WHERE 
					SunPeriod=@Prior_Quarter_Period
					AND ISNULL(LloydsFlag,0)=0
				GROUP BY
					ActuarialLOB, 
					YearOfAccount
				HAVING
					SUM(Accrued_GrossIBNR) <>0)
	

			INSERT INTO IBNR.dbo.Adjustments_Qtr_RI
			(	   
					 [SubmitDate]
					,[ITDPeriod]
					,[SUNPeriod]
					,[YearOfAccount]
					,[LloydsFlag]
					,[ActuarialLob]
					,[GrossUltimate]	
					,[ClaimPaidUSD]
					,[CededClaimPaidUSD]
					,[ClaimReserveUSD]
					,[CededClaimReserveUSD]
					,[GrossIBNR]
					,[CededIBNR]
					,[AdhocAllocationFlag]
			)
			SELECT 
			getdate() as SubmiteData
			,@CurrentDatePeriod as ITDPeriod
			,REPLACE( @Period,'/','0')			as SunPeriod		
			,CurrPeriodChange.YearOfAccount as YearOfAccount
			,0 as  Lloydsflag 
			,CurrPeriodChange.ReserveGroup as ActuarialLob
			,(ISNULL(PriorQuarterUltimate.GrossUltimate,0) + 
					(ISNULL(Accrued_YTD.AccruedUltimate,0) - CASE WHEN right(@Prior_Quarter_Period,2)=12 then 0 else ISNULL(Accrued_PQ.AccruedUltimate,0) end ) 
					+ ISNULL(CurrPeriodChange.GrossUltimate,0))   as GrossUltimate
			,ISNULL(J.[Gross Paid Losses],0) as PaidLosses
			,0 as CededPaidLosses
			,ISNULL(J.[OSLR],0) as ClaimReserveUSD
			,0 as CededClaimReserveUSD
			, ISNULL(PriorQuarterUltimate.GrossUltimate,0) + 
					(ISNULL(Accrued_YTD.AccruedUltimate,0) - CASE WHEN right(@Prior_Quarter_Period,2)=12 then 0 else ISNULL(Accrued_PQ.AccruedUltimate,0) end ) 
					 + ISNULL(CurrPeriodChange.GrossUltimate,0) - ISNULL(J.[Gross Paid Losses],0) - ISNULL(J.[OSLR],0) as GrossIBNR
			,0  as CededIBNR
			,0  as AdhocAllocationFlag 
			FROM 
				(SELECT * FROM ibnr.dbo.stg_ADJ_RI_Non_Cat WHERE isnull(AdhocAllocationFlag,0)=0 and  ADJPeriod=@Period) CurrPeriodChange LEFT OUTER JOIN   
				RI_non_cat J ON
					CurrPeriodChange.ReserveGroup=J.actuariallob collate database_default 
					AND CurrPeriodChange.YearOfAccount= J.YearOfAccount collate database_default LEFT OUTER JOIN
				AccuredUltimateYTD Accrued_YTD ON
					CurrPeriodChange.ReserveGroup=Accrued_YTD.ActuarialLOB AND
					CurrPeriodChange.YearOfAccount=Accrued_YTD.YearOfAccount LEFT OUTER JOIN
				AccuredUltimatePQTD Accrued_PQ ON
					CurrPeriodChange.ReserveGroup=Accrued_PQ.ActuarialLOB AND
					CurrPeriodChange.YearOfAccount=Accrued_PQ.YearOfAccount LEFT OUTER JOIN
				PriorQuarterUltimateNonCatNonLloyds PriorQuarterUltimate ON
					CurrPeriodChange.ReserveGroup=PriorQuarterUltimate.ActuarialLob AND
					CurrPeriodChange.YearOfAccount=PriorQuarterUltimate.YearOfAccount

		END







	IF @TableOption='Non Cat' AND @PolicySource in ('RI') and @LloydsFlag=1
		BEGIN 
			INSERT INTO IBNR.dbo.Adjustments_Qtr_RI_Deleted
			 (
				[SubmitDate]
			   ,[ITDPeriod]
			   ,[SUNPeriod]
			   ,[YearOfAccount]
			   ,[LloydsFlag]
			   ,[ActuarialLob]
			   ,[GrossUltimate]
			   ,[CededUltimate]
			   ,[ClaimPaidUSD]
			   ,[CededClaimPaidUSD]
			   ,[ClaimReserveUSD]
			   ,[CededClaimReserveUSD]
			   ,[GrossIBNR]
			   ,[CededIBNR]
			   ,[AdhocAllocationFlag]
			)
			SELECT
				[SubmitDate]
			   ,[ITDPeriod]
			   ,[SUNPeriod]
			   ,[YearOfAccount]
			   ,[LloydsFlag]
			   ,[ActuarialLob]
			   ,[GrossUltimate]
			   ,[CededUltimate]
			   ,[ClaimPaidUSD]
			   ,[CededClaimPaidUSD]
			   ,[ClaimReserveUSD]
			   ,[CededClaimReserveUSD]
			   ,[GrossIBNR]
			   ,[CededIBNR]
			   ,[AdhocAllocationFlag]
			 FROM 
				IBNR.dbo.Adjustments_Qtr_RI 
			 WHERE 
				Sunperiod=REPLACE( @Period,'/','0') and ISNULL(LloydsFlag,0)=1 ;

			 DELETE FROM IBNR.dbo.Adjustments_Qtr_RI where Sunperiod=REPLACE( @Period,'/','0') and ISNULL(LloydsFlag,0)=1 ;

			 ;with lloyds_non_cat as 
			 (
				SELECT
					 J.YearOfAccount
					,J.Actuariallob
					,SUM(isnull(J.[Gross Paid Losses],0)) as [Gross Paid Losses]
					,SUM(isnull(J.[OSLR],0)) as [OSLR] 
				FROM 
					#JOINED J
				where 
					J.CAT='N'  and J.lloydsflag=1  
				group by
					 J.YearOfAccount
					,J.Actuariallob
			 ),
			PriorQuarterUltimateNonCatNonLloyds as				-- Get Ultimates from prior year end for the basis of the Ultimate calc
				(SELECT
					ActuarialLob,
					YearOfAccount,
					Sum(GrossUltimate) as GrossUltimate
				FROM		
					IBNR.dbo.Adjustments_Qtr_RI
				WHERE
					SunPeriod=@Prior_Quarter_Period 
					AND ISNULL(LloydsFlag,0)=1
				group by 
				ActuarialLob,
					YearOfAccount
				) ,
			

			AccuredUltimateYTD as							-- Get Ultimates since prior year end
				(SELECT
					ActuarialLOB,
					YearOfAccount,
					SUM(Accrued_GrossIBNR) as AccruedUltimate -- select *
				FROM
					ibnr.dbo.IBNR_WorkTable_Monthly_Final_RI 
				WHERE 
					SunPeriod=@CurrentDatePeriod
					AND ISNULL(LloydsFlag,0)=1
				group by
					ActuarialLOB, 
					YearOfAccount
				HAVING
					SUM(Accrued_GrossIBNR) <>0),
			
			AccuredUltimatePQTD as							-- Get Ultimates since prior year end
				(SELECT
					ActuarialLOB,
					YearOfAccount,
					SUM(Accrued_GrossIBNR) as AccruedUltimate -- select *
				FROM
					ibnr.dbo.IBNR_WorkTable_Monthly_Final_RI 
				WHERE 
					SunPeriod=@Prior_Quarter_Period
					AND ISNULL(LloydsFlag,0)=1
				group by
					ActuarialLOB, 
					YearOfAccount
				HAVING
					SUM(Accrued_GrossIBNR) <>0)
			


			INSERT INTO IBNR.dbo.Adjustments_Qtr_RI
			(	   
					 [SubmitDate]
					,[ITDPeriod]
					,[SUNPeriod]
					,[YearOfAccount]
					,[LloydsFlag]
					,[ActuarialLob]
					,[GrossUltimate]	
					,[ClaimPaidUSD]
					,[CededClaimPaidUSD]
					,[ClaimReserveUSD]
					,[CededClaimReserveUSD]
					,[GrossIBNR]
					,[CededIBNR]
					,[AdhocAllocationFlag]
			)
			SELECT 
				getdate() as SubmiteData
				,@CurrentDatePeriod as ITDPeriod
				,REPLACE( @Period,'/','0')			as SunPeriod	
				,CurrPeriodChange.YearOfAccount as YearOfAccount
				,1 as  Lloydsflag 
				,CurrPeriodChange.ReserveGroup as ActuarialLob
				,(ISNULL(PriorQuarterUltimate.GrossUltimate,0) + 
					(ISNULL(Accrued_YTD.AccruedUltimate,0)	 - CASE WHEN right(@Prior_Quarter_Period,2)=12 then 0 else ISNULL(Accrued_PQ.AccruedUltimate,0) end ) 
					 + ISNULL(CurrPeriodChange.GrossUltimate,0))   as GrossUltimate
				,ISNULL(J.[Gross Paid Losses],0) as PaidLosses
				,0 as CededPaidLosses
				,ISNULL(J.[OSLR],0) as ClaimReserveUSD
				,0 as CededClaimReserveUSD
				, (ISNULL(PriorQuarterUltimate.GrossUltimate,0) + 
					(ISNULL(Accrued_YTD.AccruedUltimate,0)	- CASE WHEN right(@Prior_Quarter_Period,2)=12 then 0 else ISNULL(Accrued_PQ.AccruedUltimate,0) end ) 
					 + ISNULL(CurrPeriodChange.GrossUltimate,0)) - ISNULL(J.[Gross Paid Losses],0) - ISNULL(J.[OSLR],0) as GrossIBNR
				,0  as CededIBNR
				,0  as AdhocAllocationFlag
			FROM 
				(SELECT * FROM ibnr.dbo.stg_ADJ_RI_Non_Cat_Lloyds WHERE isnull(AdhocAllocationFlag,0)=0 and ADJPeriod=@Period) CurrPeriodChange LEFT OUTER JOIN   
				lloyds_non_cat J ON
					CurrPeriodChange.ReserveGroup=J.actuariallob collate database_default 
					AND CurrPeriodChange.YearOfAccount= J.YearOfAccount collate database_default 
					and CurrPeriodChange.ADJPeriod= @period LEFT OUTER JOIN
				AccuredUltimateYTD Accrued_YTD ON
					CurrPeriodChange.ReserveGroup=Accrued_YTD.ActuarialLOB AND
					CurrPeriodChange.YearOfAccount=Accrued_YTD.YearOfAccount LEFT OUTER JOIN
				AccuredUltimatePQTD Accrued_PQ ON
					CurrPeriodChange.ReserveGroup=Accrued_PQ.ActuarialLOB AND
					CurrPeriodChange.YearOfAccount=Accrued_PQ.YearOfAccount LEFT OUTER JOIN
				PriorQuarterUltimateNonCatNonLloyds  PriorQuarterUltimate  ON
					CurrPeriodChange.ReserveGroup=PriorQuarterUltimate.ActuarialLob AND
					CurrPeriodChange.YearOfAccount=PriorQuarterUltimate.YearOfAccount
	END

	IF @TableOption='Cat' AND @PolicySource in ('RI') and @LloydsFlag=0
		BEGIN
			INSERT INTO [dbo].[Adjustments_Qtr_RI_CAT_DELETED]
				   ([SubmitDate]
				   ,[ITDPeriod]
				   ,[SUNPeriod]
				   ,[YearOfAccount]
				   ,[AccidentYear]
				   ,[ActuarialLob]
				   ,[GrossUltimate]
				   ,[CededUltimate]
				   ,[Insurer]
				   ,[Branch]
				   ,[LloydsFlag]
				   ,[CATCODE]
				   ,[ClaimPaidUSD]
				   ,[CededClaimPaidUSD]
				   ,[ClaimReserveUSD]
				   ,[CededClaimReserveUSD]
				   ,[GrossIBNR]
				   ,[CededIBNR]
				   ,[AdhocAllocationFlag])
 
			SELECT
					[SubmitDate]
				   ,[ITDPeriod]
				   ,[SUNPeriod]
				   ,[YearOfAccount]
				   ,[AccidentYear]
				   ,[ActuarialLob]
				   ,[GrossUltimate]
				   ,[CededUltimate]
				   ,[Insurer]
				   ,[Branch]
				   ,[LloydsFlag]
				   ,[CATCODE]
				   ,[ClaimPaidUSD]
				   ,[CededClaimPaidUSD]
				   ,[ClaimReserveUSD]
				   ,[CededClaimReserveUSD]
				   ,[GrossIBNR]
				   ,[CededIBNR]
				   ,[AdhocAllocationFlag]
			  FROM 
					IBNR.[dbo].[Adjustments_Qtr_RI_CAT]
			  WHERE 
				Sunperiod=REPLACE( @Period,'/','0') and LloydsFlag=0 ;

			 DELETE FROM [dbo].[Adjustments_Qtr_RI_CAT] where Sunperiod=REPLACE( @Period,'/','0') and LloydsFlag=0 ;


			 with RI_CAT as 
			 (
				SELECT
					 J.YearOfAccount,
					 J.AccidentYear
					,J.Actuariallob
					,J.TransactionInsurerCode
					,J.TransactionBranchCode
					,suncatcode
					,SUM(isnull(J.[Gross Paid Losses],0)) as [Gross Paid Losses]
					,SUM(isnull(J.[OSLR],0)) as [OSLR] 
				FROM #JOINED J
				where J.CAT in ('Y','D') and J.lloydsflag=0 
				group by
					 J.YearOfAccount,
					 J.AccidentYear
					,J.Actuariallob
					,J.TransactionInsurerCode
					,J.TransactionBranchCode
					,suncatcode
			 )

			INSERT INTO [dbo].[Adjustments_Qtr_RI_CAT]
			(	   
				[SubmitDate]
				,[ITDPeriod]
				,[SUNPeriod]
				,YearOfAccount
				,[AccidentYear]
				,[ActuarialLob]
				,[GrossUltimate]
				,CededUltimate
				,[Insurer]
				,[Branch]
				,[LloydsFlag]
				,[CATCODE]
				,[ClaimPaidUSD]
				,[CededClaimPaidUSD]
				,[ClaimReserveUSD]
				,[CededClaimReserveUSD]
				,[GrossIBNR]
				,[CededIBNR]
				,[AdhocAllocationFlag]
			 )
			SELECT
				getdate() as SubmitDate,
				@CurrentDatePeriod as ITDPeriod,
				REPLACE( @Period,'/','0')			as SunPeriod,	
				New_ULT.YearofAccount as YearOfAccount,
				New_ULT.AccidentYear as AccidentYear,
				New_ULT.ReserveGroup as ActuarialLob,
				ISNULL(New_ULT.GrossUltimate,0) as GrossUltimate,
				ISNULL(New_ULT.CededUltimate,0) as CededUltimate,
				New_ULT.Insurer,
				New_ULT.Branch,
				0 as  Lloydsflag,
				New_ULT.CatCode,
				isnull(ClaimAmounts.[Gross Paid Losses],0) as ClaimPaidUSD,
				0 as CededClaimPaidUSD,
				isnull(ClaimAmounts.[OSLR],0) as ClaimReserve,
				0 as CededClaimReserve,
				ISNULL(New_ULT.GrossUltimate,0) - isnull(ClaimAmounts.[Gross Paid Losses],0) - isnull(ClaimAmounts.[OSLR],0)  as IBNR,
				0  as CededIBNR,
				0  as AdhocAllocationFlag
			FROM 
				(SELECT * FROM ibnr.dbo.stg_ADJ_RI_Cat WHERE isnull(AdhocAllocationFlag,0)=0 and ADJPeriod=@Period) New_ULT LEFT OUTER JOIN
				RI_CAT ClaimAmounts ON
					New_ULT.ReserveGroup=ClaimAmounts.actuarialLOB collate database_default
					and New_ULT.YearOfAccount=ClaimAmounts.YearOfAccount collate database_default 
					and New_ULT.[AccidentYear]=ClaimAmounts.[AccidentYear] collate database_default 
					and New_ULT.CatCode=ClaimAmounts.SunCatCode
					and New_ULT.Insurer=ClaimAmounts.TransactionInsurerCode  collate database_default 
					and New_ULT.Branch=isnull(nullif(ClaimAmounts.TransactionBranchCode,''),'Uncoded')  collate database_default 
			

		END

	IF @TableOption='Cat' AND @PolicySource in ('RI') and @LloydsFlag=1
		BEGIN
			INSERT INTO [dbo].[Adjustments_Qtr_RI_CAT_DELETED]
				   ([SubmitDate]
				   ,[ITDPeriod]
				   ,[SUNPeriod]
				   ,[YearOfAccount]
				   ,[AccidentYear]
				   ,[ActuarialLob]
				   ,[GrossUltimate]
				   ,[CededUltimate]
				   ,[Insurer]
				   ,[Branch]
				   ,[LloydsFlag]
				   ,[CATCODE]
				   ,[ClaimPaidUSD]
				   ,[CededClaimPaidUSD]
				   ,[ClaimReserveUSD]
				   ,[CededClaimReserveUSD]
				   ,[GrossIBNR]
				   ,[CededIBNR]
				   ,[AdhocAllocationFlag])
 
			SELECT
					[SubmitDate]
				   ,[ITDPeriod]
				   ,[SUNPeriod]
				   ,[YearOfAccount]
				   ,[AccidentYear]
				   ,[ActuarialLob]
				   ,[GrossUltimate]
				   ,[CededUltimate]
				   ,[Insurer]
				   ,[Branch]
				   ,[LloydsFlag]
				   ,[CATCODE]
				   ,[ClaimPaidUSD]
				   ,[CededClaimPaidUSD]
				   ,[ClaimReserveUSD]
				   ,[CededClaimReserveUSD]
				   ,[GrossIBNR]
				   ,[CededIBNR]
				   ,[AdhocAllocationFlag]
			  FROM 
					IBNR.[dbo].[Adjustments_Qtr_RI_CAT]
			  WHERE 
				Sunperiod=REPLACE( @Period,'/','0') and LloydsFlag=1 ;

			 DELETE FROM [dbo].[Adjustments_Qtr_RI_CAT] where Sunperiod=REPLACE( @Period,'/','0') and LloydsFlag=1 ;


			 with RI_CAT_LLOYDS as 
			 (
				SELECT
					 J.YearOfAccount,
					 J.AccidentYear
					,J.Actuariallob
					,J.TransactionInsurerCode
					,J.TransactionBranchCode
					,suncatcode
					,SUM(isnull(J.[Gross Paid Losses],0)) as [Gross Paid Losses]
					,SUM(isnull(J.[OSLR],0)) as [OSLR] 
				FROM #JOINED J
				where J.CAT in ('Y','D')  and J.lloydsflag=1  --and J.TransactionInsurerCode in  ('LSL','LSS') 
				group by
					 J.YearOfAccount,
					 J.AccidentYear
					,J.Actuariallob
					,J.TransactionInsurerCode
					,J.TransactionBranchCode
					,suncatcode
			 )

			INSERT INTO [dbo].[Adjustments_Qtr_RI_CAT]
			(	   
				[SubmitDate]
				,[ITDPeriod]
				,[SUNPeriod]
				,YearOfAccount
				,[AccidentYear]
				,[ActuarialLob]
				,[GrossUltimate]
				,CededUltimate
				,[Insurer]
				,[Branch]
				,[LloydsFlag]
				,[CATCODE]
				,[ClaimPaidUSD]
				,[CededClaimPaidUSD]
				,[ClaimReserveUSD]
				,[CededClaimReserveUSD]
				,[GrossIBNR]
				,[CededIBNR]
				,[AdhocAllocationFlag]
			 )

			SELECT
				getdate() as SubmitDate,
				@CurrentDatePeriod as ITDPeriod,
				REPLACE( @Period,'/','0')			as SunPeriod,	
				New_ULT.YearOfAccount as YearOfAccount,
				New_ULT.AccidentYear as AccidentYear,
				New_ULT.ReserveGroup as ActuarialLob,
				ISNULL(New_ULT.GrossUltimate,0) as GrossUltimate,
				ISNULL(New_ULT.CededUltimate,0) as CededUltimate,
				New_ULT.Insurer,
				New_ULT.Branch,
				1 as  Lloydsflag,
				New_ULT.CatCode,
				isnull(ClaimAmounts.[Gross Paid Losses],0) as ClaimPaidUSD,
				0 as CededClaimPaidUSD,
				isnull(ClaimAmounts.[OSLR],0) as ClaimReserve,
				0 as CededClaimReserve,
				ISNULL(New_ULT.GrossUltimate,0) - isnull(ClaimAmounts.[Gross Paid Losses],0) - isnull(ClaimAmounts.[OSLR],0)  as IBNR,
				0  as CededIBNR,
				0  as [AdhocAllocationFlag]
			FROM 
				(SELECT * FROM ibnr.dbo.stg_ADJ_RI_Cat_Lloyds WHERE isnull(AdhocAllocationFlag,0)=0 and ADJPeriod=@Period) New_ULT LEFT OUTER JOIN
				RI_CAT_LLOYDS ClaimAmounts ON
					New_ULT.ReserveGroup=ClaimAmounts.actuarialLOB collate database_default
					and New_ULT.YearofAccount=ClaimAmounts.YearOfAccount collate database_default 
					and New_ULT.[AccidentYear]=ClaimAmounts.[AccidentYear] collate database_default 
					and New_ULT.CatCode=ClaimAmounts.SunCatCode
					and New_ULT.Insurer =ClaimAmounts.TransactionInsurerCode  collate database_default 
					and New_ULT.Branch =isnull(nullif(ClaimAmounts.TransactionBranchCode,''),'Uncoded')  collate database_default 
			
				

		END




	DELETE FROM IBNR.dbo.IBNR_WorkTable_QTD_Final_RI where SunPeriod= REPLACE( @Period,'/','0');


	INSERT INTO IBNR.dbo.IBNR_WorkTable_QTD_Final_RI
			   ([SunPeriod]
			   ,[PolicySource]
			   ,[Sun_T1_Code]
			   ,[TransactionBranchCode]
			   ,[TransactionInsurerCode]
			   ,[ReportingOffice]
			   ,[Sun_T2_Code]
			   ,[T9_PropCasualtyFlag]
			   ,[ActuarialLOB]
			   ,[YearOfAccount]
			   ,[AssumedDirectFlag]
			   ,[LloydsFlag]
			   ,[OnShoreFlag]
			   ,[TransactionASLOB]
			   ,[TransactionICP]
			   ,[Sol2Key]
			   ,[AccidentYear]
			   ,[CatCode]
			   ,[ClaimPaidUSD]
			   ,[CededClaimPaidUSD]
			   ,[ClaimReserveUSD]
			   ,[CededClaimReserveUSD]
			   ,[ContractNumber])
		SELECT
		REPLACE( @Period,'/','0') as [SunPeriod],
		--'TIRS' as PolicySource, 
		PolicySource,
		'R' as Sun_T1_Code, 
		TransactionBranchCode,
		TransactionInsurerCode,
		ReportingOffice,
		Sun_T2_Code,
		T9_PropCasualtyFlag,
		actuarialLOB,
		YearOfAccount,
		'A' as AssumedDirectFlag, 
		lloydsflag,--	CASE WHEN TransactionInsurerCode in ('LSL','LSS') then 1 else 0 END as Lloydsflag,
		OnShoreFlag,
		TransactionASLOB,
		TransactionICP,
		Sol2Key,
		AccidentYear,
		SunCatCode as CatCode,
		[Gross Paid Losses] as [ClaimPaidUSD],
		0,
		[OSLR],
		0,
		Contract_NBR
		FROM #joined  where Period=REPLACE( @Period,'/','0') 
		and SunCatCode <>'-9999'		;


	DROP TABLE #JOINED

	end 

	ELSE

	BEGIN
	
		IF @TableOption='Non Cat' AND @PolicySource in ('RI') and @LloydsFlag=1
		BEGIN

			DELETE  FROM ibnr.[dbo].[Adjustments_Qtr_RI] where AdhocAllocationFlag =1 and SUNPeriod=REPLACE( @Period,'/','0') and LloydsFlag=1	
			INSERT INTO [dbo].[Adjustments_Qtr_RI]
			   ([SubmitDate]
			   ,[ITDPeriod]
			   ,[SUNPeriod]
			   ,[YearOfAccount]
			   ,[LloydsFlag]
			   ,[ActuarialLob]
			   ,[GrossUltimate]
			   ,[ClaimPaidUSD]
			   ,[CededClaimPaidUSD]
			   ,[ClaimReserveUSD]
			   ,[CededClaimReserveUSD]
			   ,[GrossIBNR]
			   ,[CededIBNR]
			   ,[CededUltimate]
			   ,[AdhocAllocationFlag])

				SELECT
				getdate() as SubmitDate,
				@CurrentDatePeriod as ITDPeriod,
				REPLACE( @Period,'/','0') as SunPeriod,
				YearofAccount,
				1 as  Lloydsflag,
				ReserveGroup as ActuarialLob,
				ISNULL(GrossUltimate,0) as GrossUltimate,
				0 as ClaimPaidUSD,
				0 as CededClaimReserve,
				0 ClaimReserve,
				0 as CededClaimPaidUSD,
				ISNULL(GrossUltimate,0) as IBNR,
				0  as CededIBNR,
				ISNULL(CededUltimate,0) as CededUltimate,
				1  as AdhocAllocationFlag
				FROM ibnr..[stg_ADJ_RI_Non_Cat_Lloyds] 
				where AdhocAllocationFlag=1
				and adjperiod= @Period
		END 
		
		IF @TableOption='Non Cat' AND @PolicySource in ('RI') and @LloydsFlag=0
		BEGIN

			DELETE  FROM ibnr.[dbo].[Adjustments_Qtr_RI] where AdhocAllocationFlag =1 and SUNPeriod=REPLACE( @Period,'/','0') and LloydsFlag=0	
			INSERT INTO [dbo].[Adjustments_Qtr_RI]
			   ([SubmitDate]
			   ,[ITDPeriod]
			   ,[SUNPeriod]
			   ,[YearOfAccount]
			   ,[LloydsFlag]
			   ,[ActuarialLob]
			   ,[GrossUltimate]
			   ,[ClaimPaidUSD]
			   ,[CededClaimPaidUSD]
			   ,[ClaimReserveUSD]
			   ,[CededClaimReserveUSD]
			   ,[GrossIBNR]
			   ,[CededIBNR]
			   ,[CededUltimate]
			   ,[AdhocAllocationFlag])

			SELECT 
			getdate() as SubmitDate,
			@CurrentDatePeriod as ITDPeriod,
			REPLACE( @Period,'/','0') as SunPeriod,
			YearofAccount,
			0 as  Lloydsflag,
			ReserveGroup as ActuarialLob,
			ISNULL(GrossUltimate,0) as GrossUltimate,
			0 as ClaimPaidUSD,
			0 as CededClaimReserve,
			0 ClaimReserve,
			0 as CededClaimPaidUSD,
			ISNULL(GrossUltimate,0) as IBNR,
			0  as CededIBNR,
			ISNULL(CededUltimate,0) as CededUltimate,
			1  as AdhocAllocationFlag
			 FROM ibnr.dbo.stg_ADJ_RI_Non_Cat 
			 where AdhocAllocationFlag=1 and  ADJPeriod=@Period

		END

		IF @TableOption='Cat' AND @PolicySource in ('RI') and @LloydsFlag=0
		BEGIN
			DELETE  FROM ibnr.[dbo].[Adjustments_Qtr_RI_CAT] where AdhocAllocationFlag =1 and SUNPeriod=REPLACE( @Period,'/','0') and LloydsFlag=0	
			INSERT INTO ibnr.[dbo].[Adjustments_Qtr_RI_CAT]
			(	   
				[SubmitDate]
				,[ITDPeriod]
				,[SUNPeriod]
				,YearOfAccount
				,[AccidentYear]
				,[ActuarialLob]
				,[GrossUltimate]
				,CededUltimate
				,[Insurer]
				,[Branch]
				,[LloydsFlag]
				,[CATCODE]
				,[ClaimPaidUSD]
				,[CededClaimPaidUSD]
				,[ClaimReserveUSD]
				,[CededClaimReserveUSD]
				,[GrossIBNR]
				,[CededIBNR]
				,[AdhocAllocationFlag]
			 )
			 SELECT 
			   [UploadDate]
			  ,@CurrentDatePeriod as ITDPeriod
			  ,REPLACE( @Period,'/','0') as SunPeriod
			  ,[YearofAccount]
			  ,[AccidentYear]
			  ,[ReserveGroup]
			  ,[GrossUltimate]
			  ,[CededUltimate]
			  ,[Insurer]
			  ,[Branch]
			  ,0 as [LloydsFlag]
			  ,[CatCode]
			  ,0 as [ClaimPaidUSD]
			  ,0 as [CededClaimPaidUSD]
			  ,0 as [ClaimReserveUSD]
			  ,0 as [CededClaimReserveUSD]
		      , [GrossUltimate] as  [GrossIBNR]
			  , 0 as [CededIBNR]
			  ,AdhocAllocationFlag
			  FROM 
			ibnr.[dbo].[stg_ADJ_RI_Cat]
			 where AdhocAllocationFlag=1 and  ADJPeriod=@Period
		END

		IF @TableOption='Cat' AND @PolicySource in ('RI') and @LloydsFlag=1
		BEGIN
			DELETE  FROM ibnr.[dbo].[Adjustments_Qtr_RI_CAT] where AdhocAllocationFlag =1 and SUNPeriod=REPLACE( @Period,'/','0') and LloydsFlag=1	
			INSERT INTO ibnr.[dbo].[Adjustments_Qtr_RI_CAT]
			(	   
				[SubmitDate]
				,[ITDPeriod]
				,[SUNPeriod]
				,YearOfAccount
				,[AccidentYear]
				,[ActuarialLob]
				,[GrossUltimate]
				,CededUltimate
				,[Insurer]
				,[Branch]
				,[LloydsFlag]
				,[CATCODE]
				,[ClaimPaidUSD]
				,[CededClaimPaidUSD]
				,[ClaimReserveUSD]
				,[CededClaimReserveUSD]
				,[GrossIBNR]
				,[CededIBNR]
				,[AdhocAllocationFlag]
			 )
			SELECT 
				  [UploadDate]
				  ,@CurrentDatePeriod as ITDPeriod
				 ,REPLACE( @Period,'/','0') as SunPeriod
				  ,[YearOfAccount]
				  ,[AccidentYear]
				  ,[ReserveGroup]
				  ,[GrossUltimate]
				  ,[CededUltimate]
				  ,[Insurer]
				  ,[Branch]
				  ,1
				  ,[CatCode]
				  ,0 as [ClaimPaidUSD]
				  ,0 as [CededClaimPaidUSD]
				  ,0 as [ClaimReserveUSD]
				  ,0 as [CededClaimReserveUSD]
				  ,[GrossUltimate] as [GrossIBNR]
				  ,0 as [CededIBNR]
				  ,1 as [AdhocAllocationFlag]
			  FROM [IBNR].[dbo].[stg_ADJ_RI_Cat_Lloyds]
			   where AdhocAllocationFlag=1 and  ADJPeriod=@Period

		END
			
	END

END
