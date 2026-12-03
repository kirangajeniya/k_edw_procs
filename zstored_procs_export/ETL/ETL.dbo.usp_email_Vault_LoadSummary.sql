-- Database: ETL
-- Schema: dbo
-- Procedure: usp_email_Vault_LoadSummary


  CREATE  PROCEDURE [dbo].[usp_email_Vault_LoadSummary]
AS
   /******************************************************************************   
 * NAME:	 usp_email_Vault_LoadSummary                                            
 * AUTHOR:	Rana, Puneet                                          
 * DATE:    Feb 25, 2019                                               
 *                                                                                
 * DESCRIPTION:		This procedure is to calculate compare premiums in audit file vs staging table vs tds_financials vs EDW.
								                                                                                                                                        
 * PARAMETERS:							
 *                                                                                       
 * USAGE:		Provide sample of how the procedure/function should be called for execution. 
					         
 *                                                                                
 * DEPENDANCIES:    Table: usp_email_Vault_LoadSummary.
 *                                                                                                                                                   
 * Modification History:
 *
 * Date        Author                  SREQ         Description
 * ________________________________________________________________________________________________________________________________________________
 * 02/15/2019  PuneetRana      --           Procedure Created
 * 02/25/2019  PuneetRana      --           Procedure altered
                                            Added logic to get a list of policies 
											where premiums are not matching between 
											audit file data and EDW data.

 * 03/05/2019  PuneetRana      --           Procedure Altered
                                            Added logic to compare TDS_Fiancials with EDW.

 * 03/06/2019  PuneetRana      --           Procedure Altered
                                            Added logic to compare Ceded Premium with EDW.

 *******************************************************************************************************************************************/  


    SET NOCOUNT ON; 
   
    BEGIN
	
			 
------------------------------------------------VAULT PREMIUM-------------------------------------------
	
	 SELECT * INTO #Premiums FROM (    
		SELECT 
			  SUM(ITDAMOUNT) Premium_Amount
			 ,'AUDIT' Source
			 ,'Premium' Vault
			    FROM AW_SRC.VAULT.AUDIT_DATA AUDIT
		  INNER JOIN AW_SRC.VAULT.LOCCOVLOOKUP LOC ON AUDIT.COVERAGE_ID=LOC.COVID
			   WHERE CHARGETYPE='PREMIUM' 
			     AND FILE_ID=(SELECT MAX(FILE_ID) FROM AW_SRC.VAULT.AUDIT_DATA)

		UNION ALL

		 SELECT 
		       SUM(Ct.CoverageCurrentTermAmount) Premium_Amount
			  ,'COVERAGETRX' Source
			  ,'Premium' Vault
		        FROM AW_SRC.Vault.TRANSACTIONS T
		  INNER JOIN AW_SRC.Vault.Coveragetrx Ct ON Ct.TransactionID=T.TransactionId AND t.Row_Status=ct.Row_Status
		       WHERE T.Row_Status='processed' 
		         AND Ct.Chargetype ='Premium'
		       GROUP BY [Chargetype]
         
		  UNION ALL
				
				SELECT 
				        SUM(TRANSACTIONAMOUNT) 
						,'TDS_FINANCIALS'
						,'Premium' Vault
						
						FROM EDW_STAGING.VAULT.TDS_FINANCIALS WITH(NOLOCK)
				       WHERE TRANSDESC='PREMIUM'AND REVENUECODE='PRM'
          
		   UNION ALL
		   		
					  SELECT   
			         SUM(TRANSACTION_AMOUNT) 
				    ,'TDS_DIRECT_UNDERWRITING'
				    ,'Premium' Vault
					  FROM EDW_PREPROD.edw2.tds_direct_underwriting WITH(NOLOCK)
			         where Source_key=12 
					   and Revenue_Code='7065139'

           union all

				SELECT 
						SUM(TRANSACTION_AMOUNT)
					   ,'EDW'
					   ,'Premium' Vault
						 FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU WITH(NOLOCK)
				   INNER JOIN EDW_PREPROD.dbo.ATT_REV_CD_EDW R ON R.BE_ID=RDU.REV_CD_OID  
						WHERE source_key=12 and is_procede=0
						  AND R.REV_CD_CD IN ('PRM') 
					 GROUP BY R.REV_CD_CD

         UNION ALL 

		   select 
			        sum(cast(round(CASE CurrencyCode  WHEN 'USD' THEN TransactionAmount
			                                          ELSE TransactionAmount/ForeignExchangeRate 	END, 2)   as MONEY))*-1 
													  as CededSource 
                    ,'CededSource'
					,'Premium' Vault
			FROM SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX  WITH(NOLOCK) 
            where InRiskOriginCode='VAULT' and CededTransactionCode in ('WP','EPR')

       UNION ALL

	   	SELECT 
		      isNull(SUM(CEDEDPREMIUMUSD),0)
		      ,'EDW_Ceded'
				,'Premium' Vault
		      FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING WITH(NOLOCK) 
              WHERE source_key=12 and is_procede=1

		
		) T



			SELECT XMLStagePivot.* INTO  #PremiumSummary FROM 
 
		(SELECT 
		       Vault,
			   Premium_Amount
			  ,Source
			  		FROM 
			#Premiums
		)
		AS XMLStage 
		PIVOT(
			SUM(Premium_Amount)
			FOR Source IN ([Audit],[CoverageTrx],[TDS_FINANCIALS],[TDS_DIRECT_UNDERWRITING],[EDW],[CededSource],[EDW_Ceded])

		) AS XMLStagePivot


