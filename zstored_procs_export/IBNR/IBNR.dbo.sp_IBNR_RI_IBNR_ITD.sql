-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_RI_IBNR_ITD


--exec sp_IBNR_RI_IBNR_ITD '2017/12/01'

CREATE PROC [dbo].sp_IBNR_RI_IBNR_ITD
	@Reg_Date datetime -- Expects format of 'YYYY0MM' as input
AS 
BEGIN



	--DECLARE @Reg_Date datetime= cast( '2017/11/01' as datetime)
	DECLARE @Prior_Quarter_Period datetime =  dateadd(month,-1, DATEADD(quarter,  DATEDIFF(quarter,  '1900-01-01',dateadd(month,1,@Reg_Date) ),  '1900-01-01'))  



	DECLARE @Reg_Date_SUNFORMAT char(7)= FORMAT(@Reg_Date, 'yyyy0MM', 'en-US' )
	DECLARE @Prior_Quarter_Period_SUNFORMAT  char(7) = FORMAT(@Prior_Quarter_Period, 'yyyy0MM', 'en-US' )

;with IBNR as (
select 
ContractNumber,
ActuarialLob
,YearOfAccount
,accidentyear
,l04
,OrigCurCode COLLATE DATABASE_DEFAULT  OrigCurCode
, [type]
, SUM(WrittenPremUSD) AS WrittenPremUSD 
, SUM(EarnPremUSD) AS EarnPremUSD 
, SUM(PaidUSD) AS PaidUSD 
, SUM(ReserveUSD) AS ReserveUSD
, SUM(GrossIBNRChange) AS IBNR 
--, SUM(Ultimate) AS Ultimate

, SUM(PaidOrig) AS PaidOrig 
, SUM(ReserveOrig) AS ReserveOrig
, SUM(GrossIBNRChangeOrig) AS IBNROrig 
--, SUM(UltimateOrig) AS UltimateOrig

--INTO #IBNR
 FROM (
  SELECT ContractNumber COLLATE DATABASE_DEFAULT ContractNumber, a.ActuarialLOB, a.YearOfAccount,a.AccidentYear,l04 COLLATE DATABASE_DEFAULT AS l04 ,OrigCurCode
  ,0  /* SUM( ISNULL(a.WrittenPremUSD,0) - ISNULL([NoClaimRebatePremCreditUSD],0) ) */ AS WrittenPremUSD
  ,0  /* SUM(a.EarnPremUSD)*/  EarnPremUSD
  ,0  /* , SUM(a.PaidLossUSD+a.PaidLAEUSD)*/ PaidUSD
  ,0  /*, SUM(a.ReserveUSD+a.ReserveExpUSD)*/ReserveUSD
  , SUM(ISNULL(a.GrossIBNRChange,0))GrossIBNRChange
  --, SUM(a.[Accrued_GrossIBNR]) AS Ultimate

  ,0  /*, SUM(a.PaidLossOrig+a.PaidLAEOrig)*/ PaidOrig
  ,0  /*, SUM(a.ReserveOrig+a.ReserveExpOrig)*/ ReserveOrig
  , SUM(ISNULL(a.GrossIBNRChangeOrig,0))GrossIBNRChangeOrig
  --, SUM(a.Accrued_GrossIBNROrig) AS UltimateOrig
  ,[type]
   FROM (
  SELECT 
     [ActuarialLOB]
     ,[YearOfAccount]
     ,[AccidentYear] 
     ,[GrossIBNRChange]
     ,[GrossIBNRChangeOrig]
     ,[ContractNumber]
     ,OrigCurCode
     ,L04
	 ,'monthcurr' [type]
  FROM IBNR..IBNR_WorkTable_Monthly_Final_RI
  WHERE SunPeriod=@Reg_Date_SUNFORMAT

   union all 
  SELECT
     [ActuarialLOB]
     ,[YearOfAccount]
     ,[AccidentYear] 
     ,-[GrossIBNRChange]
     ,-[GrossIBNRChangeOrig]
     ,[ContractNumber]
     ,OrigCurCode
     ,L04
	 ,'monthquart' [type]
  FROM IBNR..IBNR_WorkTable_Monthly_Final_RI
  WHERE SunPeriod=@Prior_Quarter_Period_SUNFORMAT

  )a
  GROUP BY a.ContractNumber, a.ActuarialLOB, a.YearOfAccount,a.AccidentYear,a.L04,OrigCurCode,[type]

      UNION ALL 
    SELECT  ContractNumber COLLATE DATABASE_DEFAULT ContractNumber, ActuarialLob,YearOfAccount,AccidentYear, L04 COLLATE DATABASE_DEFAULT AS l04
 ,OrigCurCode
 , 0 AS WrittenPremUSD
 , 0 AS EarnPremUSD
 , 0 PaidUSD
 , 0 ReserveUSD
 , SUM(ISNULL(GrossIBNR,0))  GrossIBNRChange,
  0 PaidOrig
  , 0 ReserveOrig
  ,SUM(ISNULL(GrossIBNROrig,0)) GrossIBNRChangeOrig
  ,	 'lastquart' [type]
 FROM IBNR..IBNR_History_RI_Detail
   WHERE SUNPeriod=@Prior_Quarter_Period_SUNFORMAT
   GROUP BY ContractNumber,  ActuarialLob,YearOfAccount,AccidentYear, L04, OrigCurCode


  UNION ALL
  SELECT M.CONTRACT_NBR COLLATE DATABASE_DEFAULT CONTRACT_NBR, M.ActuarialLob COLLATE DATABASE_DEFAULT ActuarialLob, U.UNDERWRITING_YEAR COLLATE DATABASE_DEFAULT yearofaccount
  ,YEAR(U.reg_date) AS accidentyear, CAST(YEAR(U.reg_date) AS CHAR(4))    AS L04
  ,R.K1CURRENCY_CODE COLLATE DATABASE_DEFAULT AS OrigCurCode
  ,SUM( ISNULL(U.SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD,0) - ISNULL(u.SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD,0) -ISNULL(U.SUMMABLE_NO_CLM_RBT_USD,0) ) AS WrittenPremUSD
  ,SUM( ISNULL(U.SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD,0)) -SUM( ISNULL(u.SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD,0)) - SUM( ISNULL(U.SUMMABLE_UEPR_USD,0)) -SUM(ISNULL(U.SUMMABLE_NO_CLM_RBT_USD,0))  AS EarnPremUSD
    ,0 PaidUSD,0 ReserveUSD, 0 GrossIBNRChange--, 0 AS Ultimate
    ,0 PaidOrig,0 ReserveOrig, 0 GrossIBNRChangeOrig--, 0 AS UltimateOrig
	,'under'  [type]
  FROM EDW_PREPROD..RS_TIRS_UNDERWRITING U
        LEFT JOIN (SELECT distinct R.K1CURRENCY_CODE, R.TIRS_CURRENCY_CODE FROM EDW_PREPROD.dbo.EDW_TIRS_ROE R) R
  on U.TIRS_ORIG_CURR_CD COLLATE DATABASE_DEFAULT =R.TIRS_CURRENCY_CODE COLLATE DATABASE_DEFAULT 
  LEFT JOIN EDW_PREPROD..MAP_CONTRACT_EDW M ON U.CONTRACT_NBR=M.CONTRACT_NBR
  AND M.CNTRCT_SEC='$NOOID'
  WHERE 1=1
  AND U.reg_date <=@Reg_Date
  GROUP BY M.CONTRACT_NBR,  M.ActuarialLob, U.UNDERWRITING_YEAR,YEAR(U.reg_date),U.L04  ,R.K1CURRENCY_CODE



      UNION ALL 
    SELECT  C.CONTRACT_NBR COLLATE DATABASE_DEFAULT ContractNumber,
  actuariallob COLLATE DATABASE_DEFAULT actuariallob
  , UNDERWRITING_YEAR COLLATE DATABASE_DEFAULT YearOfAccount
  , AccidentYear COLLATE DATABASE_DEFAULT AccidentYear
  , C.L04 
  , R.K1CURRENCY_CODE
  ,0 wp,0EarnedPremUSD

  ,  SUM(ISNULL(SUMMABLE_LOSS_PAID_USD,0) +isnull(SUMMABLE_LAE_USD,0) + isnull(SUMMABLE_CASH_LOSS_ADV_AMT_USD,0) - isnull(SUMMABLE_CASH_LOSS_REFUND_USD,0)) [Gross Paid Losses]
  ,  SUM(ISNULL(C.SUMMABLE_OS_LOSS_USD,0) +isnull(C.SUMMABLE_OS_LOSS_EXP_USD,0)) [OSLR]
  ,  0 AS GrossIBNR
  --,  0 AS Grossultimate

  ,  SUM(ISNULL(C.Summable_LOSS_PAID,0) +isnull(SUMMABLE_LAE,0) + isnull(SUMMABLE_CASH_LOSS_ADV_AMT,0) - isnull(SUMMABLE_CASH_LOSS_REFUND,0)) [Gross Paid Losses Orig]
  ,  SUM(ISNULL(C.SUMMABLE_OS_LOSS,0) +isnull(C.SUMMABLE_OS_LOSS_EXP,0)) [OSLR ORIG]
  ,  0 AS GrossIBNROrig
  --,  0 AS GrossultimateOrig
  , 'claims'  [type]
  FROM EDW_PREPROD..RS_TIRS_CLAIMS C
       LEFT JOIN (SELECT distinct R.K1CURRENCY_CODE, R.TIRS_CURRENCY_CODE FROM EDW_PREPROD.dbo.EDW_TIRS_ROE R) R
  on C.TIRS_ORIG_CURR_CD COLLATE DATABASE_DEFAULT =R.TIRS_CURRENCY_CODE COLLATE DATABASE_DEFAULT 
  WHERE
   reg_date <=@Reg_Date
  GROUP BY  C.CONTRACT_NBR,  actuariallob
  , UNDERWRITING_YEAR
  , AccidentYear
  , C.L04
  , R.K1CURRENCY_CODE

) a
GROUP BY a.ContractNumber,  ActuarialLob,YearOfAccount, accidentyear, a.L04,OrigCurCode, [type]
--ORDER BY a.ContractNumber, ActuarialLob,YearOfAccount, accidentyear,a.L04
)



