-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_ri_claims_edw_2


CREATE PROCEDURE [dbo].[usp_load_rs_ri_claims_edw_2]
    (
      @p_source_key TINYINT
    )
AS
    SET NOCOUNT ON;  
    SET XACT_ABORT ON;  
  
    DECLARE @vs_process_name VARCHAR(100) , -- sproc/process doing the work  
        @vn_last_processed_event_id BIGINT ,
        @vn_max_processed_event_id BIGINT ,
        @vn_max_external_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME , -- run start time  
        @vdt_process_end_datetime DATETIME , -- run end time  
        @vn_rows_processed BIGINT , -- rows inserted  
        @vdt_data_datetime DATETIME , -- data processed up to  
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT;   
  
    SET @vn_error = 0;  

    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
        
    SET @vn_rows_processed = 0;  
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;  
  
    SELECT  @vn_max_processed_event_id = max_processed_event_id
    FROM    ETL.dbo.etl_controller
    WHERE   process_name = @vs_process_name;  

    BEGIN TRY  
        BEGIN TRANSACTION;  

        --DECLARE @p_source_key TINYINT = 1
		/*
        DECLARE @vdt_partition_date DATETIME;
        SELECT  @vdt_partition_date = current_partition_date
        FROM    EDW_PREPROD.dbo.partition_manager
        WHERE   table_name = 'ALL';
		*/
        --DROP TABLE #missing_rs_audit_numbers

		IF (@p_source_key = 4)  -- only do for TIRS - here we are attempting to update existing records rather than insert new (duplicate records)
		BEGIN
			--list the new audit numbers to load into RSRIC
			SELECT DISTINCT TDS.audit_number
			INTO #missing_rs_audit_numbers_for_update
			FROM EDW_PREPROD.edw2.tds_ri_claims TDS 
			LEFT OUTER JOIN	EDW_PREPROD.WHSUSR.rs_ri_claims RSC ON TDS.audit_number=RSC.audit_number AND TDS.source_key=RSC.source_key
			WHERE TDS.source_key = @p_source_key
				--AND TDS.insert_datetime > GETDATE() - 14 -- {} uncomment line for UAT
				AND rsc.source_key IS NULL

		  --SELECT * FROM #missing_rs_audit_numbers

			CREATE UNIQUE NONCLUSTERED INDEX audit_number_temp
			ON #missing_rs_audit_numbers_for_update (audit_number);

			--SCENARIO 1 : UPDATE the RSRIC audit number on an existing (pre-EDW2) record - if the audit number is NULL.
			--Historical records can change at source and we don't want to load them again.
			--This is not working correctly as we are still reloading records.
			UPDATE rsric
			SET rsric.audit_number = tds.audit_number
			, rsric.source_key = tds.source_key
			FROM EDW_PREPROD.[edw2].[tds_ri_claims] tds
			JOIN EDW_PREPROD.[WHSUSR].[RS_RI_CLAIMS] rsric
			ON tds.CLM_CD = rsric.CLM_CD
			AND tds.CLM_TXN_OID = rsric.CLM_TXN_OID  -- problem - the updated historical record gets a new CLM_TXN code, so this JOIN fails
			AND tds.CNTRCT_SEC_OID = rsric.CNTRCT_SEC_OID
			AND rsric.audit_number IS NULL
			WHERE tds.source_key = 4

			--SCENARIO 2 : This is not the full problem, the source amount is changing and we are generating a new record - with a new audit number, and loading that.
			--Ideally we would update the existing record with the new value, but how do we identify the record to update?
			--TBD

			--SCENARIO 3 : The historical records can get a new CLM_TXN_CD? Need recent proof of this.
			--TBD

			--SCENARIO 4 : The historical records can get a new contract section. How do we identify the records to UPDATE?
			--If the 'new' records have the same parent contract and amounts(? which amounts?) but the touch dates are different(? the same?), we know to update the existing record(s).
