-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_delete_policyundo_underwriting_premium

CREATE PROCEDURE [dbo].usp_delete_policyundo_underwriting_premium (@p_source_key TINYINT)
AS
    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50) 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN

        BEGIN TRY 
 

/******************************************************************************************************************************************************************/
		
		BEGIN TRANSACTION 		
		
			IF EXISTS ( SELECT  *
            FROM    tempdb.dbo.sysobjects
            WHERE   id = OBJECT_ID('tempdb.dbo.#delete_audit_numbers') )
			DROP TABLE #delete_audit_numbers;

			CREATE TABLE #delete_audit_numbers
			(
			AUDIT_NBR VARCHAR(20) NOT NULL
            );

			IF @p_source_key IN (5,6)
			BEGIN
					INSERT INTO #delete_audit_numbers (AUDIT_NBR)
					SELECT  tds.AUDIT_NBR
					FROM    AW_SRC.premium_singapore.uwt002 del
							INNER JOIN EDW_PREPROD.dbo.ATT_DAY_ ent_d ON CAST(ent_d.PERIOD_OF_TIME AS DATE) = del.trndat
							INNER JOIN EDW_PREPROD.edw2.tds_direct_underwriting tds ON tds.TRANS_REF1 = ( del.policy
																	  + '_'
																	  + CAST(del.rencnt AS VARCHAR(3)) ) COLLATE DATABASE_DEFAULT
																	  AND (CASE  WHEN CHARINDEX('_',tds.TRANS_REF2) = 0 THEN tds.TRANS_REF2
																				 ELSE LEFT(tds.TRANS_REF2,CHARINDEX('_',tds.TRANS_REF2)-1) END) = CAST(del.endcnt AS VARCHAR(3)) COLLATE DATABASE_DEFAULT
																	  AND tds.ENTRY_DATE_DAY = ent_d.BE_ID
					WHERE   1=1
							AND tds.source_key = @p_source_key
							AND del.deldat >= GETDATE() - 7
							AND del.reldat IS NOT NULL	--should be released earlier
							AND DATEDIFF(dd, del.trndat, del.deldat) >= 1 --date diff should be atleast 1 only then it affects in EDW)
			END

			/*IF @p_source_key = 6
			BEGIN
					INSERT INTO #delete_audit_numbers (AUDIT_NBR)
					SELECT  tds.AUDIT_NBR
					FROM    AW_SRC.premium_labuan.uwt002 del
							INNER JOIN EDW_PREPROD.dbo.ATT_DAY_ ent_d ON CAST(ent_d.PERIOD_OF_TIME AS DATE) = del.trndat
							INNER JOIN EDW_PREPROD.edw2.tds_direct_underwriting tds ON tds.TRANS_REF1 = ( del.policy
																	  + '_'
																	  + CAST(del.rencnt AS VARCHAR(3)) ) COLLATE DATABASE_DEFAULT
																	  AND (CASE  WHEN CHARINDEX('_',tds.TRANS_REF2) = 0 THEN tds.TRANS_REF2
																				 ELSE LEFT(tds.TRANS_REF2,CHARINDEX('_',tds.TRANS_REF2)-1) END) = CAST(del.endcnt AS VARCHAR(3)) COLLATE DATABASE_DEFAULT
																	  AND tds.ENTRY_DATE_DAY = ent_d.BE_ID
					WHERE   1=1
							AND tds.source_key = @p_source_key
							AND del.deldat >= GETDATE() - 7
							AND del.reldat IS NOT NULL	--should be released earlier
							AND DATEDIFF(dd, del.trndat, del.deldat) >= 1 --date diff should be atleast 1 only then it affects in EDW)
			END*/

			IF @p_source_key = 7
			BEGIN

			/*get the gross data changes from the delta files*/

			IF OBJECT_ID('tempdb.dbo.#revised_transactions') IS NOT NULL
			DROP TABLE #revised_transactions
			SELECT 
					tf.source_key,
					tf.TransactionRef1,
					tf.TransactionRef2,
					tf.RevenueCode,
					tf.TransactionAmount
			INTO	#revised_transactions
			FROM	EDW_Staging.premium_hk.tds_financials tf
					INNER JOIN AW_SRC.premium_hongkong.uwm120_delta u
												ON u.policy + '_' + CAST(u.rencnt AS VARCHAR(3)) = tf.TransactionRef1
												AND CAST(u.endcnt AS VARCHAR(3)) + '_' + CAST(u.riskgp AS VARCHAR(3)) + '_' + CAST(u.riskno AS VARCHAR(3)) = tf.TransactionRef2
					INNER JOIN EDW_Staging.premium_hk.policy_postacquisition pp
												ON pp.policy = u.policy
												AND u.rencnt = u.rencnt
			WHERE	tf.source_key = 7
					AND tf.GrossRICode = '1'
					AND u.archived = 0
					AND u.cOperation = 'U';

			IF OBJECT_ID('tempdb.dbo.#audit_numbers_to_delete') IS NOT NULL
			DROP TABLE #audit_numbers_to_delete

			SELECT  tdu.insert_datetime,
					tdu.AUDIT_NBR,
					tdu.source_key,
					ap.accounting_period_date,
					rt.RevenueCode,
					rt.TransactionAmount,
					tdu.TRANSACTION_AMOUNT,
					CASE WHEN tdu.TRANSACTION_AMOUNT - rt.TransactionAmount = 0 THEN	'do nothing' ELSE 'delete' END AS undo_action
			INTO	#audit_numbers_to_delete
			FROM	EDW_PREPROD.edw2.tds_direct_underwriting tdu
					INNER JOIN EDW_PREPROD.cognos.att_rev_cd arc
								ON arc.old_be_id = tdu.REVENUE_CODE
								AND arc.end_date = '9999-12-31'
					INNER JOIN EDW_PREPROD.dbo.accounting_periods ap
								ON ap.BE_ID = tdu.ACCOUNTING_PERIOD_MONTH
					INNER JOIN #revised_transactions rt
								ON rt.TransactionRef1 = tdu.TRANS_REF1 COLLATE DATABASE_DEFAULT
								AND rt.TransactionRef2 = tdu.TRANS_REF2 COLLATE DATABASE_DEFAULT
								AND rt.RevenueCode = arc.rev_cd_cd
			WHERE	tdu.source_key = 7
					AND tdu.GROSS_RI = '486622'
					AND ap.accounting_period_date = (SELECT current_partition_date FROM EDW_PREPROD.dbo.partition_manager);

			INSERT INTO #delete_audit_numbers (AUDIT_NBR)
			SELECT antd.AUDIT_NBR FROM #audit_numbers_to_delete antd WHERE antd.undo_action = 'delete';

			/*get the ceded data changes from the delta files*/

			IF OBJECT_ID('tempdb.dbo.#revised_cededtransactions') IS NOT NULL
			DROP TABLE #revised_cededtransactions

			SELECT 
					tf.source_key,
					tf.TransactionRef1,
					tf.TransactionRef2,
					tf.RevenueCode,
					tf.Participant_MajorParticipantCode,
					tf.TransactionAmount
			INTO	#revised_cededtransactions
			FROM	EDW_Staging.premium_hk.tds_financials tf
					INNER JOIN AW_SRC.premium_hongkong.uwd200_delta u
												ON u.policy + '_' + CAST(u.rencnt AS VARCHAR(3)) = tf.TransactionRef1
												AND (CAST(u.endcnt AS VARCHAR(3)) + '_' + CAST(u.riskgp AS VARCHAR(3)) + '_' + CAST(u.riskno AS VARCHAR(3)) + '_' + u.rico + '_' + u.csftq) = tf.TransactionRef2
					INNER JOIN EDW_Staging.premium_hk.policy_postacquisition pp
												ON pp.policy = u.policy
												AND u.rencnt = u.rencnt
			WHERE	tf.source_key = 7
					AND tf.GrossRICode = '0'
					AND u.archived = 0
					AND u.cOperation = 'U';

			IF OBJECT_ID('tempdb.dbo.#ceded_audit_numbers_to_delete') IS NOT NULL
			DROP TABLE #ceded_audit_numbers_to_delete
	
			SELECT tdu.insert_datetime,
				   tdu.AUDIT_NBR,
				   tdu.source_key,
				   ap.accounting_period_date,
				   rt.RevenueCode,
				   rt.TransactionAmount,
				   tdu.TRANSACTION_AMOUNT,
				   CASE WHEN tdu.TRANSACTION_AMOUNT - rt.TransactionAmount = 0 THEN	'do nothing' ELSE 'delete' END AS undo_action
			INTO  #ceded_audit_numbers_to_delete
			FROM EDW_PREPROD.edw2.tds_direct_underwriting tdu
				INNER JOIN EDW_PREPROD.cognos.att_rev_cd arc
					ON arc.old_be_id = tdu.REVENUE_CODE
					   AND arc.end_date = '9999-12-31'
				INNER JOIN EDW_PREPROD.cognos.att_part ap2
					ON ap2.old_be_id = tdu.PARTICIPANT
					   AND ap2.end_date = '9999-12-31'
				INNER JOIN EDW_PREPROD.dbo.accounting_periods ap
					ON ap.BE_ID = tdu.ACCOUNTING_PERIOD_MONTH
				INNER JOIN #revised_cededtransactions rt
					ON rt.TransactionRef1 = tdu.TRANS_REF1 COLLATE DATABASE_DEFAULT
					   AND rt.TransactionRef2 = tdu.TRANS_REF2 COLLATE DATABASE_DEFAULT
					   AND rt.RevenueCode = arc.rev_cd_cd
					   AND rt.Participant_MajorParticipantCode = ap2.part_cd
			WHERE tdu.source_key = 7
				  AND tdu.GROSS_RI = '486618'
				  AND ap.accounting_period_date = (SELECT current_partition_date FROM EDW_PREPROD.dbo.partition_manager);

			
			INSERT INTO #delete_audit_numbers (AUDIT_NBR)
			SELECT antd.AUDIT_NBR FROM #ceded_audit_numbers_to_delete antd WHERE antd.undo_action = 'delete';
			END

			--logs the records that are being deleted from the tds & rsdu, for any validation in future--
			INSERT INTO dbo.tds_direct_underwriting_undo_policies
			(TRANSACTION_DATE, ORIGINAL_BROKER, PAYEE, DIRECT_MASTER_POLICY, CEDED_MASTER_POLICY, PARTICIPANT, GROSS_RI, ACCUMULATION_SEQUENCE, PREMIUM_FLAG
			, ORIG_ORIGINAL_CURRENCY, REVENUE_CODE, TRANSACTION_TYPE, JOURNAL_TYPE, TRANSACTION_BRANCH, TRANSACTION_AMOUNT, TRANSACTION_AMOUNT__USD_, FINANCIALS_EXCHANGE_RATE
			, CEDED_PREMIUM_PERCENTAGE, SHARE_OF_WHOLE_PERCENT, CLAIM_SECTION, ACCOUNTING_PERIOD_MONTH, REPORTING_DAY, TRANSACTION_DATE_DAY, ACCOUNTED_FROM_DAY, ACCOUNTED_TO_DAY
			, ENTRY_DATE_DAY, ACCOUNTING_DAY, AUDIT_NBR, TOTAL_EARNINGS_DAYS, EARNINGS_START_DATE, EARNINGS_END_DATE, STATSHEADERSEQ, StatsSecSeq, StatsAmtSeq, StatsLedgerSeq
			, StatsPostingSeq, TRANSACTION_INSURER, TRANSACTION_BROKER, TRANSACTION_ASSURED, ALLOCATION_STATUS, CLOSED_AMT_ORIG, SETTLE_EXC_DIFF_USD, TOT_ALLOC_AMT_ORIG, WRITEOFF_AMT_ORIG
			, WRITEOFF_AMT_SETT, WRITEOFF_AMT_USD, TRANS_DESC, TRANS_REF1, TRANS_REF2, SETTL_DUE_DT, TOT_UNALLOCATED_ORIG, TOT_UNALLOCATED_USD, TRANSACTION_LOB, TRANSACTION_ASLOB
			, PREALLOCATION_GROUP, ADJ_ACCT_PERIOD_MONTH, TRANSACTIONICPFLAG, TRANSACTIONICP, BUSINESSTYPECODE, source_key, TXN_PROD_DEPT_CD, reporting_currency_code_1, reporting_currency_code_2
			, reporting_currency_rate_1, reporting_currency_rate_2, MBU, L01, L02, L03, L04, L05, L06, L07, L08, L09, L10, GD1, GD8, override_currency_flag, audit_number, insert_datetime
			, reversal_map_policy_key, REINSDESIGNATIONCODE1, REINSDESIGNATIONCODE2)
			SELECT TRANSACTION_DATE ,ORIGINAL_BROKER ,PAYEE ,DIRECT_MASTER_POLICY ,CEDED_MASTER_POLICY ,PARTICIPANT ,GROSS_RI ,ACCUMULATION_SEQUENCE ,PREMIUM_FLAG ,ORIG_ORIGINAL_CURRENCY
			,REVENUE_CODE ,TRANSACTION_TYPE ,JOURNAL_TYPE ,TRANSACTION_BRANCH ,TRANSACTION_AMOUNT ,TRANSACTION_AMOUNT__USD_ ,FINANCIALS_EXCHANGE_RATE ,CEDED_PREMIUM_PERCENTAGE
			,SHARE_OF_WHOLE_PERCENT ,CLAIM_SECTION ,ACCOUNTING_PERIOD_MONTH ,REPORTING_DAY ,TRANSACTION_DATE_DAY ,ACCOUNTED_FROM_DAY ,ACCOUNTED_TO_DAY ,ENTRY_DATE_DAY ,ACCOUNTING_DAY
			,AUDIT_NBR ,TOTAL_EARNINGS_DAYS ,EARNINGS_START_DATE ,EARNINGS_END_DATE ,STATSHEADERSEQ ,StatsSecSeq ,StatsAmtSeq ,StatsLedgerSeq ,StatsPostingSeq ,TRANSACTION_INSURER
			,TRANSACTION_BROKER ,TRANSACTION_ASSURED ,ALLOCATION_STATUS ,CLOSED_AMT_ORIG ,SETTLE_EXC_DIFF_USD ,TOT_ALLOC_AMT_ORIG ,WRITEOFF_AMT_ORIG ,WRITEOFF_AMT_SETT ,WRITEOFF_AMT_USD
			,TRANS_DESC ,TRANS_REF1 ,TRANS_REF2 ,SETTL_DUE_DT ,TOT_UNALLOCATED_ORIG ,TOT_UNALLOCATED_USD ,TRANSACTION_LOB ,TRANSACTION_ASLOB ,PREALLOCATION_GROUP ,ADJ_ACCT_PERIOD_MONTH
			,TRANSACTIONICPFLAG,TRANSACTIONICP ,BUSINESSTYPECODE ,source_key ,TXN_PROD_DEPT_CD ,reporting_currency_code_1 ,reporting_currency_code_2 ,reporting_currency_rate_1
			,reporting_currency_rate_2 ,MBU ,L01 ,L02 ,L03 ,L04 ,L05 ,L06 ,L07 ,L08 ,L09 ,L10 ,GD1 ,GD8 ,override_currency_flag ,audit_number ,insert_datetime ,reversal_map_policy_key
			,REINSDESIGNATIONCODE1 ,REINSDESIGNATIONCODE2
			FROM EDW_PREPROD.edw2.tds_direct_underwriting
			WHERE	source_key = @p_source_key
					AND AUDIT_NBR IN (SELECT AUDIT_NBR COLLATE DATABASE_DEFAULT FROM #delete_audit_numbers);

			--delete those changes transactions from the tds & rs table
			DELETE  FROM EDW_PREPROD.edw2.tds_direct_underwriting
            WHERE   source_key = @p_source_key
                    AND AUDIT_NBR IN (SELECT AUDIT_NBR COLLATE DATABASE_DEFAULT FROM #delete_audit_numbers);
			 
			DELETE  FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
            WHERE   source_key = @p_source_key
                    AND AUDIT_NBR IN (SELECT AUDIT_NBR COLLATE DATABASE_DEFAULT FROM #delete_audit_numbers);

					

/******************************************************************************************************************************************************************/

		/*Gather info for etl_controller*/
			SET @v_last_processed_event_id = SCOPE_IDENTITY()
            SET @v_process_end_datetime = CURRENT_TIMESTAMP
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id)                                                      

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id	
							
		COMMIT TRANSACTION
  
        END TRY


        BEGIN CATCH
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END

            SET @v_process_end_datetime = CURRENT_TIMESTAMP

            SET @v_user_message = 'Error: Loading ATT_TXN_TYPE_EDW table  failed'
                
		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team'
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

        END CATCH

    END
