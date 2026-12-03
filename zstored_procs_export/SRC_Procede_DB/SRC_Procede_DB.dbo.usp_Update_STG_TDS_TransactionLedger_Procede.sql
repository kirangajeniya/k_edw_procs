-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_Update_STG_TDS_TransactionLedger_Procede


CREATE PROCEDURE dbo.usp_Update_STG_TDS_TransactionLedger_Procede
AS



	/*****************************************************************************
	**		Name:	dbo.usp_Update_STG_TDS_TransactionLedger_Procede 
	**		Desc:	Updates Procede staging tables:
	**		Tables:    [EDW_Staging].[Procede].[STG_TDS_TransactionLedger_Procede]
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		11/12/2015	Masha Shtaveman		initial verstion
	**      2024/11/06  V.Savchuk           Using of _IN tables removed
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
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

			UPDATE EDW_Staging.[Procede].[STG_TDS_TransactionLedger_Procede]
			SET [Time_EntryDate] = [Time_SessionDate]
			where [Time_EntryDate] is NULL
			;

			--Premium
			UPDATE EDW_Staging.[Procede].[STG_TDS_TransactionLedger_Procede]
			SET [CEDED_MSTR_PLCY_OID] = TRX.[CEDED_MSTR_PLCY_OID],
				[DIRECT_MSTR_PLCY_OID] = TRX.[DIRECT_MSTR_PLCY_OID],
				[TXN_BRCH_OID] = TRX.[TXN_BRCH_OID],
				[TRANSACTION_LOB_OID] = TRX.[TRANSACTION_LOB_OID],
				[TRANSACTION_ASLOB_OID] = TRX.[TRANSACTION_ASLOB_OID],
				[TRANS_REF1] = TRX.[TRANS_REF1], 
							[POLICY_SOURCE] = TRX.[POLICY_SOURCE],
				[TRANSACTIONICPFLAG]  = TRX.[TRANSACTIONICPFLAG] ,
				[TRANSACTIONICP] = TRX.[TRANSACTIONICP],
				[ForeignExchangeRate_Tran] = TRX.[TRANSACTION_FXRATE],
				[OrigCurrencyCode_Tran]  = ccy.ORIG_CURR_CD,
							[StatsLedgerSeq] = TRX.[StatsLedgerSeq],
							source_key = TRX.source_key
			FROM [EDW_PREPROD].[WHSUSR].[RS_DIRECT_ACCOUNT] TRX
			JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ccy ON TRX.ORIG_ORIG_CURR_OID collate SQL_Latin1_General_CP1_CI_AS = ccy.BE_ID
			WHERE EDW_Staging.[Procede].[STG_TDS_TransactionLedger_Procede].[TRANSACTION_REFERENCE] collate SQL_Latin1_General_CP1_CI_AS = TRX.[TRANSACTION_REFERENCE]
			and PremiumLossIndicator = 'P' 
			and TRX.CEDED_MSTR_PLCY_OID like 'RI%'
			;

			--One more Premium Update for corrrection transactions (CEDE-C) 
			UPDATE  STG 
			SET [CEDED_MSTR_PLCY_OID] = TRX.[CEDED_MSTR_PLCY_OID],
				[DIRECT_MSTR_PLCY_OID] = TRX.[DIRECT_MSTR_PLCY_OID],
				[TXN_BRCH_OID] = TRX.[TXN_BRCH_OID],
				[TRANSACTION_LOB_OID] = TRX.[TRANSACTION_LOB_OID],
				[TRANSACTION_ASLOB_OID] = TRX.[TRANSACTION_ASLOB_OID],
				[TRANS_REF1] = TRX.[TRANS_REF1], 
							[POLICY_SOURCE] = TRX.[POLICY_SOURCE],
				[TRANSACTIONICPFLAG]  = TRX.[TRANSACTIONICPFLAG] ,
				[TRANSACTIONICP] = TRX.[TRANSACTIONICP],
				[ForeignExchangeRate_Tran] = TRX.[TRANSACTION_FXRATE],
				[OrigCurrencyCode_Tran]  = ccy.ORIG_CURR_CD,
							[StatsLedgerSeq] = TRX.[StatsLedgerSeq],
							source_key = TRX.source_key
			FROM EDW_Staging.[Procede].[STG_TDS_TransactionLedger_Procede] STG 
			JOIN [EDW_PREPROD].[WHSUSR].[RS_DIRECT_ACCOUNT] TRX
			ON  STG.[TRANSACTION_REFERENCE] collate SQL_Latin1_General_CP1_CI_AS = LEFT(TRX.TRANSACTION_REFERENCE, LEN(TRX.TRANSACTION_REFERENCE) -3 ) 
			and  PremiumLossIndicator = 'P' and TRX.CEDED_MSTR_PLCY_OID like 'RI%' AND TRX.AUDITNumber like 'TRI%_C'
			JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ccy ON TRX.ORIG_ORIG_CURR_OID collate SQL_Latin1_General_CP1_CI_AS = ccy.BE_ID
			;

			--Losses
			UPDATE EDW_Staging.[Procede].[STG_TDS_TransactionLedger_Procede]
			SET [CEDED_MSTR_PLCY_OID] = TRX.[CEDED_MSTR_PLCY_OID],
				[DIRECT_MSTR_PLCY_OID] = TRX.[DIRECT_MSTR_PLCY_OID],
				[TXN_BRCH_OID] = TRX.[TXN_BRCH_OID],
				[TRANSACTION_LOB_OID] = TRX.[TRANSACTION_LOB_OID],
				[TRANSACTION_ASLOB_OID] = TRX.[TRANSACTION_ASLOB_OID],
				[TRANS_REF1] = TRX.[TRANS_REF1],
				[POLICY_SOURCE] = TRX.[POLICY_SOURCE],
				[TRANSACTIONICPFLAG]  = TRX.[TRANSACTIONICPFLAG] ,
				[TRANSACTIONICP] = TRX.[TRANSACTIONICP],
				[ForeignExchangeRate_Tran] = TRX.[TRANSACTION_FXRATE],
				[OrigCurrencyCode_Tran]  = ccy.ORIG_CURR_CD,
							[StatsLedgerSeq] = TRX.[StatsLedgerSeq],
							ClaimReferenceNum =  TRX.TRANS_REF2,
							source_key = TRX.source_key
			FROM [EDW_PREPROD].[WHSUSR].[RS_DIRECT_ACCOUNT] TRX
			JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ccy ON TRX.ORIG_ORIG_CURR_OID collate SQL_Latin1_General_CP1_CI_AS = ccy.BE_ID
			WHERE EDW_Staging.[Procede].[STG_TDS_TransactionLedger_Procede].[TRANSACTION_REFERENCE] collate SQL_Latin1_General_CP1_CI_AS = LEFT(TRX.TRANSACTION_REFERENCE, LEN(TRX.TRANSACTION_REFERENCE) -1 )
			AND  EDW_Staging.[Procede].[STG_TDS_TransactionLedger_Procede].CEDED_MSTR_PLCY_OID is NULL
			and PremiumLossIndicator = 'L' 
			and TRX.CEDED_MSTR_PLCY_OID like 'RI%'
			AND LEN(TRX.TRANSACTION_REFERENCE) > 1
			;

			--system write-off
			UPDATE EDW_Staging.[Procede].[STG_TDS_TransactionLedger_Procede]
			SET CEDED_MSTR_PLCY_OID  = '9033237', --Uncoded
			DIRECT_MSTR_PLCY_OID = '9033237', --Uncoded
			TXN_BRCH_OID   = '19764097', --Uncoded
			TRANSACTION_LOB_OID  = '30461636',--9999
			TRANSACTION_ASLOB_OID = '42668111',--not applicable
			[POLICY_SOURCE] = 'Not classified at this level',
			[ForeignExchangeRate_Tran] = [ForeignExchangeRate_Cash],
			[OrigCurrencyCode_Tran]  =[TranCurrencyCode]
			WHERE CEDED_MSTR_PLCY_OID is NULL
			;
			UPDATE EDW_Staging.[Procede].[STG_TDS_TransactionLedger_Procede]
			SET [TRANS_REF1] = [CededTransactionCode] 
			WHERE  [TRANS_REF1] is NULL
			;
			----Pre-paids
			--UPDATE EDW_Staging.[Procede].[STG_TDS_TransactionLedger_Procede]
			--SET 
			--DIRECT_MSTR_PLCY_OID = '9033237', --Uncoded
			--TXN_BRCH_OID   = '19764097', --Uncoded
			--TRANSACTION_LOB_OID  = '30461636',--9999
			--TRANSACTION_ASLOB_OID = '42668111',--not applicable
			--[POLICY_SOURCE] = 'Not classified at this level',
			--[ForeignExchangeRate_Tran] = [ForeignExchangeRate_Cash],
			--[OrigCurrencyCode_Tran]  = [TranCurrencyCode]
			--WHERE DIRECT_MSTR_PLCY_OID is NULL

			-- Amounts
			UPDATE EDW_Staging.[Procede].[STG_TDS_TransactionLedger_Procede]
			SET 
			Amount = cast( round( CASE [TranCurrencyCode] 
				WHEN 'USD' THEN 
					CASE [OrigCurrencyCode_Tran] 
						WHEN 'USD' THEN TransactionAmount
						ELSE TransactionAmount*[ForeignExchangeRate_Tran]
					END
				ELSE TransactionAmount END,2 )  as MONEY), 

  			Amount_USD = cast( round( CASE [TranCurrencyCode] 
				WHEN 'USD' THEN TransactionAmount
				ELSE TransactionAmount/[ForeignExchangeRate_Tran]  END, 2)   as MONEY) 
			
			
			
			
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

			SET @vs_user_message = 'Error: Updating Procede.usp_Update_V_Procede_RI_Premium_TRX between '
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


