-- Database: LRD
-- Schema: dbo
-- Procedure: spStageReinsuranceClaimTransaction


--EXEC spStageReinsuranceClaimTransaction 2019,'03'

CREATE PROCEDURE dbo.spStageReinsuranceClaimTransaction
	@ReportingYear INT,
	@CloseQuarter CHAR(2)='12'
AS 

BEGIN

DELETE FROM stgEDW.ReinsuranceClaimTransaction WHERE LRD_ReportYear=@ReportingYear


			SELECT P2.accounting_period_date as reg_date, isnull(P1.accounting_period_close_date+1,'') Accounting_Start_Date, P2.accounting_period_close_date as Accounting_End_Date 
		into #accounting_periods FROM Insight.dbo.accounting_periods P2 left join
		Insight.dbo.accounting_periods P1 on P2.accounting_period_key =P1.accounting_period_key+1;

		CREATE clustered INDEX PIndex
		ON #accounting_periods (reg_date)

	--DECLARE @ReportingYear INT =2015
	DECLARE @SunPeriod INT = CAST( CAST(@ReportingYear AS VARCHAR(4)) +'0'+@CloseQuarter+'12'  AS INT)
	DECLARE @SunPeriodDate DATETIME =  CAST(@ReportingYear AS VARCHAR(4)) +'/'+@CloseQuarter+'/01'  



;with TIRS_ACCONTING_PERIOD_T2_Code as
		(
			SELECT H.contract_NBR,H.lob_name, P.Reg_Date, H.RPT_OFF_NAME,H.DIV_NAME, H.DEPT_NAME,H.SUB_DEPT_NAME
			FROM  
			#accounting_periods P 
			inner join edw_preprod.dbo.T_Code_history H  on DATEADD(DAY,1,P.Accounting_End_Date) > H.START_DATE and DATEADD(DAY,1,P.Accounting_End_Date) < H.end_date
			--left join edw_staging..[TIRS_InsurerCodeMapping] TIM on H.RPT_OFF_NAME= TIM.[rpt_ofc_nm]
			--LEFT JOIN EDW_Staging..TIRS_ActuarialLobMapping AM ON AM.rpt_ofc_nm=H.RPT_OFF_NAME AND AM.division_nm=H.DIV_NAME AND AM.dept_nm=H.DEPT_NAME AND AM.sub_dept_nm=H.SUB_DEPT_NAME  AND am.UNDERWRITING_YEAR=RIGHT(RTRIM(h.Contract_NBR),4) COLLATE DATABASE_DEFAULT
			--LEFT JOIN EDW_Staging..TIRS_ActuarialLobMapping_Exceptions AME ON AME.CONTRACT_NBR=H.Contract_NBR
			WHERE P.reg_date < DATEADD(MONTH,1,GETDATE())
		)
INSERT INTO LRD.stgEDW.ReinsuranceClaimTransaction
        ( SunPeriod ,
          LRD_ReportYear ,
          PolicySource ,
          CONTRACT_NBR ,
          YearOfAccount ,
          OrigCurCode ,
          Current_Exchange_Rate ,
          ReportingYear ,
          InsurerCode ,
          FINANCIAL_LOB ,
          SunBranchCode ,
          division_nm ,
          dept_nm ,
          sub_dept_nm ,
          mbu ,
          L01 ,
          L02 ,
          L03 ,
          L04 ,
          L06 ,
		  L07 ,
          L10 ,
          AccidentYear ,
          SUMMABLE_LOSS_PAID_USD ,
          SUMMABLE_LAE_USD ,
          SUMMABLE_LOSS_PAID_Orig ,
          SUMMABLE_LAE_Orig ,
          SUMMABLE_LOSS_PAID_REVAL_USD ,
          SUMMABLE_LAE_REVAL_USD ,
          SUMMABLE_OS_LOSS_USD ,
          SUMMABLE_OS_LOSS_EXP_USD ,
          SUMMABLE_OS_LOSS_Orig ,
          SUMMABLE_OS_LOSS_EXP_Orig ,
          SUMMABLE_OS_LOSS_REVAL_USD ,
          SUMMABLE_OS_LOSS_EXP_REVAL_USD ,
          AddDate ,
          Active
        )

SELECT @SunPeriod,@ReportingYear,m.PLCY_SRC, C.CONTRACT_NBR,C.UNDERWRITING_YEAR, CR.K1CURRENCY_CODE AS OrigCurCode ,GR.ExchangeRate AS Current_Exchange_Rate
,  YEAR(C.reg_date) REG_YEAR,C.InsurerCode, C.FINANCIAL_LOB, M.SunBranchCode,
COALESCE(H.DIV_NAME,M.DIV_NAME) ,
COALESCE(H.DEPT_NAME,M.DEPT_NAME) ,
COALESCE(H.SUB_DEPT_NAME,M.SUB_DEPT_NAME) ,
mbu,l01,l02,  C.L03,C.l04 ,l06,l07,L10
 --,IIF(M.PLCY_SRC='TIRS', T.LD_PROD_MAP,TOB.LD_PROD_MAP) AS LD_PROD_MAP 
 , C.AccidentYear
