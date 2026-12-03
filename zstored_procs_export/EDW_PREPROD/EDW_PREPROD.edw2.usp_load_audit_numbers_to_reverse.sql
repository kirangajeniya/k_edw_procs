-- Database: EDW_PREPROD
-- Schema: edw2
-- Procedure: usp_load_audit_numbers_to_reverse

/**
  09-18-2018 Punna Gangasani EDW-1566 Implement Reversals for policy and tds
  03-10-2019 replace IN clause with IJ Performance improvement
**/
CREATE PROCEDURE edw2.usp_load_audit_numbers_to_reverse 
(@source_key INT ,
 @run_from_build BIT = 1)
AS
    SET NOCOUNT ON;

    DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY

        BEGIN TRANSACTION;

		--gets the list of policies whose txns should be reversed--
		IF EXISTS ( SELECT 1 FROM tempdb.dbo.sysobjects WHERE id = OBJECT_ID('tempdb.dbo.#reversal_policies'))
        DROP TABLE #reversal_policies;
		--level1 data to reverse
		SELECT	source_key,policy_level,'P'+CAST(be_id AS VARCHAR(20)) COLLATE Latin1_General_CI_AI  AS be_id,start_date,end_date,hash_value,reversal_flag_1,reversal_hash_1,insert_datetime,MSTR_PLCY_CD 
		INTO	#reversal_policies
		FROM	EDW_PREPROD.cognos.map_policy 
		WHERE	source_key = @source_key 
				AND policy_level in (1)---,2,3
				AND ISNULL(reversal_flag_1,0) = 1
				AND end_date = '9999-12-31'
				AND insert_datetime > (CASE WHEN @run_from_build = 1 THEN GETDATE()-.8 ELSE CAST('1900-01-01 00:00:00:000' AS DATETIME) END)
				
        --level 2,3 data attached to txns
		INSERT INTO #reversal_policies (source_key,
		                                policy_level,
										[be_id],
		                                start_date,
		                                end_date,
		                                hash_value,
		                                reversal_flag_1,
		                                reversal_hash_1,
		                                insert_datetime,
		                                MSTR_PLCY_CD)	
        SELECT	source_key,policy_level,'P'+CAST(be_id AS VARCHAR(20)) COLLATE Latin1_General_CI_AI  AS be_id,start_date,end_date,hash_value,1 AS reversal_flag_1,reversal_hash_1,insert_datetime,MSTR_PLCY_CD 
        FROM	EDW_PREPROD.cognos.map_policy mp
		WHERE	source_key = @source_key 
				AND policy_level in (2,3)
				--AND ISNULL(reversal_flag_1,0) = 1
				AND end_date = '9999-12-31'
				AND EXISTS (SELECT 1 FROM #reversal_policies rp WHERE rp.MSTR_PLCY_CD = mp.MSTR_PLCY_CD AND rp.source_key = mp.source_key)
				--AND insert_datetime > (CASE WHEN @run_from_build = 1 THEN GETDATE()-.8 ELSE CAST('1900-01-01 00:00:00:000' AS DATETIME) END)
		

		--clean up previous reversal details--
		/*--DELETE FROM edw2.audit_numbers_to_reverse WHERE source_key = @source_key AND reversal_new_flag = 'reversal';*/
		--Added by Punna Gangasani
		UPDATE
		edw2.audit_numbers_to_reverse
		SET is_current = 0
		WHERE source_key = @source_key
		AND reversal_new_flag = 'reversal';
		--insert the list of edw audit number that need to be reversed as per the current build changes--
		--insert uw transactions--
		INSERT	INTO edw2.audit_numbers_to_reverse (source_key,
		                                      fact_type,
		                                      edw_audit_number,
		                                      direct_mstr_plcy_be_id,
		                                      inserted_datetime,
		                                      reversal_new_flag,
		                                      is_current)	
		SELECT	uw.source_key ,
				'premium' AS fact_type ,
				uw.audit_number AS edw_audit_number ,
				uw.direct_master_policy AS direct_mstr_plcy_be_id,
				GETDATE() AS inserted_datetime,
				'reversal' AS reversal_new_flag,
				1 AS is_current
		FROM	EDW_PREPROD.edw2.tds_direct_underwriting uw
				INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.source_key = uw.source_key AND rs.AUDIT_NBR = uw.AUDIT_NBR
				LEFT JOIN EDW_PREPROD.cognos.audit_numbers a ON a.source_key = uw.source_key AND a.edw_audit_number = uw.audit_number 
		WHERE
				uw.source_key = @source_key
				AND a.fact_type = 'premium'
				AND ISNULL(a.is_current,1) = 1
				AND uw.direct_master_policy IN 
				(
				SELECT be_id FROM #reversal_policies
				);
		
		--insert the list of edw audit number that need to be reversed as per the current build changes--
		--insert claim transactions--
		INSERT	INTO edw2.audit_numbers_to_reverse
		(
				source_key ,
				fact_type ,
				edw_audit_number ,
				direct_mstr_plcy_be_id ,
				inserted_datetime ,
				reversal_new_flag,
				is_current
		)
		SELECT	cl.source_key ,
				'claim' AS fact_type ,
				cl.audit_number AS edw_audit_number ,
				cl.direct_master_policy AS direct_mstr_plcy_be_id,
				GETDATE() AS inserted_datetime ,
				'reversal' AS reversal_new_flag,
				1 AS is_current
		FROM	EDW_PREPROD.edw2.tds_direct_claim cl
				INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs ON rs.source_key = cl.source_key AND rs.audit_number = cl.audit_number
				INNER JOIN #reversal_policies AS RP ON rp.be_id = cl.direct_master_policy COLLATE SQL_Latin1_General_CP1_CI_AS
				                                    AND rp.source_key = cl.source_key 
				LEFT JOIN EDW_PREPROD.cognos.audit_numbers a ON a.source_key = cl.source_key AND a.edw_audit_number = cl.audit_number AND ISNULL(a.is_current,1) = 1
		WHERE
				cl.source_key = @source_key
				AND a.fact_type = 'claim'
				AND ISNULL(a.is_current,1) = 1
				--AND cl.direct_master_policy IN 
				--(
				--SELECT be_id COLLATE SQL_Latin1_General_CP1_CI_AS  FROM #reversal_policies
				--);


		--reversal audit numbers
        INSERT  INTO cognos.audit_numbers
                ( source_key ,
                  hash_byte_audit_number ,
                  datetime_inserted ,
                  fact_type ,
                  concatenated_source_value ,
                  is_reversal_of ,
                  reversal_edw_audit_number ,
                  is_current ,
                  reversal_date ,
                  create_reversal_in_TDS
                )
                SELECT  a.source_key ,
                        a.hash_byte_audit_number ,
                        GETDATE() AS datetime_inserted ,
                        r.fact_type ,
                        a.concatenated_source_value+'_reversal' AS concatenated_source_value ,
                        a.new_audit_number AS is_reversal_of ,
                        '-' + r.edw_audit_number AS reversal_edw_audit_number ,
                        1 AS is_current ,
                        CAST(t.new_transaction_date AS DATE) AS reversal_date ,
                        1 AS create_reversal_in_tds 
                FROM    
				EDW_PREPROD.cognos.audit_numbers a 
				 INNER JOIN EDW_PREPROD.edw2.audit_numbers_to_reverse r ON a.source_key = r.source_key
                                                                   AND a.edw_audit_number = r.edw_audit_number
																   AND a.fact_type = r.fact_type
                 CROSS APPLY AW_STG..get_transaction_date(GETDATE(),GETDATE()) t
                WHERE  a.source_key = @source_key
				        AND r.reversal_new_flag = 'reversal' 
						AND r.is_current = 1
                        AND a.is_current = 1
                        AND a.reversal_edw_audit_number IS NULL;
			

		SET @vn_rows_processed = @@ROWCOUNT;

		--update the actual audit txn audit numbers is_current to 0
        UPDATE	a
		SET		a.is_current= 0
		FROM	
				cognos.audit_numbers a
				 INNER JOIN EDW_PREPROD.edw2.audit_numbers_to_reverse r ON a.source_key = r.source_key
                                                                   AND    a.edw_audit_number = r.edw_audit_number
																   AND a.fact_type = r.fact_type	
        WHERE   a.source_key = @source_key
				and a.fact_type IN ( 'premium','claim')
				AND r.reversal_new_flag = 'reversal' 
				AND r.is_current = 1
				AND r.inserted_datetime >= GETDATE() - .1    ;

       
		
	
        /*Gather info for etl_controller*/

        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                            @vn_max_event_id
                                        );

        SELECT @vdt_data_datetime =
        (
            SELECT sql_date FROM ETL.dbo.day WHERE today = 1
        );

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message
            = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
              + CAST(@vn_max_event_id AS VARCHAR) + '.';

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;

        /*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name,
            @user_message = @vs_user_message,
            @status = 0,
            @remedy = 'Contact EDW team';

        /*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

    END CATCH;

