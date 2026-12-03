-- Database: LRD
-- Schema: dbo
-- Procedure: spStageReinsuranceIBNR


--EXEC spStageReinsuranceIBNR 2015

CREATE PROCEDURE dbo.spStageReinsuranceIBNR
	@ReportingYear INT,
	@CloseQuarter CHAR(2)='12'
AS 

BEGIN


		SELECT P2.accounting_period_date as reg_date, isnull(P1.accounting_period_close_date+1,'') Accounting_Start_Date, P2.accounting_period_close_date as Accounting_End_Date 
		into #accounting_periods FROM Insight.dbo.accounting_periods P2 left join
		Insight.dbo.accounting_periods P1 on P2.accounting_period_key =P1.accounting_period_key+1;

		CREATE clustered INDEX PIndex
		ON #accounting_periods (reg_date)
	
	--DECLARE @ReportingYear INT =2015
	DECLARE @SunPeriod INT = CAST( CAST(@ReportingYear AS VARCHAR(4)) +'0'+ @CloseQuarter  AS INT)
	DECLARE @SunPeriodDate DATETIME =  CAST(@ReportingYear AS VARCHAR(4)) +'/'+@CloseQuarter+'/01'  


	DELETE stgEDW.ReinsuranceIBNR WHERE ReportingYear=@ReportingYear

;with TIRS_ACCONTING_PERIOD_T2_Code as
		(
			SELECT distinct H.contract_NBR, P.Reg_Date, H.RPT_OFF_NAME,H.DIV_NAME, H.DEPT_NAME,H.SUB_DEPT_NAME
			FROM  
			#accounting_periods P 
			inner join edw_preprod.dbo.T_Code_history H  ON DATEADD(DAY,1,P.Accounting_End_Date) > H.START_DATE AND DATEADD(DAY,1,P.Accounting_End_Date) < H.end_date
			WHERE P.reg_date =@SunPeriodDate
		)

	


		INSERT INTO lrd.stgEDW.ReinsuranceIBNR
		        ( SunPeriod ,
		          ReportingYear ,
		          PolicySource ,
		          ContractNumber ,
		          YearOfAccount ,
		          OrigCurCode ,
		          FINANCIAL_LOB ,
		          InsurerCode ,
		          TransactionBranchCode ,
		          division_nm ,
		          dept_nm ,
		          sub_dept_nm ,
		          MBU ,
		          L01 ,
		          L02 ,
		          L03 ,
		          L04 ,
		          AccidentYear ,
		          L06 ,
				  L07,
		          L10 ,
		          GrossIBNR_ITD ,
		          GrossIBNR_ITD_Orig ,
		          AddDate ,
		          Active
		        )
		
		
SELECT @SunPeriod SunPeriod, @ReportingYear ReportingYear, H.PolicySource,
 H.ContractNumber,H.YearOfAccount, h.OrigCurCode,H.Sun_T2_Code,h.TransactionInsurerCode, H.TransactionBranchCode
 ,ISNULL(A.DIV_NAME, M.DIV_NAME) ,ISNULL(A.DEPT_NAME, M.DEPT_NAME), ISNULL(A.SUB_DEPT_NAME, M.SUB_DEPT_NAME) 
 ,  H.MBU,l01,l02, H.L03, H.L04, H.AccidentYear,H.L06,l07,L10 /*, LD_PROD_MAP*/
 ,SUM(H.GrossIBNR)--, H.ULAE_AMT
 ,SUM(h.GrossIBNROrig)--, H.ULAE_AMT_Orig
 ,GETDATE()
 ,1 
  FROM IBNR..IBNR_History_RI_Detail H 
LEFT JOIN EDW_PREPROD..MAP_CONTRACT_EDW M  ON M.CONTRACT_NBR=H.ContractNumber COLLATE DATABASE_DEFAULT
AND M.cntrct_SEC='$NOOID'
LEFT JOIN TIRS_ACCONTING_PERIOD_T2_Code A ON A.Contract_NBR=H.ContractNumber COLLATE DATABASE_DEFAULT
WHERE H.SunPeriod=@SunPeriod
AND H.TransactionInsurerCode IS NOT NULL
GROUP BY H.PolicySource,
 H.ContractNumber,H.YearOfAccount, h.OrigCurCode,H.Sun_T2_Code,h.TransactionInsurerCode, H.TransactionBranchCode, H.MBU,l01,l02, H.L03, H.L04, H.AccidentYear,H.L06,l07,L10,ISNULL(A.DIV_NAME, M.DIV_NAME) ,ISNULL(A.DEPT_NAME, M.DEPT_NAME), ISNULL(A.SUB_DEPT_NAME, M.SUB_DEPT_NAME) --,  LD_PROD_MAP
 HAVING SUM(H.GrossIBNR)<>0 OR SUM(H.GrossIBNROrig)<>0


 DROP TABLE #accounting_periods
END