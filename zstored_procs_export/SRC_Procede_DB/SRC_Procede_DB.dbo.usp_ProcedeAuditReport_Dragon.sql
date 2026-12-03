-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_ProcedeAuditReport_Dragon

CREATE PROCEDURE [dbo].usp_ProcedeAuditReport_Dragon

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
		

	DECLARE @DRW_CededPremium MONEY
	DECLARE @DRW_CededCommission MONEY
	DECLARE @DRW_CededLossPaid MONEY
	DECLARE @DRW_CededLossReserve MONEY
	DECLARE @EDW_DRW_CededPremium MONEY
	DECLARE @EDW_DRW_CededCommission MONEY
	DECLARE @EDW_DRW_CededLossPaid MONEY
	DECLARE @EDW_DRW_CededLossReserve MONEY
	
	DECLARE @DRW_CededPremium_Cnt int
	DECLARE @DRW_CededCommission_Cnt int
	DECLARE @DRW_CededLossPaid_Cnt int
	DECLARE @DRW_CededLossReserve_Cnt int
	DECLARE @EDW_DRW_CededPremium_Cnt int
	DECLARE @EDW_DRW_CededCommission_Cnt int
	DECLARE @EDW_DRW_CededLossPaid_Cnt int
	DECLARE @EDW_DRW_CededLossReserve_Cnt int
	
	DECLARE @DRW_CededPremium_CntKnown int
	DECLARE @DRW_CededCommission_CntKnown int
	DECLARE @DRW_CededLossPaid_CntKnown int
	DECLARE @DRW_CededLossReserve_CntKnown int
	DECLARE @DRW_CededLossPaid_RDU_CntKnown int
	
	--Paid Losses in RS_Direct_Underwriting table
	DECLARE @EDW_DRW_CededLossPaid_RDU MONEY
	DECLARE @EDW_DRW_CededLossPaid_Cnt_RDU int
	
	--Counts in RS_Direct_Account table
	DECLARE @EDW_DRW_CededLossPaid_Cnt_RDA int
	DECLARE @EDW_DRW_Premium_Cnt_RDA int
	
		
				-- Select known count variances from the table
				SELECT @DRW_CededPremium_CntKnown = SUM(CASE [SourceSystem] WHEN 'DRAGON' THEN CASE [TransactionType] WHEN 'Premium' THEN [KnownVariableCount] ELSE 0 END END )
				  ,@DRW_CededCommission_CntKnown = SUM(CASE [SourceSystem] WHEN 'DRAGON' THEN CASE [TransactionType] WHEN 'Commission' THEN [KnownVariableCount] ELSE 0 END END )
				  ,@DRW_CededLossReserve_CntKnown = SUM(CASE [SourceSystem] WHEN 'DRAGON' THEN CASE [TransactionType] WHEN 'LossRsrv' THEN [KnownVariableCount] ELSE 0 END END )
				  ,@DRW_CededLossPaid_CntKnown = sum(CASE [SourceSystem] WHEN 'DRAGON' THEN CASE [TransactionType] WHEN 'LossPaid' THEN [KnownVariableCount] ELSE 0 END END )
				  ,@DRW_CededLossPaid_RDU_CntKnown = sum(CASE [SourceSystem] WHEN 'DRAGON' THEN CASE [TransactionType] WHEN 'LossPdRDU' THEN [KnownVariableCount] ELSE 0 END END )
			  FROM [src_procede_db].[dbo].[OutwardBridge_Audit_KnownVariables]
			  WITH(NOLOCK)
			  
			  
			  ;
					--Procede DRAGON
					--premium
					WITH CTE as
					(SELECT  cast(round(CASE CurrencyCode 
							WHEN 'USD' THEN TransactionAmount
							ELSE TransactionAmount/ForeignExchangeRate 	END, 2)   as MONEY) as TransactionAmountUSD
							from SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX WITH(NOLOCK) where CededTransactionCode in ('WP','EPR') and InRiskOriginCode = 'DRAGON')
					SELECT	@DRW_CededPremium  = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0)*-1 
							,@DRW_CededPremium_Cnt = count(*)
					FROM CTE 
					;
					
					--Commissions
					WITH CTE as 
							(SELECT  cast(round(CASE CurrencyCode 
							WHEN 'USD' THEN TransactionAmount
							ELSE TransactionAmount/ForeignExchangeRate 	END, 2)   as MONEY) as TransactionAmountUSD
							from SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX WITH(NOLOCK) where CededTransactionCode ='COM' and InRiskOriginCode = 'DRAGON')
					SELECT @DRW_CededCommission = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
							,@DRW_CededCommission_Cnt = count(*)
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
							from SRC_Procede_DB.dbo.V_Procede_RI_Claim_TRX WITH(NOLOCK) Where PaidReserveFlag='P' and InRiskOriginCode = 'DRAGON')
				
					SELECT	@DRW_CededLossPaid = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0)  
							,@DRW_CededLossPaid_Cnt = count(*)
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
							from SRC_Procede_DB.dbo.V_Procede_RI_Claim_TRX WITH(NOLOCK) Where PaidReserveFlag='R' and InRiskOriginCode = 'DRAGON')
					SELECT  @DRW_CededLossReserve = IsNull(sum(IsNull(TransactionAmountUSD, 0)),0) 
							,@DRW_CededLossReserve_Cnt = count(*)
					FROM CTE
					;
					
					--DRAGON Procede loaded into EDW
					SELECT @EDW_DRW_CededPremium=SUM(CEDEDPREMIUMUSD) ,
						@EDW_DRW_CededCommission=SUM(CEDING_COMMISSION_USD)
					from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK) 
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK)  
					ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID 
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					WHERE DIRECT_MSTR_PLCY_OID like 'D%' 
					AND CEDED_MSTR_PLCY_OID like 'RI%'	
					
					SELECT @EDW_DRW_CededPremium_Cnt=count(*) 
					from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK) 
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					WHERE DIRECT_MSTR_PLCY_OID like 'D%' 
					AND CEDED_MSTR_PLCY_OID like 'RI%'	
					AND CEDEDPREMIUMUSD != 0
					
					SELECT @EDW_DRW_CededCommission_Cnt=count(*) 
					from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK) 
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					WHERE DIRECT_MSTR_PLCY_OID like 'D%' 
					AND CEDED_MSTR_PLCY_OID like 'RI%'	
					and CEDING_COMMISSION_USD != 0
								
								
					SELECT @EDW_DRW_CededLossReserve=sum(CLM_RES_RI_USD) 
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RS WITH(NOLOCK) 
					INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM WITH(NOLOCK) ON RS.CLM_SECT_OID=CLM.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=POL.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					WHERE CLM_SECT_OID like 'd%' and (CLM_TXN_HDR Like 'PROCEDE-RIR%')	
					
					SELECT @EDW_DRW_CededLossReserve_Cnt= count(*) 
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RS WITH(NOLOCK) 
					INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM WITH(NOLOCK) ON RS.CLM_SECT_OID=CLM.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=POL.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					WHERE CLM_SECT_OID like 'd%' and (CLM_TXN_HDR Like 'PROCEDE-RIR%')	
					and CLM_RES_RI_USD != 0	
									
					SELECT @EDW_DRW_CededLossPaid = sum(CLM_PD_RI_USD) 
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RS WITH(NOLOCK) 
					INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM WITH(NOLOCK) ON RS.CLM_SECT_OID=CLM.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=POL.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					WHERE CLM_SECT_OID like 'd%' and (CLM_TXN_HDR Like 'PROCEDE-RIP%')
					
					SELECT @EDW_DRW_CededLossPaid_cnt = count(*) 
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RS WITH(NOLOCK) 
					INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM WITH(NOLOCK) ON RS.CLM_SECT_OID=CLM.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL WITH(NOLOCK) ON RS.DIRECT_MSTR_PLCY_OID=POL.BE_ID
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI WITH(NOLOCK) ON RS.CEDED_MSTR_PLCY_OID=RI.BE_ID
					WHERE CLM_SECT_OID like 'd%' and (CLM_TXN_HDR Like 'PROCEDE-RIP%')
					and CLM_PD_RI_USD !=0
					;
					
					
					

             /*Paid Losses in RS_Direct_Underwriting table*/
				--Dragon Direct Underwriting
					SELECT  @EDW_DRW_CededLossPaid_RDU= sum(AUTH_CLM_PD_RIUSD) 
					from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK) 
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) 
					ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					WHERE DIRECT_MSTR_PLCY_OID like 'D%' 
					AND CEDED_MSTR_PLCY_OID like 'RI%'	
					AND AUDIT_NBR LIKE 'TRIP-%'
					
					SELECT @EDW_DRW_CededLossPaid_Cnt_RDU = count(*) 
					from EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS WITH(NOLOCK) 
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) 
					ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					WHERE DIRECT_MSTR_PLCY_OID like 'D%' 
					AND CEDED_MSTR_PLCY_OID like 'RI%'	
					AND AUDIT_NBR LIKE 'TRIP-%'

					/*Counts  for Premium and Ceded Losses in RS_Direct_Account table*/
					--Dragon
					--SELECT  @EDW_DRW_Premium_Cnt_RDA= count(*)
					--from EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT RS WITH(NOLOCK) 
					--INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) 
					--ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					--WHERE DIRECT_MSTR_PLCY_OID like 'D%' 
					--AND CEDED_MSTR_PLCY_OID like 'RI%'	
					--AND AuditNumber   LIKE 'TRI-%'
					
					--SELECT  @EDW_DRW_CededLossPaid_Cnt_RDA =count(*) 
					--from EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT RS WITH(NOLOCK) 
					--INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP WITH(NOLOCK) 
					--ON RS.DIRECT_MSTR_PLCY_OID=MP.BE_ID
					--WHERE DIRECT_MSTR_PLCY_OID like 'D%' 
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

					SELECT 'DRAGON Premium' , @DRW_CededPremium,  @EDW_DRW_CededPremium, @DRW_CededPremium-@EDW_DRW_CededPremium
					, @DRW_CededPremium_Cnt,  @EDW_DRW_CededPremium_Cnt, @DRW_CededPremium_CntKnown,abs(@DRW_CededPremium_Cnt-@EDW_DRW_CededPremium_Cnt-@DRW_CededPremium_CntKnown), @vdt_process_start_datetime
					UNION
					SELECT 'DRAGON Comm' , @DRW_CededCommission, @EDW_DRW_CededCommission, @DRW_CededCommission-@EDW_DRW_CededCommission
					,@DRW_CededCommission_Cnt, @EDW_DRW_CededCommission_Cnt, @DRW_CededCommission_CntKnown,abs(@DRW_CededCommission_Cnt-@EDW_DRW_CededCommission_Cnt-@DRW_CededCommission_CntKnown), @vdt_process_start_datetime
					UNION
					SELECT 'DRAGON Loss Paid' , @DRW_CededLossPaid, @EDW_DRW_CededLossPaid, @DRW_CededLossPaid-@EDW_DRW_CededLossPaid -0.01
					, @DRW_CededLossPaid_Cnt, @EDW_DRW_CededLossPaid_Cnt, @DRW_CededLossPaid_CntKnown,abs(@DRW_CededLossPaid_Cnt-@EDW_DRW_CededLossPaid_Cnt-@DRW_CededLossPaid_CntKnown), @vdt_process_start_datetime
					UNION
					SELECT 'DRAGON Loss Paid RDU' , @DRW_CededLossPaid, @EDW_DRW_CededLossPaid_RDU, @DRW_CededLossPaid+@EDW_DRW_CededLossPaid_RDU -0.01
					, @DRW_CededLossPaid_Cnt, @EDW_DRW_CededLossPaid_Cnt_RDU, @DRW_CededLossPaid_CntKnown,abs(@DRW_CededLossPaid_Cnt-@EDW_DRW_CededLossPaid_Cnt_RDU-@DRW_CededLossPaid_RDU_CntKnown), @vdt_process_start_datetime
					UNION
					SELECT 'DRAGON Loss Res' , @DRW_CededLossReserve,@EDW_DRW_CededLossReserve, @DRW_CededLossReserve-@EDW_DRW_CededLossReserve
					, @DRW_CededLossReserve_Cnt,@EDW_DRW_CededLossReserve_Cnt, @DRW_CededLossReserve_CntKnown, abs(@DRW_CededLossReserve_Cnt-@EDW_DRW_CededLossReserve_Cnt-@DRW_CededLossReserve_CntKnown), @vdt_process_start_datetime
					--UNION
					--SELECT 'RDA DRAGON Premium' , 0,  0, 0
					--, @DRW_CededPremium_Cnt+@DRW_CededCommission_Cnt,  @EDW_DRW_Premium_Cnt_RDA, @DRW_CededPremium_CntKnown+@DRW_CededCommission_CntKnown,abs(@DRW_CededPremium_Cnt+@DRW_CededCommission_Cnt-@EDW_DRW_Premium_Cnt_RDA-@DRW_CededPremium_CntKnown-@DRW_CededCommission_CntKnown), @vdt_process_start_datetime
					--UNION
					--SELECT 'RDA DRAGON Loss Paid' , 0,  0, 0
					--, @DRW_CededLossPaid_Cnt,  @EDW_DRW_CededLossPaid_Cnt_RDA, @DRW_CededLossPaid_CntKnown,abs(@DRW_CededLossPaid_Cnt-@EDW_DRW_CededLossPaid_Cnt_RDA-@DRW_CededLossPaid_RDU_CntKnown), @vdt_process_start_datetime
					
					
				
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