,SUM( ISNULL(C.SUMMABLE_LOSS_PAID_USD,0) + ISNULL(SUMMABLE_CASH_LOSS_ADV_AMT_USD,0) - ISNULL(SUMMABLE_CASH_LOSS_REFUND_USD,0)  ) SUMMABLE_LOSS_PAID_USD
,SUM(C.SUMMABLE_LAE_USD) SUMMABLE_LAE_USD
,SUM( ISNULL(C.SUMMABLE_LOSS_PAID,0) + ISNULL(SUMMABLE_CASH_LOSS_ADV_AMT,0) - ISNULL(SUMMABLE_CASH_LOSS_REFUND,0) ) SUMMABLE_LOSS_PAID_Orig
,SUM(C.SUMMABLE_LAE) SUMMABLE_LAE_Orig

,SUM( ISNULL(C.SUMMABLE_LOSS_PAID,0) + ISNULL(SUMMABLE_CASH_LOSS_ADV_AMT,0) - ISNULL(SUMMABLE_CASH_LOSS_REFUND,0)  ) * GR.ExchangeRate  AS SUMMABLE_LOSS_PAID_REVAL_USD 
,SUM(C.SUMMABLE_LAE)   * gr.ExchangeRate   AS SUMMABLE_LAE_REVAL_USD 


,SUM(C.SUMMABLE_OS_LOSS_USD) SUMMABLE_OS_LOSS_USD
,SUM(C.SUMMABLE_OS_LOSS_EXP_USD) SUMMABLE_OS_LOSS_EXP_USD


,SUM(C.SUMMABLE_OS_LOSS) SUMMABLE_OS_LOSS_Orig
,SUM(C.SUMMABLE_OS_LOSS_EXP) SUMMABLE_OS_LOSS_EXP_Orig

,SUM(C.SUMMABLE_OS_LOSS)  * gr.ExchangeRate   AS SUMMABLE_OS_LOSS_REVAL_USD 
,SUM(C.SUMMABLE_OS_LOSS_EXP)   * gr.ExchangeRate  AS SUMMABLE_OS_LOSS_EXP_REVAL_USD 
,GETDATE()
,1
   FROM EDW_PREPROD..RS_TIRS_CLAIMS C
LEFT JOIN EDW_PREPROD..MAP_CONTRACT_EDW M ON C.CONTRACT_NBR=M.CONTRACT_NBR AND M.cntrct_SEC='$NOOID'
--LEFT JOIN EDW_PREPROD..EDW_TIRS_ROE R ON R.TIRS_CURRENCY_CODE=C.TIRS_ORIG_CURR_CD
--AND R.K1PERIOD_OF_TIME= '1/1/'+ CAST(YEAR(C.reg_date)+1 AS CHAR)
LEFT JOIN EDW_PREPROD..EDW_TIRS_ROE CR ON CR.TIRS_CURRENCY_CODE=C.TIRS_ORIG_CURR_CD
AND CR.K1PERIOD_OF_TIME=  DATEADD(MONTH,1,@SunPeriodDate)
 LEFT JOIN EDW_PREPROD..LOOKUP_GENIUS_CURRENCYRATES GR ON GR.ISOCode=CR.K1CURRENCY_CODE AND GR.JoinMonth=FORMAT(DATEADD(MONTH,1,@SunPeriodDate), 'yyyy/MM', 'en-US' )
left join TIRS_ACCONTING_PERIOD_T2_Code H 
		on	C.contract_nbr=H.contract_nbr 
		and C.reg_date =H.Reg_date
		and C.lob_name =H.lob_name
--OUTER APPLY (SELECT TOP 1 * FROM   LRD.[map].[RI_LD] T where
-- T.division_nm=H.DIV_NAME COLLATE DATABASE_DEFAULT
--AND T.dept_nm=H.DEPT_NAME COLLATE DATABASE_DEFAULT
--AND T.sub_dept_nm=  H.SUB_DEPT_NAME  COLLATE DATABASE_DEFAULT
--AND M.PLCY_SRC='TIRS'
--) T
--OUTER APPLY (SELECT TOP 1 * FROM   LRD.[map].[RI_LD] TOB where
-- TOB.division_nm=M.DIV_NAME COLLATE DATABASE_DEFAULT
--AND TOB.dept_nm=M.DEPT_NAME COLLATE DATABASE_DEFAULT
--AND M.PLCY_SRC='Openbox'
--) TOB
WHERE c.reg_date <= @SunPeriodDate
AND C.InsurerCode IS NOT null
GROUP BY  YEAR(C.reg_date) , C.L03,   C.L04, C.AccidentYear,CR.K1CURRENCY_CODE 
--,R.EXCHANGE_RATE
, c.CONTRACT_NBR, gr.ExchangeRate,C.UNDERWRITING_YEAR
,C.InsurerCode, C.FINANCIAL_LOB, M.SunBranchCode,mbu,l01,l02,l06,l07,l10, m.PLCY_SRC,
--, TOB.LD_PROD_MAP,T.LD_PROD_MAP
COALESCE(H.DIV_NAME,M.DIV_NAME) ,
COALESCE(H.DEPT_NAME,M.DEPT_NAME) ,
COALESCE(H.SUB_DEPT_NAME,M.SUB_DEPT_NAME) 

DROP TABLE #accounting_periods

END