/*
exec EDW_PREPROD.edw2.usp_load_tds_ri_claims 4

DELETE FROM EDW_PREPROD.edw2.tds_ri_claims WHERE audit_number IN ('4.42782750', '4.42782853')
DELETE FROM EDW_PREPROD.WHSUSR.RS_RI_CLAIMS WHERE audit_number IN ('4.42782750', '4.42782853')
*/

			IF EXISTS (SELECT *  
				   FROM   TEMPDB.DBO.SYSOBJECTS  
				   WHERE  ID = OBJECT_ID('tempdb.dbo.#TDS_WorkTable'))  
			 DROP TABLE #TDS_WorkTable  

			SELECT tds.CLM_CD, mtc_tds.CLM_TXN_CD
			, tds.CLM_TXN_OID AS TDS_CLM_TXN_OID
			, tds.CNTRCT_SEC_OID AS TDS_CNTRCT_SEC_OID
			, tds.audit_number AS TDS_AUDIT_NUMBER
			, mce_tds.CONTRACT_NBR AS TDS_PARENT_CNTRCT_NBR
			--, tds.CNTRCT_SEC_OID AS TDS_CNTRCT_SEC_OID
			--, mce_tds.CNTRCT_SEC AS MCE_CNTRCT_SEC_ID
			, acs_tds.CNTRCT_SEC_NBR AS TDS_EXISTING_CNTRCT_SEC_NBR

			, tds.TRANSACTION_DATE, tds.TRANSACTION_REFERENCE
			, tds.TIRS_CLM_LAST_MOD_TCH_DT_  /* this is LAST_MOD_TCH_DT - from claim_trans */
			, tds.TIRS_CLM_LAST_MOD_DT_DAY_  /* this is LAST_MOD_DT - from claim */

			/*
			, CNTRCT_NBR AS RSRIC_PARENT_CNTRCT_NBR
			, CNTRCT_SEC_NBR AS RSRIC_EXISTING_CNTRCT_SEC_NBR
			, rsc.audit_number AS RSRIC_AUDIT_NUMBER
			*/
			INTO #TDS_WorkTable
			FROM EDW_PREPROD.edw2.tds_ri_claims tds
			
			JOIN EDW_PREPROD.dbo.MAP_TIRS_CLM mtc_tds
			ON mtc_tds.BE_ID = tds.CLM_TXN_OID
			AND mtc_tds.END_DATE = '9999-12-31 00:00:00.000'

			JOIN #missing_rs_audit_numbers_for_update new
			ON tds.audit_number = new.audit_number

			JOIN EDW_PREPROD.dbo.MAP_CONTRACT_EDW mce_tds
			ON mce_tds.BE_ID = tds.CNTRCT_SEC_OID
			AND mce_tds.END_DATE = '9999-12-31 00:00:00.000'

			JOIN EDW_PREPROD.cognos.att_cntrct_sec acs_tds
			ON acs_tds.old_BE_ID = tds.CNTRCT_SEC_OID
			AND acs_tds.END_DATE = '9999-12-31 00:00:00.000'

			WHERE tds.source_key = @p_source_key
			--AND tds.audit_number IN ('4.42782750', '4.42782853')


			--RSRIC
			IF EXISTS (SELECT *  
				   FROM   TEMPDB.DBO.SYSOBJECTS  
				   WHERE  ID = OBJECT_ID('tempdb.dbo.#RSC_WorkTable'))  
			 DROP TABLE #RSC_WorkTable  

			SELECT rsc.CLM_CD, mtc_rsc.CLM_TXN_CD
			, rsc.CLM_TXN_OID AS RSC_CLM_TXN_OID
			, rsc.audit_number AS RSC_AUDIT_NUMBER
			, mce_rsc.CONTRACT_NBR AS RSC_PARENT_CNTRCT_NBR
			, acs_rsc.CNTRCT_SEC_NBR AS RSC_EXISTING_CNTRCT_SEC_NBR
			, rsc.TRANSACTION_DATE, rsc.TRANSACTION_REFERENCE
			, rsc.TIRS_CLM_LAST_MOD_TCH_DT_  /* this is LAST_MOD_TCH_DT - from claim_trans */
			, rsc.TIRS_CLM_LAST_MOD_DT_DAY_  /* this is LAST_MOD_DT - from claim */
			/*
			, CNTRCT_NBR AS RSRIC_PARENT_CNTRCT_NBR
			, CNTRCT_SEC_NBR AS RSRIC_EXISTING_CNTRCT_SEC_NBR
			, rsc.audit_number AS RSRIC_AUDIT_NUMBER
			*/
			INTO #RSC_WorkTable
			FROM EDW_PREPROD.WHSUSR.RS_RI_CLAIMS rsc 

			JOIN EDW_PREPROD.dbo.MAP_TIRS_CLM mtc_rsc
			ON mtc_rsc.BE_ID = rsc.CLM_TXN_OID
			AND mtc_rsc.END_DATE = '9999-12-31 00:00:00.000'

			JOIN #TDS_WorkTable new
			ON rsc.CLM_CD = new.CLM_CD
			AND mtc_rsc.CLM_TXN_CD = new.CLM_TXN_CD

			JOIN EDW_PREPROD.dbo.MAP_CONTRACT_EDW mce_rsc
			ON mce_rsc.BE_ID = rsc.CNTRCT_SEC_OID
			AND mce_rsc.END_DATE = '9999-12-31 00:00:00.000'

			JOIN EDW_PREPROD.cognos.att_cntrct_sec acs_rsc
			ON acs_rsc.old_BE_ID = rsc.CNTRCT_SEC_OID
			AND acs_rsc.END_DATE = '9999-12-31 00:00:00.000'

			WHERE rsc.source_key = @p_source_key

