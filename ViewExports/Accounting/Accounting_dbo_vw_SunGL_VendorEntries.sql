





CREATE VIEW [dbo].[vw_SunGL_VendorEntries]


AS 


SELECT CAST(Substring(PAYEE_CD,1,10)	as CHAR(10))			 as 'Account Code'	  -- The Payee Code is varchar255 	 
	  ,CAST(' ' as CHAR(51))												 as 'Filler1'										 
      ,CAST('ACC' as CHAR(03))											 as 'Record Type'								 
      ,CAST(' ' as CHAR(10))												 as 'LookupCode'	--Spec says this is from COA -- but how can that be									 
      ,CAST(' ' as CHAR(30))												 as 'Account Description'	
      ,CAST(' ' as CHAR(01))												 as 'Account Type'	
      ,CAST(' ' as CHAR(01))												 as 'Bal\Open'	
      ,CAST(' ' as CHAR(01))												 as 'Acc Status'	
      ,CAST(' ' as CHAR(01))												 as 'Conv Code Control'	
      ,CAST(' ' as CHAR(03))												 as 'Conv Code'	
      ,CAST(' ' as CHAR(01))												 as 'Suppress Reval'	
      ,CAST(' ' as CHAR(15))												 as 'Filler2'	
      ,CAST(' ' as CHAR(20))												 as 'comments'	
      ,CAST(' ' as CHAR(01))												 as 'Filler3'	
      ,CAST(' ' as CHAR(01))												 as 'T0'	
      ,CAST(' ' as CHAR(01))												 as 'T1'	
      ,CAST(' ' as CHAR(01))												 as 'T2'	
      ,CAST(' ' as CHAR(01))												 as 'T3'	
      ,CAST(' ' as CHAR(01))												 as 'T4'	
      ,CAST(' ' as CHAR(01))												 as 'T5'	
      ,CAST(' ' as CHAR(01))												 as 'T6'	
      ,CAST(' ' as CHAR(01))												 as 'T7'	
      ,CAST(' ' as CHAR(01))												 as 'T8'	
      ,CAST(' ' as CHAR(01))												 as 'T9'	
	  ,CAST(' ' as CHAR(10))												 as 'Address Code'	
	  ,CAST(' ' as CHAR(01))												 as 'Direct Debit'	
	  ,CAST(' ' as CHAR(01))												 as 'Priority'	
	  ,CAST(' ' as CHAR(01))												 as 'Payment Method'	
	  ,CAST(' ' as CHAR(20))												 as 'Credit Limit'		
      ,CAST(' ' as CHAR(03))												 as 'Payment Days'
      ,CAST(' ' as CHAR(01))												 as 'Payment Days-Month'     	
     ,CAST(' ' as CHAR(03))												     as 'Discount 1-Days'    
     ,CAST(' ' as CHAR(07))												     as 'Discount 1'    
     ,CAST(' ' as CHAR(07))												     as 'Discount 2'     
     ,CAST(' ' as CHAR(78))												     as 'Filler4'     
	 ,CAST(' ' as CHAR(20))												     as 'Tax Code'     
	 ,CAST(' ' as CHAR(15))												     as 'Analysis Code 0'     
	 ,CAST(' ' as CHAR(15))												     as 'Analysis Code 1'   
	 ,CAST(' ' as CHAR(15))												     as 'Analysis Code 2'   
	 ,CAST(' ' as CHAR(15))												     as 'Analysis Code 3'   
	 ,CAST(' ' as CHAR(15))												     as 'Analysis Code 4'   
	 ,CAST(' ' as CHAR(15))												     as 'Analysis Code 5'   
	 ,CAST(' ' as CHAR(15))												     as 'Analysis Code 6'   
	 ,CAST(' ' as CHAR(15))												     as 'Analysis Code 7'   
	 ,CAST(' ' as CHAR(15))												     as 'Analysis Code 8'   
	 ,CAST(' ' as CHAR(15))												     as 'Analysis Code 9'         
	 ,CAST(' ' as CHAR(64))												     as 'Filler5'       
 	 ,CAST(' ' as CHAR(05))												     as 'Data Access Group'     
 	 ,CAST(' ' as CHAR(05))												     as 'Filler6'     
 	 ,CAST(' ' as CHAR(01))												     as 'Immediate Settlement' 
 	 ,CAST(' ' as CHAR(10))												     as 'Link Account Code'  
 	 ,CAST(' ' as CHAR(05))												     as 'Default Bank Subcode'           
     ,CAST(' ' as CHAR(25))												     as 'SubjectArea'	
	 ,CAST(' ' as CHAR(07))												     as 'Period'	
	 ,CAST(' ' as CHAR(02))												     as 'FileSuffix'	
	 ,CAST(' ' as CHAR(25))												     as 'LegalEntity'	  
FROM
        EDW_PREPROD.dbo.ATT_PAYEE PAY   
INNER JOIN
       EDW_PREPROD.dbo.MAP_CLM_EDW MCE							
              ON  MCE.BE_ID  =  PAY.BE_ID COLLATE Latin1_General_CI_AS
WHERE
       MCE.CLM_MSTR_REF <> '-9999'
       AND   PAY.PAYEE_CD <> '-9999'
       AND MCE.CLM_SECT <> '$NOOID'
       AND MCE.CLAIM_SOURCE ='iVos'
       AND PAY.END_DATE = '12/31/9999'  --all possible claims - will be changed to onlyclaims for today         
	   AND  PAY.PAYEE_CD  not IN  -- use this to validate that the vendor is not already in the chart of accounts 
				(SELECT
					CAST(Substring(PAYEE_CD,1,10)	as CHAR(10))  COLLATE SQL_Latin1_General_CP1_CI_AS         -- This is iVos PAYEE_CD --  LookupCode	Char(10)  - first 10 characters of vendor name??
					FROM SRC_SUN_DB.dbo.SSRFACC  -- Sun Chart of Accounts
					WHERE 
							ACCNT_TYPE COLLATE SQL_Latin1_General_CP1_CI_AS = 'C' )





