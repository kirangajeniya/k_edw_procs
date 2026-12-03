-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Vendor_DRW_Load_Full



CREATE Procedure [dbo].[usp_Vendor_DRW_Load_Full] 
AS
	/**********************************************************************************
	**     Name:     usp_Vendor_DRW_Load_Full
	**     Desc:    Inserts to the dbo Vendor table for all periods  
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert New Darwin vendors to the Accounting Database dbo.Vendors table
	** This query gets a list of vendors that donot exist in the SunGL Chart of Accounts and creates the
	** Transactions needed to add them to the chart of accounts via a SSIS package and text files generated  
	** ----------------------------------------------------------------------------------------  
	**   Tables:
	**	   EDW_Preprod.dbo.ATT_PAYEE              
	**	   SRC_DRW_DB.dbo.V_EDW_CLAIM_PAYEE 
	**     src_drw_db.dbo.V_EDW_CLAIM_GROSS_PAYMENTS 
	**     DM_DataStandard.SunGL.LegalEntityMap                        
	**     SRC_SUN_DB.dbo.SSRFACC 
	**     SRC_SUN_DB.dbo.SSRFADD  
	**
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     03/29/2010    CJ				      Initial Version
	**	   04/21/2011	 Vikram Bade		  Cleaned up and added to Subversion
	**	   05/24/2011	 Vikram Bade		  Applied the filter based on Payment Method
	**										  Deleted Long Commented out Code to clean up the Procedure.
	**										  Increased the length of Address 2 and 3 from 30 to 35 Chars
	**	   10/27/2011	 Vikram Bade		  Updated the Payment_Methods Query to change column Name from Active to PullToSL
	**	   12/08/2014	 Darshan Patel		  Uppercase for AddrLine 1,2 and 3.
	**********************************************************************************/

