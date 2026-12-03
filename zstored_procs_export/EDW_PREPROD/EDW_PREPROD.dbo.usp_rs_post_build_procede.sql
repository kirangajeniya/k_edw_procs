-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_rs_post_build_procede


CREATE PROCEDURE [dbo].[usp_rs_post_build_procede]
AS

  /*****************************************************************************
   **  Name:  dbo.usp_rs_post_build_procede
   *****************************************************************************
   **  Date:       Author:          Description:
   **  ----------  ---------------  --------------------------------------------
   **  ?			?			    Initial Version
   **  2025-05-09	Vl.Savchuk		DENG-59 Updating of RS_DIRECT_* records created by current build only
   *****************************************************************************/

    SET NOCOUNT ON;
	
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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

	DECLARE @vdt_partition_datetime DATETIME
	SELECT  @vdt_partition_datetime = current_partition_date
	FROM    EDW_PREPROD..partition_manager
	WHERE   table_name = 'ALL'

	DECLARE @build_start_datetime DATETIME = ETL.build.GetCurrentBuildStartDateTime()
	DECLARE @builds_count INT = ETL.build.GetBuildsCountForPeriod(CAST(@vdt_partition_datetime AS DATE))

    BEGIN TRY 

        BEGIN TRANSACTION; 

		/* Check updated OpenBalances for the Premium transactions*/
		IF EXISTS (	SELECT  1  
			FROM [src_procede_db].[dbo].[OutwardBridgeLoadControl]
			WHERE  OutwardBridgeName = 'OUTCASHUPDATEPREM'  and [LoadFlag] =1)
		BEGIN 
			--07202021 - TDS_DIRECT_UNDERWRITING_PROCEDE_RI is being updated in the usp_post_build_procede_updates
			/*UPDATE TDS
			SET SETTL_DUE_DT =  TRX.SettlementDueDate,
				UnallocatedTranAmount = cast(round( CASE TRX.[Procede_CurrencyCode]
					WHEN 'USD' THEN 
						CASE ccy.ORIG_CURR_CD
							WHEN 'USD' THEN TRX.UnallocatedTranAmount
							ELSE TRX.UnallocatedTranAmount*TDS.FINANCIALS_EXCHANGE_RATE	END
					ELSE TRX.UnallocatedTranAmount END,2) as MONEY),
		 
				UnallocatedTranAmountUSD =  cast(round(CASE TRX.[Procede_CurrencyCode]
					WHEN 'USD' THEN TRX.UnallocatedTranAmount
					ELSE TRX.UnallocatedTranAmount/TDS.FINANCIALS_EXCHANGE_RATE END,2) as MONEY),

				[ALLOCATION_STATUS]	= CASE TRX.UnallocatedTranAmount WHEN TRX.[TransactionAmount] THEN '7203983' WHEN 0.00 THEN '7203987' ELSE '7203991' END
			FROM EDW_Staging.[Procede].[STG_TDS_TRX_OpenBalance_Procede_RI] TRX
			JOIN EDW_PREPROD.Procede.TDS_DIRECT_UNDERWRITING_PROCEDE_RI TDS ON TDS.AUDIT_NBR collate database_default = TRX.[AuditNumber]
			AND TRX.PremiumLossFlag = 'P'
			JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ccy ON TDS.[ORIG_ORIGINAL_CURRENCY] collate  Latin1_General_CI_AI = ccy.BE_ID

		-- Update other allocated/unallocated columns in TDS_DIRECT_UNDERWRITING_PROCEDE_RI
			UPDATE TDS
			SET [TOT_ALLOC_AMT_ORIG] = TDS.[TRANSACTION_AMOUNT] - TDS.UnallocatedTranAmount ,
				[TOT_ALLOC_AMT_USD] = TDS.[TRANSACTION_AMOUNT__USD_] - TDS.UnallocatedTranAmountUSD ,
				[CLOSED_AMT_ORIG] = TDS.[TRANSACTION_AMOUNT] - TDS.UnallocatedTranAmount ,
				[CLOSED_AMT_USD] = TDS.[TRANSACTION_AMOUNT__USD_] - TDS.UnallocatedTranAmountUSD ,
				[TOT_UNALLOCATED_ORIG] = TDS.[UnallocatedTranAmount],
				[TOT_UNALLOCATED_USD] = TDS.[UnallocatedTranAmountUSD]
			FROM EDW_Staging.[Procede].[STG_TDS_TRX_OpenBalance_Procede_RI] TRX
			JOIN EDW_PREPROD.Procede.TDS_DIRECT_UNDERWRITING_PROCEDE_RI TDS ON TDS.AUDIT_NBR collate database_default = TRX.[AuditNumber]
			AND TRX.PremiumLossFlag = 'P'*/


		--Update  allocated/unallocated columns in RS_DIRECT_UNDERWRITING 
			UPDATE  RDU
			SET     [ALLOC_STATUS_OID] = TDS.[ALLOCATION_STATUS] ,
					[TOT_ALLOC_AMT_ORIG] = TDS.[TOT_ALLOC_AMT_ORIG] ,
					[TOT_ALLOC_AMT_USD] = TDS.[TOT_ALLOC_AMT_USD] ,
					[CLSD_AMT_ORIG] = TDS.[CLOSED_AMT_ORIG] ,
					[CLSD_AMT_USD] = TDS.[CLOSED_AMT_USD] ,
					[TOT_UNALLOCATED_ORIG] = TDS.[TOT_UNALLOCATED_ORIG] ,
					[TOT_UNALLOCATED_USD] = TDS.[TOT_UNALLOCATED_USD] 
					--,[SETTL_DUE_DT] = TDS.SETTL_DUE_DT ----2025/09/16 changes
			FROM	EDW_PREPROD.Procede.TDS_DIRECT_UNDERWRITING_PROCEDE_RI TDS
                JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU ON RDU.AUDIT_NBR COLLATE DATABASE_DEFAULT = TDS.AUDIT_NBR
                JOIN EDW_Staging.[Procede].[STG_TDS_TRX_OpenBalance_Procede_RI] TRX ON TDS.AUDIT_NBR COLLATE DATABASE_DEFAULT = TRX.[AuditNumber]
                                                              AND TRX.PremiumLossFlag = 'P'
			WHERE RDU.accounting_period_date = @vdt_partition_datetime
				AND (RDU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RDU.accounting_period_date, RDU.insert_datetime, @builds_count) = 1 )

			--Update  allocated/unallocated columns in RS_DIRECT_ACCOUNT 
			UPDATE  RDA
			SET [TOT_ALLOC_AMT_ORIG] = TDS.[TOT_ALLOC_AMT_ORIG] ,
                [TOT_ALLOC_AMT_USD] = TDS.[TOT_ALLOC_AMT_USD] ,
                [CLSD_AMT_ORIG] = TDS.[CLOSED_AMT_ORIG] ,
                [CLSD_AMT_USD] = TDS.[CLOSED_AMT_USD] ,
                [TOT_UNALLOCATED_ORIG] = TDS.[TOT_UNALLOCATED_ORIG] ,
                [TOT_UNALLOCATED_USD] = TDS.[TOT_UNALLOCATED_USD] ,
                ALLOC_STATUS_OID = TDS.[ALLOCATION_STATUS],
               [SettlementDue_DT] = TDS.SETTL_DUE_DT
			FROM    [EDW_PREPROD].[Procede].[TDS_DIRECT_UNDERWRITING_PROCEDE_RI] TDS
                JOIN [EDW_PREPROD].[WHSUSR].[RS_DIRECT_ACCOUNT] RDA ON RDA.[AuditNumber] = TDS.AUDIT_NBR
                JOIN EDW_Staging.[Procede].[STG_TDS_TRX_OpenBalance_Procede_RI] STG ON TDS.AUDIT_NBR COLLATE DATABASE_DEFAULT = STG.[AuditNumber]
                AND STG.PremiumLossFlag = 'P'
			WHERE RDA.accounting_period_date = @vdt_partition_datetime
				AND (RDA.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RDA.accounting_period_date, RDA.insert_datetime, @builds_count) = 1 )
			
		END
		/*End Premium Update*/



		/* Check updated OpenBalances for the Loss transactions*/
		IF EXISTS (	SELECT  1  
			FROM [src_procede_db].[dbo].[OutwardBridgeLoadControl]
			WHERE  OutwardBridgeName = 'OUTCASHUPDATELOSS'  and [LoadFlag] =1)
		BEGIN 

			--07202021 - use temp table
			SELECT  * INTO #Temp_Loss
			FROM EDW_Staging.[Procede].[STG_TDS_TRX_OpenBalance_Procede_RI]
			where PremiumLossFlag = 'L'

			/*TDS_CLAIM_PROCEDE_RI is being updated in the usp_post_build_procede_updates*/
			--UPDATE TDS
			--SET SettlementDueDate =  TRX.SettlementDueDate,
			--	UnallocatedTranAmount = CAST( round( CASE TRX.[Procede_CurrencyCode]
			--		WHEN 'USD' THEN 
			--			CASE ccy.ORIG_CURR_CD
			--				WHEN 'USD' THEN TRX.UnallocatedTranAmount
			--				ELSE TRX.UnallocatedTranAmount*TDS.CLAIMTRANSACTIONFXRATE	END
			--		ELSE TRX.UnallocatedTranAmount END,2) as MONEY),
		 
			--	UnallocatedTranAmountUSD =  cast(round( CASE TRX.[Procede_CurrencyCode]
			--		WHEN 'USD' THEN TRX.UnallocatedTranAmount
			--		ELSE TRX.UnallocatedTranAmount/TDS.CLAIMTRANSACTIONFXRATE END,2 ) as MONEY)
			--FROM  #Temp_Loss TRX --EDW_Staging.[Procede].[STG_TDS_TRX_OpenBalance_Procede_RI] TRX
			--JOIN EDW_Staging.Procede.TDS_CLAIM_PROCEDE_RI TDS ON
			--TDS.TRANSACTION_ID  = TRX.TRANSACTION_ID
			--AND TRX.PremiumLossFlag = 'L'
			--JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ccy ON TDS.[ORIG_ORIGINAL_CURRENCY] collate  Latin1_General_CI_AI  = ccy.BE_ID
			
			
			--Update  allocated/unallocated columns in RS_DIRECT_UNDERWRITING
			UPDATE  RDU
			SET     [ALLOC_STATUS_OID] = CASE TRX.UnallocatedTranAmount
                                       WHEN TRX.TransactionAmount
                                       THEN '7203983'
                                       WHEN 0.00 THEN '7203987'
                                       ELSE '7203991'
                                     END ,
                [TOT_ALLOC_AMT_ORIG] = CASE WHEN MVT2.CLM_MVMT_TYP2_CD IN (
                                                 'SUB', 'SAL' ) THEN ( -1 )
                                            ELSE 1
                                       END
                * CAST(TDS.TRAN_AMT - TDS.UnallocatedTranAmount AS MONEY) ,
                [TOT_ALLOC_AMT_USD] = CASE WHEN MVT2.CLM_MVMT_TYP2_CD IN (
                                                'SUB', 'SAL' ) THEN ( -1 )
                                           ELSE 1
                                      END
                * CAST(TDS.TRAN_AMT_USD - TDS.UnallocatedTranAmountUSD AS MONEY) ,
                [CLSD_AMT_ORIG] = CASE WHEN MVT2.CLM_MVMT_TYP2_CD IN ( 'SUB',
                                                              'SAL' )
                                       THEN ( -1 )
                                       ELSE 1
                                  END
                * CAST(TDS.TRAN_AMT - TDS.UnallocatedTranAmount AS MONEY) ,
                [CLSD_AMT_USD] = CASE WHEN MVT2.CLM_MVMT_TYP2_CD IN ( 'SUB',
                                                              'SAL' )
                                      THEN ( -1 )
                                      ELSE 1
                                 END
                * CAST(TDS.TRAN_AMT_USD - UnallocatedTranAmountUSD AS MONEY) ,
                TOT_UNALLOCATED_ORIG = CASE WHEN MVT2.CLM_MVMT_TYP2_CD IN (
                                                 'SUB', 'SAL' ) THEN ( -1 )
                                            ELSE 1
                                       END * TDS.UnallocatedTranAmount ,
                TOT_UNALLOCATED_USD = CASE WHEN MVT2.CLM_MVMT_TYP2_CD IN (
                                                'SUB', 'SAL' ) THEN ( -1 )
                                           ELSE 1
                                      END * TDS.UnallocatedTranAmountUSD
			FROM      #Temp_Loss TRX --EDW_Staging.[Procede].[STG_TDS_TRX_OpenBalance_Procede_RI] TRX
                INNER JOIN EDW_Staging.Procede.TDS_CLAIM_PROCEDE_RI TDS ON TDS.TRANSACTION_ID = TRX.TRANSACTION_ID
                                                      --        AND TRX.PremiumLossFlag = 'L'
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU ON RDU.[TRANSACTION_REFERENCE]  COLLATE DATABASE_DEFAULT = TRX.TRANSACTION_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_CLAIM_MVMT_TYPE2 MVT2 ON TDS.CLAIM_MVMT_TYPE_2 COLLATE DATABASE_DEFAULT = MVT2.BE_ID
                                                              AND MVT2.END_DATE = '12/31/9999'
			WHERE RDU.accounting_period_date = @vdt_partition_datetime
				AND (RDU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RDU.accounting_period_date, RDU.insert_datetime, @builds_count) = 1 )

			--Update  allocated/unallocated columns in RS_DIRECT_ACCOUNT 
				UPDATE  RDA
				SET     [ALLOC_STATUS_OID] = CASE TRX.UnallocatedTranAmount
                                       WHEN TRX.TransactionAmount
                                       THEN '7203983'
                                       WHEN 0.00 THEN '7203987'
                                       ELSE '7203991'
                                     END ,
						[TOT_ALLOC_AMT_ORIG] = CASE WHEN MVT2.CLM_MVMT_TYP2_CD IN (
                                                 'SUB', 'SAL' ) THEN ( -1 )
                                            ELSE 1
                                       END
							* CAST(TDS.TRAN_AMT - TDS.UnallocatedTranAmount AS MONEY) ,
						[TOT_ALLOC_AMT_USD] = CASE WHEN MVT2.CLM_MVMT_TYP2_CD IN (
                                                'SUB', 'SAL' ) THEN ( -1 )
                                           ELSE 1
                                      END
							* CAST(TDS.TRAN_AMT_USD - TDS.UnallocatedTranAmountUSD AS MONEY) ,
						[CLSD_AMT_ORIG] = CASE WHEN MVT2.CLM_MVMT_TYP2_CD IN ( 'SUB',
                                                              'SAL' )
                                       THEN ( -1 )
                                       ELSE 1
                                  END
								* CAST(TDS.TRAN_AMT - TDS.UnallocatedTranAmount AS MONEY) ,
						[CLSD_AMT_USD] = CASE WHEN MVT2.CLM_MVMT_TYP2_CD IN ( 'SUB',
                                                              'SAL' )
                                      THEN ( -1 )
                                      ELSE 1
                                 END
								* CAST(TDS.TRAN_AMT_USD - UnallocatedTranAmountUSD AS MONEY) ,
						TOT_UNALLOCATED_ORIG = CASE WHEN MVT2.CLM_MVMT_TYP2_CD IN (
                                                 'SUB', 'SAL' ) THEN ( -1 )
                                            ELSE 1
                                       END * TDS.UnallocatedTranAmount ,
						TOT_UNALLOCATED_USD = CASE WHEN MVT2.CLM_MVMT_TYP2_CD IN (
                                                'SUB', 'SAL' ) THEN ( -1 )
                                           ELSE 1
                                      END * TDS.UnallocatedTranAmountUSD ,
						[SettlementDue_DT] = TRX.SettlementDueDate
				FROM  #Temp_Loss TRX --  EDW_Staging.[Procede].[STG_TDS_TRX_OpenBalance_Procede_RI] TRX
				INNER JOIN EDW_Staging.Procede.TDS_CLAIM_PROCEDE_RI TDS ON TDS.TRANSACTION_ID = TRX.TRANSACTION_ID
                                                      --        AND TRX.PremiumLossFlag = 'L'
                INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT RDA ON RDA.[TRANSACTION_REFERENCE]  COLLATE DATABASE_DEFAULT = TRX.TRANSACTION_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_CLAIM_MVMT_TYPE2 MVT2 ON TDS.CLAIM_MVMT_TYPE_2 COLLATE DATABASE_DEFAULT = MVT2.BE_ID
                                                              AND MVT2.END_DATE = '12/31/9999'
				WHERE RDA.accounting_period_date = @vdt_partition_datetime
					AND (RDA.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RDA.accounting_period_date, RDA.insert_datetime, @builds_count) = 1 )

				DROP TABLE #Temp_Loss

		END
		/*End Loss Update*/
		
			
		/*Load Cash Items*/	
		--Commented 08/06/2021 - as not being used
	--	DELETE  FROM [EDW_PREPROD].[WHSUSR].[RS_DIRECT_ACCOUNT]
	--	WHERE   AuditNumber LIKE 'TCASH-%'; 

	--	INSERT  INTO EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT
	--		( CEDED_MSTR_PLCY_OID ,
	--		  DIRECT_MSTR_PLCY_OID ,
	--		  ACCT_MSTR_OID ,
	--		  ACCOUNTED_FROM_DAY__OID ,
	--		  ACCOUNTED_TO_DAY__OID ,
	--		  ACCOUNTING_DAY__OID ,
	--		  ACCOUNTING_PERIOD_MONTH__ ,
	--		  ALLOC_STATUS_OID ,
	--		  ENTRY_DATE_DAY__OID ,
	--		  GROSS_RI_OID ,
	--		  JRNL_OID ,
	--		  ORIG_ORIG_CURR_OID ,
	--		  PART_OID ,
	--		  REPORTING_DAY__OID ,
	--		  TRANSACTION_DATE_DAY__OID ,
	--		  TRANSACTION_DATE ,
	--		  SETTLEMENT_ORIG_CURR_OID ,
	--		  PAYEE_OID ,
	--		  TXN_ORIGIN_OID ,
	--		  TXN_TYPE_OID ,
	--		  TRANSACTION_ASSURED_OID ,
	--		  TXN_BRCH_OID ,
	--		  TRANSACTION_BROKER_OID ,
	--		  TRANSACTION_INSURER_OID ,
	--		  NARRATIVE_OID ,
	--		  TRANSACTION_LOB_OID ,
	--		  TRANSACTION_ASLOB_OID ,
	--		  PREALLOCATION_GROUP_OID ,
	--		  TRANSACTION_REFERENCE ,
	--		  TRANS_REF1 ,
	--		  TRANS_REF2 ,
	--		  AuditNumber ,
	--		  StatsLedgerSeq ,
	--		  StatsHeaderSeq ,
	--		  StatsPostingSeq ,
	--		  SettlementDue_DT ,
	--		  TransDesc ,
	--		  WRITE_OFF_AMT_USD ,
	--		  CLSD_AMT_ORIG ,
	--		  CLSD_AMT_USD ,
	--		  SETTLE_EXC_DIFF_USD ,
	--		  TOT_ALLOC_AMT_ORIG ,
	--		  TOT_ALLOC_AMT_USD ,
	--		  TOT_UNALLOCATED_ORIG ,
	--		  TOT_UNALLOCATED_USD ,
	--		  WRITE_OFF_AMT_ORIG ,
	--		  WRITEOFFAMTSETT ,
	--		  CLSD_AMT_SETT ,
	--		  SETTLE_EXC_DIFF_SETT ,
	--		  POLICY_SOURCE ,
	--		  is_procede ,
	--		  accounting_period_date
	--		)
	--		SELECT  CEDED_MSTR_PLCY_OID = CAST('9033237' AS VARCHAR(30)) , --Uncoded
	--				DIRECT_MSTR_PLCY_OID = CAST('9033237' AS VARCHAR(30)) , --Uncoded
	--				ACCT_MSTR_OID = acctmstr.BE_ID ,--new
	--				ACCOUNTED_FROM_DAY__OID = '63814' , --1/1/1900
	--				ACCOUNTED_TO_DAY__OID = '63814' , --1/1/1900
	--				ACCOUNTING_DAY__OID = mt_acct.BE_ID ,
	--				ACCOUNTING_PERIOD_MONTH__ = mt_acctperiod.MONTH_ ,
	--				ALLOC_STATUS_OID = alloc.BE_ID ,
	--				ENTRY_DATE_DAY__OID = mt_entry.BE_ID ,
	--				GROSS_RI_OID = '486622' , -- GROS
	--				JRNL_OID = jnl.BE_ID ,
	--				ORIG_ORIG_CURR_OID = currency.BE_ID , -- USD,
	--				PART_OID = '7061534' , -- uncoded, 
	--				REPORTING_DAY__OID = '63814' ,   --1/1/1900
	--				TRANSACTION_DATE_DAY__OID = mt_txn.BE_ID ,
	--				[TRANSACTION_DATE] = trx.TransactionDate ,
	--				SETTLEMENT_ORIG_CURR_OID = currency.BE_ID , ---new
	----PAYEE_OID			= isnull(py.BE_ID,'7065194'), 
	--				PAYEE_OID = CAST(ISNULL(trx.PayeeCode, '7065194') AS VARCHAR(10)) ,
	--				TXN_ORIGIN_OID = txnorigin.BE_ID ,--new
	--				TXN_TYPE_OID = tt.BE_ID ,
	--				TRANSACTION_ASSURED_OID = ISNULL(tass.BE_ID, '22963056') ,
	--				TXN_BRCH_OID = '19764097' --Uncoded
	--				,
	--				TRANSACTION_BROKER_OID = '22963066' ,--Uncoded  
	--				TRANSACTION_INSURER_OID = ISNULL(tins.BE_ID, '22918111') ,
	--				NARRATIVE_OID = '24010831' ,
	--				TRANSACTION_LOB_OID = '30461636' ,--9999
	--				TRANSACTION_ASLOB_OID = '42668111' ,--not applicable
	--				PREALLOCATION_GROUP_OID = '27907336' ,--not applicable
	--				TRANSACTION_REFERENCE = AuditNumber ,
	--				TRANS_REF1 = TransactionRef1 ,
	--				TRANS_REF2 = TransactionRef2 ,
	--				AuditNumber = AuditNumber ,
	--				StatsLedgerSeq = StatsLedgerSeq ,
	--				STATSHEADERSEQ = 0 ,
	--				StatsPostingSeq = 0 ,
	--				SettlementDue_DT = SettlementDueDate ,
	--				TransDesc = TransDesc ,
	--				[WRITE_OFF_AMT_USD] = [CashItemSuspenseWriteOffAmtUSD] ,
	--				[CLSD_AMT_ORIG] = [AppliedAmount] ,
	--				[CLSD_AMT_USD] = [AppliedAmountUSD] ,
	--				[SETTLE_EXC_DIFF_USD] = 0.00 ,
	--				[TOT_ALLOC_AMT_ORIG] = [AppliedAmount] ,
	--				[TOT_ALLOC_AMT_USD] = [AppliedAmountUSD] ,
	--				[TOT_UNALLOCATED_ORIG] = [UnallocatedTranAmount] ,
	--				[TOT_UNALLOCATED_USD] = [UnallocatedTranAmountUSD] ,
	--				[WRITE_OFF_AMT_ORIG] = [CashItemSuspenseWriteOffAmt] ,
	--				[WRITEOFFAMTSETT] = 0.00 ,
	--				[CLSD_AMT_SETT] = 0.00 ,
	--				[SETTLE_EXC_DIFF_SETT] = 0.00 ,
	--				[POLICY_SOURCE] = 'Not classified at this level' ,
	--				is_procede = 1 ,
	--				accounting_period_date = mt_acctperiod.K2PERIOD_OF_TIME
	--		FROM    [EDW_Staging].[Procede].[STG_TDS_CashItem_Summary_Procede] trx
	--				INNER JOIN EDW_PREPROD.dbo.MAP_TIME mt_acct ON Time_AccountingDate COLLATE DATABASE_DEFAULT = mt_acct.DAY_CODE
	--				LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ACCT_MSTR_EDW acctmstr ON 'P'
	--															  + trx.AccountMaster COLLATE DATABASE_DEFAULT = acctmstr.ACCT_MSTR_CD
	--															  AND acctmstr.END_DATE = '12/31/9999'
	--															  AND [ACCT_BRCH_CD] = '-9999'
	--				INNER JOIN EDW_PREPROD.dbo.MAP_TIME mt_acctperiod ON Time_AccountingPeriod
	--															  + 'D01' COLLATE DATABASE_DEFAULT = mt_acctperiod.DAY_CODE
	--				INNER JOIN EDW_PREPROD.dbo.MAP_TIME mt_txn ON Time_TransactionDate COLLATE DATABASE_DEFAULT = mt_txn.DAY_CODE
	--				INNER JOIN EDW_PREPROD.dbo.MAP_TIME mt_entry ON Time_EntryDate COLLATE DATABASE_DEFAULT = mt_entry.DAY_CODE
	--				INNER JOIN EDW_PREPROD.dbo.ATT_TXN_TYPE tt ON trx.TransactionTypeCode COLLATE DATABASE_DEFAULT = tt.TXN_TYPE_CD
	--															  AND tt.END_DATE = '12/31/9999'
	--				INNER JOIN EDW_PREPROD.dbo.ATT_JRNL jnl ON trx.JournalTypeCode COLLATE DATABASE_DEFAULT = jnl.JRNL_CD
	--														   AND jnl.END_DATE = '12/31/9999'
	--				INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER tins ON trx.[CashItemInsurerCode] COLLATE DATABASE_DEFAULT = tins.TRANSACTION_INSURER_CODE
	--															  AND tins.END_DATE = '12/31/9999'
	--				INNER JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS alloc ON trx.AllocationStatus COLLATE DATABASE_DEFAULT = alloc.ALLOC_CD
	--															  AND alloc.END_DATE = '12/31/9999'
	--				INNER JOIN EDW_PREPROD.dbo.ATT_ORIG_CURR currency ON trx.OrigCurrencyCode COLLATE DATABASE_DEFAULT = currency.ORIG_CURR_CD
	--															  AND currency.END_DATE = '12/31/9999'
	--				INNER JOIN EDW_PREPROD.dbo.ATT_TXN_ORIGIN txnorigin ON trx.Trans_Origin COLLATE DATABASE_DEFAULT = txnorigin.TXN_ORIGIN_CD
	--															  AND txnorigin.END_DATE = '12/31/9999'
	--				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASSURED tass ON trx.[CashItemAssuredCode] COLLATE DATABASE_DEFAULT = tass.TRANSACTION_ASSURED_CODE
	--															  AND tass.END_DATE = '12/31/9999';
		
		
		
			/*Update Load Control table*/
			UPDATE [src_procede_db].[dbo].[OutwardBridgeLoadControl]
			SET [LoadFlag] =0
		
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	

