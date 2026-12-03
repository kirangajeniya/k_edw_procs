-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_Load_SunGL_Staging_IBNR_Quarterly_RI

-- sp_IBNR_Load_SunGL_Staging_IBNR_ALAE_Quarterly '2020006'
CREATE PROC dbo.sp_IBNR_Load_SunGL_Staging_IBNR_Quarterly_RI
	@Period VARCHAR(7)
-- Build Sun Quarterly Transaction table
-- Build Quarterly summary at detail level needed for SunGL
	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_Load_SunGL_Staging_IBNR_Quarterly_RI
	**		Desc:	Build Sun Quarterly ALAE Transaction table, build quarterly summary at detail level needed for SunGL
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
			2021-05-17	Pavan Modem	Update to re-calc RPT Curr Changes for MBU='LYC', Lloyds from 6 into 7
			2021-12-09 Masha Shtaveman FX on IBNR changes
	******************************************************************************/



AS
BEGIN
	
	DELETE IBNR.dbo.IBNR_Quarterly_SunGL_Staging_RI WHERE Period=@Period --AND PolicySource='TIRS'


INSERT INTO IBNR.dbo.IBNR_Quarterly_SunGL_Staging_RI
		(
		Period, 
		PolicySource, 
		GrossIBNRChange_Total, 
		CededIBNRChange_Total, 
		TransactionICP, 
		LloydsFlag,
		OrigCurCode,
		GrossIBNRChange_Total_ORIG,
		MBU,
		l01,
		l02,
		l03,
		l04,
		l06,
		L07,
		l10,
		GD1,
		gd8,
		ReportingOffice
		)

		SELECT 
			SunPeriod, 
			IIF(GD1='TIRS ADJ','TIRS',GD1) as PolicySource,  
			CAST(SUM(QuarterlyChange) AS MONEY) AS GrossIBNRChange_Total ,
			0 as CededIBNRChange_Total ,
			TransactionICP, 
			LloydsFlag,
			OrigCurCode,
			CAST(SUM(QuarterlyChangeOrig)AS MONEY) AS GrossIBNRChange_Total_Orig,
			MBU,
			L01,
			l02,
			l03,
			l04,
			l06,
			L07,
			l10
			,IIF(GD1='TIRS ADJ','TIRS',GD1)
			,IIF (l01='ASC', 'OTHERS','') AS GD8
			,ReportingOffice
		FROM IBNR.dbo.IBNR_History_RI_Quarter_Change
		WHERE 
			SunPeriod=@Period AND AdhocAllocationFlag  IN (0,2)
		AND NOT ReportingOffice = 'FIRV'
		GROUP BY
		SunPeriod, 
			TransactionICP, 
			LloydsFlag,
			OrigCurCode,
			MBU,
			L01,
			l02,
			l03,
			l04,
			l06,
			L07,
			l10,
			GD1,
			ReportingOffice
		
	-- ALAE
	DELETE IBNR.dbo.ALAE_Quarterly_SunGL_Staging_RI WHERE Period=@Period --AND PolicySource='TIRS'

	INSERT INTO
		IBNR.dbo.ALAE_Quarterly_SunGL_Staging_RI
		(
			Period, 
			PolicySource , 
			GROSS_ALAE_AMT, 
			CEDED_ALAE_AMT, 
			TransactionICP, 
			lloydsflag,
			OrigCurCode,
			GROSS_ALAE_AMT_ORIG,
			MBU,
			L01,
			l02,
			l03,
			l04,
			l06,
			L07,
			l10,
			GD1,
			GD8,
			ReportingOffice
		)

		SELECT
			SunPeriod as Period,
			IIF(GD1='TIRS ADJ','TIRS',GD1) as PolicySource,
			CAST(SUM(C.QuarterlyChange * p.AlaePercent) AS MONEY)AS GROSS_ALAE_AMT ,
			0 AS  CEDED_ALAE_AMT,--	sum(CEDED_ALAE_AMT)as CEDED_ALAE_AMT ,
			TransactionICP,
			LloydsFlag,
			C.OrigCurCode,
			CAST(SUM(C.QuarterlyChangeOrig * p.AlaePercent) AS MONEY)AS GROSS_ALAE_AMT_ORIG ,
			mbu,
			l01,
			l02,
			l03,
			l04,
			l06,
			L07,
			l10,
			IIF(GD1='TIRS ADJ','TIRS',GD1) GD1,
			IIF (l01='ASC', 'OTHERS','') AS GD8,
			C.ReportingOffice
		FROM IBNR.dbo.IBNR_History_RI_Quarter_Change C 
		LEFT JOIN  IBNR.dbo.LossPickTirsASLOB P 
			ON C.l10=P.ASLOB   COLLATE database_default
				and	P.EndPeriod='9999/12'
		WHERE 1=1
			and	SunPeriod=@Period  
			AND mbu =('usc')
			AND C.AdhocAllocationFlag IN (0,2)
			AND NOT ReportingOffice = 'FIRV'
		GROUP BY
		SunPeriod,
			gd1,
			TransactionICP,
			LloydsFlag,
			C.OrigCurCode,
			mbu,
			l01,
			l02,
			l03,
			l04,
			l06,
			L07,
			l10,
			GD1,
			C.ReportingOffice




