-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_writtenpremium_edw_2


--exec EDW_PREPROD.dbo.usp_load_rs_direct_writtenpremium_edw_2 1  -- 1 minute
--SELECT count(*) FROM EDW_PREPROD.WHSUSR.RS_Written_Premium WHERE [DIRECT_MSTR_PLCY_OID] LIKE 'L%' 

CREATE PROCEDURE [dbo].usp_load_rs_direct_writtenpremium_edw_2 (@source_key INT)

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

		--list the new audit numbers to load into RSDWP--
   --     SELECT DISTINCT TDS.audit_number
   --     INTO #missing_rs_ws_audit_numbers
   --     FROM 
			--EDW_PREPROD.edw2.TDS_WRITTENPREMIUM TDS LEFT OUTER JOIN
			--EDW_PREPROD.WHSUSR.RS_WRITTEN_PREMIUM RSDWP ON 
			--	TDS.audit_number COLLATE DATABASE_DEFAULT =RSDWP.audit_number --AND TDS.source_key=RSDUL.source_key
   --     WHERE 
   --         insert_datetime > GETDATE() - 14 AND
			--RSDWP.source_key IS NULL
			--AND TDS.audit_number <> '0'

   --     CREATE UNIQUE NONCLUSTERED INDEX audit_number_temp
   --     ON #missing_rs_ws_audit_numbers (audit_number);

      --GENIUS
	  IF @source_key IN ( 2 )
	  BEGIN

		SELECT 
		sect_det.be_id COLLATE DATABASE_DEFAULT+'/'+cov.CoverageEndorsementNumber AS ExistingCovEnd
		INTO #ExistingCovEnd
		FROM edw_staging.genius.Coverage Cov
			LEFT JOIN [EDW_PREPROD].dbo.[ATT_PLCY_SECT_DET_EDW] sect_det 
				ON Cov.SectionDetailCode COLLATE DATABASE_DEFAULT = sect_det.PLCY_SECT_DET_CD 
			inner JOIN EDW_PREPROD.edw2.TDS_WRITTENPREMIUM TDS
				ON TDS.DIRECT_MASTER_POLICY COLLATE DATABASE_DEFAULT = sect_det.BE_ID 
					AND Cov.CoverageEndorsementNumber COLLATE DATABASE_DEFAULT= TDS.CovEndNum
		WHERE Coveragetype = 'Premium';

		--SELECT COUNT(*) 
		DELETE 
		FROM EDW_PREPROD.WHSUSR.RS_Written_Premium 
		WHERE DIRECT_MSTR_PLCY_OID COLLATE DATABASE_DEFAULT +'/'+CovEndNum IN (
			SELECT ExistingCovEnd FROM #ExistingCovEnd)
		AND DIRECT_MSTR_PLCY_OID NOT LIKE 'LS%'

        INSERT  INTO EDW_PREPROD.WHSUSR.RS_Written_Premium
                ( DIRECT_MSTR_PLCY_OID ,
                  ORIG_ORIG_CURR_OID ,
                  WRITTEN_PREMIUM_UPDATE_DA ,
                  TRANSACTION_REFERENCE ,
                  TRANSACTION_DATE ,
                  CovEndNum ,
                  FINANCIALS_EXCHANGE_RATE ,
                  WRITTEN_PREMIUM_ORIG ,
                  WRITTEN_PREMIUM_USD,
				  AUDIT_NUMBER
			    )
                SELECT  K0.DIRECT_MSTR_PLCY_OID AS DIRECT_MSTR_PLCY_OID ,
                        K0.ORIG_ORIG_CURR_OID AS ORIG_ORIG_CURR_OID ,
                        K0.WRITTEN_PREMIUM_UPDATE_DA AS WRITTEN_PREMIUM_UPDATE_DA ,
                        K0.TRANSACTION_REFERENCE AS TRANSACTION_REFERENCE ,
                        K0.TRANSACTION_DATE AS TRANSACTION_DATE ,
                        K0.CovEndNum AS CovEndNum ,
                        SUM(K0.FINANCIALS_EXCHANGE_RATE) AS FINANCIALS_EXCHANGE_RATE ,
                        SUM(K0.WRITTEN_PREMIUM_ORIG) AS WRITTEN_PREMIUM_ORIG ,
                        SUM(K0.WRITTEN_PREMIUM_USD) AS WRITTEN_PREMIUM_USD,
						K0.Audit_Number
                FROM    ( SELECT    ISNULL(CASE K1.MSTR_PLCY_2
                                             WHEN '$NOOID' THEN NULL
                                             ELSE K1.MSTR_PLCY_2
                                           END,
                                           ISNULL(CASE K1.MSTR_PLCY_1
                                                    WHEN '$NOOID' THEN NULL
                                                    ELSE K1.MSTR_PLCY_1
                                                  END, K1.MSTR_PLCY)) AS DIRECT_MSTR_PLCY_OID ,
                                    K0.ORIG_ORIGINAL_CURRENCY AS ORIG_ORIG_CURR_OID ,
                                    K0.WRITTEN_PREMIUM_UPDATE_DA AS WRITTEN_PREMIUM_UPDATE_DA ,
                                    K0.TRANSACTION_REF AS TRANSACTION_REFERENCE ,
                                    K0.TRANSACTION_DATE AS TRANSACTION_DATE ,
                                    K0.CovEndNum AS CovEndNum ,
                                    SUM(K0.FINANCIALS_EXCHANGE_RATE) AS FINANCIALS_EXCHANGE_RATE ,
                                    SUM(K0.WRITTEN_PREMIUM__ORIGINAL) AS WRITTEN_PREMIUM_ORIG ,
                                    SUM(K0.WRITTEN_PREMIUM__USD_) AS WRITTEN_PREMIUM_USD,
									K0.audit_number
                          FROM      EDW_PREPROD.edw2.TDS_WRITTENPREMIUM AS K0
                                    JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS K1 ON K0.DIRECT_MASTER_POLICY COLLATE DATABASE_DEFAULT = K1.BE_ID
                          WHERE  
								--K0.AUDIT_NUMBER IN (
								--	SELECT audit_number FROM #missing_rs_ws_audit_numbers
								-- )  
								K0.DIRECT_MASTER_POLICY COLLATE DATABASE_DEFAULT+'/'+CovEndNum IN (
									SELECT ExistingCovEnd FROM #ExistingCovEnd ) 
                          GROUP BY  ISNULL(CASE K1.MSTR_PLCY_2
                                             WHEN '$NOOID' THEN NULL
                                             ELSE K1.MSTR_PLCY_2
                                           END,
                                           ISNULL(CASE K1.MSTR_PLCY_1
                                                    WHEN '$NOOID' THEN NULL
                                                    ELSE K1.MSTR_PLCY_1
                                                  END, K1.MSTR_PLCY)) ,
                                    K0.ORIG_ORIGINAL_CURRENCY ,
                                    K0.WRITTEN_PREMIUM_UPDATE_DA ,
                                    K0.TRANSACTION_REF ,
                                    K0.TRANSACTION_DATE ,
                                    K0.CovEndNum,
									K0.audit_number
                        ) K0
                GROUP BY K0.DIRECT_MSTR_PLCY_OID ,
                        K0.ORIG_ORIG_CURR_OID ,
                        K0.WRITTEN_PREMIUM_UPDATE_DA ,
                        K0.TRANSACTION_REFERENCE ,
                        K0.TRANSACTION_DATE ,
                        K0.CovEndNum,
						K0.audit_number
        OPTION  ( MAXDOP 8 );

		DROP TABLE #ExistingCovEnd;
	END  -- GENIUS
		
    --OPENBOX
	IF @source_key IN ( 1 )
	BEGIN

		IF EXISTS (SELECT TOP(1) * FROM EDW_PREPROD.WHSUSR.RS_WRITTEN_PREMIUM WHERE DIRECT_MSTR_PLCY_OID LIKE 'L%')
		BEGIN

		  DELETE FROM EDW_PREPROD.WHSUSR.RS_WRITTEN_PREMIUM WHERE DIRECT_MSTR_PLCY_OID LIKE 'L%'
		  --SELECT TOp 10 * FROM EDW_PREPROD.WHSUSR.RS_WRITTEN_PREMIUM WHERE DIRECT_MSTR_PLCY_OID LIKE 'L%' ORDER BY TRANSACTION_DATE DESC
		  --SELECT COUNT(*) FROM EDW_PREPROD.WHSUSR.RS_WRITTEN_PREMIUM WHERE DIRECT_MSTR_PLCY_OID LIKE 'L%'

		END


		INSERT INTO EDW_PREPROD.WHSUSR.RS_Written_Premium
		( 
		   DIRECT_MSTR_PLCY_OID
		  ,ORIG_ORIG_CURR_OID
		  ,[WRITTEN_PREMIUM_UPDATE_DA]
		  ,TRANSACTION_REFERENCE
		  ,AUDIT_NBR
		  ,[TRANSACTION_DATE]		   
	       ,CovEndNum
		  ,[FINANCIALS_EXCHANGE_RATE]
          ,FINANCIALS_BOOKED_EXCHANGE_RATE
		  ,WRITTEN_PREMIUM_ORIG
		  ,WRITTEN_PREMIUM_USD
	      ,WRITTEN_NET_PREMIUM_ORIG
	      ,WRITTEN_NET_PREMIUM_USD
		  ,WRITTEN_PREMIUM_ORIG_CENTPERCENT
		  ,WRITTEN_PREMIUM_USD_CENTPERCENT
		  ,WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
		  ,WRITTEN_NET_PREMIUM_USD_CENTPERCENT
		  ,REV_CD_OID
		  ,REV_CD_PCT
		  ,WRTN_LN_PCT
		  ,EST_LN_PCT
		  ,EST_SNG_PCT
		  ,SGN_LN_PCT
		  ,ACTL_SGN_LN_PCT
		  ,ACTL_SGN_ORDER_PCT
	---PLCY LEVEL
		  ,PLCY_ORIG_CURR_CD
		  ,PLCY_EFF_EXCHANGE_RATE
		  ,PLCY_WRITTEN_PREMIUM_ORIG
		  ,PLCY_WRITTEN_NET_PREMIUM_ORIG
		  ,PLCY_WRITTEN_PREMIUM_ORIG_CENTPERCENT
		  ,PLCY_WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
		  ,COMBINED_RATIO
		  ,source_key

		) 
		SELECT 
		   [DIRECT_MASTER_POLICY] AS DIRECT_MSTR_PLCY_OID
		  ,[ORIG_ORIGINAL_CURRENCY] AS ORIG_ORIG_CURR_OID
		  ,[WRITTEN_PREMIUM_UPDATE_DA]
		  ,[TRANSACTION_REF] AS TRANSACTION_REFERENCE
		  ,AUDIT_NBR
		  ,[TRANSACTION_DATE]
		  ,[CovEndNum]
		  ,[FINANCIALS_EXCHANGE_RATE]
		  ,FINANCIALS_BOOKED_EXCHANGE_RATE
		  ,[WRITTEN_PREMIUM__ORIGINAL] AS WRITTEN_PREMIUM_ORIG
		  ,[WRITTEN_PREMIUM__USD_] AS WRITTEN_PREMIUM_USD
		  ,WRITTEN_NET_PREMIUM_ORIG
		  ,WRITTEN_NET_PREMIUM_USD
		  ,WRITTEN_PREMIUM_ORIG_CENTPERCENT
		  ,WRITTEN_PREMIUM_USD_CENTPERCENT
		  ,WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
		  ,WRITTEN_NET_PREMIUM_USD_CENTPERCENT
		  ,REV_CD_OID
		  ,REV_CD_PCT
		  ,WRTN_LN_PCT
		  ,EST_LN_PCT
		  ,EST_SNG_PCT
		  ,SGN_LN_PCT
		  ,ACTL_SGN_LN_PCT
		  ,ACTL_SGN_ORDER_PCT
		  ---PLCY LEVEL
		  ,PLCY_ORIG_CURR_CD
		  ,PLCY_EFF_EXCHANGE_RATE
		  ,PLCY_WRITTEN_PREMIUM_ORIG
		  ,PLCY_WRITTEN_NET_PREMIUM_ORIG
		  ,PLCY_WRITTEN_PREMIUM_ORIG_CENTPERCENT
		  ,PLCY_WRITTEN_NET_PREMIUM_ORIG_CENTPERCENT
		  ,COMBINED_RATIO
		  ,source_key
		FROM EDW_PREPROD.edw2.TDS_WRITTENPREMIUM
		WHERE source_key = 1

	END  -- OPENBOX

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
            @pn_max_processed_event_id = @vn_max_processed_event_id;    
  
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
            @pn_max_processed_event_id = @vn_max_processed_event_id;  
  
 /*Log the error into the error_log table */  
        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @user_message = @vs_user_message, @status = 0,
            @remedy = 'Contact DB-DW';  
  
 /*Still need to raise the Error back to SQL Agent*/  
        SET @vs_user_message = @vs_user_message + ERROR_MESSAGE();  
        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );  
  
    END CATCH;

