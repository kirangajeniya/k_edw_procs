-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_ALERT_RS_TIRS_Tables


CREATE PROCEDURE dbo.usp_ALERT_RS_TIRS_Tables
AS 
	/*****************************************************************************
	**		Name:	schemaname.sproc_name
	**		Desc:	Alert Emails for RS_TIRS TABLES
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		12/04/2013	Max Gluzman			Initial Version
	**		22/08/2024	Seva Posviatenko	tbl_ep_gp_llyds fix for OPENBOX deploying as hotfix
	**
	**
	******************************************************************************/
/*
SELECT TOP 10 * FROM EDW_PREPROD.dbo.RS_TIRS_UNDERWRITING  WHERE MATCH_SOURCE_FLAG='0'  ORDER by UNDERWRITING_YEAR DESC, reg_date DESC

SELECT TOP 10 * FROM EDW_PREPROD.dbo.TIRS_Contract_Earning_Rates ORDER by applied_period DESC, anal_t0 DESC


SELECT reg_date, COUNT(*) FROM EDW_PREPROD.dbo.RS_TIRS_UNDERWRITING GROUP BY reg_date ORDER BY reg_date
*/
DECLARE @vdt_partition_date DATETIME;
SELECT  @vdt_partition_date = current_partition_date
FROM    EDW_PREPROD.dbo.partition_manager
WHERE   table_name = 'ALL';
--SELECT @vdt_partition_date
--SELECT DATEADD(MONTH, -1, @vdt_partition_date)