--SELECT * FROM #TDS_WorkTable ORDER BY 1, 2
--SELECT * FROM #RSC_WorkTable ORDER BY 1, 2

--with these two temporary tables we can now update
--if the claim touch date is different, but the claim trans touch dates are the same, we know the claim has changed but not the transaction, so we can update the contract section

			UPDATE rsric
			SET audit_number = tds.TDS_AUDIT_NUMBER
			, CNTRCT_SEC_OID = tds.TDS_CNTRCT_SEC_OID
			, TIRS_CLM_LAST_MOD_DT_DAY_ = tds.TIRS_CLM_LAST_MOD_DT_DAY_
			/*
			SELECT rsric.audit_number, tds.TDS_AUDIT_NUMBER
			, mce_rsc.CONTRACT_NBR AS PARENT_CNTRCT_NBR
			, rsric.CNTRCT_SEC_OID, tds.TDS_CNTRCT_SEC_OID
			, rsric.TIRS_CLM_LAST_MOD_DT_DAY_ AS RSRIC_TIRS_CLM_LAST_MOD_DT_DAY_
			, tds.TIRS_CLM_LAST_MOD_DT_DAY_ AS TDS_TIRS_CLM_LAST_MOD_DT_DAY_
			*/
			FROM EDW_PREPROD.WHSUSR.RS_RI_CLAIMS rsric

			JOIN EDW_PREPROD.dbo.MAP_CONTRACT_EDW mce_rsc
			ON mce_rsc.BE_ID = rsric.CNTRCT_SEC_OID
			AND mce_rsc.END_DATE = '9999-12-31 00:00:00.000'

			JOIN #RSC_WorkTable rsc
			ON rsc.CLM_CD = rsric.CLM_CD
			AND rsc.RSC_CLM_TXN_OID = rsric.CLM_TXN_OID
			AND rsc.RSC_PARENT_CNTRCT_NBR = mce_rsc.CONTRACT_NBR

			JOIN #TDS_WorkTable tds
			ON tds.CLM_CD = rsric.CLM_CD
			AND tds.TDS_CLM_TXN_OID = rsric.CLM_TXN_OID
			AND tds.TDS_PARENT_CNTRCT_NBR = mce_rsc.CONTRACT_NBR
			AND rsric.TIRS_CLM_LAST_MOD_TCH_DT_ = tds.TIRS_CLM_LAST_MOD_TCH_DT_ /* this is LAST_MOD_TCH_DT - from claim_trans */
			AND rsric.TIRS_CLM_LAST_MOD_DT_DAY_ != tds.TIRS_CLM_LAST_MOD_DT_DAY_ /* this is LAST_MOD_DT - from claim */

		END

		--
        SELECT DISTINCT TDS.audit_number
        INTO #missing_rs_audit_numbers
        FROM EDW_PREPROD.edw2.tds_ri_claims TDS 
		LEFT OUTER JOIN	EDW_PREPROD.WHSUSR.rs_ri_claims RSC ON TDS.audit_number=RSC.audit_number AND TDS.source_key=RSC.source_key
        WHERE TDS.source_key = @p_source_key
            --AND TDS.insert_datetime > GETDATE() - 14 -- {} uncomment line for UAT
			AND rsc.source_key IS NULL

        CREATE UNIQUE NONCLUSTERED INDEX audit_number_temp
        ON #missing_rs_audit_numbers (audit_number);
		
        INSERT  INTO EDW_PREPROD.WHSUSR.rs_ri_claims
          ( [CLM_TXN_OID]
           ,[CNTRCT_SEC_OID]
           ,[TIRS_CLM_ACCNT_YR_YEAR__O]
           ,[TIRS_CLM_CDNT_CLSD_DT_DAY]
           ,[TIRS_CLM_DSP_DT_DAY__OID]
           ,[TIRS_CLM_ENTR_DT_DAY_CODE]
           ,[TIRS_CLM_ENTR_DT_PERIOD_O]
           ,[PERIOD_OF_TIME_2]
           ,[TIRS_CLM_ENTR_DT_DAY__OID]
           ,[TIRS_CLM_LAST_MOD_TCH_DT_]
           ,[TIRS_CLM_LAST_MOD_DT_DAY_]
           ,[TIRS_CLM_LOSS_DT_DAY__OID]
           ,[TIRS_CLM_PYMNT_REQ_DT_DAY]
           ,[TIRS_CLM_PLCY_PRD_FRM_DAY]
           ,[TIRS_CLM_PLCY_PRD_TO_DAY_]
           ,[TIRS_CLM_REGT_DT_DAY__OID]
           ,[TIRS_CLM_RPRT_DT_DAY__OID]
           ,[TIRS_CLM_SUN_EXPRT_DT_DAY]
           ,[TIRS_ORIG_CURR_OID]
           ,[TIRS_ORIG_TIRS_ORIG_CURR_]
           ,[TRANSACTION_DATE]
           ,[TRANSACTION_REFERENCE]
           ,[CLM_CD]
           ,[AWAC_EXPNS_UNITS]
           ,[CHNG_AC_RES_UNITS]
           ,[CHNG_LAE_UNITS]
           ,[CHNG_RES_UNITS]
           ,[CHNG_RES_FGU_UNITS]
           ,[EXPNS_AMT_UNITS]
           ,[EXPNS_FGU_UNITS]
           ,[IDMNT_AMT_UNITS]
           ,[IDMNT_FGU_UNITS]
           ,[REC_AMT_UNITS]
           ,[RINST_PREM_UNITS]
           ,[STLMT_AMT_UNITS]
           ,[TAX_UNITS]
           ,[BRKRG_UNITS]
           ,[CHG_TOTAL_INCURRED_UNITS]
           ,[CLAIM_TOTAL_PAID_UNITS]
           ,[CLAIM_TOTAL_PAID]
           ,[CHANGE_IN_TOTAL_INCURRED]
           ,[AWAC_EXPNS]
           ,[CHNG_AC_RES]
           ,[CHNG_LAE]
           ,[CHNG_RES]
           ,[CHNG_RES_FGU]
           ,[EXPNS_AMT]
           ,[EXPNS_FGU]
           ,[IDMNT_AMT]
           ,[IDMNT_FGU]
           ,[REC_AMT]
           ,[RINST_PREM]
           ,[STLMT_AMT]
           ,[TAX]
           ,[BRKRG]
           ,[AWAC_EXP_1]
           ,[CHNG_AC_R_1]
           ,[CHNG_L_1]
           ,[CHNG_R_1]
           ,[CHNG_RES_F_1]
           ,[EXPNS_A_1]
           ,[EXPNS_F_1]
           ,[IDMNT_A_1]
           ,[IDMNT_F_1]
           ,[REC_A_1]
           ,[RINST_PR_1]
           ,[STLMT_A_1]
           ,[T_1]
           ,[BRK_1]
           ,[CHG_TOTAL_INCURR_1]
           ,[CLAIM_TOTAL_PA_1]
           ,[solvency_II_regulatory_key]
           ,source_key
				   ,audit_number
               )
            SELECT  [CLM_TXN_OID]
           ,[CNTRCT_SEC_OID]
           ,[TIRS_CLM_ACCNT_YR_YEAR__O]
           ,[TIRS_CLM_CDNT_CLSD_DT_DAY]
           ,[TIRS_CLM_DSP_DT_DAY__OID]
           ,[TIRS_CLM_ENTR_DT_DAY_CODE]
           ,[TIRS_CLM_ENTR_DT_PERIOD_O]
           ,[PERIOD_OF_TIME_2]
           ,[TIRS_CLM_ENTR_DT_DAY__OID]
           ,[TIRS_CLM_LAST_MOD_TCH_DT_]
           ,[TIRS_CLM_LAST_MOD_DT_DAY_]
           ,[TIRS_CLM_LOSS_DT_DAY__OID]
           ,[TIRS_CLM_PYMNT_REQ_DT_DAY]
           ,[TIRS_CLM_PLCY_PRD_FRM_DAY]
           ,[TIRS_CLM_PLCY_PRD_TO_DAY_]
           ,[TIRS_CLM_REGT_DT_DAY__OID]
           ,[TIRS_CLM_RPRT_DT_DAY__OID]
           ,[TIRS_CLM_SUN_EXPRT_DT_DAY]
           ,[TIRS_ORIG_CURR_OID]
           ,[TIRS_ORIG_TIRS_ORIG_CURR_]
           ,[TRANSACTION_DATE]
           ,[TRANSACTION_REFERENCE]
           ,[CLM_CD]
           ,[AWAC_EXPNS_UNITS]
           ,[CHNG_AC_RES_UNITS]
           ,[CHNG_LAE_UNITS]
           ,[CHNG_RES_UNITS]
           ,[CHNG_RES_FGU_UNITS]
           ,[EXPNS_AMT_UNITS]
           ,[EXPNS_FGU_UNITS]
           ,[IDMNT_AMT_UNITS]
           ,[IDMNT_FGU_UNITS]
           ,[REC_AMT_UNITS]
           ,[RINST_PREM_UNITS]
           ,[STLMT_AMT_UNITS]
           ,[TAX_UNITS]
           ,[BRKRG_UNITS]
           ,[CHG_TOTAL_INCURRED_UNITS]
           ,[CLAIM_TOTAL_PAID_UNITS]
           ,[CLAIM_TOTAL_PAID]
           ,[CHANGE_IN_TOTAL_INCURRED]
           ,[AWAC_EXPNS]
           ,[CHNG_AC_RES]
           ,[CHNG_LAE]
           ,[CHNG_RES]
           ,[CHNG_RES_FGU]
           ,[EXPNS_AMT]
           ,[EXPNS_FGU]
           ,[IDMNT_AMT]
           ,[IDMNT_FGU]
           ,[REC_AMT]
           ,[RINST_PREM]
           ,[STLMT_AMT]
           ,[TAX]
           ,[BRKRG]
           ,[AWAC_EXP_1]
           ,[CHNG_AC_R_1]
           ,[CHNG_L_1]
           ,[CHNG_R_1]
           ,[CHNG_RES_F_1]
           ,[EXPNS_A_1]
           ,[EXPNS_F_1]
           ,[IDMNT_A_1]
           ,[IDMNT_F_1]
           ,[REC_A_1]
           ,[RINST_PR_1]
           ,[STLMT_A_1]
           ,[T_1]
           ,[BRK_1]
           ,[CHG_TOTAL_INCURR_1]
           ,[CLAIM_TOTAL_PA_1]
           ,NULL AS [solvency_II_regulatory_key]
           ,source_key
				   ,audit_number
            FROM      EDW_PREPROD.edw2.tds_ri_claims AS K0 
                      --LEFT JOIN EDW_PREPROD..MAP_TIME mtap ON K0.TIRS_CLM_RPRT_DT_DAY__OID = mtap.BE_ID
            WHERE     1 = 1
						AND K0.source_key = @p_source_key
						--AND mtap.K1PERIOD_OF_TIME >= (SELECT current_partition_date FROM EDW_PREPROD.dbo.partition_manager)						
                        -- In EDW1, no time limit is set on when transactions can be added. i.e. it doesn't matter what accounting period we are in, the record gets added anyway.
						--This is true for OpenBox and probably TIRS - TBD.
						--AND K0.TRANSACTION_DATE >= @vdt_partition_date
						AND K0.audit_number IN
                (
                    SELECT audit_number FROM #missing_rs_audit_numbers
                )
		
 /*Collect values for the etl_contoller:*/  
        SET @vn_rows_processed = ROWCOUNT_BIG();  
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();  
  
 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;  
	    
        SET @vn_max_external_event_id = ETL.dbo.get_day_key(GETDATE() - 1);
	    
        SET @vdt_data_datetime = ETL.dbo.get_sql_date(@vn_max_external_event_id);
  
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pn_max_external_event_id = @vn_max_external_event_id,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_processed_event_id,
            @ps_parameter = @p_source_key;
  
        COMMIT TRANSACTION;

    END TRY  
    BEGIN CATCH  
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;  
  
 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;  
        SET @vn_error = ERROR_NUMBER();  
        SET @vn_error_severity = ERROR_SEVERITY();  
        SET @vn_error_state = ERROR_STATE();  
  
        SET @vs_user_message = 'Error: Loading ' + @vs_process_name
            + ' data between event range '
            + ISNULL(CAST(@vn_max_processed_event_id AS VARCHAR), '0')
            + ' and ' + ISNULL(CAST(GETDATE() AS VARCHAR), 'NULL') + ' .';  
  
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_processed_event_id,
            @ps_parameter = @p_source_key;
  
 /*Log the error into the error_log table */  
        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @user_message = @vs_user_message, @status = 0,
            @remedy = 'Contact DB-DW';  
  
 /*Still need to raise the Error back to SQL Agent*/  
        SET @vs_user_message = @vs_user_message + ERROR_MESSAGE();  
        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );  
  
    END CATCH;

