-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Load_eBaoNA_BankDetails




CREATE   PROCEDURE  [dbo].[usp_Load_eBaoNA_BankDetails]
AS
	/**********************************************************************************
	**     Name:     usp_Load_eBaoNA_BankDetails
	**     Desc:    Inserts to the dbo eBaoNA_BankDetails
	** ----------------------------------------------------------------------------------------
	** Use this procedure to Insert New eBaoNA bank Details 
	** This query gets a list of Bank accounts with Routing numbers laoded on Daily basis  to Sub GL
	** Transactions needed to add them to the chart of accounts via a SSIS package and text files generated  
	** ----------------------------------------------------------------------------------------  
	**     Date:         Author:              Description:
	**     ----------    ------------         -------------------------------------
	**     08/08/2025    Sonal Pathak		  Initial Version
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

 select @MaxTransDate  = ISNULL(MAX( cast	(SUBSTRING(cast(transactiondate as varchar(8)),5,2) +  '/' +
					SUBSTRING(cast(transactiondate as varchar(8)),7,2)+ '/'  +
					SUBSTRING(cast(transactiondate as varchar(8)),1,4) 
			as smalldatetime)), '2025-09-01')
from dbo.subledger_v6 s join
		admin.AccountingTreatment_v6 at
		on at.AccountingTreatmentID = s.AccountingTreatmentID
where at.Treatment = 'Losses' and at.SubjectArea = 'Claims'
and s.SourceSystem = 'eBao NA'

Select @Logical_DailyDate = getdate() 

;with cte_payments AS
(
	select CONCAT_WS('-',CAST(CLAIM.claim_no AS VARCHAR),CAST(SUBCLAIM.seq_no AS VARCHAR),CAST(SUBCLAIM.insured_id_two AS VARCHAR)) AS SEC_CD,
		LEFT(PAYMODE.pay_mode_code, 25) AS PAYMENTMETHOD,
		UPPER(CASE SETTLE_PAYEE.delivery_type WHEN '1' THEN 'Mail'
			WHEN '2' THEN 'Express Mail'
			WHEN '3' THEN 'Return to Examiner'
			WHEN '4' THEN 'Wire'
			WHEN '5' THEN 'Fedwire'
			WHEN '6' THEN 'ACH'
			WHEN '7' THEN 'SWIFT'
			WHEN '8' THEN 'Rush Wire'
			ELSE SETTLE_PAYEE.delivery_type 
		END) AS PAYMENTDELIVERYTYPE,
		SETTLE_PAYEE.routing_number as ROUTING_NUMBER,
		SETTLE_PAYEE.account_no as ACCOUNT_NUMBER,
		CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR(30))+'_'+FORMAT(SETTLE_PAYEE.region_source,'00','en-US')  AS PAYEE_CD,
		SETTLE_PAYEE.to_email,
		CONCAT_WS('-','SET',
					CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR),
					CAST(SUBCLAIM.object_id AS VARCHAR),
					CAST(CASE
							WHEN RESERVE_TYPE.CLAIM_TYPE_CODE IS NULL OR RESERVE_TYPE.EXPENSE_FLAG IS NULL
								THEN 'NULLVAL'
							WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SAL' AND RESERVE_TYPE.EXPENSE_FLAG = 'N'
								THEN 'SAL'
							WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SAL' AND RESERVE_TYPE.EXPENSE_FLAG = 'Y'
								THEN 'SALEXP'
							WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SUB' AND RESERVE_TYPE.EXPENSE_FLAG = 'N'
								THEN 'SUB'
							WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SUB' AND RESERVE_TYPE.EXPENSE_FLAG = 'Y'
								THEN 'SUBEXP'
							WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'LOS' AND RESERVE_TYPE.EXPENSE_FLAG = 'N'
								THEN 'IND'
							WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'LOS' AND RESERVE_TYPE.EXPENSE_FLAG = 'Y'
								THEN 'EXP'
							ELSE
								'NULLVAL'
							END AS VARCHAR),
					CAST(SETTLE_ITEM.settle_item_id AS VARCHAR),
					CAST(ITEM.item_id AS VARCHAR)
			) AS CLM_TRN_HDR_CD
	FROM AW_SRC.eBao_na.claim_t_clm_case AS CLAIM
	LEFT JOIN AW_SRC.eBao_na.claim_t_clm_object AS SUBCLAIM
		ON SUBCLAIM.case_id = CLAIM.case_id
		AND SUBCLAIM.region_source = CLAIM.region_source
	LEFT JOIN AW_SRC.eBao_na.claim_t_clm_item AS ITEM
		ON SUBCLAIM.object_id = ITEM.object_id
		AND SUBCLAIM.region_source = ITEM.region_source
	LEFT JOIN AW_SRC.eBao_na.claim_t_clm_settle AS SETTLE
		ON SETTLE.case_id = CLAIM.case_id
		AND SETTLE.region_source = CLAIM.region_source
	LEFT JOIN AW_SRC.eBao_na.claim_t_clm_settle_payee AS SETTLE_PAYEE
		ON SETTLE_PAYEE.settle_id = SETTLE.settle_id
		AND SETTLE_PAYEE.region_source = SETTLE.region_source
	LEFT JOIN AW_SRC.eBao_na.claim_t_clm_settle_item AS SETTLE_ITEM
		ON SETTLE_ITEM.settle_payee_id = SETTLE_PAYEE.settle_payee_id
		   AND ITEM.item_id = SETTLE_ITEM.item_id
		   AND ITEM.region_source = SETTLE_ITEM.region_source
	LEFT JOIN AW_SRC.eBao_na.claim_t_clm_reserve_type AS RESERVE_TYPE
		ON RESERVE_TYPE.reserve_type_code = SETTLE_ITEM.reserve_type
		AND RESERVE_TYPE.region_source = SETTLE_ITEM.region_source
	LEFT JOIN AW_SRC.eBao_na.claim_t_pub_pay_mode AS PAYMODE 
		ON PAYMODE.pay_mode_id = try_convert(numeric(10, 0), SETTLE_PAYEE.pay_mode)
		AND PAYMODE.region_source = SETTLE_PAYEE.region_source
	WHERE SUBCLAIM.status_code IS NOT NULL
			AND UPPER(SUBCLAIM.status_code) NOT IN ( 'FNOL', 'REJECT','REJECTED' )
			AND SETTLE.settlement_no IS NOT NULL
),
cte_payments_with_method AS
(
	select SEC_CD,
		PAYMENTMETHOD,
		PAYMENTDELIVERYTYPE,
		ROUTING_NUMBER,
		ACCOUNT_NUMBER,
		PAYEE_CD,
		to_email,
		CLM_TRN_HDR_CD,
	   CASE WHEN LEN(ISNULL(PAYMENTDELIVERYTYPE, '')) > 0 THEN PAYMENTDELIVERYTYPE
			ELSE CASE PAYMENTMETHOD WHEN 'AUTO_CLEARING_HOUSE' THEN 'ACH'
				WHEN 'REVERSE_COPY' THEN 'Reverse/Copy'
				WHEN 'T&E_REIMBURSEMENT' THEN 'T&E Reimbursement'
				ELSE PAYMENTMETHOD END END
	   AS PAYMENTMETHOD_SUBLEDGER
	FROM cte_payments
)
		INSERT INTO [Accounting].[dbo].[eBaoNA_BankDetails]
--		[Accounting].[dbo].[Vendor_v6]
				   (PAYEE_CD,
				    Routing_Number 
				   ,Account_Number
				   ,Standard_Entry_Class_Code
				   ,PAYMENTMETHOD  
				   ,PostingDate 
				   ,DateAdded
				   ,Vendor_Email
				   ,Bankname
				   )

			SELECT	distinct Upper(Cast('CL' + Substring(PAY.PAYEE_CD,5,8)  as char(10)))	  as PAYEE_CD,
					RDC.Routing_Number,
					RDC.Account_Number,
					'PPD' as Standard_Entry_Class_Code,
					payments.PAYMENTMETHOD_SUBLEDGER as PAYMENTMETHOD, 
					K2PERIOD_OF_TIME as PostingDate
					,Getdate() as DateAdded
					,CAST ( ISNULL(UPPER(payments.to_email), ' ') AS  [varchar](50))  AS Contact_email
					--,substring(rtrim(ltrim(replace(upper(Case  when substring(v.Name1,1,1) = '&' then cast(' &' + substring(v.Name1,2,30) as varchar(30))
					--			when CAST(v.Name1	as Varchar(30)) = 'Uncoded' then ' ' 	
					--		  else CAST(v.Name1	as Varchar(30)) 
					--	End	)	,',',''))),1,50) as Bankname
					,'Generic Bank' as Bankname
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

			INNER JOIN EDW_Preprod.dbo.ATT_PAYEE_EDW PAY
			ON pay.be_id = RDC.PAYEE_OID COLLATE DATABASE_DEFAULT
			INNER JOIN cte_payments_with_method payments
			ON pay.PAYEE_CD  = payments.PAYEE_CD Collate Latin1_General_CI_AI
				AND RDC.TRANSACTION_REFERENCE = payments.CLM_TRN_HDR_CD
			Inner Join Accounting.admin.payment_methods PM
--			LEFT Outer Join Accounting.admin.payment_methods PM
						   ON PM.description = payments.PAYMENTMETHOD_SUBLEDGER  Collate Database_Default
			Inner Join		
				EDW_PREPROD.dbo.MAP_TIME MT		
			ON		
				MT.BE_ID = RDC.POSTING_DAY__OID
			WHERE
					K2PERIOD_OF_TIME  <= @Logical_DailyDate
				and 
					K2PERIOD_OF_TIME  > @MaxTransDate
				And 
					MCE.CLAIM_SOURCE = 'eBao NA'
				And 
					MCE.CLM_MSTR_REF <> '-9999'
				And 
					MCE.CLM_SECT <> '$NOOID'
			And PM.PullToSL = 1
			AND payments.PAYMENTMETHOD_SUBLEDGER IN ('ACH','Swift','FedWire')
			and (RDC.Routing_Number is not null or RDC.Account_Number is not null)
						and (RDC.Routing_Number !='' or RDC.Account_Number !='')
End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch





