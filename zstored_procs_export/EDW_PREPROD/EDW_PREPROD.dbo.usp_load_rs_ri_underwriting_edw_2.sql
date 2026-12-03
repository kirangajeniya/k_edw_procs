-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_ri_underwriting_edw_2


--exec EDW_PREPROD.[dbo].[usp_load_rs_ri_underwriting_edw_2] 1

CREATE PROCEDURE [dbo].[usp_load_rs_ri_underwriting_edw_2]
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

        DECLARE @vdt_partition_date DATETIME;
        SELECT  @vdt_partition_date = current_partition_date
        FROM    EDW_PREPROD.dbo.partition_manager
        WHERE   table_name = 'ALL';

        --DROP TABLE #missing_rs_audit_numbers

		--prod does a full delete and reload of OB RS_RI_UNDERWRITING data daily, so we only ever see the latest versions of transactions in there
        --we'll have to mimic this behaviour in edw2?
		--We're not going to put TIRS data into RS_RI_UNDERWRITING at all. As it is not in use for TIRS. i.e. no TIRS ATs use it, no TIRS reports.
		DELETE FROM EDW_PREPROD.WHSUSR.rs_ri_underwriting WHERE source_key = 1

		/*
		--list the new audit numbers to load into RSDU--
        SELECT DISTINCT TDS.audit_number
        INTO #missing_rs_audit_numbers
        FROM 
			EDW_PREPROD.edw2.tds_ri_underwriting TDS LEFT OUTER JOIN
			EDW_PREPROD.WHSUSR.rs_ri_underwriting RSC ON 
				TDS.audit_number=RSC.audit_number AND TDS.source_key=RSC.source_key
        WHERE 
			TDS.source_key = @p_source_key
            AND insert_datetime > GETDATE() - 14
			AND rsc.source_key IS NULL

        CREATE UNIQUE NONCLUSTERED INDEX audit_number_temp
        ON #missing_rs_audit_numbers (audit_number);
		*/

          INSERT INTO EDW_PREPROD.whsusr.rs_ri_underwriting
          (
          CNTRCT_SEC_OID
          ,TIRS_ADJ_DT_FROM_DAY_OID
          ,TIRS_ADJ_DT_TO_DAY_OID
          ,TIRS_ORIG_TIRS_ORIG_CURR_
          ,TRANSACTION_DATE
          ,TRANSACTION_REFERENCE
          ,AWAC_EST_PREM
          ,BRKRG_FEE
          ,AWAC_BRKRG_FEE
          ,DPST_PREM
          ,INIT_EST_PREM
          ,EST_PREM
          ,FLAT_MIN_PREM
          ,SUBJ_PREM
          ,AWAC_EST_PREM_USD
          ,BRKRG_FEE_USD
          ,AWAC_BRKRG_FEE_USD
          ,DPST_PREM_USD
          ,EST_PREM_USD
          ,FLAT_MIN_PREM_USD
          ,INIT_EST_PREM_USD
          ,SUBJ_PREM_USD
          ,AWAC_EST_NET_PREM
          ,AWAC_EST_NET_PREM_USD
          ,EST_NET_PREM
          ,EST_NET_PREM_USD
          ,REV_CD_CD
          ,REV_CD_DESC
          ,REV_CD_PCT
          ,WRTN_LN_PCT
          ,EST_LN_PCT
          ,AUDIT_NBR
          ,ORIG_EXCHANGE_RATE
          ,CURR_EXCHANGE_RATE
          ,AWAC_DPST_PREM
          ,AWAC_DPST_PREM_USD
          ,AWAC_FLAT_MIN_PREM
          ,AWAC_FLAT_MIN_PREM_USD
          ,CNTRCT_PREM_CURR_CD
          ,CNTRCT_EST_PREM
          ,CNTRCT_EST_NET_PREM
          ,CNTRCT_AWAC_EST_PREM
          ,CNTRCT_AWAC_EST_NET_PREM
          ,CNTRCT_EXCHANGE_RATE
          ,CNTRCT_BRKRG_FEE
          ,CNTRCT_AWAC_BRKRG_FEE
          ,EXPOS_CNTRY_CD
          ,EXPOS_CNTRY_NM
          ,SGN_LN_PCT
          ,ACTL_SGN_LN_PCT
          ,ACTL_SGN_ORDER_PCT	
          ,COMBINED_RATIO
          ,[audit_number]
          ,[source_key]
          )
          
          
          SELECT            CNTRCT_SEC_OID
          ,TIRS_ADJ_DT_FROM_DAY_OID
          ,TIRS_ADJ_DT_TO_DAY_OID
          ,TIRS_ORIG_TIRS_ORIG_CURR_
          ,TRANSACTION_DATE
          ,TRANSACTION_REFERENCE
          ,AWAC_EST_PREM
          ,BRKRG_FEE
          ,AWAC_BRKRG_FEE
          ,DPST_PREM
          ,INIT_EST_PREM
          ,EST_PREM
          ,FLAT_MIN_PREM
          ,SUBJ_PREM
          ,AWAC_EST_PREM_USD
          ,BRKRG_FEE_USD
          ,AWAC_BRKRG_FEE_USD
          ,DPST_PREM_USD
          ,EST_PREM_USD
          ,FLAT_MIN_PREM_USD
          ,INIT_EST_PREM_USD
          ,SUBJ_PREM_USD
          ,AWAC_EST_NET_PREM
          ,AWAC_EST_NET_PREM_USD
          ,EST_NET_PREM
          ,EST_NET_PREM_USD
          ,REV_CD_CD
          ,REV_CD_DESC
          ,REV_CD_PCT
          ,WRTN_LN_PCT
          ,EST_LN_PCT
          ,AUDIT_NBR
          ,ORIG_EXCHANGE_RATE
          ,CURR_EXCHANGE_RATE
          ,AWAC_DPST_PREM
          ,AWAC_DPST_PREM_USD
          ,AWAC_FLAT_MIN_PREM
          ,AWAC_FLAT_MIN_PREM_USD
          ,CNTRCT_PREM_CURR_CD
          ,CNTRCT_EST_PREM
          ,CNTRCT_EST_NET_PREM
          ,CNTRCT_AWAC_EST_PREM
          ,CNTRCT_AWAC_EST_NET_PREM
          ,CNTRCT_EXCHANGE_RATE
          ,CNTRCT_BRKRG_FEE
          ,CNTRCT_AWAC_BRKRG_FEE
          ,EXPOS_CNTRY_CD
          ,EXPOS_CNTRY_NM
          ,SGN_LN_PCT
          ,ACTL_SGN_LN_PCT
          ,ACTL_SGN_ORDER_PCT	
          ,COMBINED_RATIO
          ,[audit_number]
          ,[source_key]
            FROM      EDW_PREPROD.edw2.tds_ri_underwriting AS K0 
                      --LEFT JOIN EDW_PREPROD..MAP_TIME mtap ON K0.TRANSACTION_DATE = mtap.BE_ID
            WHERE     1 = 1
						AND K0.source_key = @p_source_key
						--AND mtap.K1PERIOD_OF_TIME >= (SELECT current_partition_date FROM EDW_PREPROD.dbo.partition_manager)
			/*
			--full reload every time so no need for these filters...
            AND K0.TRANSACTION_DATE >= (SELECT current_partition_date FROM EDW_PREPROD.dbo.partition_manager)
						AND K0.audit_number IN
                (
                    SELECT audit_number FROM #missing_rs_audit_numbers
                )
			*/
		
 /*Collect values for the etl_contoller:*/  
        SET @vn_rows_processed = ROWCOUNT_BIG();

------------------------------------------------------------------------------
--- PHOENIX ONLY - UPDATE EXISTING VALUES IF THEY ARE DIFFERENT IN THE TDS ---
--- Added this as it seems to be happening in the existing process.        ---
--- Not sure if this code should stay in - we are re-writing history here... -
------------------------------------------------------------------------------
/*
  IF (@p_source_key = 4)
  BEGIN
    --our post load update should take these fields from the tds if they are different
    --AWAC_EST_PREM, EST_PREM  --AND acs.CNTRCT_SEC_NBR = '1025620211'
    --DPST_PREM, FLAT_MIN_PREM  --AND acs.CNTRCT_SEC_NBR = '1088720221'
    --SUBJ_PREM  --AND acs.CNTRCT_SEC_NBR = '1207420221'
    --PREM_CURR_CD  --AND acs.CNTRCT_SEC_NBR = '1672720221'

    UPDATE rsriu
    SET rsriu.AWAC_EST_PREM = tds.AWAC_EST_PREM
    , rsriu.EST_PREM = tds.EST_PREM
    FROM EDW_PREPROD.[edw2].tds_ri_underwriting tds
    JOIN EDW_PREPROD.[WHSUSR].RS_RI_UNDERWRITING rsriu
    ON tds.CNTRCT_SEC_OID = rsriu.CNTRCT_SEC_OID
    WHERE tds.source_key = 4
    AND (rsriu.AWAC_EST_PREM != tds.AWAC_EST_PREM OR rsriu.EST_PREM != tds.EST_PREM)

    UPDATE rsriu
    SET rsriu.DPST_PREM = tds.DPST_PREM
    , rsriu.FLAT_MIN_PREM = tds.FLAT_MIN_PREM
    FROM EDW_PREPROD.[edw2].tds_ri_underwriting tds
    JOIN EDW_PREPROD.[WHSUSR].RS_RI_UNDERWRITING rsriu
    ON tds.CNTRCT_SEC_OID = rsriu.CNTRCT_SEC_OID
    WHERE tds.source_key = 4
    AND (rsriu.DPST_PREM != tds.DPST_PREM OR rsriu.FLAT_MIN_PREM != tds.FLAT_MIN_PREM)

    UPDATE rsriu
    SET rsriu.SUBJ_PREM = tds.SUBJ_PREM
    FROM EDW_PREPROD.[edw2].tds_ri_underwriting tds
    JOIN EDW_PREPROD.[WHSUSR].RS_RI_UNDERWRITING rsriu
    ON tds.CNTRCT_SEC_OID = rsriu.CNTRCT_SEC_OID
    WHERE tds.source_key = 4
    AND (rsriu.SUBJ_PREM != tds.SUBJ_PREM)

    UPDATE rsriu
    SET rsriu.TIRS_ORIG_TIRS_ORIG_CURR_ = tds.TIRS_ORIG_TIRS_ORIG_CURR_
    FROM EDW_PREPROD.[edw2].tds_ri_underwriting tds
    JOIN EDW_PREPROD.[WHSUSR].RS_RI_UNDERWRITING rsriu
    ON tds.CNTRCT_SEC_OID = rsriu.CNTRCT_SEC_OID
    WHERE tds.source_key = 4
    AND (rsriu.TIRS_ORIG_TIRS_ORIG_CURR_ != tds.TIRS_ORIG_TIRS_ORIG_CURR_)
  END
*/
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