-- Lloyds Reporting Currency Update as per Lloyds Finance CCB-3937
	-- We need to get a 6 month blended rate for reprting currency 1 and 2
-- DECLARE @Period VARCHAR(10)='2020006'

	DECLARE @GBP_Rate FLOAT 
	DECLARE @SGD_Rate FLOAT 
	DECLARE @DateRangeStart VARCHAR(10)
	DECLARE @Divisor INT
	DECLARE @Period_Format VARCHAR(10)

	SET @Period_Format=LEFT(@Period,4) + '/' + RIGHT(@Period,2)

	SELECT @DateRangeStart=CASE 
								WHEN RIGHT(@Period,2)='12' THEN LEFT(@Period,4) + '/07'
								WHEN RIGHT(@Period,2)='06' THEN LEFT(@Period,4) + '/01'
								WHEN RIGHT(@Period,2) IN ('03','09') THEN LEFT(@Period,4) + '/' + RIGHT(@Period,2) -- If this a special adjustment just use current period FX rate for the calc
							END								
	SELECT @Divisor=CASE 
						WHEN RIGHT(@Period,2)	IN ('06','12') THEN 6	-- We're using a range of 6 month FX rates so need to div by 6 for blended rate	
						ELSE 1		-- We're only using the current month rate so don't calculate an average rate
					END



	SELECT @GBP_Rate = SUM(ExchangeRate)/@Divisor FROM EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES WHERE ISOCode='GBP' AND JoinMonth BETWEEN @DateRangeStart AND @Period_Format
	SELECT @SGD_Rate = SUM(ExchangeRate)/@Divisor FROM EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES WHERE ISOCode='SGD' AND JoinMonth BETWEEN @DateRangeStart AND @Period_Format


	UPDATE 
		IBNR.dbo.IBNR_Quarterly_SunGL_Staging_RI 
	SET
		GrossIBNRChange_Total_Rpt1=(1.00000 / @GBP_Rate) * GrossIBNRChange_Total,
		CededIBNRChange_Total_Rpt1=(1.00000 / @GBP_Rate) * CededIBNRChange_Total,
		GrossIBNRChange_Total_Rpt2=CASE WHEN L01='LSS' THEN (1.00000 / @SGD_Rate) * GrossIBNRChange_Total ELSE NULL END,
		CededIBNRChange_Total_Rpt2=CASE WHEN L01='LSS' THEN (1.00000 / @SGD_Rate) * CededIBNRChange_Total ELSE NULL END,
		Rpt1CurCode='GBP',
		Rpt2CurCode=CASE WHEN L01='LSS' THEN 'SGD' ELSE NULL END
	WHERE
		MBU='LYC'

-- END of Llloyds Reporting Currency Update





END			