SELECT
u.ContractNumber,
 T.LD_PROD_MAP ,
U.ActuarialLob,
 YearOfAccount, 
 accidentyear, 
 l04, 
 OrigCurCode
, SUM(WrittenPremUSD) WrittenPremUSD 
, SUM(EarnPremUSD)  EarnPremUSD
, SUM(PaidUSD)   PaidUSD
, SUM(ReserveUSD)   ReserveUSD
, SUM(IBNR)   IBNR
, SUM(PaidUSD +  ReserveUSD +   IBNR)   AS Ultimate
, SUM(PaidOrig)  PaidOrig
, SUM(ReserveOrig ) ReserveOrig
, SUM(IBNROrig ) IBNROrig
, SUM(PaidOrig +  ReserveOrig + IBNROrig)  AS UltimateOrig 
FROM IBNR U
  LEFT JOIN EDW_PREPROD..MAP_CONTRACT_EDW M ON U.ContractNumber COLLATE DATABASE_DEFAULT=M.CONTRACT_NBR  AND M.CNTRCT_SEC='$NOOID'
  OUTER APPLY (SELECT TOP 1 * FROM   LRD.[map].[RI_LD] T where
T.division_nm=m.DIV_NAME COLLATE DATABASE_DEFAULT
AND T.dept_nm=M.DEPT_NAME  COLLATE DATABASE_DEFAULT
AND T.sub_dept_nm=  IIF(U.ContractNumber  LIKE 'P%',T.sub_dept_nm COLLATE DATABASE_DEFAULT ,  M.SUB_DEPT_NAME COLLATE DATABASE_DEFAULT) 
) T
GROUP BY T.LD_PROD_MAP ,
U.ActuarialLob, YearOfAccount, accidentyear, l04, OrigCurCode,u.ContractNumber
ORDER BY T.LD_PROD_MAP , U.ActuarialLob,U.YearOfAccount, accidentyear,l04,OrigCurCode

