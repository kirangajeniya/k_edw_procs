-- Database: EDW_PREPROD
-- Schema: edw2
-- Procedure: usp_load_tds_ri_underwriting


CREATE PROCEDURE edw2.usp_load_tds_ri_underwriting
    (
      @p_source_key TINYINT
    )
	
	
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

          --TRUNCATE TABLE EDW_PREPROD.[edw2].[tds_ri_underwriting]
		  --prod does a full delete and reload of OB RS_RI_UNDERWRITING data daily, so we only ever see the latest versions of transactions in there
          --we'll have to mimic this behaviour in edw2?
		  --We're not going to put TIRS data into RS_RI_UNDERWRITING at all. As it is not in use for TIRS. i.e. no TIRS ATs use it, no TIRS reports.
		  DELETE FROM EDW_PREPROD.[edw2].[tds_ri_underwriting] WHERE source_key = 1

          INSERT INTO EDW_PREPROD.edw2.tds_ri_underwriting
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
          SELECT
          ATT_CNTRCT.OLD_BE_ID AS CNTRCT_SEC_OID
          ,TIRS_ADJ_DT_FROM.BE_ID AS TIRS_ADJ_DT_FROM_DAY_OID
          ,TIRS_ADJ_DT_TO.BE_ID AS TIRS_ADJ_DT_TO_DAY_OID
          ,ATT_TIRS_ORIG_CURR.OLD_BE_ID AS TIRS_ORIG_TIRS_ORIG_CURR_
          ,GETDATE() AS TRANSACTION_DATE
          ,TDS.audit_number AS TRANSACTION_REFERENCE--
          ,TDS.AWAC_EST_PREM
          ,TDS.BRKRG_FEE
          ,ISNULL(TDS.AWAC_BRKRG_FEE, 0.00)--
          ,ISNULL(TDS.DPST_PREM, 0.00)--
          ,TDS.INIT_EST_PREM
          ,TDS.EST_PREM
          ,ISNULL(TDS.FLAT_MIN_PREM, 0.00)--
          ,TDS.SUBJ_PREM
          ,TDS.AWAC_EST_PREM_USD
          ,ISNULL(TDS.BRKRG_FEE_USD, 0.00)--
          ,ISNULL(TDS.AWAC_BRKRG_FEE_USD, 0.00)--
          ,ISNULL(TDS.DPST_PREM_USD, 0.00)--
          ,TDS.EST_PREM_USD
          ,ISNULL(TDS.FLAT_MIN_PREM_USD, 0.00)--
          ,TDS.INIT_EST_PREM_USD
          ,TDS.SUBJ_PREM_USD
          ,ISNULL(TDS.AWAC_EST_NET_PREM, 0.00)--
          ,ISNULL(TDS.AWAC_EST_NET_PREM_USD, 0.00)--
          ,ISNULL(TDS.EST_NET_PREM, 0.00)--
          ,ISNULL(TDS.EST_NET_PREM_USD, 0.00)--
          ,TDS.REV_CD_CD
          ,TDS.REV_CD_DESC
          ,ISNULL(TDS.REV_CD_PCT, 0.00)--
          ,ISNULL(TDS.WRTN_LN_PCT, 0.00)--
          ,ISNULL(TDS.EST_LN_PCT, 0.00)--
          ,TDS.AUDIT_NBR
          ,ISNULL(TDS.ORIG_EXCHANGE_RATE, 0.00)--
          ,ISNULL(TDS.CURR_EXCHANGE_RATE, 0.00)--
          ,ISNULL(TDS.AWAC_DPST_PREM, 0.00)--
          ,ISNULL(TDS.AWAC_DPST_PREM_USD, 0.00)--
          ,ISNULL(TDS.AWAC_FLAT_MIN_PREM, 0.00)--
          ,ISNULL(TDS.AWAC_FLAT_MIN_PREM_USD, 0.00)--
          ,TDS.CNTRCT_PREM_CURR_CD  -- suddenly slows down when this column is included?
          ,ISNULL(TDS.CNTRCT_EST_PREM, 0.00)-- ok
          ,ISNULL(TDS.CNTRCT_EST_NET_PREM, 0.00)--problem
          ,ISNULL(TDS.CNTRCT_AWAC_EST_PREM, 0.00)--problem
          ,ISNULL(TDS.CNTRCT_AWAC_EST_NET_PREM, 0.00)--problem
          ,ISNULL(TDS.CNTRCT_EXCHANGE_RATE, 0.00)--problem
          ,ISNULL(TDS.CNTRCT_BRKRG_FEE, 0.00)-- ok
          ,ISNULL(TDS.CNTRCT_AWAC_BRKRG_FEE, 0.00)-- ok
          ,TDS.EXPOS_CNTRY_CD  -- problem
          ,TDS.EXPOS_CNTRY_NM  -- problem
          ,ISNULL(TDS.SGN_LN_PCT, 0.00)-- ok
          ,ISNULL(TDS.ACTL_SGN_LN_PCT, 0.00)-- ok
          ,ISNULL(TDS.ACTL_SGN_ORDER_PCT, 0.00)-- ok
		  ,
		  
          TDS.AW_Combined_Ratio
          ,TDS.audit_number AS audit_number
          ,TDS.[source_key]
		  
          --select COUNT(1)
          --FROM EDW_Staging.dbo.TIRS_STG_TDS_Contract_LLYDS TDS
		  --SELECT DISTINCT ADJ_DT_TO
		  --FROM edw_staging.openbox.ContractSection
          FROM  aw_stg.[cognos].[stage_tds_ri_underwriting] TDS
          
          JOIN EDW_PREPROD.cognos.ATT_CNTRCT_SEC ATT_CNTRCT  -- this join is slow
          ON TDS.CNTRCT_SEC_NBR COLLATE database_default = ATT_CNTRCT.CNTRCT_SEC_NBR
           AND ATT_CNTRCT.END_DATE='12/31/9999'
          
          JOIN EDW_PREPROD.dbo.map_time TIRS_ADJ_DT_FROM  -- phoenix problem join - all NULL default to something
          ON TDS.ADJ_DT_FROM = TIRS_ADJ_DT_FROM.K2PERIOD_OF_TIME
          
          JOIN EDW_PREPROD.dbo.map_time TIRS_ADJ_DT_TO  -- phoenix problem join
          ON TDS.ADJ_DT_TO = TIRS_ADJ_DT_TO.K2PERIOD_OF_TIME 
		  
          JOIN EDW_PREPROD.cognos.ATT_TIRS_ORIG_CURR ATT_TIRS_ORIG_CURR
          ON TDS.PREM_CURR_CD COLLATE database_default = ATT_TIRS_ORIG_CURR.TIRS_ORIG_CURR_CD
          AND ATT_TIRS_ORIG_CURR.END_DATE='12/31/9999'
          
          WHERE 1 = 1
		  --AND TDS.CNTRCT_SEC_NBR IN ('P01227Q20123450', 'P00824H20111017')
          AND TDS.source_key = @p_source_key
		  --full reload every time so no need for this filter...
          --AND TDS.[audit_number] COLLATE DATABASE_DEFAULT NOT IN (SELECT DISTINCT [audit_number] FROM EDW_PREPROD.[edw2].[tds_ri_underwriting] WHERE source_key = @p_source_key)

          --SELECT * FROM EDW_PREPROD.[edw2].[tds_ri_underwriting] WHERE source_key = 4

        /*Gather info for etl_controller*/

        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();


