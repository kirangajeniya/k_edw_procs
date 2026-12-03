-- Database: EDW_Staging
-- Schema: FGEN
-- Procedure: usp_load_TDS_CLAIMS_SG


CREATE PROCEDURE  FGEN.usp_load_TDS_CLAIMS_SG
AS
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

    BEGIN TRY 

        BEGIN TRANSACTION; 
        SET ANSI_WARNINGS OFF;
       
	   /*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'FGEN SINGAPORE';

		/*delete table before load*/
        DELETE  EDW_Staging.FGEN.TDS_Claims
        WHERE   source_key = @source_key; 

		/*Get the max available currency exchange rate date*/
		DECLARE @max_available_rate_date VARCHAR(10); 
		SELECT  @max_available_rate_date = MAX(JoinMonth)
		FROM    EDW_PREPROD..LOOKUP_GENIUS_CURRENCYRATES;
        
		
		/*Data set for payments and reserves*/
						INSERT INTO FGEN.TDS_Claims
						        (    CLM_CD
									,SEC_CD
									,CLM_TRN_HDR_CD
									,CLM_TRN_AMT_CD
									,DIRECT_PLCY_CD
									,DIRECT_SECT_CD
									,DIRECT_SECT_DTL_CD
									,DIRECT_COV_CD
									,DIRECT_MSTR_PLCY_CD
									,DIRECT_MSTR_PLCY_SD_CD
									,RI_PLCY_CD
									,RI_SECT_CD
									,RI_ATTCH_SQ
									,ORIG_CURR
									,OUTSNG_PAYMNT
									,OUTSNG_TYP
									,FGU_AMT
									,CLM_MVMT_TYP2
									,STAT_HDR_SQ
									,STAT_SEC_SQ
									,PAYMNT_DT
									,ENTRY_DT
									,CLM_DT_PIAD_FROM
									,CLM_DT_PAID_TO
									,RPTNG_DT
									,POSTNG_DT
									,TRANS_DT
									,TRANS_AMT
									,MVMT_AMT
									,TRANS_AMT_USD
									,MVMT_AMT_USD
									,AUTH_STS
									,OS_STS
									,PAYEE_CD
									,CLM_USR_CD
									,AMT_RETAINED_FLAG
									,Genius_TRANS_DT
									,CLM_PMT_AUTH
									,CLM_PMT_AUTH_DATE
									,CLM_PMT_AUTH_TIME
									,CLM_TXN_ASLOB
									,ClaimTransactionFXRate
									,ICP
									,ICPFlag
									,policycode
									,loaded_by_sub_query
									,clm100_class
									,riskgp
									,transaction_date
									,hash_byte_audit_number
									,audit_number
									,reporting_currency_code_1
									,reporting_currency_code_2
									,reporting_currency_rate_1
									,reporting_currency_rate_2
									,override_currency_flag
									,source_key
									,settlement_currency_code
						        )
						
						SELECT 
								 cc.CLAIMNO AS CLM_CD
								,cc.CLAIMNO + '_' + mvm.MVMTNO  AS SEC_CD
								,cc.CLAIMNO + '_' + mvm.MVMTNO + '_' + cc.CLAIM_CD + '_' + ISNULL(p_dtl.PAYEE_CODE, 'Uncoded') AS CLM_TRN_HDR_CD
								,'1' AS CLM_TRN_AMT_CD
								,claim.POLICYNO AS DIRECT_PLCY_CD
								,claim.POLICYNO + '_' + claim.ITEMNO AS DIRECT_SECT_CD
								,claim.POLICYNO + '_' + claim.ITEMNO + '_' + claim.SECTIONNO  AS DIRECT_SECT_DTL_CD
								,'-9999' AS DIRECT_COV_CD
								,NULL AS DIRECT_MSTR_PLCY_CD
								,NULL AS DIRECT_MSTR_PLCY_SD_CD
								,'-9999' AS RI_PLCY_CD
								,'-9999' AS RI_SECT_CD
								,'-9999' AS RI_ATTCH_SQ
								,claim.CLAIMCURR AS ORIG_CURR
								,CASE WHEN mvm.MVMTTYPE = 'PY' THEN 1 ELSE 0 END AS OUTSNG_PAYMNT
								,CASE WHEN mvm.MVMTTYPE = 'PY' THEN '-9999' ELSE '1' END AS OUTSNG_TYP
								,'-9999' AS FGU_AMT
								,CASE WHEN cc.CLAIM_CD_TYPE = 'R' THEN 'IND' ELSE 'LEG' END AS CLM_MVMT_TYP2							
								,cc.CLAIMNO + '_' + cc.MVMTNO + '_' + cc.CLAIM_CD AS STAT_HDR_SQ
								,1 AS STAT_SEC_SQ
								,mov_d.kalido_join_date  AS PAYMNT_DT
								,ent_d.kalido_join_date  AS ENTRY_DT
								,mov_d.kalido_join_date  AS CLM_DT_PIAD_FROM
								,mov_d.kalido_join_date  AS CLM_DT_PAID_TO
								,mov_ap.kalido_join_date  AS RPTNG_DT	--accounting period adjusted date
								,mov_d.kalido_join_date  AS POSTNG_DT
								,CONVERT(VARCHAR(10), movementdate.new_transaction_date, 101) AS TRANS_DT --accounting period adjusted date
								
								,CASE WHEN mvm.MVMTTYPE = 'PY' THEN p_dtl.TRANS_AMT_CLAIM  ELSE 0 END AS TRANS_AMT
								,CASE WHEN mvm.MVMTTYPE = 'PY' THEN 0 ELSE cc.CLAIM_TRANS_AMT_ORG END  AS MVMT_AMT
							
								,CASE WHEN mvm.MVMTTYPE = 'PY' THEN p_dtl.TRANS_AMT_CLAIM  ELSE 0 END * x.ExchangeRate AS TRANS_AMT_USD
								,CASE WHEN mvm.MVMTTYPE = 'PY' THEN 0 ELSE cc.CLAIM_TRANS_AMT_ORG END * x.ExchangeRate AS MVMT_AMT_USD
								,1 AS AUTH_STS		--mvm.AUTHSTATUS change to this field after Babu's confirmation.
								,'-9999' AS OS_STS
								,CASE WHEN mvm.MVMTTYPE = 'PY' THEN (CASE WHEN ISNULL(p_dtl.PAYEE_CODE,'')='' THEN '-9999' ELSE 'FSG' + p_dtl.PAYEE_CODE END) ELSE '-9999' END AS PAYEE_CD
								,mvm.ENTRYOPERATOR AS CLM_USR_CD
								,0 AS AMT_RETAINED_FLAG						
								,LEFT(mov_ap.kalido_join_date,7) AS Genius_TRANS_DT --accounting period adjusted date
								--,mvm.ENTRYOPERATOR AS CLM_PMT_AUTH
								,(CASE WHEN mvm.MVMTTYPE = 'PY' THEN dbo.IsNullOrBlank(mvm.CHANGEBY,'-9999') ELSE '-9999' END) AS CLM_PMT_AUTH
								,'01/01/1900' AS CLM_PMT_AUTH_DATE
								,'00:00:00' AS CLM_PMT_AUTH_TIME
								,0 AS CLM_TXN_ASLOB
								,x.ExchangeRate AS ClaimTransactionFXRate
								,0.85 AS ICP
								,'Gross' AS ICPFlag
								,claim.POLICYNO AS policycode
								,1 AS loaded_by_sub_query
								,Null AS clm100_class
								,Null AS riskgp
								,mov_d.sql_date AS transaction_date
								,Null AS hash_byte_audit_number
								,Null AS audit_number
								,'SGD' AS reporting_currency_code_1
								,Null AS reporting_currency_code_2
								,CASE WHEN claim.CLAIMCURR = 'SGD' THEN 1 ELSE claim.CLAIMCURR_RATE END reporting_currency_rate_1
								,Null AS reporting_currency_rate_2
								,Null AS override_currency_flag
								,@source_key AS source_key
								,dbo.IsNullOrBlank(p_dtl.CURRENCYCD,cc.CLAIM_CUR) AS settlement_currency_code
						FROM 
								AW_SRC.FGEN_SG.FICC_M_CLAIMCODE AS cc WITH (NOLOCK)
								LEFT OUTER JOIN AW_SRC.FGEN_SG.FICC_M_PAY_DTL AS p_dtl WITH (NOLOCK) ON cc.CLAIMNO = p_dtl.CLAIMNO AND cc.MVMTNO = p_dtl.MVMTNO AND cc.CLAIM_CD = p_dtl.CLAIM_CODE
								LEFT OUTER JOIN AW_SRC.FGEN_SG.FICC_M_CMOVT AS mvm WITH (NOLOCK) ON cc.CLAIMNO = mvm.CLAIMNO AND cc.MVMTNO=mvm.MVMTNO
								LEFT OUTER JOIN AW_SRC.FGEN_SG.FICC_S_CHDR AS claim WITH (NOLOCK) ON cc.CLAIMNO = claim.CLAIMNO	
													 
								CROSS APPLY AW_STG.dbo.get_transaction_date (FGEN.convert_to_date(CASE WHEN mvm.MOVEMENTDATE = 0 THEN mvm.CHANGEDATE ELSE mvm.MOVEMENTDATE end), '1900-01-01') movementdate
								LEFT OUTER JOIN ETL.dbo.day mov_ap ON movementdate.new_transaction_date = mov_ap.sql_date
								LEFT OUTER JOIN ETL.dbo.day mov_d ON FGEN.convert_to_date(CASE WHEN mvm.MOVEMENTDATE = 0 THEN mvm.CHANGEDATE ELSE mvm.MOVEMENTDATE end) = mov_d.sql_date
								LEFT OUTER JOIN ETL.dbo.day ent_d ON FGEN.convert_to_date(mvm.ENTRYDATE) = ent_d.sql_date 
								--LEFT OUTER JOIN ETL.dbo.day trn_d ON FGEN.convert_to_date(mvm.CHANGEDATE) = trn_d.sql_date 
								LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES  AS x  ON claim.CLAIMCURR COLLATE DATABASE_DEFAULT = x.CurrencyCode COLLATE DATABASE_DEFAULT 
																									  AND x.JoinMonth = (CASE WHEN mov_ap.accounting_period_code > @max_available_rate_date THEN @max_available_rate_date ELSE mov_ap.accounting_period_code END )
						WHERE	cc.CLAIM_TRANS_AMT_ORG != 0.00

						UNION ALL	

						--Insert (-Payments) as Reserve reduction--
						SELECT 
								 cc.CLAIMNO AS CLM_CD
								,cc.CLAIMNO + '_' + mvm.MVMTNO  AS SEC_CD
								,cc.CLAIMNO + '_' + mvm.MVMTNO + '_' + cc.CLAIM_CD + '_' + ISNULL(p_dtl.PAYEE_CODE, 'Uncoded') AS CLM_TRN_HDR_CD
								,'1' AS CLM_TRN_AMT_CD
								,claim.POLICYNO AS DIRECT_PLCY_CD
								,claim.POLICYNO + '_' + claim.ITEMNO AS DIRECT_SECT_CD
								,claim.POLICYNO + '_' + claim.ITEMNO + '_' + claim.SECTIONNO  AS DIRECT_SECT_DTL_CD
								,'-9999' AS DIRECT_COV_CD
								,NULL AS DIRECT_MSTR_PLCY_CD
								,NULL AS DIRECT_MSTR_PLCY_SD_CD
								,'-9999' AS RI_PLCY_CD
								,'-9999' AS RI_SECT_CD
								,'-9999' AS RI_ATTCH_SQ
								,claim.CLAIMCURR AS ORIG_CURR
								,0 AS OUTSNG_PAYMNT
								,'1' AS OUTSNG_TYP
								,'-9999' AS FGU_AMT
								,CASE WHEN cc.CLAIM_CD_TYPE = 'R' THEN 'IND' ELSE 'LEG' END AS CLM_MVMT_TYP2							
								,cc.CLAIMNO + '_' + cc.MVMTNO + '_' + cc.CLAIM_CD AS STAT_HDR_SQ
								,1 AS STAT_SEC_SQ
								,mov_d.kalido_join_date  AS PAYMNT_DT
								,ent_d.kalido_join_date  AS ENTRY_DT
								,mov_d.kalido_join_date  AS CLM_DT_PIAD_FROM
								,mov_d.kalido_join_date  AS CLM_DT_PAID_TO
								,mov_ap.kalido_join_date  AS RPTNG_DT	--accounting period adjusted date
								,mov_d.kalido_join_date  AS POSTNG_DT
								,CONVERT(VARCHAR(10), movementdate.new_transaction_date, 101) AS TRANS_DT --accounting period adjusted date
								
								,0 AS TRANS_AMT
								,(-1 * p_dtl.TRANS_AMT_CLAIM) AS MVMT_AMT
								,0 AS TRANS_AMT_USD
								,(-1 * p_dtl.TRANS_AMT_CLAIM) * x.ExchangeRate AS MVMT_AMT_USD
								,1 AS AUTH_STS		--mvm.AUTHSTATUS change to this field after Babu's confirmation.
								,'-9999' AS OS_STS
								,'-9999' AS PAYEE_CD
								,mvm.ENTRYOPERATOR AS CLM_USR_CD
								,0 AS AMT_RETAINED_FLAG						
								,LEFT(mov_ap.kalido_join_date,7) AS Genius_TRANS_DT --accounting period adjusted date
								--,mvm.ENTRYOPERATOR AS CLM_PMT_AUTH
								,'-9999' AS CLM_PMT_AUTH
								,'01/01/1900' AS CLM_PMT_AUTH_DATE
								,'00:00:00' AS CLM_PMT_AUTH_TIME
								,0 AS CLM_TXN_ASLOB
								,x.ExchangeRate AS ClaimTransactionFXRate
								,0.85 AS ICP
								,'Gross' AS ICPFlag
								,claim.POLICYNO AS policycode
								,1 AS loaded_by_sub_query
								,Null AS clm100_class
								,Null AS riskgp
								,mov_d.sql_date AS transaction_date
								,Null AS hash_byte_audit_number
								,Null AS audit_number
								,'SGD' AS reporting_currency_code_1
								,Null AS reporting_currency_code_2
								,CASE WHEN claim.CLAIMCURR = 'SGD' THEN 1 ELSE cc.RATE END AS reporting_currency_rate_1
								,Null AS reporting_currency_rate_2
								,Null AS override_currency_flag
								,@source_key AS source_key
								,'-9999' AS settlement_currency_code 
						FROM 
								AW_SRC.FGEN_SG.FICC_M_CLAIMCODE AS cc WITH (NOLOCK)
								LEFT OUTER JOIN AW_SRC.FGEN_SG.FICC_M_PAY_DTL AS p_dtl WITH (NOLOCK) ON cc.CLAIMNO = p_dtl.CLAIMNO AND cc.MVMTNO = p_dtl.MVMTNO AND cc.CLAIM_CD = p_dtl.CLAIM_CODE
								LEFT OUTER JOIN AW_SRC.FGEN_SG.FICC_M_CMOVT AS mvm WITH (NOLOCK) ON cc.CLAIMNO = mvm.CLAIMNO AND cc.MVMTNO=mvm.MVMTNO
								LEFT OUTER JOIN AW_SRC.FGEN_SG.FICC_S_CHDR AS claim WITH (NOLOCK) ON cc.CLAIMNO = claim.CLAIMNO	
								
								CROSS APPLY AW_STG.dbo.get_transaction_date (FGEN.convert_to_date(CASE WHEN mvm.MOVEMENTDATE = 0 THEN mvm.CHANGEDATE ELSE mvm.MOVEMENTDATE end), '1900-01-01') movementdate
								LEFT OUTER JOIN ETL.dbo.day mov_ap ON movementdate.new_transaction_date = mov_ap.sql_date
								LEFT OUTER JOIN ETL.dbo.day mov_d ON movementdate.new_transaction_date = mov_d.sql_date
								LEFT OUTER JOIN ETL.dbo.day ent_d ON FGEN.convert_to_date(mvm.ENTRYDATE) = ent_d.sql_date 
								--LEFT OUTER JOIN ETL.dbo.day trn_d ON FGEN.convert_to_date(mvm.CHANGEDATE) = trn_d.sql_date 
								LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES  AS x  ON claim.CLAIMCURR COLLATE DATABASE_DEFAULT = x.CurrencyCode COLLATE DATABASE_DEFAULT 
																									  AND x.JoinMonth = 
																									  CASE WHEN mov_ap.accounting_period_code > @max_available_rate_date THEN @max_available_rate_date ELSE mov_ap.accounting_period_code END 
						WHERE
								mvm.MVMTTYPE = 'PY'
								AND cc.CLAIM_TRANS_AMT_ORG != 0.00;
													
								UPDATE EDW_Staging.FGEN.TDS_Claims
								SET hash_byte_audit_number = CAST(HASHBYTES('MD5',
																CONCAT(CLM_TRN_HDR_CD, --CLAIMNO + '_' + MVMTNO + '_' + CLAIM_CD + '_' + PAYEE_CODE
																	  TRANS_DT,
																	  TRANS_AMT,
																	  MVMT_AMT,
																	  POSTNG_DT,
																	  CLM_USR_CD,
																	  OUTSNG_PAYMNT)) AS VARCHAR(32)),

									concatenated_audit_string = CONCAT(CLM_TRN_HDR_CD,
                                                                      TRANS_DT,
                                                                      TRANS_AMT,
                                                                      MVMT_AMT,
                                                                      POSTNG_DT,
                                                                      CLM_USR_CD,
                                                                      OUTSNG_PAYMNT)
								WHERE source_key = @source_key;
															  			

		/*Gather info for etl_controller*/
			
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
