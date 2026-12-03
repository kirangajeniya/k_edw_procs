-- Database: LRD
-- Schema: ffx
-- Procedure: spStageReinsuranceClaimTransaction


-- ffx.spStageReinsuranceClaimTransaction 2019009
CREATE PROCEDURE ffx.spStageReinsuranceClaimTransaction
	@SunPeriod INT
AS 

BEGIN

 
	DECLARE @ReportingDate DATETIME =CAST(LEFT(CAST(@SunPeriod AS VARCHAR(7)),4) +'-' + RIGHT(CAST(@SunPeriod AS VARCHAR(7)),2) + '-01' AS DATETIME)
	DECLARE @Qtr TINYINT = datepart(qq,@ReportingDate)


	DELETE FROM ffx.ReinsuranceClaimTransaction WHERE SunPeriod=@SunPeriod



	
	INSERT INTO LRD.ffx.ReinsuranceClaimTransaction
		( 
		SunPeriod,
		ReportingYear,
		Qtr,
		PolicySource,
		ProductGroup,
		ActuarialLob,
		AccidentYear,
		Sol2Key,
		MBU,
		L01,
		L02,
		L03,
		L04,
		L05,
		L06,
		L07,
		L08,
		L09,
		L10,
		GD1,
		OrigCurCode,
		SUMMABLE_LOSS_PAID_USD  ,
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
		[AddDate],
		[Active]
		)
	SELECT 
		@SunPeriod SunPeriod,
		YEAR(C.reg_date) as ReportingYear,
		@Qtr AS Qtr,
		m.PLCY_SRC AS PolicySource,
		IIF(m.PLCY_SRC='TIRS', T.LD_PROD_MAP,TOB.LD_PROD_MAP) AS LD_PROD_MAP,
		ISNULL(m.ActuarialLob,'Uncoded') AS ActuarialLob,
		C.AccidentYear AS AccidentYear,
		c.solvency_II_regulatory_key Sol2Key,
		c.MBU,
		c.L01,
		c.L02,
		c.L03,
		c.L04,
		c.L05,
		c.L06,
		c.L07,
		c.L08,
		c.L09,
		c.L10,
		c.GD1,
		CR.K1CURRENCY_CODE AS OrigCurCode,
		SUM( ISNULL(C.SUMMABLE_LOSS_PAID_USD,0) + ISNULL(SUMMABLE_CASH_LOSS_ADV_AMT_USD,0) - ISNULL(SUMMABLE_CASH_LOSS_REFUND_USD,0)  ) AS SUMMABLE_LOSS_PAID_USD  ,
		SUM(C.SUMMABLE_LAE_USD) AS SUMMABLE_LAE_USD ,
		SUM( ISNULL(C.SUMMABLE_LOSS_PAID,0) + ISNULL(SUMMABLE_CASH_LOSS_ADV_AMT,0) - ISNULL(SUMMABLE_CASH_LOSS_REFUND,0) ) AS SUMMABLE_LOSS_PAID_Orig ,
		SUM(C.SUMMABLE_LAE) AS SUMMABLE_LAE_Orig ,
		SUM( ISNULL(C.SUMMABLE_LOSS_PAID,0) + ISNULL(SUMMABLE_CASH_LOSS_ADV_AMT,0) - ISNULL(SUMMABLE_CASH_LOSS_REFUND,0)  ) * GR.ExchangeRate AS SUMMABLE_LOSS_PAID_REVAL_USD ,
		SUM(C.SUMMABLE_LAE)   * gr.ExchangeRate AS SUMMABLE_LAE_REVAL_USD ,
		SUM(C.SUMMABLE_OS_LOSS_USD)  AS SUMMABLE_OS_LOSS_USD ,
		SUM(C.SUMMABLE_OS_LOSS_EXP_USD) AS SUMMABLE_OS_LOSS_EXP_USD ,
		SUM(C.SUMMABLE_OS_LOSS) AS SUMMABLE_OS_LOSS_Orig ,
		SUM(C.SUMMABLE_OS_LOSS_EXP) AS SUMMABLE_OS_LOSS_EXP_Orig ,
		SUM(C.SUMMABLE_OS_LOSS)  * gr.ExchangeRate AS SUMMABLE_OS_LOSS_REVAL_USD ,
		SUM(C.SUMMABLE_OS_LOSS_EXP)   * gr.ExchangeRate AS SUMMABLE_OS_LOSS_EXP_REVAL_USD ,
		GETDATE() AS 	AddDate,
		1 AS Active -- declare @ReportingDate SmALLDATETIME='2019-01-01' SELECT TOP 1 *
	FROM 
		EDW_PREPROD..RS_TIRS_CLAIMS C
		LEFT JOIN EDW_PREPROD..MAP_CONTRACT_EDW M ON C.CONTRACT_NBR=M.CONTRACT_NBR AND M.cntrct_SEC='$NOOID'
		LEFT JOIN EDW_PREPROD..EDW_TIRS_ROE CR ON CR.TIRS_CURRENCY_CODE=C.TIRS_ORIG_CURR_CD
				AND CR.K1PERIOD_OF_TIME=  DATEADD(MONTH,1,@ReportingDate)
		LEFT JOIN EDW_PREPROD..LOOKUP_GENIUS_CURRENCYRATES GR ON GR.ISOCode=CR.K1CURRENCY_CODE AND GR.JoinMonth=FORMAT(DATEADD(MONTH,1,@ReportingDate), 'yyyy/MM', 'en-US' )
		OUTER APPLY (SELECT TOP 1 * FROM   LRD.[map].[RI_LD] T where
		T.division_nm=M.div_name COLLATE DATABASE_DEFAULT
		AND T.dept_nm=M.dept_name COLLATE DATABASE_DEFAULT
		AND T.sub_dept_nm=  M.sub_dept_name  COLLATE DATABASE_DEFAULT
		AND m.plcy_src='TIRS'
		) T
		OUTER APPLY (SELECT TOP 1 * FROM   LRD.[map].[RI_LD] TOB where
		TOB.division_nm=M.div_name COLLATE DATABASE_DEFAULT
		AND TOB.dept_nm=M.dept_name COLLATE DATABASE_DEFAULT
		AND m.plcy_src='Openbox'
		) TOB

	WHERE 
		c.reg_date <= @ReportingDate
		AND c.InsurerCode IS NOT null
	GROUP BY  
		YEAR(C.reg_date),
		m.PLCY_SRC,
		ISNULL(m.ActuarialLob,'Uncoded'),
		C.AccidentYear,
		c.solvency_II_regulatory_key,
		c.MBU,
		c.L01,
		c.L02,
		c.L03,
		c.L04,
		c.L05,
		c.L06,
		c.L07,
		c.L08,
		c.L09,
		c.L10,
		c.GD1,
		CR.K1CURRENCY_CODE,
		GR.ExchangeRate,
		IIF(m.PLCY_SRC='TIRS', T.LD_PROD_MAP,TOB.LD_PROD_MAP)


END


