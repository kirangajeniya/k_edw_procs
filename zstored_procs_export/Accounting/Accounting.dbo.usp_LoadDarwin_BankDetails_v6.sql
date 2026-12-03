-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_LoadDarwin_BankDetails_v6



CREATE PROCEDURE  [dbo].[usp_LoadDarwin_BankDetails_v6] 
AS
	/**********************************************************************************
	**     Name:     usp_LoadDarwin_BankDetails_v6
	**     Desc:    Inserts to the dbo Darwin_BankDetails_ 
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert New Darwin abnk Details 
	** This query gets a list of Bank accounts with Routing numbers laoded on Daily basis  to Sub GL
	** Transactions needed to add them to the chart of accounts via a SSIS package and text files generated  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     03/29/2018    Pavan Modem				      Initial Version
	**     04/20/2020    Pavan Modem				      update to new table ATT_PAYEE_EDW from ATT_PAYEE tables 
	**     01/10/2023    Pavan Modem				      Add  VendorContact Email 
	**********************************************************************************/

Begin Try 

	Declare @ErrorMessage varchar(2000)
			  ,@ErrorSeverity 	int 
			  ,@ErrorState	    int
			  
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0					  


DECLARE @MaxTransDate datetime
Declare @Logical_DailyDate datetime

		-----------------------------------------------------  Add Transactions  ------------------------------------------------


 --CDate(Dts.Variables("vdtLogicalDate").Value)

 select @MaxTransDate  = MAX( cast	(SUBSTRING(cast(transactiondate as varchar(8)),5,2) +  '/' +
					SUBSTRING(cast(transactiondate as varchar(8)),7,2)+ '/'  +
					SUBSTRING(cast(transactiondate as varchar(8)),1,4) 
			as smalldatetime)) 
from dbo.subledger_v6 s join
		admin.AccountingTreatment_v6 at
		on at.AccountingTreatmentID = s.AccountingTreatmentID
where at.Treatment = 'Losses' and at.SubjectArea = 'Claims'

Select @Logical_DailyDate = getdate() 

Select @Logical_DailyDate  LogicalDate,@MaxTransDate as MaxATDate

		INSERT INTO [Accounting].[dbo].[Darwin_BankDetails_v6]
--		[Accounting].[dbo].[Vendor_v6]
				   (PAYEE_CD,
				    Routing_Number 
				   ,Account_Number
				   ,Standard_Entry_Class_Code
				   ,PAYMENTMETHOD  
				   ,PostingDate 
				   ,DateAdded
				   ,Vendor_Email
				   )

			SELECT	distinct Upper(Cast('CL' + Substring(PAY.PAYEE_CD,5,8)  as char(10)))	  as PAYEE_CD,
					RDC.Routing_Number,
					RDC.Account_Number,
					RDC.Standard_Entry_Class_Code,
					RDC.PAYMENTMETHOD , 
					K2PERIOD_OF_TIME
					,Getdate()
					,CAST ( ISNULL(UPPER(v.contact_email), ' ') AS  [varchar](50))  AS Contact_email

			From			
				EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
			Inner Join		
				EDW_PREPROD.dbo.MAP_CLM_EDW MCE
			on		
				MPD.BE_ID = MCE.MSTR_PLCY_PARENT
			Left Outer Join 
				EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
			on		
				RDC.CLM_SECT_OID = MCE.BE_ID		

			INNER JOIN src_drw_db.dbo.V_EDW_CLAIM_GROSS_PAYMENTS payments
			ON MCE.CLM_MSTR_REF  = payments.CLAIMNO Collate Latin1_General_CI_AI
--			pay.payee_cd = payments.PAYEE_ID_EDW COLLATE DATABASE_DEFAULT
                     and (payments.PAYMENTMETHOD = RDC.PAYMENTMETHOD Collate Database_Default or payments.PAYMENTMETHOD=RDC.PAYMENTMETHOD Collate Database_Default) 
                                  and RDC.Routing_Number = payments.ROUTING_NUMBER Collate Database_Default 
                                   and RDC.Account_Number = payments.ACCOUNT_NUMBER Collate Database_Default
			INNER JOIN EDW_Preprod.dbo.ATT_PAYEE_EDW PAY
			ON pay.payee_cd = payments.PAYEE_ID_EDW COLLATE DATABASE_DEFAULT
			Inner Join Accounting.admin.payment_methods PM
--			LEFT Outer Join Accounting.admin.payment_methods PM
						   ON PM.description = RDC.PAYMENTMETHOD  Collate Database_Default
			Inner Join		
				EDW_PREPROD.dbo.MAP_TIME MT		
			ON		
				MT.BE_ID = RDC.POSTING_DAY__OID

 			INNER JOIN  EDW_PREPROD. dbo.LOOKUP_DRAGON_CLAIM_VENDOR  V ON
			V.PAYEE_CD = pay.PAYEE_CD


			WHERE
					K2PERIOD_OF_TIME  <= @Logical_DailyDate
				and 
					K2PERIOD_OF_TIME  > @MaxTransDate 

			   AND PAY.start_date = (Select max(start_date) from EDW_Preprod.dbo.ATT_PAYEE_EDW x1 where Pay.BE_ID = x1.BE_ID)
			   AND PAY.end_date  = (Select max(end_date) from EDW_Preprod.dbo.ATT_PAYEE_EDW x2 where Pay.BE_ID = x2.BE_ID)
			AND payments.PROCESSED_DATE = (Select max(PROCESSED_DATE) from src_drw_db.dbo.V_EDW_CLAIM_GROSS_PAYMENTS x3
where x3.PAYEE_ID_EDW COLLATE DATABASE_DEFAULT	 = payments.PAYEE_ID_EDW COLLATE DATABASE_DEFAULT	)
			  And payments.PROCESSED_DATE > '2009-06-30'	
				--and 
				--	RDC.CLM_TXN_HDR Like 'DCP%'
				--And 
				--	RDC.CLM_TXN_HDR Not Like 'DCPRI%' -- Removes CLAIM CEDED PAYMENTS which are not required into Procede
				--And 
				--	RDC.CLM_TXN_HDR Not Like 'DCPRR%'	

				And 
					MCE.CLAIM_SOURCE = 'iVOS'
				And 
					MCE.CLM_MSTR_REF <> '-9999'
				And 
					MCE.CLM_SECT <> '$NOOID'
			And PM.PullToSL = 1
			and (RDC.Routing_Number is not null or RDC.Account_Number is not null Or RDC.Standard_Entry_Class_Code is not null )
						and (RDC.Routing_Number !='' or RDC.Account_Number !='' Or RDC.Standard_Entry_Class_Code !='')
--                                         and CONVERSIONDATE> @MaxTransDate --'2018-10-31'							
End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch




