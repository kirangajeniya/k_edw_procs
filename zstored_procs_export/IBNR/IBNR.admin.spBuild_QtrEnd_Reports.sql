-- Database: IBNR
-- Schema: admin
-- Procedure: spBuild_QtrEnd_Reports


-- exec admin.spBuild_QtrEnd_Reports 2019009
CREATE PROCEDURE admin.spBuild_QtrEnd_Reports
	@Period INT
AS 

	/*****************************************************************************
	**		Name:	admin.spBuild_QtrEnd_Reports
	**		Desc:	
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2020-01-13	Gray Eastaugh	Initial version
	******************************************************************************/
BEGIN

-- Report 1
SET NOCOUNT ON;

		TRUNCATE TABLE  ibnr.rpt.QuarterEnd_BDA_IbnrPolicy

		INSERT INTO ibnr.rpt.QuarterEnd_BDA_IbnrPolicy
		(
			SunPeriod,
			AccidentYear,
			AssumedDirectFlag,
			TransactionInsurerCode,
			StateCode,
			TransactionASLOB,
			FinProdGroup,
			Sun_T2_Code,
			ActuarialLOB,
			PolicySource,
			PolicyYear,
			TransactionICP,
			PolicyNumber,
			GrossIBNR,
			CededIBNR,
			GrossAlaeIBNR,
			GrossLossIBNR,
			CededAlaeIBNR,
			CededLossIBNR
		)

		SELECT
			SunPeriod,
			AccidentYear,
			AssumedDirectFlag,
			T1.TransactionInsurerCode,
			StateCode,
			TransactionASLOB,	
			FinProdGroup,
			Sun_T2_Code,
			ActuarialLOB,
			PolicySource,
			PolicyYear,
			TransactionICP,
			PolicyNumber,
			SUM(GrossIBNR) AS GrossIBNR,
			SUM(CededIBNR) AS CededIBNR,
			SUM(GrossAlaeIBNR) AS GrossAlaeIBNR,
			SUM(GrossLossIBNR) AS GrossLossIBNR,
			SUM(CededAlaeIBNR) AS CededAlaeIBNR,
			SUM(CededLossIBNR) AS CededLossIBNR
		FROM
			ibnr.dbo.IBNR_History_Direct_Detail T1 INNER JOIN 
			IBNR.map.TransactionInsurer T2 ON T2.TransactionInsurerCode = T1.TransactionInsurerCode
		WHERE
			SunPeriod = @Period
			AND USA=1
		GROUP BY 
			SunPeriod,
			AccidentYear,
			AssumedDirectFlag,
			T1.TransactionInsurerCode,
			StateCode,
			TransactionASLOB,	
			FinProdGroup,
			Sun_T2_Code,
			ActuarialLOB,
			PolicySource,
			PolicyYear,
			TransactionICP,
			PolicyNumber


		SELECT DISTINCT plcy_nbr,CAST(INCEPT__1 AS DATETIME) AS Incept INTO #PolIncept 
		FROM 
			EDW_PREPROD.dbo.map_policy_direct POL JOIN
			IBNR.map.TransactionInsurer MapIns ON
				POL.INSRD_CD=MapIns.TransactionInsurerCode COLLATE DATABASE_DEFAULT	
					AND MapIns.USA=1
		where ISDATE(INCEPT__1)=1

		UPDATE IBNR.rpt.QuarterEnd_BDA_IbnrPolicy SET InceptionDate=T2.Incept 
		FROM IBNR.rpt.QuarterEnd_BDA_IbnrPolicy t1 
		INNER JOIN #PolIncept T2 ON t1.PolicyNumber=t2.plcy_nbr COLLATE DATABASE_DEFAULT
        WHERE 1=1