SELECT ContractNumber,[Table],Reg_Date,Unmatched_Fields FROM (
--Unmatched fields for RS_TIRS_UNDERWRITING
SELECT CONTRACT_NBR as ContractNumber, 'RS_TIRS_UNDERWRITING' as [Table], CONVERT(VARCHAR(10), Reg_Date, 111) Reg_Date, Unmatched_Fields FROM EDW_PREPROD.dbo.RS_TIRS_UNDERWRITING WHERE MATCH_SOURCE_FLAG='0' 
AND reg_date IN (@vdt_partition_date, DATEADD(MONTH, -1, @vdt_partition_date))
union all 

--Unmatched fields for RS_TIRS_CLAIMS
SELECT CONTRACT_NBR,'RS_TIRS_CLAIMS' as [table] ,CONVERT(VARCHAR(10), reg_date, 111) as reg_date, Unmatched_Fields FROM EDW_PREPROD.dbo.RS_TIRS_CLAIMS_OLD WHERE MATCH_SOURCE_FLAG='0' 
AND reg_date IN (@vdt_partition_date, DATEADD(MONTH, -1, @vdt_partition_date))

--union all

----Unmatched fields for RS_TIRS_CLAIMS_INFORMATIONAL
--SELECT CONTRACT_NBR,'RS_TIRS_CLAIMS_INFORMATIONAL' as [table] ,CONVERT(VARCHAR(10), reg_date, 111) as reg_date, Unmatched_Fields FROM EDW_PREPROD.dbo.RS_TIRS_CLAIMS_INFORMATIONAL WHERE MATCH_SOURCE_FLAG='0' 


union all

--Unmatched fields for RS_TIRS_WRITEOFF
SELECT CONTRACT_NBR,'RS_TIRS_WRITEOFF' as [table] ,CONVERT(VARCHAR(10), applied_period, 111) as reg_date, Unmatched_Fields FROM EDW_PREPROD.dbo.RS_TIRS_WRITEOFF WHERE MATCH_SOURCE_FLAG='0' 
AND applied_period IN (@vdt_partition_date, DATEADD(MONTH, -1, @vdt_partition_date))

union all

--Unmatched fields for RS_TIRS_CURRENCY_REVAL
SELECT CONTRACT_NBR,'RS_TIRS_CURRENCY_REVAL' as [table] ,CONVERT(VARCHAR(10), applied_period, 111) as reg_date, Unmatched_Fields FROM EDW_PREPROD.dbo.RS_TIRS_CURRENCY_REVAL WHERE MATCH_SOURCE_FLAG='0' 
AND applied_period IN (@vdt_partition_date, DATEADD(MONTH, -1, @vdt_partition_date))

union all
--Unmatched fields for RS_TIRS_PAYMENTS
SELECT CONTRACT_NBR,'RS_TIRS_PAYMENTS' as [table] ,CONVERT(VARCHAR(10), reg_date, 111) as reg_date, Unmatched_Fields FROM EDW_PREPROD.dbo.RS_TIRS_PAYMENTS WHERE  MATCH_SOURCE_FLAG='0' 
AND reg_date IN (@vdt_partition_date, DATEADD(MONTH, -1, @vdt_partition_date))


union all
--Unmatched fields for RS_TIRS_PAYMENTS
SELECT CONTRACT_NBR,'TIRS_Contract_Earning_Rates' as [table] ,CONVERT(VARCHAR(10), reg_date, 111) as reg_date, Unmatched_Fields FROM EDW_PREPROD.dbo.TIRS_Contract_Earning_Rates WHERE  MATCH_SOURCE_FLAG='0' 
AND reg_date IN (@vdt_partition_date, DATEADD(MONTH, -1, @vdt_partition_date))

union all

---- T-codes that have changed today
--SELECT Contract_NBR, 'T_Code_History', CONVERT(VARCHAR(10), [START_DATE], 111) as reg_date, T2_CODE as Unmatched_Fields  FROM EDW_PREPROD.dbo.T_Code_History
--where  DATEADD(dd, DATEDIFF(d, 0, [START_DATE]), 0)  =  DATEADD(dd, DATEDIFF(d, 0, Getdate()), 0)
--or DATEADD(dd, DATEDIFF(d, 0, [END_DATE]), 0)  =   DATEADD(dd, DATEDIFF(d, 0, Getdate()), 0)
--UNION ALL

-- Actuarial LOB's that do not have mappings
SELECT  distinct Contract_NBR, 'MAP_CONTRACT_EDW' , CONVERT(VARCHAR(10), getdate(), 111) as reg_date , 'Missing ActuarialLob for: ' + RPT_OFF_NAME +' '+ DIV_NAME +' '+ 	[DEPT_NAME] +' '+	SUB_DEPT_NAME
  FROM edw_preprod.dbo.MAP_CONTRACT_EDW M
where 
 (not exists (SELECT  1 from (
		Select distinct actuariallob from  edw_Staging.[dbo].[TIRS_ActuarialLobMapping] 
		 union ALL 
		Select distinct actuariallob from  edw_Staging.[dbo].[TIRS_ActuarialLobMapping_Exceptions]
		union all
		SELECT DISTINCT actuariallob FROM  [EDW_Staging].[dbo].[OpenBox_ActuarialLobMapping] 
 
 ) S where S.actuariallob= M.actuariallob) or M.actuariallob is null)
and exists (SELECT 1 FROM EDW_PREPROD.dbo.RS_TIRS_UNDERWRITING U where U.CONTRACT_NBR=M.contract_NBR  and (SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD <> 0 or SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD <> 0 OR isnull(SUMMABLE_UEPR_USD,0) <> 0 )  )
AND RPT_OFF_NAME <>'FIRV'
UNION ALL 
-- Contracts without actuariallobs
SELECT  distinct U.Contract_NBR, 'RS_TIRS_UNDERWRITING' , CONVERT(VARCHAR(10), U.reg_date, 111) as reg_date , 'Missing ActuarialLob for: ' + U.CONTRACT_NBR
FROM EDW_PREPROD..RS_TIRS_UNDERWRITING U 
LEFT JOIN EDW_PREPROD..MAP_CONTRACT_EDW M ON M.CONTRACT_NBR=U.CONTRACT_NBR
AND M.CNTRCT_SEC='$NOOID'
WHERE M.ActuarialLob IS NULL
AND (U.SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD <> 0 OR U.SUMMABLE_UEPR_USD <> 0)
AND RPT_OFF_NAME <>'FIRV'

-- New Financial lob or Missing loss pick
UNION ALL

SELECT U.CONTRACT_NBR,'RS_TIRS_UNDERWRITING' as [table] ,CONVERT(VARCHAR(10), ISNULL(U.topside_reg_date, U.reg_date) , 111) as reg_date, isnull(U.l01 +' '+ U.l03+ ' '+ L06 +' :New or Missing Loss Pick','NULL Financial LOB')  
FROM edw_Preprod.dbo.RS_TIRS_UNDERWRITING  U
--left join edw_Preprod.dbo.map_contract_EDW M on U.CONTRACT_NBR=M.CONTRACT_NBR and M.cntrct_SEC='$NOOID'
WHERE (U.reg_date > DATEADD(DAY,-63, GETDATE()) OR  YEAR(U.reg_date) =YEAR(GETDATE() )) 
and
(isnull(SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD,0) <> 0 OR isnull(SUMMABLE_UEPR_USD,0) <> 0) 
and
(
	(
		U.MBU<>'LYC' -- non lloyds
		AND	NOT	exists ( 
		SELECT 1 from ibnr.[dbo].[LossPick] L 
		WHERE U.source ='TIRS' AND L.LossPickSource='TIRS'
		AND ISNULL(U.topside_reg_date, U.reg_date) BETWEEN L.LossPickStartDate AND L.LossPickEndDate 
			AND	(
						(
								isnull(U.InsurerCode,'')=L.InsurerCode	collate database_default			
							AND isnull(U.T7_CODE,'')=L.LossPickT7Code	collate database_default			
							AND isnull(U.FINANCIAL_LOB,'')=L.LossPickT2Code collate DATABASE_DEFAULT
						)
						OR
						(
								U.L01=L.L01 collate DATABASE_DEFAULT
							AND	U.l03=L.L03 collate DATABASE_DEFAULT
							AND U.l06=L.L06 collate DATABASE_DEFAULT
						)
				)

		)
	)
	OR 
	(U.MBU='LYC' --  lloyds
	 and	NOT	exists ( 
		SELECT 1 from ibnr.[dbo].[LossPick] L 
		where L.LossPickSource='LLOYDS' and  ISNULL(U.topside_reg_date, U.reg_date) between LossPickStartDate AND LossPickEndDate
		AND (
				(
						U.UNDERWRITING_YEAR=L.YearOfAccount
					AND isnull(U.FINANCIAL_LOB,'')=L.LossPickT2Code collate database_default
					AND ISNULL(u.T9_CODE,'')=L.PropCasFlag collate database_default
					AND ISNULL(U.InsurerCode,'')=L.InsurerCode collate database_default
					and ISNULL(U.T7_CODE,'')=L.Losspickt7code collate database_default
				)
				OR
				(
						U.UNDERWRITING_YEAR=L.YearOfAccount
					AND U.L01=L.L01 collate database_default
					AND	U.l03=L.L03 COLLATE database_default
					AND U.l06=L.L06 collate database_default
				)
			)
		)
	)
)


-- ASLOB missing ALAE Percent
---
UNION ALL

	SELECT DISTINCT U.CONTRACT_NBR,'RS_TIRS_UNDERWRITING' as [table] 
	,CONVERT(VARCHAR(10), U.reg_date, 111) as reg_date
	, U.l10  +' : AUR Contract - ASLOB missing ALAE Percent'
	from  edw_preprod.dbo.RS_TIRS_UNDERWRITING U	
	--left join edw_Preprod.dbo.map_contract_EDW M on U.CONTRACT_NBR=M.CONTRACT_NBR and M.cntrct_SEC='$NOOID'
	left join ibnr.[dbo].[LossPickTirsASLOB] L on U.l10=L.ASLOB collate database_default
	where L.ASLOB is null
	and	(isnull(U.SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD,0) <> 0 OR isnull(U.SUMMABLE_UEPR_USD,0) <> 0) 
	and U.InsurerCode='AUR'


-- Row  Count Differences
UNION ALL
	SELECT '','acct_byline'[table], CONVERT(VARCHAR(10), getdate(), 111) as reg_date,'Row Count Difference between Openquery and EDW:' +  CAST( B.totalrows - A.totalrows AS VARCHAR(100))
	 FROM (SELECT  COUNT(1) AS totalrows FROM SRC_TIRS_DB..acct_byline) A CROSS join 
	(SELECT totalrows FROM  OPENQUERY(tirs, 'select count(*) as totalrows From acct_byline ') ) B

UNION ALL

--T-codes that have changed last 3 months 
		SELECT a.Contract_NBR,'T_Code_History', a.END_DATE,lob_name+':'+CHAR(13)+CHAR(10)  +
		IIF(a.T2_CODE=a.nextT2_CODE,'', 'T2: ' +a.T2_CODE +'->'+a.nextT2_CODE +CHAR(13)+CHAR(10) ) +
		IIF(a.T9_CODE=a.nextT9_CODE,'', 'T9: ' +a.T9_CODE +'->'+a.nextT9_CODE +CHAR(13)+CHAR(10) ) +
		IIF(a.ASLOB=a.nextASLOB,'', 'ASLOB: ' +a.ASLOB +'->'+a.nextASLOB +CHAR(13)+CHAR(10) ) +
		IIF(a.L01=a.nextL01,'', 'L01: ' +a.L01 +'->'+a.nextL01 +CHAR(13)+CHAR(10) ) +
		IIF(a.L02=a.nextL02,'', 'L02: ' +a.L02 +'->'+a.nextL02 +CHAR(13)+CHAR(10) ) +
		IIF(a.l03=a.nextl03,'', 'l03: ' +a.l03 +'->'+a.nextl03 +CHAR(13)+CHAR(10) ) +
		IIF(a.L06=a.nextL06,'', 'L06: ' +a.L06 +'->'+a.nextL06 +CHAR(13)+CHAR(10) ) +
		IIF(a.L10=a.nextL10,'', 'L10: ' +a.L10 +'->'+a.nextL10 +CHAR(13)+CHAR(10) ) +
		IIF(a.GD1=a.nextGD1,'', 'GD1: ' +a.GD1 +'->'+a.nextGD1 +CHAR(13)+CHAR(10) ) +
		IIF(a.mbu=a.nextmbu,'', 'mbu: ' +a.mbu +'->'+a.nextmbu +CHAR(13)+CHAR(10) ) +
		IIF(a.ICP_CEDED_FLG=a.nextICP_CEDED_FLG,'', 'ICP_CEDED_FLG: ' +a.ICP_CEDED_FLG +'->'+a.nextICP_CEDED_FLG +CHAR(13)+CHAR(10) )
		 FROM (
		SELECT *,
		LEAD (T2_CODE) OVER (PARTITION BY Contract_NBR,lob_name ORDER BY START_DATE) AS nextT2_CODE,
		LEAD (T9_CODE) OVER (PARTITION BY Contract_NBR,lob_name ORDER BY START_DATE) AS nextT9_CODE,
		LEAD (ASLOB) OVER (PARTITION BY Contract_NBR, lob_name ORDER BY START_DATE) AS nextASLOB,
		LEAD (L01) OVER (PARTITION BY Contract_NBR, lob_name ORDER BY START_DATE) AS nextL01,
		LEAD (L02) OVER (PARTITION BY Contract_NBR, lob_name ORDER BY START_DATE) AS nextL02,
		LEAD (l03) OVER (PARTITION BY Contract_NBR, lob_name ORDER BY START_DATE) AS nextl03,
		LEAD (L06) OVER (PARTITION BY Contract_NBR, lob_name ORDER BY START_DATE) AS nextL06,
		LEAD (L10) OVER (PARTITION BY Contract_NBR, lob_name ORDER BY START_DATE) AS nextL10,
		LEAD (GD1) OVER (PARTITION BY Contract_NBR, lob_name ORDER BY START_DATE) AS nextGD1,
		LEAD (mbu) OVER (PARTITION BY Contract_NBR, lob_name ORDER BY START_DATE) AS nextmbu,
		LEAD (ICP_CEDED_FLG) OVER (PARTITION BY Contract_NBR, lob_name ORDER BY START_DATE) AS nextICP_CEDED_FLG
		 FROM EDW_PREPROD..T_Code_History 
		) a where (nextT2_CODE <>T2_CODE
		 OR T9_CODE <> nextT9_CODE
		 OR a.ASLOB <> a.nextASLOB
		 OR a.L01 <> a.nextL01
		 OR a.L02 <> a.nextL02
		 OR a.L03 <> a.nextL03
		 OR a.L06 <> a.nextL06
		 OR a.L10 <> a.nextL10
		 OR a.MBU <> a.nextMBU
		 OR a.GD1 <> a.nextGD1
		 OR A.ICP_CEDED_FLG <> A.nextICP_CEDED_FLG
		 )
		 AND a.END_DATE > dateadd(day,-45,GETDATE())
--Accident Years that have changed last 45 days 


UNION all
		SELECT 'CLM_CD:'+ a.TIRS_CLM_CD,'TIRS_CATCODE_HISTORY: '+a.Claim_Type+a.nextcatcode, a.END_DATE,
		IIF(a.AccidentYear<>a.nextaccidentyear , 'AccidentYear: ' +a.AccidentYear +'->'+a.nextaccidentyear +CHAR(13)+CHAR(10),'' ) +
		IIF(a.L04<>a.nextL04 , 'L04: ' +a.L04 +'->'+a.nextL04 +CHAR(13)+CHAR(10),'' ) +
		IIF(a.nextcatcode<>a.nextcatcode, 'CatCode: ' +a.catcode +'->'+a.nextcatcode +CHAR(13)+CHAR(10), IIF(LEN(a.CatCode+a.nextcatcode)=0,'- No Cat Code',A.nextcatcode )) 

		FROM (
		SELECT *,
		LEAD (AccidentYear) OVER (PARTITION BY TIRS_CLM_CD ORDER BY START_DATE) AS nextaccidentyear,
		LEAD (CatCode) OVER (PARTITION BY TIRS_CLM_CD ORDER BY START_DATE) AS nextcatcode,
		LEAD (L04) OVER (PARTITION BY TIRS_CLM_CD ORDER BY START_DATE) AS nextL04
		 FROM EDW_PREPROD..TIRS_CATCODE_HISTORY 
		) a where ((nextaccidentyear <> AccidentYear  ) 
		 OR catcode <> nextcatcode
		 OR L04 <> a.nextL04
		 ) AND a.END_DATE > dateadd(MONTH,-3,GETDATE())


-- look for openbox claims without date of loss
UNION ALL
	SELECT DISTINCT  R.policyNumber,'TBL_CLAIM_LLYDS', R.ClaimMovementDate , 'No Date of Loss' FROM  EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS R
		WHERE  businesstype='Assumed'
		AND PolicySource='Openbox'
		AND R.DateOfLoss IS NULL
-- look for missing sol2key
UNION ALL
		SELECT CONTRACT_NBR,'RS_TIRS_UNDERWRITING', reg_date, 'Missing Sol2Key' FROM EDW_PREPROD..RS_TIRS_UNDERWRITING U
WHERE solvency_II_regulatory_key IS NULL 
AND (U.SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD <> 0 OR U.SUMMABLE_UEPR_USD <> 0)
 UNION ALL

 SELECT contract_NBR,[TABLE],reg_date,[desc]  FROM (
SELECT  contract_NBR,'RS_TIRS_UNDERWRITING' AS [TABLE] ,U.reg_date,'ASLOB :'+u.l10 +' MISSING LAE %'  AS [desc]
,SUM(  ISNULL(U.SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD , 0) - ISNULL(U.SUMMABLE_UEPR_USD,0) - ISNULL(U.SUMMABLE_NO_CLM_RBT_USD,0) - ISNULL(U.SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD,0)) OVER(PARTITION BY mbu, U.CONTRACT_NBR, U.L10 ) AS earnings_USD
 FROM EDW_PREPROD..RS_TIRS_UNDERWRITING U LEFT JOIN IBNR..LossPickTirsASLOB  A ON U.l10=A.ASLOB COLLATE DATABASE_DEFAULT
WHERE mbu='USC'
and A.alaePERCENT IS NULL
)a WHERE ABS(a.earnings_USD)  > .01

 UNION ALL

  SELECT contract_NBR,[TABLE],reg_date,[desc]  FROM (
SELECT  contract_NBR,'RS_TIRS_CLAIMS' AS [TABLE] ,U.reg_date,'ASLOB :'+u.l10 +' MISSING LAE %'  AS [desc]
,SUM(  ISNULL(U.SUMMABLE_LOSS_PAID_USD , 0) ) OVER(PARTITION BY  mbu, U.CONTRACT_NBR, U.L10 ) AS paid_USD
,SUM(  ISNULL(U.SUMMABLE_LAE_USD , 0) ) OVER(PARTITION BY  mbu, U.CONTRACT_NBR, U.L10 ) AS LAE_USD
,SUM(  ISNULL(U.SUMMABLE_OS_LOSS_USD , 0) ) OVER(PARTITION BY  mbu, U.CONTRACT_NBR, U.L10 ) AS OS_LOSS_USD
,SUM(  ISNULL(U.SUMMABLE_OS_LOSS_EXP_USD , 0) ) OVER(PARTITION BY  mbu, U.CONTRACT_NBR, U.L10  ) AS OS_LOSS_EXP_USD
,SUM(  ISNULL(U.SUMMABLE_CASH_LOSS_ADV_AMT_USD , 0) ) OVER(PARTITION BY  mbu, U.CONTRACT_NBR, U.L10  ) AS CASH_LOSS_ADV_USD
,SUM(  ISNULL(U.SUMMABLE_CASH_LOSS_REFUND_USD , 0) ) OVER(PARTITION BY  mbu, U.CONTRACT_NBR, U.L10  ) AS CASH_LOSS_REF_USD
 FROM EDW_PREPROD..RS_TIRS_CLAIMS_OLD U LEFT JOIN IBNR..LossPickTirsASLOB  A ON U.l10=A.ASLOB COLLATE DATABASE_DEFAULT
WHERE mbu='USC'
and A.alaePERCENT IS NULL
)a WHERE ABS(a.paid_USD)  > .01
OR  ABS(a.LAE_USD)  > .01
OR  ABS(a.OS_LOSS_USD)  > .01
OR  ABS(a.OS_LOSS_EXP_USD)  > .01
OR  ABS(a.CASH_LOSS_ADV_USD)  > .01
OR  ABS(a.CASH_LOSS_REF_USD)  > .01


UNION ALL
		SELECT CONTRACT_NBR,'RS_TIRS_CLAIMS', reg_date, 'Missing Sol2Key' FROM EDW_PREPROD..RS_TIRS_CLAIMS_OLD
WHERE solvency_II_regulatory_key IS NULL 

-- look for written premium differences between rs_ri_Acct and tbl_EP_GP_LLOYDS
UNION ALL
	
		SELECT COALESCE(a.PolicyNumber,b.CONTRACT_REFERENCE)
		,'tbl_ep_gp_llyds'
		, COALESCE(a.AccountingDate,b.reg_date) reg_date
		,'EP_GP_LLLYDS:' + ISNULL(CONVERT(VARCHAR(30),GrossWrittenPremiumUSD,1),'missing') +' <> ' + 'RS_RI_ACCT: '+ISNULL(CONVERT(VARCHAR(30),b.WRTN_PREM_USD,1),'missing')
		
		 FROM (
		SELECT E.policyNumber, E.AccountingDate --,E.OriginalCurrencyCode, yoa,businesstype,
		,SUM(E.GrossWrittenPremiumUSD) 	GrossWrittenPremiumUSD	
		  FROM edw_preprod.lloyds.tbl_ep_gp_llyds E 
		   WHERE businesstype='Assumed'
			AND PolicySource='Openbox'
			--AND E.PolicyNumber='P00528C11A'
			--AND E.AccountingDate='2015-07-01'
			AND GrossWrittenPremiumUSD <> 0
			GROUP BY E.policyNumber, E.AccountingDate
			) a
			FULL OUTER JOIN 
			(
			SELECT  CONTRACT_REFERENCE,  MAP_REGT_DT.K2PERIOD_OF_TIME as [reg_date], SUM(R.WRTN_PREM_USD) AS WRTN_PREM_USD
			FROM EDW_PREPROD.WHSUSR.RS_RI_ACCT R
			LEFT JOIN EDW_PREPROD.dbo.MAP_CONTRACT_EDW M  ON  R.CONTRACT_OID = M.BE_ID 
			LEFT JOIN EDW_PREPROD.dbo.MAP_TIME MAP_REGT_DT ON MAP_REGT_DT.BE_ID = R.TIRS_ACCT_RGTN_DAY__OID AND MAP_REGT_DT.END_DATE='9999-12-31'
			LEFT JOIN EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR MCA ON MCA.BE_ID= R.TIRS_ORIG_TIRS_ORIG_CURR_ AND MCA.END_DATE='9999-12-31'
			WHERE M.source_key = 1 AND M.CONTRACT_REFERENCE IS NOT NULL
			--and M.CONTRACT_REFERENCE='P00528C11A'
			--AND MAP_REGT_DT.K2PERIOD_OF_TIME='2015-07-01'
			GROUP BY CONTRACT_REFERENCE, MAP_REGT_DT.K2PERIOD_OF_TIME
			HAVING SUM(R.WRTN_PREM_USD) <> 0
			) b
				on B.CONTRACT_REFERENCE=A.PolicyNumber
				AND B.reg_date=A.AccountingDate
				WHERE  ABS(ISNULL(B.WRTN_PREM_USD,0) - ISNULL(A.GrossWrittenPremiumUSD,0)) > 1
				--AND b.CONTRACT_REFERENCE IS NOT null
				AND COALESCE(a.PolicyNumber,b.CONTRACT_REFERENCE)<> 'P01952B12A'
				--ORDER BY COALESCE(b.reg_date,a.AccountingDate)

UNION ALL 
SELECT CONTRACT_NBR,'LOOKUP_GENIUS_CURRENCYRATES',reg_Date,'Missing rates for RPT_CURR:' + TIRS_ORIG_CURR_NAME  FROM (
SELECT CONTRACT_NBR, reg_date,TIRS_ORIG_CURR_NAME FROM EDW_PREPROD..RS_TIRS_UNDERWRITING WHERE NULLIF(RPTCURR1_CD,'') IS NOT null AND NULLIF(RPTCURR1,0) IS NULL UNION
SELECT CONTRACT_NBR, reg_date,TIRS_ORIG_CURR_NAME FROM EDW_PREPROD..RS_TIRS_UNDERWRITING WHERE NULLIF(RPTCURR2_CD,'') IS NOT null AND NULLIF(RPTCURR2,0) IS NULL UNION
SELECT CONTRACT_NBR, reg_date,TIRS_ORIG_CURR_NAME FROM EDW_PREPROD..RS_TIRS_CLAIMS_OLD WHERE NULLIF(RPTCURR1_CD,'') IS NOT null AND NULLIF(RPTCURR1,0) IS NULL UNION
SELECT CONTRACT_NBR, reg_date,TIRS_ORIG_CURR_NAME FROM EDW_PREPROD..RS_TIRS_CLAIMS_OLD WHERE NULLIF(RPTCURR2_CD,'') IS NOT null AND NULLIF(RPTCURR2,0) IS NULL 
)a


--Actuarial lob has CAT losses with no cat ultimate
--
--UNION ALL

--SELECT DISTINCT C.CONTRACT_NBR,'RS_TIRS_UNDERWRITING' as [table] ,CONVERT(VARCHAR(10), reg_date, 111) as reg_date, M.ActuarialLob  +' :Actuarial lob has CAT losses with no cat ultimate'
--FROM edw_Preprod.dbo.[RS_TIRS_CLAIMS_INFORMATIONAL]  C
--left join edw_Preprod.dbo.map_contract_EDW M on C.CONTRACT_NBR=M.CONTRACT_NBR and M.cntrct_SEC='$NOOID'
-- LEFT OUTER JOIN IBNR.dbo.CatCode_Mapping CatCode ON C.cat_key =CatCode.EDWCatCode collate database_default
--where
--isnull(SUMMABLE_LOSS_PAID_USD,0) +  isnull(SUMMABLE_LAE_USD,0) + isnull(SUMMABLE_OS_LOSS_USD,0)+ isnull(SUMMABLE_OS_LOSS_EXP_USD,0) <> 0
--	 and ISNULL(CatCode.SunCatCode,'-9999') <>'-9999'
--			and M.ActuarialLob  in (	
--			 SELECT DISTINCT actuarialLOB FROM EDW_PREPROD.dbo.MAP_CONTRACT_EDW 
--			where  actuarialLOB  like '%Property%'
--			OR actuarialLOB  like	'%Marine & Aviation%'
--			OR actuarialLOB  like	'%Specialty%'
--			OR actuarialLOB  like	'%A&H%'
--			OR actuarialLOB  like  'IPC Re'
--		 )

--and
--	(
--		(	M.LloydsFlag=0
--				and  not exists (
--				SELECT 1 FROM ibnr.[dbo].[stg_ADJ_RI_Cat] SC
--				where SC.ReserveGroup  collate Latin1_General_CI_AI=M.ActuarialLob
--				and SC.insurer	collate Latin1_General_CI_AI = M.insurercode
--				and SC.branch collate Latin1_General_CI_AI = M.SunBranchCode		
--				and SC.YearofAccount  collate Latin1_General_CI_AI=C.UNDERWRITING_YEAR
--				and SC.AccidentYear  collate Latin1_General_CI_AI=C.accidentyear
--				and SC.catcode= CatCode.SunCatCode
--				and ADJPeriod=(select MAX( adjperiod) FROM ibnr.[dbo].[stg_ADJ_RI_Cat] )
--			)
--		)
--		OR
--		(	M.LloydsFlag=1
--				and  not exists (
--				SELECT 1 FROM ibnr.[dbo].[stg_ADJ_RI_Cat_Lloyds] SC
--				where SC.ReserveGroup  collate Latin1_General_CI_AI=M.ActuarialLob
--				and SC.insurer	collate Latin1_General_CI_AI = M.insurercode
--				and SC.branch collate Latin1_General_CI_AI = M.SunBranchCode		
--				and SC.YearofAccount  collate Latin1_General_CI_AI=C.UNDERWRITING_YEAR
--				and SC.AccidentYear  collate Latin1_General_CI_AI=C.accidentyear
--				and SC.catcode= CatCode.SunCatCode
--				and ADJPeriod=(select MAX( adjperiod) FROM ibnr.[dbo].[stg_ADJ_RI_Cat_Lloyds] )
--				)	
--		)
--	)

-- CAT data with no changes
--UNION ALL 
		--SELECT 
		-- DISTINCT C.CONTRACT_NBR,'RS_TIRS_CLAIMS' as [table] ,CONVERT(VARCHAR(10), reg_date, 111) as reg_date, M.ActuarialLob  +' :Actuarial lob has CAT data with no cat changes'	
		--FROM EDW_PREPROD.dbo.RS_TIRS_CLAIMS  C
		--   LEFT OUTER JOIN IBNR.dbo.CatCode_Mapping CatCode ON C.cat_key =CatCode.EDWCatCode collate database_default
		--   left outer join edw_preprod.dbo.map_contract_EDW M on C.contract_Nbr=M.contract_Nbr  and M.cntrct_sec='$NOOID'
		--   left outer join (Select distinct [ReserveGroup]  from ibnr.[dbo].[stg_ADJ_RI_Cat]  WHERE  ADJPeriod=(select MAX( adjperiod) FROM ibnr.[dbo].[stg_ADJ_RI_Cat] ) ) R on M.actuariallob=R.reservegroup collate database_default
		--   left outer join (Select distinct [ReserveGroup]  from ibnr.[dbo].[stg_ADJ_RI_Cat_LLOYDS]  WHERE  ADJPeriod=(select MAX( adjperiod) FROM ibnr.[dbo].[stg_ADJ_RI_Cat_LLOYDS] )  ) RL on M.actuariallob = RL.reservegroup collate database_default
		--   WHERE 1=1  
		-- and CatCode.SunCatCode is not null
		-- and  COalesce(R.reservegroup,RL.reservegroup) is null
		--	and M.ActuarialLob  in (	
		--	 SELECT DISTINCT actuarialLOB FROM EDW_PREPROD.dbo.MAP_CONTRACT_EDW 
		--	where  actuarialLOB  like '%Property%'
		--	OR actuarialLOB  like	'%Marine & Aviation%'
		--	OR actuarialLOB  like	'%Specialty%'
		--	OR actuarialLOB  like	'%A&H%'
		--	OR actuarialLOB  like  'IPC Re'
		-- )
--UNION ALL


--SELECT DISTINCT C.CONTRACT_NBR,'RS_TIRS_UNDERWRITING' as [table] ,CONVERT(VARCHAR(10), reg_date, 111) as reg_date, M.ActuarialLob  +' :Actuarial lob with no STG ultimates'
--FROM edw_Preprod.dbo.[RS_TIRS_UNDERWRITING]  C
--left join edw_Preprod.dbo.map_contract_EDW M on C.CONTRACT_NBR=M.CONTRACT_NBR and M.cntrct_SEC='$NOOID'
--where SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD <> 0 and 		
--	(
--		(	M.LloydsFlag=0
--				and  not exists (
--				SELECT * FROM ibnr.[dbo].[stg_ADJ_RI_Non_Cat] SC
--				where SC.ReserveGroup  collate Latin1_General_CI_AI=M.ActuarialLob	
--				and SC.YearofAccount  collate Latin1_General_CI_AI=C.UNDERWRITING_YEAR
--				and SC.adjperiod=(select MAX( adjperiod) FROM ibnr.[dbo].[stg_ADJ_RI_Non_Cat] )
--			)
--		)
--		OR
--		(	M.LloydsFlag=1
--				and  not exists (
--				SELECT * FROM ibnr.[dbo].[stg_ADJ_RI_Non_Cat_Lloyds] SC
--				where SC.ReserveGroup  collate Latin1_General_CI_AI=M.ActuarialLob
--				and SC.YearofAccount  collate Latin1_General_CI_AI=C.UNDERWRITING_YEAR
--				and SC.adjperiod=(select MAX( adjperiod) FROM ibnr.[dbo].[stg_ADJ_RI_Non_Cat_Lloyds] )
--				)	
--		)
--	)


) a
order by Reg_date desc 


