-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_ProcedeAuditReport_FirstGen

CREATE PROCEDURE [dbo].[usp_ProcedeAuditReport_FirstGen]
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
	**		04/10/18	mas				Removed RDA audits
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
	
	DECLARE @FirstGen_CededPremium_CntKnown int
	DECLARE @FirstGen_CededCommission_CntKnown int
	DECLARE @FirstGen_CededLossPaid_CntKnown int
	DECLARE @FirstGen_CededLossReserve_CntKnown int
	DECLARE @FirstGen_CededLossPaid_RDU_CntKnown int
	

				-- Select known count variances from the table
				SELECT @FirstGen_CededPremium_CntKnown = isNULL(SUM(CASE [SourceSystem] WHEN 'FirstGen' THEN CASE [TransactionType] WHEN 'Premium' THEN [KnownVariableCount] ELSE 0 END END ) ,0)
				  ,@FirstGen_CededCommission_CntKnown = isNULL(sum(CASE [SourceSystem] WHEN 'FirstGen' THEN CASE [TransactionType] WHEN 'Commission' THEN [KnownVariableCount] ELSE 0 END END ),0)
				  ,@FirstGen_CededLossReserve_CntKnown = isNULL(SUM(CASE [SourceSystem] WHEN 'FirstGen' THEN CASE [TransactionType] WHEN 'LossRsrv' THEN [KnownVariableCount] ELSE 0 END END ),0)
				  ,@FirstGen_CededLossPaid_CntKnown = isNULL(sum(CASE [SourceSystem] WHEN 'FirstGen' THEN CASE [TransactionType] WHEN 'LossPaid' THEN [KnownVariableCount] ELSE 0 END END ),0)
				  ,@FirstGen_CededLossPaid_RDU_CntKnown = isNULL(sum(CASE [SourceSystem] WHEN 'FirstGen' THEN CASE [TransactionType] WHEN 'LossPdRDU' THEN [KnownVariableCount] ELSE 0 END END ),0)
			  FROM [src_procede_db].[dbo].[OutwardBridge_Audit_KnownVariables]
			  WITH(NOLOCK)
			  
			  
			  --Procede FirstGen
				--Premium
					;
					WITH CTE AS 
						(SELECT  cast(round(CASE CurrencyCode 
						WHEN 'USD' THEN TransactionAmount
						ELSE TransactionAmount/ForeignExchangeRate 	END, 2)   as MONEY) as TransactionAmountUSD
						FROM SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX WITH(NOLOCK) where CededTransactionCode in ('WP','EPR') and InRiskOriginCode = 'FIRSTG'
						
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
						WHERE CededTransactionCode ='COM' and InRiskOriginCode = 'FIRSTG')
					SELECT @PCD_CededCommission = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
						  ,@PCD_CededCommission_Cnt = count(*)
					FROM CTE
					;
					
					--Procede FirstGen Paid Losses 
					WITH CTE as (
						SELECT  cast(round(
						CASE CurrencyCode 
							WHEN 'USD' THEN TransactionAmount
							ELSE TransactionAmount/ForeignExchangeRate 	
						END
						* (CASE TransactionSubTypeCode WHEN 'IND' THEN  -1 WHEN 'LAE' THEN -1 ELSE 1 END )
									, 2)   as MONEY) as TransactionAmountUSD
						FROM SRC_Procede_DB.dbo.V_Procede_RI_Claim_TRX  WITH(NOLOCK)
						Where PaidReserveFlag='P' and InRiskOriginCode = 'FIRSTG'
						)
					SELECT @PCD_CededLossPaid = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
						  ,@PCD_CededLossPaid_Cnt = count(*)
					FROM CTE
							;
					--Procede FirstGen Reserves
					WITH CTE as (
						SELECT  cast(round(
						CASE CurrencyCode 
							WHEN 'USD' THEN TransactionAmount
							ELSE TransactionAmount/ForeignExchangeRate 	
						END
						* (CASE TransactionSubTypeCode WHEN 'IND' THEN  -1 WHEN 'LAE' THEN -1 ELSE 1 END )
								, 2)   as MONEY) as TransactionAmountUSD
						FROM SRC_Procede_DB.dbo.V_Procede_RI_Claim_TRX WITH(NOLOCK)
						Where PaidReserveFlag='R' and InRiskOriginCode = 'FIRSTG')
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
					WHERE MP.POLICY_SOURCE = 'FIRSTGEN'
					AND CEDED_MSTR_PLCY_OID like 'RI%'
					
					SELECT
					@EDW_CededCommission_Cnt=count(*)
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK)
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					WHERE MP.POLICY_SOURCE = 'FIRSTGEN'
					AND CEDED_MSTR_PLCY_OID like 'RI%'
					AND CEDING_COMMISSION_USD !=0
					
					SELECT
					@EDW_CededPremium_Cnt=count(*)
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK)
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					WHERE MP.POLICY_SOURCE = 'FIRSTGEN'
					AND CEDED_MSTR_PLCY_OID like 'RI%'
					AND CEDEDPREMIUMUSD !=0
							
					SELECT
					@EDW_CededLossALAEPaid=isNull(SUM(clm.CLM_PD_RI_USD),0),
					@EDW_CededLossALAEReserves=isNull(SUM(clm.CLM_RES_RI_USD),0)
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM clm	WITH(NOLOCK)
					INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW map WITH(NOLOCK) ON clm.CLM_SECT_OID = map.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL WITH(NOLOCK) ON clm.DIRECT_MSTR_PLCY_OID=POL.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON clm.CEDED_MSTR_PLCY_OID=RI.BE_ID
					where POL.POLICY_SOURCE = 'FIRSTGEN'
					AND [CLM_TXN_HDR]  LIKE  'PROCEDE%' 
					--AND CEDED_MSTR_PLCY_OID like 'RI%'
					;
					SELECT
					@EDW_CededLossALAEPaid_Cnt=count(*)
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM clm WITH(NOLOCK)
					INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW map	WITH(NOLOCK) ON clm.CLM_SECT_OID=map.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL WITH(NOLOCK) ON clm.DIRECT_MSTR_PLCY_OID=POL.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON clm.CEDED_MSTR_PLCY_OID=RI.BE_ID
					where POL.POLICY_SOURCE = 'FIRSTGEN'
					AND [CLM_TXN_HDR]  LIKE  'PROCEDE%'
					--AND CEDED_MSTR_PLCY_OID like 'RI%'
					AND clm.CLM_PD_RI_USD !=0
					
					SELECT
					@EDW_CededLossALAEReserves_Cnt=count(*)
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM clm WITH(NOLOCK)
					INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW map	WITH(NOLOCK) ON clm.CLM_SECT_OID=map.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL WITH(NOLOCK) ON clm.DIRECT_MSTR_PLCY_OID=POL.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON clm.CEDED_MSTR_PLCY_OID=RI.BE_ID
					where POL.POLICY_SOURCE = 'FIRSTGEN'
					--AND CEDED_MSTR_PLCY_OID like 'RI%'
					AND [CLM_TXN_HDR]  LIKE  'PROCEDE%'
					AND clm.CLM_RES_RI_USD != 0
					;
					
					

             /*Paid Losses in RS_Direct_Underwriting table*/
				--FirstGen Direct Underwriting
					SELECT  @EDW_CededLossPaid_RDU= isNull(sum(AUTH_CLM_PD_RIUSD) ,0)
					from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK) 
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) 
					ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					WHERE MP.POLICY_SOURCE = 'FIRSTGEN'
					AND CEDED_MSTR_PLCY_OID like 'RI%'	
					AND AUDIT_NBR LIKE 'TRIP-%'
					
					SELECT @EDW_CededLossPaid_Cnt_RDU = count(*) 
					from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK) 
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) 
					ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					WHERE MP.POLICY_SOURCE = 'FIRSTGEN'
					AND CEDED_MSTR_PLCY_OID like 'RI%'	
					AND AUDIT_NBR LIKE 'TRIP-%'

					/*Counts  for Premium and Ceded Losses in RS_Direct_Account table*/
					--FirstGen
					--SELECT  @EDW_Premium_Cnt_RDA= count(*)
					--from EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT RS WITH(NOLOCK) 
					--INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) 
					--ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					--WHERE MP.POLICY_SOURCE = 'FIRSTGEN'
					--AND CEDED_MSTR_PLCY_OID like 'RI%'	
					--AND AuditNumber   LIKE 'TRI-%'
					
					--SELECT  @EDW_CededLossALAEPaid_Cnt_RDA =count(*) 
					--from EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT RS WITH(NOLOCK) 
					--INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) 
					--ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					--WHERE MP.POLICY_SOURCE = 'FIRSTGEN'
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
					SELECT 'FirstGen Premium' as [Transaction Type], @PCD_CededPremium [Procede Amount], @EDW_CededPremium [EDW Amount], @PCD_CededPremium - @EDW_CededPremium [Amount Variance]
					,@PCD_CededPremium_Cnt [Procede Count], @EDW_CededPremium_Cnt [EDW Count], @FirstGen_CededPremium_CntKnown [Known Variance],abs(@PCD_CededPremium_Cnt - @EDW_CededPremium_Cnt -@FirstGen_CededPremium_CntKnown) [Count Variance], @vdt_process_start_datetime
					UNION
					SELECT 'FirstGen Comm' , @PCD_CededCommission, @EDW_CededCommission, @PCD_CededCommission - @EDW_CededCommission
					,@PCD_CededCommission_Cnt, @EDW_CededCommission_Cnt, @FirstGen_CededCommission_CntKnown,abs(@PCD_CededCommission_Cnt - @EDW_CededCommission_Cnt-@FirstGen_CededCommission_CntKnown), @vdt_process_start_datetime
					UNION
					SELECT 'FirstGen Loss Paid' , @PCD_CededLossPaid, @EDW_CededLossALAEPaid, @PCD_CededLossPaid- @EDW_CededLossALAEPaid
					,@PCD_CededLossPaid_Cnt, @EDW_CededLossALAEPaid_Cnt, @FirstGen_CededLossPaid_CntKnown,abs(@PCD_CededLossPaid_Cnt- @EDW_CededLossALAEPaid_Cnt-@FirstGen_CededLossPaid_CntKnown), @vdt_process_start_datetime
					UNION
					SELECT 'FirstGen Loss Paid RDU' , @PCD_CededLossPaid, @EDW_CededLossPaid_RDU, @PCD_CededLossPaid+ @EDW_CededLossPaid_RDU
					,@PCD_CededLossPaid_Cnt, @EDW_CededLossPaid_Cnt_RDU, @FirstGen_CededLossPaid_CntKnown,abs(@PCD_CededLossPaid_Cnt- @EDW_CededLossPaid_Cnt_RDU-@FirstGen_CededLossPaid_RDU_CntKnown), @vdt_process_start_datetime
					UNION
					SELECT 'FirstGen Loss Res' , @PCD_CededLossReserve,@EDW_CededLossALAEReserves, @PCD_CededLossReserve-@EDW_CededLossALAEReserves
					, @PCD_CededLossReserve_Cnt,@EDW_CededLossALAEReserves_Cnt, @FirstGen_CededLossReserve_CntKnown,abs(@PCD_CededLossReserve_Cnt-@EDW_CededLossALAEReserves_Cnt-@FirstGen_CededLossReserve_CntKnown), @vdt_process_start_datetime
					--UNION
					--SELECT 'RDA FirstGen Premium' , 0,  0, 0
					--, @PCD_CededPremium_Cnt+@PCD_CededCommission_Cnt,  @EDW_Premium_Cnt_RDA, @FirstGen_CededPremium_CntKnown+@FirstGen_CededCommission_CntKnown,abs(@PCD_CededPremium_Cnt+@PCD_CededCommission_Cnt-@EDW_Premium_Cnt_RDA-@FirstGen_CededPremium_CntKnown-@FirstGen_CededCommission_CntKnown), @vdt_process_start_datetime
					--UNION
					--SELECT 'RDA FirstGen Loss Paid' , 0,  0, 0
					--, @PCD_CededLossPaid_Cnt,  @EDW_CededLossALAEPaid_Cnt_RDA, @FirstGen_CededLossPaid_CntKnown,abs(@PCD_CededLossPaid_Cnt-@EDW_CededLossALAEPaid_Cnt_RDA-@FirstGen_CededLossPaid_RDU_CntKnown), @vdt_process_start_datetime

		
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




