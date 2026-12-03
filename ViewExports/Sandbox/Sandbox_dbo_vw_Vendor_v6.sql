--sp_helptext '[dbo].[vw_Vendor_v6]'






CREATE  View [dbo].[vw_Vendor_v6] 

AS

/**********************************************************************************

**     Name:   [dbo].[vw_Vendor] 

**     Desc:    View to get the Vendor data from Vendor Table for Extract Generation

** 

**		Used By SSIS package PKG_ETL_SUNGL_VendorEntries.dtsx to generate Vendor Extracts

**

**     Date:         Author:              Description:

**     ----------    ------------         -------------------------------------

										  Initial Version

**	   05/24/2011	VB					  Altered the View to HardCode "Y" for 'Suppress Reval'	and T8 Columns

**										  Increased the length of Address 2 and 3 from 30 to 35 Chars

**********************************************************************************/



	SELECT 	Distinct 

		 [Period]																				 as 'Period'

		  ,[ActivityInd]                                                                     as 'Activity'

		  ,[AccountCode]																	 as 'Account Code' 	

 		  ,CAST(' ' as CHAR(51))														 as 'Filler1'										 

		  ,CAST('ADD' as CHAR(03))													 as 'Record Type'		

		  ,Cast(VENDOR_ID as Char(255))											 as 'Vendor_ID'		

		  ,CONVERT(varchar(08),VendorCreatedDate,112)                         as 'Create Date'      				 

		  ,CAST(VENDOR_ID as CHAR(10))											 as 'LookupCode'	

		  ,Case when AddrLine1 is null then cast(' ' as char(30)) 

					else cast(Substring(AddrLine1,1,30) as char(30))		

			end																				 as 'Payee Addr Line1'	

		  ,CAST(' ' as CHAR(05))														 as 'Filler11'	 						 

		  ,Case when AddrLine2 is null then cast(' ' as char(35)) 

					else cast(Substring(AddrLine2,1,35) as char(35))		

			end																				 as 'Payee Addr Line2'	

		  ,CAST(' ' as CHAR(05))														 as 'Filler12'	 		 							 

		   ,Case when AddrLine3 is null then cast(' ' as char(35)) 

					else cast(Substring(AddrLine3,1,35) as char(35))		

			end																				 as 'Payee Addr Line3'	

		  ,CAST(' ' as CHAR(05))														 as 'Filler13'	 		  								 

		  ,Case when AddrLine4 is null then cast(' ' as char(35)) 

					else cast(Substring(AddrLine4,1,35) as char(35))		

			end																				 as 'Payee Addr Line4'	 									 

		  ,Case when AddrLine5 is null then cast(' ' as char(35)) 

					else cast(Substring(AddrLine5,1,35) as char(35))		

			end																				 as 'Payee Addr Line5'	  								    

		   ,Case when AddrLine6 is null then cast(' ' as char(35)) 

					else cast(Substring(AddrLine6,1,35) as char(35))		

			end																				 as 'Payee Addr Line6'	 						    

		  ,Case when PhoneNumber is Null then cast(' ' as char(15))

					else cast(PhoneNumber as char(15))  

			end																		         as 'Payee PhoneNumber'	 								    

		  ,CAST(' ' as CHAR(15))														 as 'Payee Contact'	

		  ,Case when FaxNumber is Null then cast(' ' as char(15))

					else cast(FaxNumber as char(15))  

			end																		         as 'Payee FaxNumber'	 				

		  ,CAST(' ' as CHAR(30))														 as 'Payee Comment1'	

		  ,CAST(' ' as CHAR(01))														 as 'Filler2'	

		  ,CAST(' ' as CHAR(30))														 as 'Payee Comment2'	

		  ,CAST(' ' as CHAR(51))														 as 'Filler3'										 

		  ,CAST('ACC' as CHAR(03)) 													 as 'Record Type2'								 

		  ,Case when AccountDescription is Null then cast(' ' as Char(30))

					else Cast(AccountDescription as Char(30))			 

			end																	   		    as 'Account Description'	

		  ,CAST('C ' as CHAR(01))														 as 'Account Type'	

		  ,CAST('O' as CHAR(01))														 as 'Bal\Open'	

		  ,CAST(' ' as CHAR(01))														 as 'Acc Status'	

		  ,CAST('  ' as CHAR(01))														 as 'Conv Code Control'	

		  ,CAST('   ' as CHAR(03))	    												 as 'Conv Code'	

		  ,CAST('Y' as CHAR(01))														 as 'Suppress Reval'	

		  ,CAST(' ' as CHAR(48))														 as 'Filler4'	

		  ,CAST(' ' as CHAR(20))														 as 'comments'	

		  ,CAST(' ' as CHAR(01))														 as 'Filler5'	

		  ,CAST(' ' as CHAR(01))														 as 'T0'	

		  ,CAST(' ' as CHAR(01))														 as 'T1'	

		  ,CAST(' ' as CHAR(01))														 as 'T2'	

		  ,CAST(' ' as CHAR(01))														 as 'T3'	

		  ,CAST(' ' as CHAR(01))														 as 'T4'	

		  ,CAST(' ' as CHAR(01))														 as 'T5'	

		  ,CAST(' ' as CHAR(01))														 as 'T6'	

		  ,CAST(' ' as CHAR(01))														 as 'T7'	

		  ,CAST('Y' as CHAR(01))														 as 'T8'	

		  ,CAST(' ' as CHAR(01))														 as 'T9'	

		  ,CAST('COA' as CHAR(08))													 as 'Address Code'	

		  ,CAST(' ' as CHAR(01))														 as 'Direct Debit'	

		  ,CAST(' ' as CHAR(01))														 as 'Priority'	

		  ,CAST(' ' as CHAR(01))														 as 'Payment Method'	

		  ,CAST(' ' as CHAR(20))														 as 'Credit Limit'		

		  ,CAST(' ' as CHAR(03))														 as 'Payment Days'

		  ,CAST(' ' as CHAR(01))														 as 'Payment Days-Month'     	

		 ,CAST(' ' as CHAR(03))															 as 'Discount 1-Days'    

		 ,CAST(' ' as CHAR(07))															 as 'Discount 1'    

		 ,CAST(' ' as CHAR(07))															 as 'Discount 2'     

		 ,CAST(' ' as CHAR(63))  														 as 'Filler6'     

		 ,Case when TaxCode is Null then Cast(' ' as char(20)) 

				 else  Cast(TaxCode as char(20))  

		  end								                                                     as 'Tax Code'     

		 ,Case when AnalysisCode0 is Null then cast(' ' as  char(15))

				 else cast(AnalysisCode0 as char(15))                             

		  end																					 as 'Analysis Code 0'  

		  ,Case when AnalysisCode1 is Null then cast(' ' as  char(15))

				 else cast(AnalysisCode1 as char(15))                              

		  end		    																		as 'Analysis Code 1'  

		  ,Case when AnalysisCode2 is Null then cast(' ' as  char(15))

				 else cast(AnalysisCode2 as char(15))                             

		  end		    																		 as 'Analysis Code 2' 

		  ,Case when AnalysisCode3 is Null then cast(' ' as  char(15))

				 else cast(AnalysisCode3 as char(15))                                

		  end		    		   		   														as 'Analysis Code 3' 

		  ,Case when AnalysisCode4 is Null then cast(' ' as  char(15))

				 else cast(AnalysisCode4 as char(15))                                 

		  end																					as 'Analysis Code 4'   

		  ,Case when AnalysisCode5 is Null then cast(' ' as  char(15))

				 else cast(AnalysisCode5 as char(15))                              

		  end																					 as 'Analysis Code 5'  

		  ,Case when AnalysisCode6 is Null then cast(' ' as  char(15))

				 else cast(AnalysisCode6 as char(15))                              		   

		  end																					 as 'Analysis Code 6'    

		  ,Case when AnalysisCode7 is Null then cast(' ' as  char(15))

				 else cast(AnalysisCode7 as char(15))                                

   		  end																					 as 'Analysis Code 7'  

		  ,Case when AnalysisCode8 is Null then cast(' ' as  char(15))

				 else cast(AnalysisCode8 as char(15))                              

		  end																					 as 'Analysis Code 8'    

		  ,Case when AnalysisCode9 is Null then cast(' ' as  char(15))

				 else cast(AnalysisCode9 as char(15))                               

		  end																					 as 'Analysis Code 9'   

		 ,CAST(' ' as CHAR(64))															 as 'Filler7'       

 		 ,CAST(' ' as CHAR(05))															 as 'Data Access Group'     

 		 ,CAST(' ' as CHAR(05))															 as 'Filler8'     

 		 ,CAST(' ' as CHAR(01))															 as 'Immediate Settlement' 

 		 ,CAST(' ' as CHAR(10))															 as 'Link Account Code'  

 		 ,CAST(' ' as CHAR(05))															 as 'Default Bank Subcode'   

 		 ,CAST(' ' as CHAR(25))  														 as 'Filler9'

 		 ,CAST(' ' as CHAR(01))  														 as 'Filler10' 

 		 ,CAST(' ' as char(18))                                                           as 'Filler15' 

 		 ,CAST(' ' as char(48))                                                           as 'Filler16'   

		 ,[LegalEntity]	 -- <= and this to get SunGL's version of Legal Entity If this is null (it shouldn't be) we should fail the package																											 

		 ,[FileSuffix]

		 , cast (ISNULL(CITY, ' ') as char(50))   as City

		 ,Cast (ISNULL([State_Code], ' ') as char(50)) as State_Code

		 ,Cast (ISNULL([Zip_Code], ' ') as char(20)) as Zip_Code

		 ,[MBU]

		  From	dbo.Vendor_v6

	Where  (Vendor_ID not in ('5138', '5442', '4836', '5243', '4467','3900')) -- Test Vendor in production

	Or (  MBU+accountcode	  not IN  -- use this to validate that the vendor is not already in the chart of accounts 

					(select MBU+ ACNT_CODE from accounting.dbo.v_existing_vender_acnt where  ACNT_TYPE = 1 ))

	Or ([AccountCode]	  IN  -- use this to validate that the vendor is not already in the chart of accounts 	

			(SELECT [ACNT_CODE]  COLLATE database_default       -- This is iVos PAYEE_CD --  LookupCode	Char(10)  - first 10 characters of vendor name??

					  FROM accounting.dbo.v_existing_vender_acnt  facc -- Sun Chart of Accounts

					   join   accounting.dbo.v_existing_vender_add  fadd -- Sun chart of Accounts Address Records

						on facc.MBU = fadd.MBU

						and facc.[Lookup] = fadd.[Lookup] 

					  WHERE ACNT_TYPE  = 1 

					  and (fadd.addr_Line_1 <> AddrLine1 

							or   fadd.addr_Line_2 <> AddrLine2 

							or   fadd.addr_Line_3 <> AddrLine3 

							or   fadd.addr_Line_4 <> AddrLine4

							or   fadd.addr_Line_5 <> AddrLine5 

							or   fadd.Town_City   <> City

							or   fadd.[State]     <>State_code

							or   fadd.Post_code   <>Zip_code )))

	 Group by

		   Period

		  ,ActivityInd 

		  , AccountCode																	  

 		  ,VENDOR_ID 

 		  ,VendorCreatedDate

		  ,AddrLine1	 						 

		  ,AddrLine2	 							 

		  ,AddrLine3  								 

		  ,AddrLine4 								 

		  ,AddrLine5 							    

		  ,AddrLine6 						    

		  ,PhoneNumber 							    

		  ,FaxNumber 					      

		  ,AccountDescription

		 ,TaxCode  

		 ,AnalysisCode0                                                                  

		 ,AnalysisCode1                                                                     

		 ,AnalysisCode2                                                                   

		 ,AnalysisCode3                                                                 

		 ,AnalysisCode4                                                                  

		 ,AnalysisCode5                                                                      

		 ,AnalysisCode6                                                                        

		 ,AnalysisCode7																	     

		 ,AnalysisCode8                                                                       

		 ,AnalysisCode9                                                            

		 ,[LegalEntity]																												 

		 ,[FileSuffix]

		 ,[City]

		 ,[State_Code]

		 ,[Zip_Code]

		 ,[MBU]








