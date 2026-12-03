-- Database: EDW_Staging
-- Schema: FGEN
-- Procedure: usp_load_additional_tds_claims_fields_sg


CREATE PROCEDURE FGEN.usp_load_additional_tds_claims_fields_sg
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
        
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'FGEN SINGAPORE';
        
        DELETE  edw_staging.fgen.additional_tds_claims_fields
        WHERE   source_key = @source_key; 

		INSERT  INTO edw_staging.fgen.additional_tds_claims_fields
		(
			[clm_trn_hdr_cd],
			[trans_dt],
			[trans_amt],
			[mvmt_amt],
			[postng_dt],
			[clm_usr_cd],
			[outsng_paymnt],
			[client_reference_number],
			[account_number],
			[notifier_name],
			[notifcation_status],
			[payment_type],
			[delivery_method],			
			[movement_number],
			[movement_type],
			[payment_category],
			[voucher_number],
			[cheque_number],
			[hash_byte_audit_number],  	
			[audit_number],
			[edw_audit_number],
			[source_key]
		)               
				
		SELECT 

		--core fields			
			 claim.CLAIMNO + '_' + mvm.MVMTNO + '_' + cc.CLAIM_CD + '_' + ISNULL(p_dtl.PAYEE_CODE, 'Uncoded') AS CLM_TRN_HDR_CD			
			,CONVERT(VARCHAR(10), movementdate.new_transaction_date, 101) AS trans_dt 			
			,CASE WHEN mvm.MVMTTYPE = 'PY' THEN p_dtl.TRANS_AMT_CLAIM  ELSE 0 END AS trans_amt			
			,CASE WHEN mvm.MVMTTYPE = 'PY' THEN 0 ELSE cc.CLAIM_TRANS_AMT_ORG END  AS mvmt_amt			
			,mov_d.kalido_join_date  AS postng_dt
			,mvm.ENTRYOPERATOR AS clm_usr_cd
			,CASE WHEN mvm.MVMTTYPE = 'PY' THEN 1 ELSE 0 END AS outsng_paymnt

		--reporting fields			
			,CASE WHEN mvm.MVMTTYPE = 'PY' THEN CASE WHEN (sp.CLIENTREF_NO IS NULL OR sp.CLIENTREF_NO  = '') THEN 'Uncoded' ELSE sp.CLIENTREF_NO END ELSE 'Uncoded' END AS client_reference_number
			,CASE WHEN ah.AC_NUMBER IS NULL OR ah.AC_NUMBER = '' THEN 'Uncoded' ELSE ah.AC_NUMBER END AS account_number
			,CASE WHEN p_notifier.FULL_NAME IS NULL OR p_notifier.FULL_NAME = '' THEN 'Uncoded' ELSE p_notifier.FULL_NAME END AS notifier_name
			,CASE WHEN claim_sg.NOTIFICATION_STATUS IS NULL OR claim_sg.NOTIFICATION_STATUS = '' THEN 'Uncoded' ELSE claim_sg.NOTIFICATION_STATUS END AS notifcation_status
			,ISNULL(CASE WHEN ah.METHOD_OF_PAYMENT = '' THEN NULL ELSE ah.METHOD_OF_PAYMENT END, 'Uncoded') AS payment_type
			,CASE  WHEN  CASE WHEN LTRIM(RTRIM(ph.PAYEE_DEL_METHOD)) = '' THEN NULL ELSE LTRIM(RTRIM(ph.PAYEE_DEL_METHOD)) END IS NULL THEN 'Uncoded'  ELSE CASE WHEN LTRIM(RTRIM(ph.PAYEE_DEL_METHOD)) = '' THEN NULL ELSE LTRIM(RTRIM(ph.PAYEE_DEL_METHOD)) END END  AS delivery_method
			,CASE WHEN LTRIM(RTRIM(mvm.MVMTNO)) = '' OR mvm.MVMTNO IS NULL THEN 'Uncoded' ELSE mvm.MVMTNO END AS movement_number
			,CASE WHEN LTRIM(RTRIM(mvm.MVMTTYPE)) = '' OR mvm.MVMTTYPE IS NULL THEN 'Uncoded' ELSE mvm.MVMTTYPE END AS movement_type
			,CASE WHEN LTRIM(RTRIM(ccdesc.ICLCC_CLM_CD_DC)) = '' OR ccdesc.ICLCC_CLM_CD_DC IS NULL THEN 'Uncoded' ELSE ccdesc.ICLCC_CLM_CD_DC END AS payment_category		
			,CASE WHEN LTRIM(RTRIM(vou.ACVI_VOU_REF)) = '' OR vou.ACVI_VOU_REF IS NULL THEN 'Uncoded' ELSE vou.ACVI_VOU_REF END AS voucher_number	
			,CASE WHEN LTRIM(RTRIM(chq.ACRM_CH_CHEQUE_NO)) = '' OR chq.ACRM_CH_CHEQUE_NO IS NULL THEN 'Uncoded' ELSE chq.ACRM_CH_CHEQUE_NO END AS cheque_number	
			,NULL AS [hash_byte_audit_number]
			,NULL AS [audit_number]
			,NULL AS [edw_audit_number]
			,@source_key

		FROM
			AW_SRC.FGEN_SG.FICC_M_CLAIMCODE AS cc WITH (NOLOCK)
			LEFT OUTER JOIN AW_SRC.FGEN_SG.FICC_M_PAY_DTL AS p_dtl WITH (NOLOCK) ON cc.CLAIMNO = p_dtl.CLAIMNO COLLATE DATABASE_DEFAULT AND cc.MVMTNO = p_dtl.MVMTNO COLLATE DATABASE_DEFAULT  AND cc.CLAIM_CD = p_dtl.CLAIM_CODE COLLATE DATABASE_DEFAULT 
			LEFT OUTER JOIN AW_SRC.FGEN_SG.FICC_M_CMOVT AS mvm WITH (NOLOCK) ON cc.CLAIMNO = mvm.CLAIMNO AND cc.MVMTNO=mvm.MVMTNO COLLATE DATABASE_DEFAULT 
			LEFT OUTER JOIN AW_SRC.FGEN_SG.FICC_S_CHDR AS claim WITH (NOLOCK) ON cc.CLAIMNO = claim.CLAIMNO	 COLLATE DATABASE_DEFAULT 
			LEFT OUTER JOIN ETL.dbo.day ent_d ON EDW_Staging.FGEN.convert_to_date(mvm.ENTRYDATE) = ent_d.sql_date
			LEFT OUTER JOIN AW_SRC.FGEN_SG.FICC_S_CLAIMANT_SP AS sp WITH (NOLOCK) ON p_dtl.CLAIMNO = sp.CLAIMNO  COLLATE DATABASE_DEFAULT  AND  p_dtl.PAYEE_CODE = sp.CLIENTCD COLLATE DATABASE_DEFAULT 
			LEFT OUTER JOIN AW_SRC.FGEN_SG.PARTY_ACCNT_HIST AS ah WITH (NOLOCK) ON p_dtl.PAYEE_CODE = ah.PARTYID AND ah.SCN = (SELECT MAX(SCN) FROM AW_SRC.FGEN_SG.PARTY_ACCNT_HIST WHERE PARTYID = ah.PARTYID)
			LEFT OUTER JOIN AW_SRC.FGEN_SG.FICC_M_CHDR AS m_claim WITH (NOLOCK) ON mvm.CLAIMNO = m_claim.CLAIMNO COLLATE DATABASE_DEFAULT  AND mvm.MVMTNO=m_claim.MVMTNO COLLATE DATABASE_DEFAULT 
			LEFT OUTER JOIN AW_SRC.FGEN_SG.PARTY AS p_notifier WITH (NOLOCK) ON m_claim.CLIENTCD = p_notifier.PARTYID 
			LEFT OUTER JOIN AW_SRC.FGEN_SG.FICC_M_CHDR_SG AS claim_sg WITH (NOLOCK) ON mvm.CLAIMNO = claim_sg.CLAIMNO COLLATE DATABASE_DEFAULT  AND mvm.MVMTNO = claim_sg.MVMTNO COLLATE DATABASE_DEFAULT 
			LEFT OUTER JOIN AW_SRC.FGEN_SG.FICC_S_PAY_HDR AS ph WITH (NOLOCK) ON p_dtl.CLAIMNO = ph.CLAIMNO  COLLATE DATABASE_DEFAULT  AND  p_dtl.PAYEE_CODE = ph.PAYEE_CODE COLLATE DATABASE_DEFAULT 
			LEFT OUTER JOIN AW_SRC.FGEN_SG.ICLMCLCD AS ccdesc WITH (NOLOCK) ON ccdesc.ICLCC_CLM_CD = cc.CLAIM_CD	COLLATE DATABASE_DEFAULT 		
			LEFT OUTER JOIN AW_SRC.FGEN_SG.IUMPL1A pol ON pol.IUWP1_POL_NO = claim.POLICYNO COLLATE DATABASE_DEFAULT  AND pol.IUWP1_POL_ENDT_NO='000'
			CROSS APPLY AW_STG.dbo.get_transaction_date (FGEN.convert_to_date(CASE WHEN mvm.MOVEMENTDATE = 0 THEN mvm.CHANGEDATE ELSE mvm.MOVEMENTDATE end), FGEN.convert_to_date(pol.IUWP1_ICP_DT)) movementdate
			LEFT OUTER JOIN ETL.dbo.day mov_ap ON movementdate.new_transaction_date = mov_ap.sql_date
			LEFT OUTER JOIN ETL.dbo.day mov_d ON FGEN.convert_to_date(CASE WHEN mvm.MOVEMENTDATE = 0 THEN mvm.CHANGEDATE ELSE mvm.MOVEMENTDATE end) = mov_d.sql_date
			LEFT OUTER JOIN AW_SRC.FGEN_SG.ACNT_M_MVIX AS vou ON vou.ACVI_TRANS_REF = claim.CLAIMNO + mvm.MVMTNO COLLATE DATABASE_DEFAULT  AND vou.ACVI_VOU_SRC IN ('PYMT', 'JRNL', 'RECT')
			LEFT OUTER JOIN AW_SRC.FGEN_SG.ACNT_M_REMT_CHQE AS chq ON chq.ACRM_CH_TRANS_REF = vou.ACVI_VOU_REF	COLLATE DATABASE_DEFAULT 	
			

		WHERE
		
		cc.CLAIM_TRANS_AMT_ORG != 0.00;


		UPDATE EDW_Staging.FGEN.additional_tds_claims_fields
								SET hash_byte_audit_number = CAST(HASHBYTES('MD5',
																CONCAT(CLM_TRN_HDR_CD,
																	  TRANS_DT,
																	  TRANS_AMT,
																	  MVMT_AMT,
																	  POSTNG_DT,
																	  CLM_USR_CD,
																	  OUTSNG_PAYMNT)) AS VARCHAR(32))
																	  
																	  ,

									concatenated_audit_string = CONCAT(CLM_TRN_HDR_CD,
                                                                      TRANS_DT,
                                                                      TRANS_AMT,
                                                                      MVMT_AMT,
                                                                      POSTNG_DT,
                                                                      CLM_USR_CD,
                                                                      OUTSNG_PAYMNT)
								WHERE source_key = @source_key;
		

        SET @vn_rows_processed = ROWCOUNT_BIG();        		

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