Begin Try 

	Declare @ErrorMessage varchar(2000)
			  ,@ErrorSeverity 	int 
			  ,@ErrorState	    int
			  
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0					  

		-----------------------------------------------------  Add Transactions  ------------------------------------------------

		INSERT INTO [Accounting].[dbo].[Vendor]
				   ([Period]        
				   ,[AccountCode]
				   ,[Vendor_ID]
				   ,[AddrLine1]
				   ,[AddrLine2]
				   ,[AddrLine3]
				   ,[AddrLine4]
				   ,[AddrLine5]
				   ,[AddrLine6]
				   ,[PhoneNumber]
				   ,[FaxNumber]
				   ,[AccountDescription]
				   ,[TaxCode]
				   ,[AnalysisCode0]
				   ,[AnalysisCode1]
				   ,[AnalysisCode2]
				   ,[AnalysisCode3]
				   ,[AnalysisCode4]
				   ,[AnalysisCode5]
				   ,[AnalysisCode6]
				   ,[AnalysisCode7]
				   ,[AnalysisCode8]
				   ,[AnalysisCode9]
				   ,[LegalEntity]
				   ,[SourceLegalEntity] 
				   ,[FileSuffix]
				   ,[Payee_ID]
				   ,[ActivityInd] 
				   ,[VendorCreatedDate] 
				   )
		SELECT Distinct
					Cast(Datepart(year,dbo.GetLastDateMonth(cast(payments.PROCESSED_DATE as datetime))) as Char(04))  + '0' +	
						REPLICATE('0',2 - LEN(Datepart(month,payments.PROCESSED_DATE))) +  
						Cast(Datepart(month,payments.PROCESSED_DATE) as char(02))  as 'Period'
			  ,Upper(Cast('CL' + Substring(PAY.PAYEE_CD,5,8)  as char(10)))				as 'AccountCode' 	
			  ,Cast(V.VENDOR_ID as varchar(10))													as 'Vendor_ID'						 
			  ,replace(upper(Case  when substring(v.Name1,1,1) = '&' then cast(' &' + substring(v.Name1,2,30) as varchar(30))
						when CAST(v.Name1	as Varchar(30)) = 'Uncoded' then ' ' 	
					  else CAST(v.Name1	as Varchar(30)) 
				End	)	,',','')																					as 'AddrLine1'	 						 
			  ,replace(upper(Case  when substring(v.Name2,1,1) = '&' then cast(' &' + substring(v.Name2,2,29) as varchar(30))
					   when CAST(v.Name2	as varchar(35))	= 'Uncoded' then  ' '
					   when CAST(v.Name2	as varchar(35))	is Null then  ' '
					   Else  CAST(v.Name2	as varchar(35))	
				End	),',','')																					as 'AddrLine2'	 							 
			 ,replace(upper(Case when substring(v.Name3,1,1) = '&' then Cast(' &' + substring(v.Name3,2,29) as varchar(30))
					  when CAST(v.Name3	as varchar(35))	= 'Uncoded' then  ' '
					  when CAST(v.Name3	as varchar(35))	is Null then  ' '
					   Else  CAST(v.Name3	as varchar(35))	
				End	),',','')																						as 'AddrLine3'	 			  								 
			  ,Case when substring(v.ADDRESS1,1,1) = '&' then Cast(' &' + substring(v.ADDRESS1,2,29) as varchar(30))
					   when CAST(v.ADDRESS1	as varchar(35)) = 'Uncoded' then ' '
					   when CAST(v.ADDRESS1	 as varchar(35)) is Null then ' '				
						else CAST(v.ADDRESS1	as varchar(35)) 	
      			End																							as 'AddrLine4'	 									 
			  ,Case when substring(v.ADDRESS2,1,1) = '&' then Cast(' &' + substring(v.ADDRESS2,2,29) as varchar(30)) 
					   when CAST(v.ADDRESS2	 as varchar(35))  = 'Uncoded' then ' ' 	
					   when CAST(v.ADDRESS2	 as varchar(35))  is Null then ' ' 		
      					else CAST(v.ADDRESS2	 as varchar(35)) 
      			end																							as 'AddrLine5'	  								    
			  ,CAST(v.CITY as varchar(22)) + ', ' + 
			   CAST(v.STATE_CODE as varchar(02)) + '  ' +		
			   Case when substring(CAST(v.ZIP_CODE as varchar(09)), 6,3) = '000' 
						then Substring(v.Zip_Code,1,5) + '   ' 
					  when len(CAST(v.ZIP_CODE as varchar(09))) = 9 
								then Substring(CAST(v.ZIP_CODE as varchar(09)), 1,5) + '-' +   
									   Substring(CAST(v.ZIP_CODE as varchar(09)), 6,4)   
					  Else CAST(v.ZIP_CODE as varchar(09))  	
				end		 																					as 'AddrLine6'	 					
			  ,Case when CAST(PAYEE_PHONE_NBR    as varchar(255))	 = 'Uncoded' then ' ' 
					  when CAST(PAYEE_PHONE_NBR    as varchar(255))	 is Null then ' ' 
       				  else   CAST(PAYEE_PHONE_NBR    as varchar(255))			
			   end																					  	as 'PhoneNumber'	 								    
			  ,Case when CAST(PAYEE_FAX_NBR        as varchar(255))	 = 'Uncoded' then ' ' 
					   when CAST(PAYEE_FAX_NBR        as varchar(255))	 is Null then ' ' 
						else CAST(PAYEE_FAX_NBR        as varchar(255))
      			end																					as 'FaxNumber'	  							      
			  ,CAST(v.Address1					      as varchar(255))					as 'AccountDescription'	
  			  ,Case when CAST(V.TAX_ID as CHAR(20)) = 'Uncoded' then  ' '
  					   when CAST(V.TAX_ID as CHAR(20)) is Null then  ' '	
  						Else CAST(V.TAX_ID as CHAR(20))
  				End																				     as 'TaxCode'  
			  ,CAST('6600' as CHAR(15))													     as 'AnalysisCode0'     
			 ,CAST(' ' as CHAR(15))															     as 'AnalysisCode1'   
			 ,CAST(' ' as CHAR(15))															     as 'AnalysisCode2'   
			 ,CAST(' ' as CHAR(15))															     as 'AnalysisCode3'   
			 ,CAST(' ' as CHAR(15))															     as 'AnalysisCode4'   
			 ,CAST(' ' as CHAR(15))															     as 'AnalysisCode5'   
			 ,CAST(' ' as CHAR(15))															     as 'AnalysisCode6'   
			 ,CAST(' ' as CHAR(15))															     as 'AnalysisCode7'   
			 ,CAST(' ' as CHAR(15))															     as 'AnalysisCode8'   
			 ,CAST('Y              ' as CHAR(15))											     as 'AnalysisCode9'    
			 ,legal.LegalEntityCode                             									 as 'LegalEntity'	 
			 ,payments.Carrier																	 as 'SourceLegalEntity'
			  ,CAST('COA ' as CHAR(03))														 as 'FileSuffix'
			  ,PAY.PAYEE_CD																		 as 'Payee_ID'
			  ,'A'                                                                                       as 'ActivityInd'
			  ,PAY.START_DATE                                                                  as 'VendorCreatedDate' 
		From	 EDW_Preprod.dbo.ATT_PAYEE PAY              
		  join  SRC_DRW_DB.dbo.V_EDW_CLAIM_PAYEE v
						 ON REPLACE(PAY.PAYEE_CD,'DRPY','') = v.PAYEE_ID COLLATE DATABASE_DEFAULT
		  join 	 src_drw_db.dbo.V_EDW_CLAIM_GROSS_PAYMENTS payments
						 on pay.payee_cd = payments.PAYEE_ID_EDW COLLATE DATABASE_DEFAULT
		  join DM_DataStandard.SunGL.LegalEntityMap legal                      -- <= add this to map legal Legal Entity
						 ON legal.EdwLegalEntityCode = payments.Carrier COLLATE DATABASE_DEFAULT  				
		  Where PAY.start_date = (Select max(start_date) from EDW_Preprod.dbo.ATT_PAYEE x1 where Pay.BE_ID = x1.BE_ID)
			  and PAY.end_date  = (Select max(end_date) from EDW_Preprod.dbo.ATT_PAYEE x2 where Pay.BE_ID = x2.BE_ID)
			  and payments.PROCESSED_DATE = (Select max(PROCESSED_DATE) from src_drw_db.dbo.V_EDW_CLAIM_GROSS_PAYMENTS x3
																										 where x3.PAYEE_ID_EDW COLLATE DATABASE_DEFAULT	 = payments.PAYEE_ID_EDW COLLATE DATABASE_DEFAULT	)
			  And payments.PROCESSED_DATE > '2009-06-30'	
			  --New Filter based on Payment Method Applied
			  And payments.PaymentMethod in (Select Description From Accounting.[admin].[payment_methods] Where PullToSL =1) 
			  And payments.PaymentMethod  not in ('T&E Reimbursement')
			  And Upper(Cast('CL' + Substring(PAY.PAYEE_CD,5,8)  as char(10)))   not IN  -- vendor is not already in the SUN chart of accounts 
											(SELECT [ACCNT_CODE]  COLLATE database_default       -- This is iVos PAYEE_CD 
												FROM SRC_SUN_DB.dbo.SSRFACC  -- Sun Chart of Accounts
											  WHERE ACCNT_TYPE COLLATE SQL_Latin1_General_CP1_CI_AS = 'C' )
		Order by
							Cast(Datepart(year,dbo.GetLastDateMonth(cast(payments.PROCESSED_DATE as datetime))) as Char(04))  + '0' +	
							 REPLICATE('0',2 - LEN(Datepart(month,payments.PROCESSED_DATE))) +  
							 Cast(Datepart(month,payments.PROCESSED_DATE) as char(02))  
							,Upper(Cast('CL' + Substring(PAY.PAYEE_CD,5,8)  as char(10))) 	
							,Cast(V.VENDOR_ID as varchar(10))		
							
End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch


