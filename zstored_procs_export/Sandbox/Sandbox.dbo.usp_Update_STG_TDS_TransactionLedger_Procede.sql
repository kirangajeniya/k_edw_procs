-- Database: Sandbox
-- Schema: dbo
-- Procedure: usp_Update_STG_TDS_TransactionLedger_Procede





CREATE PROCEDURE [dbo].[usp_Update_STG_TDS_TransactionLedger_Procede]
AS



	/*****************************************************************************
	**		Name:	dbo.usp_Update_STG_TDS_TransactionLedger_Procede 
	**		Desc:	Updates Procede staging tables:
	**		Tables:    [EDW_Staging].[Procede].[STG_TDS_TransactionLedger_Procede]
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		11/12/2015	Masha Shtaveman		initial verstion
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

		Declare @vdt_partition_datetime datetime
	
	
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

       BEGIN TRANSACTION 
			--SELECT  @vdt_partition_datetime = current_partition_date 
			--FROM    EDW_PREPROD..partition_manager
			--WHERE   table_name = 'ALL'

			UPDATE Sandbox.[Procede].[STG_TDS_TransactionLedger_Procede]
			SET [Time_EntryDate] = [Time_SessionDate]
			where [Time_EntryDate] is NULL
			;

			--Premium
			UPDATE Sandbox.[Procede].[STG_TDS_TransactionLedger_Procede]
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
							[StatsLedgerSeq] = TRX.[StatsLedgerSeq]
			FROM [EDW_PREPROD].[WHSUSR].[RS_DIRECT_ACCOUNT] TRX
			JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ccy ON TRX.ORIG_ORIG_CURR_OID collate SQL_Latin1_General_CP1_CI_AS = ccy.BE_ID
			WHERE Sandbox.[Procede].[STG_TDS_TransactionLedger_Procede].[TRANSACTION_REFERENCE] collate SQL_Latin1_General_CP1_CI_AS = TRX.[TRANSACTION_REFERENCE]
			and PremiumLossIndicator = 'P' --AND TRX.accounting_period_date < @vdt_partition_datetime
			;

			--Losses
			
			UPDATE Sandbox.[Procede].[STG_TDS_TransactionLedger_Procede]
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
			 ClaimReferenceNum =  TRX.TRANS_REF2
			FROM [EDW_PREPROD].[WHSUSR].[RS_DIRECT_ACCOUNT] TRX
			JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ccy ON TRX.ORIG_ORIG_CURR_OID collate SQL_Latin1_General_CP1_CI_AS = ccy.BE_ID
			WHERE Sandbox.[Procede].[STG_TDS_TransactionLedger_Procede].[TRANSACTION_REFERENCE] collate SQL_Latin1_General_CP1_CI_AS = LEFT(TRX.TRANSACTION_REFERENCE, LEN(TRX.TRANSACTION_REFERENCE) -1 )
			AND  Sandbox.[Procede].[STG_TDS_TransactionLedger_Procede].CEDED_MSTR_PLCY_OID is NULL
			and PremiumLossIndicator = 'L' --AND TRX.accounting_period_date >= @vdt_partition_datetime
;

			--system write-off
			UPDATE Sandbox.[Procede].[STG_TDS_TransactionLedger_Procede]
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
			UPDATE Sandbox.[Procede].[STG_TDS_TransactionLedger_Procede]
			SET [TRANS_REF1] = [CededTransactionCode] 
			WHERE  [TRANS_REF1] is NULL
			;
			
			-- Amounts
			UPDATE Sandbox.[Procede].[STG_TDS_TransactionLedger_Procede]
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
			
			
			
			
							
			COMMIT TRANSACTION 

		END TRY

		BEGIN CATCH
			
			IF @@TRANCOUNT > 0 
				BEGIN
					ROLLBACK TRANSACTION ;
				END

			
			RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

		END CATCH	