----------------------------------------------------------------------------------
--- PHOENIX ONLY - UPDATE EXISTING VALUES IF THEY ARE DIFFERENT IN EDW_Staging ---
--- Added this as it seems to be happening in the existing process.            ---
--- Not sure if this code should stay in - we are re-writing history here...   ---
----------------------------------------------------------------------------------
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
    SELECT TDS.CNTRCT_SEC_NBR, ATT_CNTRCT.OLD_BE_ID
    , rsriu.AWAC_EST_PREM, tds.AWAC_EST_PREM
    , rsriu.EST_PREM, tds.EST_PREM
    FROM aw_stg.[cognos].[stage_tds_ri_underwriting] tds
    JOIN EDW_PREPROD.cognos.ATT_CNTRCT_SEC ATT_CNTRCT
     ON TDS.CNTRCT_SEC_NBR COLLATE database_default = ATT_CNTRCT.CNTRCT_SEC_NBR
      AND ATT_CNTRCT.END_DATE='12/31/9999'
    JOIN EDW_PREPROD.[edw2].tds_ri_underwriting rsriu
    ON ATT_CNTRCT.OLD_BE_ID = rsriu.CNTRCT_SEC_OID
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

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                            @vn_max_event_id
                                        );

        SELECT @vdt_data_datetime =
        (
            SELECT sql_date FROM ETL.dbo.day WHERE today = 1
        );

		ENDPROC:
			SET @vdt_process_end_datetime  =  CURRENT_TIMESTAMP

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id,
            @ps_parameter = @p_source_key;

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
            @pn_max_processed_event_id = @vn_max_event_id,
            @ps_parameter = @p_source_key;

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

