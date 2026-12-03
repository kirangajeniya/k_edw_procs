

CREATE VIEW V_IBNR_History_Balance_MTD
AS 


		 SELECT
		SunPeriod ,
          AccountingPeriod ,
          PolicySource ,
          Sun_T1_Code ,
          Sun_T2_Code ,
          TransactionBranchCode ,
          TransactionInsurerCode ,
          AccidentYear ,
          ActuarialLOB ,
          AssumedDirectFlag ,
          FinProdGroup ,
          StateCode ,
          PolicyYear ,
          TransactionASLOB ,
          TransactionICP ,
          GrossIBNR  GrossIBNR_MTD,
          CededIBNR  CededIBNR_MTD,
          Sol2Key ,
          AwwFlag ,
          MasterAffiliateFlag ,
          AFFILIATE_BRANCH_CD ,
          AFFILIATE_DEPT_CD ,
          AFFILIATE_GL_T1CODE ,
          MasterRegion ,
          AssuredCountry ,
          RiskLocationCountry ,
          OrigCurCode ,
          GrossIbnrOrigCur GrossIbnrOrigCur_MTD ,
          CededIbnrOrigCur CededIbnrOrigCur_MTD ,
          MBU ,
          L01 ,
          L02 ,
          L03 ,
          L04 ,
          L05 ,
          L06 ,
          L07 ,
          L08 ,
          L09 ,
          L10 ,
          GD1
					FROM 
					IBNR.dbo.IBNR_History_Balance
					UNION ALL
				 SELECT 
			   format ( DATEADD( MONTH,1, CAST(LEFT(SunPeriod,4) +'/'+RIGHT(SunPeriod,2)+'/01'AS DATETIME)) , 'yyyy0MM') AS SunPeriod ,
          AccountingPeriod ,
          PolicySource ,
          Sun_T1_Code ,
          Sun_T2_Code ,
          TransactionBranchCode ,
          TransactionInsurerCode ,
          AccidentYear ,
          ActuarialLOB ,
          AssumedDirectFlag ,
          FinProdGroup ,
          StateCode ,
          PolicyYear ,
          TransactionASLOB ,
          TransactionICP ,
         - GrossIBNR ,
         - CededIBNR ,
          Sol2Key ,
          AwwFlag ,
          MasterAffiliateFlag ,
          AFFILIATE_BRANCH_CD ,
          AFFILIATE_DEPT_CD ,
          AFFILIATE_GL_T1CODE ,
          MasterRegion ,
          AssuredCountry ,
          RiskLocationCountry ,
          OrigCurCode ,
         - GrossIbnrOrigCur ,
          -CededIbnrOrigCur ,
          MBU ,
          L01 ,
          L02 ,
          L03 ,
          L04 ,
          L05 ,
          L06 ,
          L07 ,
          L08 ,
          L09 ,
          L10 ,
          GD1
		           
					FROM 
					IBNR.dbo.IBNR_History_Balance
					WHERE SunPeriod <>  (SELECT MAX(SunPeriod) FROM IBNR.dbo.IBNR_History_Balance)