-- Report 2
-- Gross IBNR by Policy Number


		TRUNCATE TABLE  ibnr.rpt.QuarterEnd_USA_GrossIbnrPolicy

			INSERT INTO IBNR.rpt.QuarterEnd_USA_GrossIbnrPolicy
			(
				SunPeriod,
				TransactionInsurerCode,
				PolicyNumber,
				Sun_T2_Code,
				TransactionASLOB,
				TransactionICP,
				TransactionLob,
				AssuredCountry,
				RiskLocationCountry,
				Statecode,
				AssumedDirectFlag,
				GrossLossIBNR,
				GrossAlaeIBNR
			)
			SELECT 
				SunPeriod,
				T1.TransactionInsurerCode,
				PolicyNumber,
				Sun_T2_Code,
				TransactionASLOB,
				TransactionICP,
				TransactionLob,
				AssuredCountry,
				RiskLocationCountry,
				Statecode,
				AssumedDirectFlag,
				SUM(GrossLossIBNR) AS GrossLossIBNR,
				SUM(GrossAlaeIBNR) AS GrossAlaeIBNR
			FROM
				IBNR.dbo.IBNR_History_Direct_Detail T1 INNER JOIN 
				IBNR.map.TransactionInsurer T2 ON T2.TransactionInsurerCode = T1.TransactionInsurerCode 
			WHERE
				SunPeriod = @Period
				AND  USA=1
			GROUP BY 
				SunPeriod,
				T1.TransactionInsurerCode,
				TransactionBranchCode,
				Sun_T2_Code,
				TransactionASLOB,
				TransactionICP,
				TransactionLob,
				AssuredCountry,
				RiskLocationCountry,
				Statecode,
				PolicyNumber,
				AssumedDirectFlag
			HAVING SUM(GrossLossIBNR) <>0 OR SUM(GrossAlaeIBNR) <>0

			SELECT DISTINCT TransactionInsurerCode,Transaction_Insurer_Name INTO #Insurer 
			FROM ibnr.map.TransactionInsurer MapIns JOIN
				EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW MI ON MapIns.TransactionInsurerCode=MI.TRANSACTION_INSURER_CODE COLLATE DATABASE_DEFAULT
			WHERE
				MapIns.USA=1

			SELECT DISTINCT PLCY_NBR AS PolicyNumber,SECT_NAME 
			INTO #Sect 
			FROM 
				EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL JOIN
				IBNR.map.TransactionInsurer MapIns ON
					POL.INSRD_CD=MapIns.TransactionInsurerCode COLLATE DATABASE_DEFAULT	
						AND MapIns.USA=1
			WHERE 
				SECT_NAME NOT LIKE 'Not%'


			SELECT DISTINCT PROD_DEPT_CD,BE_NAME  INTO #prod FROM EDW_PREPROD.cognos.att_Prod_dept APD WHERE END_DATE='9999-12-31' AND PROD_DEPT_CD IS NOT null

			UPDATE 
				IBNR.rpt.QuarterEnd_USA_GrossIbnrPolicy 
			SET 
				TransactionInsurerName=T2.Transaction_Insurer_Name 
			FROM 
				IBNR.rpt.QuarterEnd_USA_GrossIbnrPolicy t1 
			INNER JOIN #Insurer t2 ON
				t1.TransactionInsurerCode=t2.TransactionInsurerCode 
			WHERE
				1=1

			UPDATE 
				IBNR.rpt.QuarterEnd_USA_GrossIbnrPolicy 
			SET 
				ProductDept=be_name 
			FROM 
				IBNR.rpt.QuarterEnd_USA_GrossIbnrPolicy t1 INNER JOIN 
				#prod t2 ON
				t1.Sun_T2_Code=t2.PROD_DEPT_CD COLLATE DATABASE_default
			WHERE
				1=1

			UPDATE IBNR.rpt.QuarterEnd_USA_GrossIbnrPolicy SET ProductDept='Property'  WHERE ProductDept IS null

			UPDATE IBNR.rpt.QuarterEnd_USA_GrossIbnrPolicy SET SectionName=T2.SECT_NAME FROM IBNR.rpt.QuarterEnd_USA_GrossIbnrPolicy t1 INNER JOIN #Sect t2 ON
			t1.PolicyNumber=t2.PolicyNumber COLLATE DATABASE_default
			WHERE
				1=1


			UPDATE IBNR.rpt.QuarterEnd_USA_GrossIbnrPolicy SET InceptionDate=T2.Incept FROM IBNR.rpt.QuarterEnd_USA_GrossIbnrPolicy t1 INNER JOIN #PolIncept t2 ON
			t1.PolicyNumber=t2.plcy_nbr COLLATE DATABASE_default
			WHERE
				1=1



END