--drop TABLE #IBNR
end 

--select [type], sum(IBNR) from #IBNR
--group by [type]

--SELECT SUM(G) FROM (
--SELECT SUM(GrossIBNR) g FROM IBNR..IBNR_History_RI_Detail
--WHERE SunPeriod='2017009'
--UNION all

--SELECT SUM(GrossIBNRChange) FROM IBNR..IBNR_WorkTable_Monthly_Final_RI
--WHERE SunPeriod='2017011'
--UNION ALL 
--SELECT -SUM(GrossIBNRChange) FROM IBNR..IBNR_WorkTable_Monthly_Final_RI
--WHERE SunPeriod='2017009'
--)a

--use EDW_PREPROD
--select  * from EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
--where ISOCode='AMD'

--select rsu.accounting_period_Date  FROM EDW_PREPROD.[WHSUSR].RS_DIRECT_ACCOUNT RSU (NOLOCK) 
--LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR on ORGCUR.BE_ID = RSU.ORIG_ORIG_CURR_OID
--where ORGCUR.ORIG_CURR_CD='AMD'

--select RSU.AuditNumber, RSU.accounting_period_date, ORGCUR.ORIG_CURR_CD,RSU.TOT_ALLOC_AMT_ORIG, RSU.TOT_UNALLOCATED_USD, RSU.WRITE_OFF_AMT_USD,RSU.CLSD_AMT_USD,RSU.TOT_ALLOC_AMT_USD FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT RSU
--LEFT JOIN  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR on ORGCUR.BE_ID = RSU.ORIG_ORIG_CURR_OID
--WHERE RSU.accounting_period_date > = ( SELECT TOP 1  DATEADD(MONTH,-12,current_partition_date) FROM EDW_PREPROD.dbo.partition_manager)
--and ORGCUR.ORIG_CURR_CD='AMD'
