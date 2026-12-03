-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_ProcedeAuditReport_PREMIUM

CREATE PROCEDURE [dbo].[usp_ProcedeAuditReport_PREMIUM]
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
	**		02/10/2022  MAS				Added Ceded Min Net Premium Audits
	**		12/02/2022  MAS				FET added
	**		08/05/2023	MAS				GST/WHT added
	**		01/12/2924 MAS				EBAO added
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
		



 DECLARE @PCD_CededPremium MONEY
	DECLARE @PCD_CededCommission MONEY
	DECLARE @PCD_CededLossPaid MONEY
	DECLARE @PCD_CededLossReserve MONEY
	DECLARE @EDW_CededPremium MONEY
	DECLARE @EDW_CededCommission MONEY
	DECLARE @EDW_CededLossALAEPaid MONEY
	DECLARE @EDW_CededLossALAEReserves MONEY

	DECLARE @PCD_CededPremium_Cnt int
	DECLARE @PCD_CededCommission_Cnt int
	DECLARE @PCD_CededLossPaid_Cnt int
	DECLARE @PCD_CededLossReserve_Cnt int
	DECLARE @EDW_CededPremium_Cnt int
	DECLARE @EDW_CededCommission_Cnt int
	DECLARE @EDW_CededLossALAEPaid_Cnt int
	DECLARE @EDW_CededLossALAEReserves_Cnt int

	
	--Paid Losses in RS_Direct_Underwriting table
	DECLARE @EDW_CededLossPaid_RDU MONEY
	DECLARE @EDW_CededLossPaid_Cnt_RDU int
	
	--Counts in RS_Direct_Account table
	DECLARE @EDW_CededLossALAEPaid_Cnt_RDA int
	DECLARE @EDW_Premium_Cnt_RDA int
	
	DECLARE @Prem_CededPremium_CntKnown int
	DECLARE @Prem_CededCommission_CntKnown int
	DECLARE @Prem_CededLossPaid_CntKnown int
	DECLARE @Prem_CededLossReserve_CntKnown int
	DECLARE @Prem_CededLossPaid_RDU_CntKnown int
	
	--Cash
	Declare @strAccPeriod Varchar(25)
	Declare @strAccPeriod_cash Varchar(25)
	Declare @CededCash_EDW MONEY
	Declare @CededCash_Procede MONEY

	--Ceded Minimum Net Premium
	Declare @CededMinNetPrem_EDW MONEY
	Declare @CededMinNetPrem_Procede MONEY
	Declare @CededMinNetCom_EDW MONEY
	Declare @CededMinNetCom_Procede MONEY
	

				-- Select known count variances from the table
				SELECT @Prem_CededPremium_CntKnown = isNULL(SUM(CASE [SourceSystem] WHEN 'PREMIUM' THEN CASE [TransactionType] WHEN 'Premium' THEN [KnownVariableCount] ELSE 0 END END ) ,0)
				  ,@Prem_CededCommission_CntKnown = isNULL(sum(CASE [SourceSystem] WHEN 'PREMIUM' THEN CASE [TransactionType] WHEN 'Commission' THEN [KnownVariableCount] ELSE 0 END END ),0)
				  ,@Prem_CededLossReserve_CntKnown = isNULL(SUM(CASE [SourceSystem] WHEN 'PREMIUM' THEN CASE [TransactionType] WHEN 'LossRsrv' THEN [KnownVariableCount] ELSE 0 END END ),0)
				  ,@Prem_CededLossPaid_CntKnown = isNULL(sum(CASE [SourceSystem] WHEN 'PREMIUM' THEN CASE [TransactionType] WHEN 'LossPaid' THEN [KnownVariableCount] ELSE 0 END END ),0)
				  ,@Prem_CededLossPaid_RDU_CntKnown = isNULL(sum(CASE [SourceSystem] WHEN 'PREMIUM' THEN CASE [TransactionType] WHEN 'LossPdRDU' THEN [KnownVariableCount] ELSE 0 END END ),0)
			  FROM [src_procede_db].[dbo].[OutwardBridge_Audit_KnownVariables]
			  WITH(NOLOCK)
			  
			  
			  --Procede PREMIUM
				--Premium
					;
					WITH CTE AS 
						(SELECT  cast(round(CASE CurrencyCode 
						WHEN 'USD' THEN TransactionAmount
						ELSE TransactionAmount/ForeignExchangeRate 	END, 2)   as MONEY) as TransactionAmountUSD
						FROM SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX WITH(NOLOCK) where CededTransactionCode in ('WP','EPR') 
						and InRiskOriginCode = 'PRMIUM'
						
						)
					SELECT @PCD_CededPremium = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0)*-1 
						  ,@PCD_CededPremium_Cnt = count(*)
					FROM CTE
					;
					--Commissions
					WITH CTE as (
						SELECT  cast(round(
						CASE CurrencyCode 
							WHEN 'USD' THEN TransactionAmount
							ELSE TransactionAmount/ForeignExchangeRate 	
						END, 2)   as MONEY) as TransactionAmountUSD
						FROM SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX  WITH(NOLOCK)
						WHERE CededTransactionCode ='COM' and InRiskOriginCode = 'PRMIUM')
					SELECT @PCD_CededCommission = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
						  ,@PCD_CededCommission_Cnt = count(*)
					FROM CTE
					;
					
					--Procede  Paid Losses 
					WITH CTE as (
						SELECT  cast(round(
						CASE CurrencyCode 
							WHEN 'USD' THEN TransactionAmount
							ELSE TransactionAmount/ForeignExchangeRate 	
						END
						* (CASE TransactionSubTypeCode WHEN 'IND' THEN  -1 WHEN 'LAE' THEN -1 ELSE 1 END )
									, 2)   as MONEY) as TransactionAmountUSD
						FROM SRC_Procede_DB.dbo.V_Procede_RI_Claim_TRX  WITH(NOLOCK)
						Where PaidReserveFlag='P' and InRiskOriginCode IN ( 'PRMIUM', 'EBAO')
						)
					SELECT @PCD_CededLossPaid = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
						  ,@PCD_CededLossPaid_Cnt = count(*)
					FROM CTE
							;
					--Procede Premium Reserves
					WITH CTE as (
						SELECT  cast(round(
						CASE CurrencyCode 
							WHEN 'USD' THEN TransactionAmount
							ELSE TransactionAmount/ForeignExchangeRate 	
						END
						* (CASE TransactionSubTypeCode WHEN 'IND' THEN  -1 WHEN 'LAE' THEN -1 ELSE 1 END )
								, 2)   as MONEY) as TransactionAmountUSD
						FROM SRC_Procede_DB.dbo.V_Procede_RI_Claim_TRX WITH(NOLOCK)
						Where PaidReserveFlag='R' and InRiskOriginCode IN ( 'PRMIUM', 'EBAO')
						)
					SELECT  @PCD_CededLossReserve = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
					,@PCD_CededLossReserve_Cnt = count(*)
					FROM CTE
							;
								
					--FirstGen Procede loaded into EDW
					SELECT
					@EDW_CededPremium=isNull(SUM(CEDEDPREMIUMUSD),0),
					@EDW_CededCommission=isNull(SUM(CEDING_COMMISSION_USD),0)
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS  WITH(NOLOCK)
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					WHERE MP.POLICY_SOURCE = 'PREMIUM'
					AND CEDED_MSTR_PLCY_OID like 'RI%'
					
					SELECT
					@EDW_CededCommission_Cnt=count(*)
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK)
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					WHERE MP.POLICY_SOURCE = 'PREMIUM'
					AND CEDED_MSTR_PLCY_OID like 'RI%'
					AND CEDING_COMMISSION_USD !=0
					
					SELECT
					@EDW_CededPremium_Cnt=count(*)
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK)
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					WHERE MP.POLICY_SOURCE = 'PREMIUM'
					AND CEDED_MSTR_PLCY_OID like 'RI%'
					AND CEDEDPREMIUMUSD !=0
							
					SELECT
					@EDW_CededLossALAEPaid=isNull(SUM(clm.CLM_PD_RI_USD),0),
					@EDW_CededLossALAEReserves=isNull(SUM(clm.CLM_RES_RI_USD),0)
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM clm	WITH(NOLOCK)
					INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW map WITH(NOLOCK) ON clm.CLM_SECT_OID = map.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL WITH(NOLOCK) ON clm.DIRECT_MSTR_PLCY_OID=POL.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON clm.CEDED_MSTR_PLCY_OID=RI.BE_ID
					where POL.POLICY_SOURCE = 'PREMIUM'
					AND [CLM_TXN_HDR]  LIKE  'PROCEDE%' 
					--AND CEDED_MSTR_PLCY_OID like 'RI%'
					;
					SELECT
					@EDW_CededLossALAEPaid_Cnt=count(*)
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM clm WITH(NOLOCK)
					INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW map	WITH(NOLOCK) ON clm.CLM_SECT_OID=map.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL WITH(NOLOCK) ON clm.DIRECT_MSTR_PLCY_OID=POL.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON clm.CEDED_MSTR_PLCY_OID=RI.BE_ID
					where POL.POLICY_SOURCE = 'PREMIUM'
					AND [CLM_TXN_HDR]  LIKE  'PROCEDE%'
					--AND CEDED_MSTR_PLCY_OID like 'RI%'
					AND clm.CLM_PD_RI_USD !=0
					
					SELECT
					@EDW_CededLossALAEReserves_Cnt=count(*)
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM clm WITH(NOLOCK)
					INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW map	WITH(NOLOCK) ON clm.CLM_SECT_OID=map.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL WITH(NOLOCK) ON clm.DIRECT_MSTR_PLCY_OID=POL.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON clm.CEDED_MSTR_PLCY_OID=RI.BE_ID
					where POL.POLICY_SOURCE = 'PREMIUM'
					--AND CEDED_MSTR_PLCY_OID like 'RI%'
					AND [CLM_TXN_HDR]  LIKE  'PROCEDE%'
					AND clm.CLM_RES_RI_USD != 0
					;
				
				
				/*New Tran Codes */
				DECLARE @PCD_CededGST MONEY
				DECLARE @PCD_CededGSTComm MONEY
				DECLARE @PCD_CededWHT MONEY
				DECLARE @PCD_CededFET MONEY
				DECLARE @EDW_CededGST MONEY
				DECLARE @EDW_CededGSTComm MONEY
				DECLARE @EDW_CededWHT MONEY
				DECLARE @EDW_CededFET MONEY

				DECLARE @PCD_CededGST_Cnt int
				DECLARE @PCD_CededGSTComm_Cnt int
				DECLARE @PCD_CededWHT_Cnt int
				DECLARE @PCD_CededFET_Cnt int
				DECLARE @EDW_CededGST_Cnt int
				DECLARE @EDW_CededGSTComm_Cnt int
				DECLARE @EDW_CededWHT_Cnt int
				DECLARE @EDW_CededFET_Cnt int
				
				
				/*FET*/
								
				;
					WITH CTE AS 
						(SELECT  cast(round(CASE CurrencyCode 
						WHEN 'USD' THEN TransactionAmount
						ELSE TransactionAmount/ForeignExchangeRate 	END, 2)   as MONEY) as TransactionAmountUSD
						FROM SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX WITH(NOLOCK) 
						where CededTransactionCode ='FET' 
						)
					SELECT @PCD_CededFET = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
						  ,@PCD_CededFET_Cnt = count(*)
					FROM CTE

					SELECT
					@EDW_CededFET=isNull(SUM([TRANSACTION_AMOUNT__USD_]),0)
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS  WITH(NOLOCK)
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					INNER JOIN	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV ON RS.REV_CD_OID=REV.BE_ID	
					WHERE REV.REV_CD_CD='FET'
					AND is_procede=1
					--AND CEDED_MSTR_PLCY_OID like 'RI%'
					
					SELECT
					@EDW_CededFET_Cnt=count(*)
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK)
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					INNER JOIN	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV ON RS.REV_CD_OID=REV.BE_ID	
					WHERE REV.REV_CD_CD='FET'
					AND is_procede=1
					--AND CEDED_MSTR_PLCY_OID like 'RI%'
					
				/*WHT*/
					;
					WITH CTE AS 
						(SELECT  cast(round(CASE CurrencyCode 
						WHEN 'USD' THEN TransactionAmount
						ELSE TransactionAmount/ForeignExchangeRate 	END, 2)   as MONEY) as TransactionAmountUSD
						FROM SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX WITH(NOLOCK) 
						where CededTransactionCode ='WHT' 
						)
					SELECT @PCD_CededWHT = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
						  ,@PCD_CededWHT_Cnt = count(*)
					FROM CTE

					SELECT
					@EDW_CededWHT=isNull(SUM([TRANSACTION_AMOUNT__USD_]),0)
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS  WITH(NOLOCK)
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					INNER JOIN	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV ON RS.REV_CD_OID=REV.BE_ID	
					WHERE REV.REV_CD_CD='WHT'
					AND is_procede=1
					--AND CEDED_MSTR_PLCY_OID like 'RI%'
					
					SELECT
					@EDW_CededWHT_Cnt=count(*)
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK)
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					INNER JOIN	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV ON RS.REV_CD_OID=REV.BE_ID	
					WHERE REV.REV_CD_CD='WHT'
					AND is_procede=1
					--AND CEDED_MSTR_PLCY_OID like 'RI%'
					
				/*GST*/
					;
					WITH CTE AS 
						(SELECT  cast(round(CASE CurrencyCode 
						WHEN 'USD' THEN TransactionAmount
						ELSE TransactionAmount/ForeignExchangeRate 	END, 2)   as MONEY) as TransactionAmountUSD
						FROM SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX WITH(NOLOCK) 
						where CededTransactionCode ='GSTCED' 
						)
					SELECT @PCD_CededGST = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
						  ,@PCD_CededGST_Cnt = count(*)
					FROM CTE

					SELECT
					@EDW_CededGST=isNull(SUM([TRANSACTION_AMOUNT__USD_]),0)
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS  WITH(NOLOCK)
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					INNER JOIN	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV ON RS.REV_CD_OID=REV.BE_ID	
					WHERE REV.REV_CD_CD='GSTCED'
					AND is_procede=1
					--AND CEDED_MSTR_PLCY_OID like 'RI%'
					
					SELECT
					@EDW_CededGST_Cnt=count(*)
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK)
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					INNER JOIN	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV ON RS.REV_CD_OID=REV.BE_ID	
					WHERE REV.REV_CD_CD='GSTCED'
					AND is_procede=1
					--AND CEDED_MSTR_PLCY_OID like 'RI%'
				
				/*GST Commissions*/
					;
					WITH CTE AS 
						(SELECT  cast(round(CASE CurrencyCode 
						WHEN 'USD' THEN TransactionAmount
						ELSE TransactionAmount/ForeignExchangeRate 	END, 2)   as MONEY) as TransactionAmountUSD
						FROM SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX WITH(NOLOCK) 
						where CededTransactionCode ='GSTCOM' 
						)
					SELECT @PCD_CededGSTComm = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
						  ,@PCD_CededGSTComm_Cnt = count(*)
					FROM CTE

					SELECT
					@EDW_CededGSTComm=isNull(SUM([TRANSACTION_AMOUNT__USD_]),0)
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS  WITH(NOLOCK)
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					INNER JOIN	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV ON RS.REV_CD_OID=REV.BE_ID	
					WHERE REV.REV_CD_CD='GSTCOM'
					AND is_procede=1
					--AND CEDED_MSTR_PLCY_OID like 'RI%'
					
					SELECT
					@EDW_CededGSTComm_Cnt=count(*)
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK)
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					INNER JOIN	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV ON RS.REV_CD_OID=REV.BE_ID	
					WHERE REV.REV_CD_CD='GSTCOM'
					AND is_procede=1
					--AND CEDED_MSTR_PLCY_OID like 'RI%'
				
				
				/*Procede Cash*/
										
					SELECT  @strAccPeriod_cash = current_partition_date
					FROM    EDW_PREPROD..partition_manager
					WHERE   table_name = 'ALL'
					
					
					SELECT @CededCash_Procede = ISNULL( sum([AppliedCashAmount]),0.00)
					FROM [src_procede_db].[dbo].[V_Procede_RI_TransactionLedger_Full] WITH(NOLOCK) 
					WHERE AffBookingPeriodStartDate=@strAccPeriod_cash
					and 	SessionType<>'SUSWO'

					SELECT  @CededCash_EDW = ISNULL(sum([CLSD_AMT_SETT]),0.00)
					FROM [EDW_PREPROD].[WHSUSR].[RS_DIRECT_ACCOUNT] RDA
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RDA.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RDA.CEDED_MSTR_PLCY_OID=RI.BE_ID
					WHERE AuditNumber LIKE 'TLRI-%' 
					AND accounting_period_date = @strAccPeriod_cash
					and ( DIRECT_MSTR_PLCY_OID <> '9033237' OR  CEDED_MSTR_PLCY_OID <> '9033237')
					and TRANS_REF1 <> 'SUSWO'
	

             /*Paid Losses in RS_Direct_Underwriting table*/
				--PREMIUM Loss Direct Underwriting
					--SELECT  @EDW_CededLossPaid_RDU= isNull(sum(AUTH_CLM_PD_RIUSD) ,0)
					--from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK) 
					--INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) 
					--ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					--WHERE MP.POLICY_SOURCE = 'PREMIUM'
					--AND CEDED_MSTR_PLCY_OID like 'RI%'	
					--AND AUDIT_NBR LIKE 'TRIP-%'
					
					--SELECT @EDW_CededLossPaid_Cnt_RDU = count(*) 
					--from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK) 
					--INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) 
					--ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					--WHERE MP.POLICY_SOURCE = 'PREMIUM'
					--AND CEDED_MSTR_PLCY_OID like 'RI%'	
					--AND AUDIT_NBR LIKE 'TRIP-%'

				
			/*Mininum Ceded Net Premium*/
					/*For current booking period*/					
					SELECT  @strAccPeriod = max(accounting_period_date)
					FROM [src_procede_db].[dbo].[V_Procede_RI_Layer_MinCededPrem]

					--starting numbers
					SELECT @CededMinNetPrem_Procede = IsNull(sum([Min_Prem_Adj]),0.00),
						   @CededMinNetCom_Procede= isNull(sum([Min_Comm_Adj]),0.00)
    				FROM [src_procede_db].[dbo].[V_Procede_RI_Layer_MinCededPrem]
					where accounting_period_date=@strAccPeriod
					and  Premium_Actual<>0.00 -- exclude contracts whithout the acltual ceded

					--RSDU
					SELECT  @CededMinNetPrem_EDW = isNull(sum(TRANSACTION_Amount) ,0.00)
					from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU WITH(NOLOCK)
					JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD	WITH(NOLOCK) on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
					INNER join EDW_PREPROD.dbo.MAP_POLICY_RI mpr WITH(NOLOCK) on mpr.BE_ID = RDU.CEDED_MSTR_PLCY_OID
					INNER Join	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV
								ON RDU.REV_CD_OID=REV.BE_ID
					Where 	[AUDIT_NBR] like 'PR-MINPRM%'
					and REV_CD_CD in ('PCMINNETPRM', 'PCMINNETPRMEXP')
					and accounting_period_date=@strAccPeriod

					SELECT  @CededMinNetCom_EDW = isNull(sum(TRANSACTION_Amount) ,0.00)
					from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU WITH(NOLOCK)
					JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD	WITH(NOLOCK) on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
					INNER join EDW_PREPROD.dbo.MAP_POLICY_RI mpr WITH(NOLOCK) on mpr.BE_ID = RDU.CEDED_MSTR_PLCY_OID
					INNER Join	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV
								ON RDU.REV_CD_OID=REV.BE_ID
					Where 	[AUDIT_NBR] like 'PR-MINPRM%'
					and REV_CD_CD in ('PCMINNETCOM', 'PCMINNETCOMEXP')
					and accounting_period_date=@strAccPeriod
			/* END Mininum Ceded Net Premium*/
	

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
					SELECT 'PREMIUM Premium' as [Transaction Type], @PCD_CededPremium [Procede Amount], @EDW_CededPremium [EDW Amount], @PCD_CededPremium - @EDW_CededPremium [Amount Variance]
					,@PCD_CededPremium_Cnt [Procede Count], @EDW_CededPremium_Cnt [EDW Count], @Prem_CededPremium_CntKnown [Known Variance],abs(@PCD_CededPremium_Cnt - @EDW_CededPremium_Cnt -@Prem_CededPremium_CntKnown) [Count Variance], @vdt_process_start_datetime
					UNION
					SELECT 'PREMIUM Comm' , @PCD_CededCommission, @EDW_CededCommission, @PCD_CededCommission - @EDW_CededCommission
					,@PCD_CededCommission_Cnt, @EDW_CededCommission_Cnt, @Prem_CededCommission_CntKnown,abs(@PCD_CededCommission_Cnt - @EDW_CededCommission_Cnt-@Prem_CededCommission_CntKnown), @vdt_process_start_datetime
					UNION
					SELECT 'PREMIUM Loss Paid' , @PCD_CededLossPaid, @EDW_CededLossALAEPaid, @PCD_CededLossPaid- @EDW_CededLossALAEPaid
					,@PCD_CededLossPaid_Cnt, @EDW_CededLossALAEPaid_Cnt, @Prem_CededLossPaid_CntKnown,abs(@PCD_CededLossPaid_Cnt- @EDW_CededLossALAEPaid_Cnt-@Prem_CededLossPaid_CntKnown), @vdt_process_start_datetime
					--UNION
					--SELECT 'PREMIUM Loss Paid RDU' , @PCD_CededLossPaid, @EDW_CededLossPaid_RDU, @PCD_CededLossPaid+ @EDW_CededLossPaid_RDU
					--,@PCD_CededLossPaid_Cnt, @EDW_CededLossPaid_Cnt_RDU, @Prem_CededLossPaid_CntKnown,abs(@PCD_CededLossPaid_Cnt- @EDW_CededLossPaid_Cnt_RDU-@Prem_CededLossPaid_RDU_CntKnown), @vdt_process_start_datetime
					UNION
					SELECT 'PREMIUM Loss Res' , @PCD_CededLossReserve,@EDW_CededLossALAEReserves, @PCD_CededLossReserve-@EDW_CededLossALAEReserves
					, @PCD_CededLossReserve_Cnt,@EDW_CededLossALAEReserves_Cnt, @Prem_CededLossReserve_CntKnown,abs(@PCD_CededLossReserve_Cnt-@EDW_CededLossALAEReserves_Cnt-@Prem_CededLossReserve_CntKnown), @vdt_process_start_datetime
					UNION
					SELECT 'Procede CASH'+ ' ('+ convert( varchar(4), year(@strAccPeriod_cash)) + '/' + convert( varchar(2),month(@strAccPeriod_cash))+')' , @CededCash_Procede,@CededCash_EDW, @CededCash_Procede-@CededCash_EDW, 0, 0, 0, 0, @vdt_process_start_datetime
					UNION
					SELECT 'MIN CEDE NET Prem'+ ' ('+ convert( varchar(4), year(@strAccPeriod)) + '/' + convert( varchar(2),month(@strAccPeriod))+')' , @CededMinNetPrem_Procede, @CededMinNetPrem_EDW, @CededMinNetPrem_Procede-@CededMinNetPrem_EDW, 0, 0, 0, CASE WHEN (@CededMinNetPrem_Procede-@CededMinNetPrem_EDW)*100/@CededMinNetPrem_Procede >0.01 THEN 1 ELSE 0 END, @vdt_process_start_datetime
					UNION
					SELECT 'MIN CEDE NET Comm'+ ' ('+ convert( varchar(4), year(@strAccPeriod)) + '/' + convert( varchar(2),month(@strAccPeriod))+')' , @CededMinNetCom_Procede,  @CededMinNetCom_EDW,  @CededMinNetCom_Procede-@CededMinNetCom_EDW,   0, 0, 0, 
					CASE WHEN  @CededMinNetCom_Procede >0 THEN CASE WHEN (@CededMinNetCom_Procede-@CededMinNetCom_EDW)*100/@CededMinNetCom_Procede >0.01 THEN 1 ELSE 0 END ELSE 0 END , @vdt_process_start_datetime
					UNION
					SELECT 'Procede Ceded FET' , @PCD_CededFET , @EDW_CededFET , @PCD_CededFET - @EDW_CededFET
					,@PCD_CededFET_Cnt , @EDW_CededFET_Cnt , 0 ,abs(@PCD_CededFET_Cnt - @EDW_CededFET_Cnt), @vdt_process_start_datetime
					UNION
					SELECT 'Procede Ceded WHT' , @PCD_CededWHT , @EDW_CededWHT , @PCD_CededWHT - @EDW_CededWHT
					,@PCD_CededWHT_Cnt , @EDW_CededWHT_Cnt , 0 ,abs(@PCD_CededWHT_Cnt - @EDW_CededWHT_Cnt), @vdt_process_start_datetime
					UNION
					SELECT 'Procede Ceded GST' , @PCD_CededGST , @EDW_CededGST , @PCD_CededGST - @EDW_CededGST
					,@PCD_CededGST_Cnt , @EDW_CededGST_Cnt , 0 ,abs(@PCD_CededGST_Cnt - @EDW_CededGST_Cnt), @vdt_process_start_datetime
					UNION
					SELECT 'Procede Ceded GST Commissions' , @PCD_CededGSTComm , @EDW_CededGSTComm , @PCD_CededGSTComm - @EDW_CededGSTComm
					,@PCD_CededGSTComm_Cnt , @EDW_CededGSTComm_Cnt , 0 ,abs(@PCD_CededGSTComm_Cnt - @EDW_CededGSTComm_Cnt), @vdt_process_start_datetime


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




