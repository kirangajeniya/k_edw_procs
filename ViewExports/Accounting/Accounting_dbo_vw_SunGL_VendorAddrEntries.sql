








CREATE VIEW [dbo].[vw_SunGL_VendorAddrEntries]


AS 


SELECT CAST(Substring(PAYEE_CD,1,10)	as CHAR(10))			 as 'Account Code'	  
	  ,CAST(' ' as CHAR(51))												 as 'Filler1'										 
      ,CAST('ADD' as CHAR(03))											 as 'Record Type'								 
      ,CAST(' ' as CHAR(10))												 as 'LookupCode'	 
      ,CAST(Convert(char(08),PAY.[START_DATE],112) as CHAR(08))	 as 'Create Date'	  			 
      ,CAST(Substring(PAYEE_ADDR,1,30)		      as CHAR(30))	  as 'Payee Addr Line1'	--Name line 1
      ,Cast(' ' as char(05))                                                    as 'filler3'  						 
      ,CAST(Substring(PAYEE_ADDR_LN_1,1,30)    as CHAR(30))	  as 'Payee Addr Line2'	 --Name line 2
      ,Cast(' ' as char(05))                                                    as 'filler4'  							 
      ,CAST(Substring(PAYEE_ADDR_LN_2,1,35)    as CHAR(35))	  as 'Payee Addr Line3'	  								 
      ,CAST(Substring(PAYEE_ADDR_LN_3,1,35)    as CHAR(35))	  as 'Payee Addr Line4'	 									 
      ,CAST(Substring(PAYEE_ADDR_LN_4,1,35)    as CHAR(35))	  as 'Payee Addr Line5'	  								    
      ,CAST(Substring(PAYEE_ADDR_LN_5,1,35)    as CHAR(35))	  as 'Payee Addr Line6'	 						    
      ,CAST(Substring(PAYEE_PHONE_NBR,1,15)    as CHAR(15))  as 'Payee PhoneNumber'	 								    
	  ,CAST(' ' as CHAR(15))												  as 'Payee Contact'	
      ,CAST(Substring(PAYEE_FAX_NBR,1,15)        as CHAR(15)) as 'Payee FaxNumber'	  							      
	  ,CAST(' ' as CHAR(30))												  as 'Payee Comment1'	
	  ,CAST(' ' as CHAR(03))												  as 'Filler2'	
	  ,CAST(' ' as CHAR(30))												  as 'Payee Comment2'	
	  ,CAST(' ' as CHAR(25))												  as 'SubjectArea'	
	  ,CAST(' ' as CHAR(07))												  as 'Period'	
	  ,CAST(' ' as CHAR(02))												  as 'FileSuffix'	
	  ,CAST(' ' as CHAR(25))												  as 'LegalEntity'	  
FROM
        EDW_Preprod.dbo.ATT_PAYEE PAY   
INNER JOIN
       EDW_Preprod.dbo.MAP_CLM_EDW MCE							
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








