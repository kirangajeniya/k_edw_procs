-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_ProcedeAuditReport_OpenBox

CREATE PROCEDURE [dbo].[usp_ProcedeAuditReport_OpenBox]

AS 

	/*****************************************************************************

	**		Name:	[dbo].[usp_ProcedeAuditReport]
	**		Desc:	Procede Audit SP - used for email notifications
	
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		01/31/13	mas				Initial version
	**      05/08/13	mas				Do not include cash write-offs in the counts
	**		12/06/13    mas				1. Added joins to Map_Policy_RI; 2. Added Known Cnt Variances
	**		12/20/13    mas				Added OB+
	**      02/25/14    mas				Added OB taxes, moved known variables to the table
	**      06/05/14    VB				Changed the Audit to use SSRS. Added NO LOCK TOO
	**		01/13/15	mas				Added cash Audit- amounts only, counts are not applicable
	**		06/09/15	mas				Added RDU audits for Loss Paid transactions
	**		06/09/15	mas				Added RDA audits 
	**		04/10/17    mas				removed RDA audits
	******************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		
	
	--OpenBox
	DECLARE @OBOX_CededPremium MONEY
	DECLARE @OBOX_CededCommission MONEY
	DECLARE @OBOX_CededLossPaid MONEY
	DECLARE @OBOX_CededLossReserve MONEY
	DECLARE @OBOX_CededTax MONEY
	DECLARE @EDW_OBOX_CededPremium MONEY
	DECLARE @EDW_OBOX_CededCommission MONEY
	DECLARE @EDW_OBOX_CededLossPaid MONEY
	DECLARE @EDW_OBOX_CededLossReserve MONEY
	DECLARE @EDW_OBOX_CededTax MONEY
	
	DECLARE @OBOX_CededPremium_Cnt int
	DECLARE @OBOX_CededCommission_Cnt int
	DECLARE @OBOX_CededLossPaid_Cnt int
	DECLARE @OBOX_CededLossReserve_Cnt int
	DECLARE @OBOX_CededTax_Cnt int
	DECLARE @EDW_OBOX_CededPremium_Cnt int
	DECLARE @EDW_OBOX_CededCommission_Cnt int
	DECLARE @EDW_OBOX_CededLossPaid_Cnt int
	DECLARE @EDW_OBOX_CededLossReserve_Cnt int
	DECLARE @EDW_OBOX_CededTax_Cnt int
	
	DECLARE @OBOX_CededPremium_CntKnown int
	DECLARE @OBOX_CededCommission_CntKnown int
	DECLARE @OBOX_CededLossPaid_CntKnown int
	DECLARE @OBOX_CededLossReserve_CntKnown int
	DECLARE @OBOX_CededTax_CntKnown int
	DECLARE @OBOX_CededLossPaid_RDU_CntKnown int
	

	--Cash
	Declare @strAccPeriod Varchar(25)
	Declare @CededCash_EDW MONEY
	Declare @CededCash_Procede MONEY

	--Paid Losses in RS_Direct_Underwriting table
	DECLARE @EDW_OBOX_CededLossPaid_RDU MONEY
	DECLARE @EDW_OBOX_CededLossPaid_Cnt_RDU int
	

	--Counts in RS_Direct_Account table
	DECLARE @EDW_OBOX_CededLossPaid_Cnt_RDA int
	DECLARE @EDW_OBOX_Premium_Cnt_RDA int
	
	
		
				-- Select known count variances from the table
				SELECT @OBOX_CededPremium_CntKnown =sum(CASE [SourceSystem] WHEN 'OPENBOX' THEN CASE [TransactionType] WHEN 'Premium' THEN [KnownVariableCount] ELSE 0 END END )
				  ,@OBOX_CededCommission_CntKnown = sum(CASE [SourceSystem] WHEN 'OPENBOX' THEN CASE [TransactionType] WHEN 'Commission' THEN [KnownVariableCount] ELSE 0 END END )
				  ,@OBOX_CededLossReserve_CntKnown = SUM( CASE [SourceSystem] WHEN 'OPENBOX' THEN CASE [TransactionType] WHEN 'LossRsrv' THEN [KnownVariableCount] ELSE 0 END END )
				  ,@OBOX_CededLossPaid_CntKnown = SUM (CASE [SourceSystem] WHEN 'OPENBOX' THEN CASE [TransactionType] WHEN 'LossPaid' THEN [KnownVariableCount] ELSE 0 END END )
				  ,@OBOX_CededTax_CntKnown =  SUM(CASE [SourceSystem] WHEN 'OPENBOX' THEN CASE [TransactionType] WHEN 'TAX' THEN [KnownVariableCount] ELSE 0 END END )
				  ,@OBOX_CededLossPaid_RDU_CntKnown = SUM (CASE [SourceSystem] WHEN 'OPENBOX' THEN CASE [TransactionType] WHEN 'LossPdRDU' THEN [KnownVariableCount] ELSE 0 END END )
			  FROM [src_procede_db].[dbo].[OutwardBridge_Audit_KnownVariables]
			  WITH(NOLOCK)
			  
			  		--Procede OPENBOX
					--premium
				;
					WITH CTE as
					(SELECT  cast(round(CASE CurrencyCode 
							WHEN 'USD' THEN TransactionAmount
							ELSE TransactionAmount/ForeignExchangeRate 	END, 2)   as MONEY) as TransactionAmountUSD
							from SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX WITH(NOLOCK) where CededTransactionCode in ('WP','EPR') and InRiskOriginCode = 'OBOX')
					SELECT	@OBOX_CededPremium  = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0)*-1 
							,@OBOX_CededPremium_Cnt = count(*)
					FROM CTE 
					;
					
					--Commissions
					WITH CTE as 
							(SELECT  cast(round(CASE CurrencyCode 
							WHEN 'USD' THEN TransactionAmount
							ELSE TransactionAmount/ForeignExchangeRate 	END, 2)   as MONEY) as TransactionAmountUSD
							from SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX WITH(NOLOCK) where CededTransactionCode IN ('COM', 'COMTAX', 'COMIPT') and InRiskOriginCode = 'OBOX')
					SELECT @OBOX_CededCommission = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
							,@OBOX_CededCommission_Cnt = count(*)
					FROM CTE
					;
					--Loss Reserve
					WITH CTE as (SELECT  
								cast(round(
									CASE CurrencyCode 
										WHEN 'USD' THEN TransactionAmount
										ELSE TransactionAmount/ForeignExchangeRate 	
									END
									* (CASE TransactionSubTypeCode WHEN 'IND' THEN  -1 WHEN 'LAE' THEN -1 ELSE 1 END )
									, 2)   as MONEY) 
								
								as TransactionAmountUSD
							from SRC_Procede_DB.dbo.V_Procede_RI_Claim_TRX WITH(NOLOCK) Where PaidReserveFlag='P' and InRiskOriginCode = 'OBOX')
				
					SELECT	@OBOX_CededLossPaid = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0)  
							,@OBOX_CededLossPaid_Cnt = count(*)
					FROM CTE
					;
					--Paid Loss
					WITH CTE as (SELECT  
								cast(round(
									CASE CurrencyCode 
										WHEN 'USD' THEN TransactionAmount
										ELSE TransactionAmount/ForeignExchangeRate 	
									END
									* (CASE TransactionSubTypeCode WHEN 'IND' THEN  -1 WHEN 'LAE' THEN -1 ELSE 1 END )
									, 2)   as MONEY) as TransactionAmountUSD
							from SRC_Procede_DB.dbo.V_Procede_RI_Claim_TRX WITH(NOLOCK) Where PaidReserveFlag='R' and InRiskOriginCode = 'OBOX')
					SELECT  @OBOX_CededLossReserve = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
							,@OBOX_CededLossReserve_Cnt = count(*)
					FROM CTE
					;
					
					--Taxes
					WITH CTE as 
							(SELECT  cast(round(CASE CurrencyCode 
							WHEN 'USD' THEN TransactionAmount
							ELSE TransactionAmount/ForeignExchangeRate 	END, 2)   as MONEY) as TransactionAmountUSD
							from SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX WITH(NOLOCK) where CededTransactionCode IN ('TAX', 'IPT') and InRiskOriginCode = 'OBOX')
					SELECT @OBOX_CededTax = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
							,@OBOX_CededTax_Cnt = count(*)
					FROM CTE
					;
					
					--OPENBOX Procede loaded into EDW
					SELECT @EDW_OBOX_CededPremium=SUM(CEDEDPREMIUMUSD) ,
						@EDW_OBOX_CededCommission=SUM(CEDING_COMMISSION_USD),
						@EDW_OBOX_CededTax=SUM(CEDED_TAX_USD)
					from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK) 
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) 
					ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					WHERE DIRECT_MSTR_PLCY_OID like 'L%' 
					AND CEDED_MSTR_PLCY_OID like 'RI%'	
					
					SELECT @EDW_OBOX_CededPremium_Cnt=count(*) 
					from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK) 
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					WHERE DIRECT_MSTR_PLCY_OID like 'L%' 
					AND CEDED_MSTR_PLCY_OID like 'RI%'	
					AND CEDEDPREMIUMUSD != 0
					
					SELECT @EDW_OBOX_CededCommission_Cnt=count(*) 
					from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK) 
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					WHERE DIRECT_MSTR_PLCY_OID like 'L%' 
					AND CEDED_MSTR_PLCY_OID like 'RI%'	
					and CEDING_COMMISSION_USD != 0
					
					SELECT @EDW_OBOX_CededTax_Cnt=count(*) 
					from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK) 
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					WHERE DIRECT_MSTR_PLCY_OID like 'L%' 
					AND CEDED_MSTR_PLCY_OID like 'RI%'	
					AND CEDED_TAX_USD != 0			
								
					SELECT @EDW_OBOX_CededLossReserve=sum(CLM_RES_RI_USD) 
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RS WITH(NOLOCK) 
					INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM WITH(NOLOCK) ON RS.CLM_SECT_OID=CLM.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=POL.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					WHERE CLM_SECT_OID like 'L%' and (CLM_TXN_HDR Like 'PROCEDE-RIR%')	
					
					SELECT @EDW_OBOX_CededLossReserve_Cnt= count(*) 
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RS WITH(NOLOCK) 
					INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM WITH(NOLOCK) ON RS.CLM_SECT_OID=CLM.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=POL.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					WHERE CLM_SECT_OID like 'L%' and (CLM_TXN_HDR Like 'PROCEDE-RIR%')	
					and CLM_RES_RI_USD != 0	
									
					SELECT @EDW_OBOX_CededLossPaid = sum(CLM_PD_RI_USD) 
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RS WITH(NOLOCK) 
					INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM WITH(NOLOCK) ON RS.CLM_SECT_OID=CLM.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=POL.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					WHERE CLM_SECT_OID like 'L%' and (CLM_TXN_HDR Like 'PROCEDE-RIP%')
					
					SELECT @EDW_OBOX_CededLossPaid_cnt = count(*) 
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RS WITH(NOLOCK) 
					INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM WITH(NOLOCK) ON RS.CLM_SECT_OID=CLM.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=POL.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					WHERE CLM_SECT_OID like 'L%' and (CLM_TXN_HDR Like 'PROCEDE-RIP%')
					and CLM_PD_RI_USD !=0

			
				/*Procede Cash*/
					--For Cash transactions only check the for the current booking period
					;
					With CTE as
					( SELECT [BookingPeriod],
						[AccountingPeriodStartDate],
						[AccountingPeriodEndDate],
						ROW_NUMBER() OVER (PARTITION BY 1  ORDER BY [AccountingPeriodStartDate] DeSc ) as RowNumb
						FROM 	ETL.[Procede].[OutwardBridge_EarningsControl]
					)
					SELECT 	 @strAccPeriod =(DateAdd( ss , 1, [AccountingPeriodEndDate])) --@strAccPeriod = Convert(Varchar(4),YEAR(DateAdd( dd , 1, [AccountingPeriodEndDate]))) + '/' + Right('0' + Convert(Varchar(2),MONTH(DateAdd( dd , 1, [AccountingPeriodEndDate]))),2)		
					FROM CTE WHERE RowNumb=1

					SELECT @CededCash_Procede = sum([AppliedCashAmount])
					FROM [src_procede_db].[dbo].[V_Procede_RI_TransactionLedger_Full]
					WHERE AffBookingPeriodStartDate=@strAccPeriod

					SELECT  @CededCash_EDW = sum([CLSD_AMT_SETT])
					FROM [EDW_PREPROD].[WHSUSR].[RS_DIRECT_ACCOUNT] RDA
					Inner Join EDW_PREPROD.dbo.MAP_TIME MT on MT.BE_ID = RDA.ACCOUNTING_DAY__OID
					inner join EDW_PREPROD.dbo.map_time mt_acctfrom on RDA.ACCOUNTED_FROM_DAY__OID  =  mt_acctfrom.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RDA.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RDA.CEDED_MSTR_PLCY_OID=RI.BE_ID
					WHERE AuditNumber LIKE 'TLRI-%' 
					AND mt_acctfrom.K2PERIOD_OF_TIME = @strAccPeriod
					and ( DIRECT_MSTR_PLCY_OID <> '9033237' OR  CEDED_MSTR_PLCY_OID <> '9033237')
					and TRANS_REF1 <> 'SUSWO'



             /*Paid Losses in RS_Direct_Underwriting table*/
				
				--OB Direct Underwriting
					SELECT  @EDW_OBOX_CededLossPaid_RDU= sum(AUTH_CLM_PD_RIUSD) 
					from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK) 
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) 
					ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					WHERE DIRECT_MSTR_PLCY_OID like 'L%' 
					AND CEDED_MSTR_PLCY_OID like 'RI%'	
					AND AUDIT_NBR LIKE 'TRIP-%'
					
					SELECT @EDW_OBOX_CededLossPaid_Cnt_RDU = count(*) 
					from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK) 
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) 
					ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					WHERE DIRECT_MSTR_PLCY_OID like 'L%' 
					AND CEDED_MSTR_PLCY_OID like 'RI%'	
					AND AUDIT_NBR LIKE 'TRIP-%'

					/*Counts  for Premium and Ceded Losses in RS_Direct_Account table*/
					--Open Box 
					--SELECT  @EDW_OBOX_Premium_Cnt_RDA= count(*)
					--from EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT RS WITH(NOLOCK) 
					--INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) 
					--ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					--WHERE DIRECT_MSTR_PLCY_OID like 'L%' 
					--AND CEDED_MSTR_PLCY_OID like 'RI%'	
					--AND AuditNumber   LIKE 'TRI-%'
					
					--SELECT  @EDW_OBOX_CededLossPaid_Cnt_RDA =count(*) 
					--from EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT RS WITH(NOLOCK) 
					--INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) 
					--ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					--WHERE DIRECT_MSTR_PLCY_OID like 'L%' 
					--AND CEDED_MSTR_PLCY_OID like 'RI%'	
					--AND AuditNumber   LIKE 'TRIP-%'

							INSERT INTO [dbo].[Procede_Audit]
           ([Transaction Type]
           ,[Procede Amount]
           ,[EDW Amount]
           ,[Amount Variance]
           ,[Procede Count]
           ,[EDW Count]
           ,[Known Variance]
           ,[Count Variance]
           ,[AuditDate]) 
					
					SELECT 'OPENBOX Premium' , @OBOX_CededPremium,  @EDW_OBOX_CededPremium, @OBOX_CededPremium-@EDW_OBOX_CededPremium
					, @OBOX_CededPremium_Cnt,  @EDW_OBOX_CededPremium_Cnt, @OBOX_CededPremium_CntKnown, abs(@OBOX_CededPremium_Cnt-@EDW_OBOX_CededPremium_Cnt-@OBOX_CededPremium_CntKnown),@vdt_process_start_datetime
					UNION
					SELECT 'OPENBOX Comm' , @OBOX_CededCommission, @EDW_OBOX_CededCommission, @OBOX_CededCommission-@EDW_OBOX_CededCommission
					,@OBOX_CededCommission_Cnt, @EDW_OBOX_CededCommission_Cnt, @OBOX_CededCommission_CntKnown, abs(@OBOX_CededCommission_Cnt-@EDW_OBOX_CededCommission_Cnt-@OBOX_CededCommission_CntKnown),@vdt_process_start_datetime
					UNION
					SELECT 'OPENBOX Loss Paid' , @OBOX_CededLossPaid, @EDW_OBOX_CededLossPaid, @OBOX_CededLossPaid-@EDW_OBOX_CededLossPaid
					, @OBOX_CededLossPaid_Cnt, @EDW_OBOX_CededLossPaid_Cnt, @OBOX_CededLossPaid_CntKnown, abs(@OBOX_CededLossPaid_Cnt-@EDW_OBOX_CededLossPaid_Cnt-@OBOX_CededLossPaid_CntKnown), @vdt_process_start_datetime
					UNION
					SELECT 'OBOX Loss Paid RDU' , @OBOX_CededLossPaid, @EDW_OBOX_CededLossPaid_RDU, @OBOX_CededLossPaid+@EDW_OBOX_CededLossPaid_RDU
					, @OBOX_CededLossPaid_Cnt, @EDW_OBOX_CededLossPaid_Cnt_RDU, @OBOX_CededLossPaid_CntKnown, abs(@OBOX_CededLossPaid_Cnt-@EDW_OBOX_CededLossPaid_Cnt_RDU-@OBOX_CededLossPaid_RDU_CntKnown), @vdt_process_start_datetime
					UNION
					SELECT 'OPENBOX Loss Res' , @OBOX_CededLossReserve,@EDW_OBOX_CededLossReserve, @OBOX_CededLossReserve-@EDW_OBOX_CededLossReserve
					, @OBOX_CededLossReserve_Cnt,@EDW_OBOX_CededLossReserve_Cnt, @OBOX_CededLossReserve_CntKnown, abs(@OBOX_CededLossReserve_Cnt-@EDW_OBOX_CededLossReserve_Cnt - @OBOX_CededLossReserve_CntKnown), @vdt_process_start_datetime
					UNION
					SELECT 'OPENBOX Tax' , @OBOX_CededTax,@EDW_OBOX_CededTax, @OBOX_CededTax-@EDW_OBOX_CededTax
					, @OBOX_CededTax_Cnt,@EDW_OBOX_CededTax_Cnt, @OBOX_CededTax_CntKnown, abs(@OBOX_CededTax_Cnt-@EDW_OBOX_CededTax_Cnt - @OBOX_CededTax_CntKnown), @vdt_process_start_datetime
					
					--UNION
					--SELECT 'RDA OPENBOX Premium' , 0,  0, 0
					--, @OBOX_CededPremium_Cnt+@OBOX_CededCommission_Cnt+@OBOX_CededTax_Cnt,  @EDW_OBOX_Premium_Cnt_RDA, @OBOX_CededPremium_CntKnown+@OBOX_CededCommission_CntKnown+@OBOX_CededTax_CntKnown,abs(@OBOX_CededPremium_Cnt+@OBOX_CededCommission_Cnt+@OBOX_CededTax_Cnt-@EDW_OBOX_Premium_Cnt_RDA-@OBOX_CededPremium_CntKnown-@OBOX_CededCommission_CntKnown-@OBOX_CededTax_CntKnown), @vdt_process_start_datetime
					--UNION
					--SELECT 'RDA OPENBOX Loss Paid' , 0,  0, 0
					--, @OBOX_CededLossPaid_Cnt,  @EDW_OBOX_CededLossPaid_Cnt_RDA, @OBOX_CededLossPaid_CntKnown,abs(@OBOX_CededLossPaid_Cnt-@EDW_OBOX_CededLossPaid_Cnt_RDA-@OBOX_CededLossPaid_RDU_CntKnown), @vdt_process_start_datetime

					UNION
					SELECT 'Procede Cash'+ ' ('+ convert( varchar(4), year(@strAccPeriod)) + '/' + convert( varchar(2),month(@strAccPeriod))+')' , @CededCash_Procede,@CededCash_EDW, @CededCash_Procede-@CededCash_EDW, 0, 0, 0, 0, @vdt_process_start_datetime

		
		
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	