---------------------------------------------------------VAULT CEDED PREMIUM------------------------------------------------------------------------------------


	SELECT * INTO #CEDEDPREMIUM FROM (

				SELECT 
						SUM(TRANSACTION_AMOUNT) Premium_Amount
					   ,'EDW' source
					   ,'Premium' Vault
						 FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU WITH(NOLOCK)
				   INNER JOIN EDW_PREPROD.dbo.ATT_REV_CD_EDW R ON R.BE_ID=RDU.REV_CD_OID  
						WHERE source_key=12 and is_procede=0
						  AND R.REV_CD_CD IN ('PRM') 
					 GROUP BY R.REV_CD_CD

         UNION ALL 

		   select 
			        sum(cast(round(CASE CurrencyCode  WHEN 'USD' THEN TransactionAmount
			                                          ELSE TransactionAmount/ForeignExchangeRate 	END, 2)   as MONEY))*-1 
													  as CededSource 
                    ,'CededSource'
					,'Premium' Vault
			FROM SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX  WITH(NOLOCK) 
            where InRiskOriginCode='VAULT' and CededTransactionCode in ('WP','EPR')

       UNION ALL

	   	SELECT 
		      isNull(SUM(CEDEDPREMIUMUSD),0)
		      ,'EDW_Ceded'
				,'Premium' Vault
		      FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING WITH(NOLOCK) 
              WHERE source_key=12 and is_procede=1
			  )X



			  	SELECT XMLStagePivot.* INTO  #CededPremiumSummary FROM 
 
		(SELECT 
		       Vault,
			   Premium_Amount
			  ,Source
			  		FROM 
			#CEDEDPREMIUM
		)
		AS XMLStage 
		PIVOT(
			SUM(Premium_Amount)
			FOR Source IN ([CededSource],[EDW_Ceded])

		) AS XMLStagePivot


		--select * from #CededPremiumSummary




		
---------Audit Load differences logic for Policies----


        
          
                ;WITH AUDIT_POLICY_PREMIUM AS (
		                    SELECT 
								  SUM(ITDAMOUNT) ITDAMOUNT
								  ,LOC.CHARGETYPE
								  ,AUDIT.FILE_ID
								  ,POLICY_NMBR 
								  FROM AW_SRC.VAULT.AUDIT_DATA AUDIT
					        INNER JOIN AW_SRC.VAULT.LOCCOVLOOKUP LOC ON AUDIT.COVERAGE_ID=LOC.COVID
					             WHERE CHARGETYPE='PREMIUM' 
								   AND FILE_ID=(SELECT MAX(FILE_ID) FROM AW_SRC.VAULT.AUDIT_DATA)
					             GROUP BY LOC.CHARGETYPE
							             ,AUDIT.FILE_ID
							             ,POLICY_NMBR
					                    )

			--  SELECT * FROM AUDIT_POLICY_PREMIUM

		, COVERAGETRX_POLICY_PREM	AS(	
		                           SELECT 
		                                 SUM(COVERAGECURRENTTERMAMOUNT)  EDWAMOUNT
			                            ,TRX.POLICYNUMBER,COV.CHARGETYPE
			                             FROM AW_SRC.VAULT.TRANSACTIONS TRX
		                           INNER JOIN AW_SRC.VAULT.COVERAGETRX COV ON TRX.GENERICTRANSACTIONID=COV.TRANSACTIONID
		                                WHERE TRX.ROW_STATUS='PROCESSED' 
										  AND COV.ROW_STATUS='PROCESSED' 
										  AND COV.CHARGETYPE='PREMIUM'
		                             GROUP BY TRX.POLICYNUMBER
									         ,COV.CHARGETYPE
		                                )


		 SELECT 
		         POLICYNUMBER
				,B.CHARGETYPE
				,ITDAMOUNT
				,EDWAMOUNT
				,(ITDAMOUNT-EDWAMOUNT) DIFFERENCE 
		  INTO #AUDITDIFF
		 FROM AUDIT_POLICY_PREMIUM A
		 FULL OUTER JOIN COVERAGETRX_POLICY_PREM B
		 ON A.POLICY_NMBR=B.POLICYNUMBER
		 WHERE A.ITDAMOUNT<>B.EDWAMOUNT 
		   AND POLICY_NMBR NOT IN (SELECT  POLICY_NUMBER FROM AW_SRC.VAULT.VAULT_KNOWN_VARIANCE_DATA )

		
		

        
          
                DECLARE @html NVARCHAR(MAX);
                DECLARE @subject NVARCHAR(200);
                SET @subject = 'Vault XML stage Load audit ' + @@SERVERNAME;
                EXEC spQueryToHtmlTable @html = @html OUTPUT,
                    @query = N' select * from AW_SRC.Vault.Vault_XMLStaging_Audit where Insereteddate>(SELECT  MAX(DATEADD(DD,-3,Insereteddate)) from AW_SRC.Vault.Vault_XMLStaging_Audit)',
                    @orderBy = N'ORDER BY 1'
					--print @html

                DECLARE @html1 NVARCHAR(MAX);
                DECLARE @subject1 NVARCHAR(200);
                SET @subject1 = 'Vault XML stage Load audit ' + @@SERVERNAME;
                EXEC spQueryToHtmlTable @html = @html1 OUTPUT,
                    @query = N' select * from #PremiumSummary',
                    @orderBy = N'ORDER BY 1'
					--print @html1

               DECLARE @html2 NVARCHAR(MAX);
                DECLARE @subject2 NVARCHAR(200);
                SET @subject1 = 'Vault XML stage Load audit ' + @@SERVERNAME;
                EXEC spQueryToHtmlTable @html = @html2 OUTPUT,
                    @query = N' select * from #CededPremiumSummary',
                    @orderBy = N'ORDER BY 1'





				DECLARE @html3 NVARCHAR(MAX);
                DECLARE @subject3 NVARCHAR(200);
                SET @subject3 = 'Vault XML stage Load audit ' + @@SERVERNAME;
                EXEC spQueryToHtmlTable @html = @html3 OUTPUT,
                    @query = N' select *  from #AUDITDiff',
                    @orderBy = N'ORDER BY 1'
					--print @html2
					Declare @X nvarchar(max)

                SELECT @X =  ISNULL(@html,'No File Received')
				           + @html1   
				           + ISNULL( @html2,'') 
				           + ISNULL( @html3,'  NO MISMATCH BETWEEN POLICIES PREMIUM')
				

					 EXEC msdb.dbo.sp_send_dbmail @profile_name = 'AWACGBL_EDW',
                    @recipients = 'satish.Chappidi@awacservices.com;Sekhar.mandava@awacservices.com',
				  -- @recipients = 'Puneet.rana@awacservices.com',
                    @subject = @subject, @body = @X , @body_format = 'HTML',
                    @query_no_truncate = 1, @attach_query_result_as_file = 0
            END