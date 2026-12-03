-- Database: LRD
-- Schema: ffx
-- Procedure: spStageReinsuranceIBNR


--EXEC spStageReinsuranceIBNR 2015

CREATE PROCEDURE ffx.spStageReinsuranceIBNR
	@SunPeriod INT
AS 

BEGIN
	DECLARE @ReportingDate DATETIME =CAST(LEFT(CAST(@SunPeriod AS VARCHAR(7)),4) +'-' + RIGHT(CAST(@SunPeriod AS VARCHAR(7)),2) + '-01' AS DATETIME)
	DECLARE @ReportingYear INT =YEAR(@ReportingDate)
	DECLARE @Qtr TINYINT = datepart(qq,@ReportingDate)


	DELETE ffx.ReinsuranceIBNR WHERE SunPeriod=@SunPeriod
	 

	INSERT INTO lrd.ffx.ReinsuranceIBNR
		    ( 
			SunPeriod,
			ReportingYear,
			Qtr,
			AdhocAllocationFlag,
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
			GrossIbnrUSD,
			AddDate,
			Active
			)
	SELECT 
			@SunPeriod AS SunPeriod,
			@ReportingYear AS ReportingYear,
			@Qtr AS Qtr, --select
			AdhocAllocationFlag,
			PolicySource,
			T.LD_PROD_MAP COLLATE DATABASE_DEFAULT AS ProductGroup,
			ISNULL(R.ActuarialLob,'Uncoded') COLLATE DATABASE_DEFAULT AS ActuarialLob,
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
			SUM(GrossIBNR) AS GrossIbnrUSD,
			GETDATE() AS AddDate,
			1 AS Active
	FROM 
		IBNR.dbo.IBNR_History_RI_Detail R
		LEFT JOIN EDW_PREPROD..MAP_CONTRACT_EDW M ON M.CONTRACT_NBR=R.contractnumber COLLATE DATABASE_DEFAULT AND M.cntrct_SEC='$NOOID'
		OUTER APPLY (SELECT TOP 1 * FROM   LRD.[map].[RI_LD] T WHERE T.division_nm=M.DIV_NAME COLLATE DATABASE_DEFAULT AND T.dept_nm=M.dept_name COLLATE DATABASE_DEFAULT 
		AND T.sub_dept_nm =  IIF(M.PLCY_SRC='Openbox',T.sub_dept_nm COLLATE DATABASE_DEFAULT ,  M.sub_dept_name COLLATE DATABASE_DEFAULT ) COLLATE DATABASE_DEFAULT ) T
	WHERE 
		SunPeriod=@SunPeriod
		AND TransactionInsurerCode IS NOT null
	GROUP BY 
			AdhocAllocationFlag,
			PolicySource,
			ISNULL(R.ActuarialLob,'Uncoded') COLLATE DATABASE_DEFAULT ,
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
			T.LD_PROD_MAP COLLATE DATABASE_DEFAULT 

END