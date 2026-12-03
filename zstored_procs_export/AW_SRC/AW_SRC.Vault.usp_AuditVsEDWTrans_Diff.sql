-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_AuditVsEDWTrans_Diff


CREATE PROCEDURE [Vault].[usp_AuditVsEDWTrans_Diff] 

AS
   /******************************************************************************   
 * NAME:	usp_AuditVsEDWTrans_Diff                                           
 * AUTHOR:	Arshiya Siddiqui                                         
 * DATE:    06-05-2019                                              
 *                                                                                
 * DESCRIPTION:		This procedure is to calculate Transcations difference in audit file vs EDW.
								                                                                                                                                        
 * PARAMETERS:							
 *                                                                                       
 * USAGE:		 
					         
 *                                                                                
 * DEPENDANCIES:    Table: 


 *******************************************************************************************************************************************/  

   
 
    SET NOCOUNT ON;
   
  BEGIN

  	
	--IF OBJECT_ID('tempdb..#AUDITEDWDIFF') IS NOT NULL

	IF OBJECT_ID('tempdb..#TEMP') IS NOT NULL
	BEGIN
    DROP TABLE #TEMP;
    END;




	IF OBJECT_ID('[AW_SRC].[Vault].[Audit_EDW_Diff]') IS NOT NULL
	BEGIN
    DROP TABLE [Vault].[Audit_EDW_Diff];
    END;


------Audit Data-----

	;WITH AUDIT_POLICY_PREMIUM AS (
		SELECT 
				SUM(ITDAMOUNT) ITDAMOUNT
				,LOC.CHARGETYPE as AUDIT_ChargeType
				-- ,AUDIT.FILE_ID
				,POLICY_NMBR ,AUDIT.COVERAGE_ID
				FROM AW_SRC.VAULT.AUDIT_DATA(nolock) AUDIT
		 INNER JOIN AW_SRC.VAULT.LOCCOVLOOKUP LOC ON AUDIT.COVERAGE_ID=LOC.COVID
				--WHERE CHARGETYPE='PREMIUM' 
				AND FILE_ID IN (select distinct FILE_ID FROM AW_SRC.VAULT.AUDIT_DATA(nolock)
								where CAST([Load_Date] AS date)=(select max(CAST([Load_Date] AS date)) FROM AW_SRC.VAULT.AUDIT_DATA) )
									
						--and  FILE_ID IN()			
									
				GROUP BY LOC.CHARGETYPE
					-- ,AUDIT.FILE_ID
						,POLICY_NMBR
						,AUDIT.COVERAGE_ID
					)

	--EDW Transcation	

	, COVERAGETRX_POLICY_PREM	AS(	
		                    SELECT 
		                            SUM(COVERAGECURRENTTERMAMOUNT)  EDWAMOUNT
			                    ,TRX.POLICYNUMBER,COV.CoverageID,COV.CHARGETYPE as EDW_ChargeType
			                        FROM AW_SRC.VAULT.TRANSACTIONS TRX (nolock)
		                         INNER JOIN AW_SRC.VAULT.COVERAGETRX COV (nolock) ON TRX.TRANSACTIONID=COV.TRANSACTIONID 
		                        WHERE TRX.ROW_STATUS='PROCESSED' 
									AND COV.ROW_STATUS='PROCESSED' 
									--AND COV.CHARGETYPE='PREMIUM'
									--AND TRX.FileId =583
		                         GROUP BY TRX.POLICYNUMBER
									    ,COV.CHARGETYPE
										,COV.CoverageID
		                        )




       SELECT *  INTO #TEMP 
       FROM AUDIT_POLICY_PREMIUM A  FULL OUTER JOIN COVERAGETRX_POLICY_PREM E
        ON a.POLICY_NMBR =e.PolicyNumber AND a.COVERAGE_ID =e.CoverageID
	    WHERE    (ISNULL(a.ITDAMOUNT,0) - ISNULL(e.EDWAMOUNT,0) <> 0 )OR (e.PolicyNumber IS  NULL  OR a.POLICY_NMBR IS NULL)

 

		SELECT 
		ISNULL(G.POLICY_NMBR,'Not in Audit') Audit_POLICY_NMBR,ISNULL(G.COVERAGE_ID,'NA') AS COVERAGE_ID,ISNULL(G.AUDIT_ChargeType,'NA')  as AUDIT_ChargeType ,SUM(ISNULL(G.ITDAMOUNT,0)) Audit_Amount, 
		ISNULL(G.PolicyNumber,'Not in EDW') EDW_PolicyNumber,ISNULL(G.CoverageID,'NA') AS CoverageID ,ISNULL(G.EDW_ChargeType,'NA') AS EDW_ChargeType,SUM(ISNULL(G.EDWAMOUNT,0)) EDW_Amount,
		SUM(ISNULL(G.ITDAMOUNT,0)-ISNULL(G.EDWAMOUNT,0) ) Amount_Difference
		INTO  [AW_SRC].[Vault].[Audit_EDW_Diff]
		FROM #TEMP G
	    Left OUTER JOIN   [AW_SRC].[VAULT].[VAULT_KNOWN_VARIANCE_DATA] K
		ON K.POLICY_NUMBER  = COALESCE(POLICY_NMBR,G.PolicyNumber)  AND k.COVERAGE_ID = G.CoverageID     
		LEFT   OUTER JOIN AW_SRC.Vault.LocCovLookup L ON  COALESCE(G.CoverageID,G.COVERAGE_ID) =L.CovID
		WHERE k.POLICY_NUMBER IS NULL
		GROUP BY
		G.POLICY_NMBR,G.PolicyNumber  ,k.POLICY_NUMBER , g.CoverageID,g.COVERAGE_ID,G.AUDIT_ChargeType,G.EDW_ChargeType

		
	--SELECT  A.POLICY_NMBR,
	--	 A.COVERAGE_ID
	--	 ,B.CHARGETYPE
	--	 ,ITDAMOUNT
	--	 ,B.PolicyNumber,B.CoverageID
	--	 ,EDWAMOUNT
	--	-- ,(ITDAMOUNT-EDWAMOUNT) AMOUNT_DIFFERENCE 
	----INTO #AUDITEDWDIFF
	----INTO [AW_SRC].[Vault].[Audit_EDW_Diff]
	--FROM AUDIT_POLICY_PREMIUM A
	-- FULL  JOIN COVERAGETRX_POLICY_PREM B
	--ON A.POLICY_NMBR=B.POLICYNUMBER AND A.COVERAGE_ID=B.CoverageID
	--WHERE A.ITDAMOUNT - B.EDWAMOUNT IS NULL
	--OR (B.PolicyNumber IS  NULL  OR A.POLICY_NMBR IS NULL)
	----AND POLICY_NMBR NOT IN (SELECT POLICY_NUMBER FROM [Vault].[Vault_Known_Variance_data] )
	





END
