-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_STG_CBE_SECTIONDETAIL_premium_HK


CREATE PROCEDURE [dbo].[usp_load_STG_CBE_SECTIONDETAIL_premium_HK]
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

		DECLARE @source_key TINYINT
		SELECT @source_key = source_key FROM insight.dbo.sources WHERE source_name = 'PREMIUM HONG KONG'
        
		DELETE EDW_Staging.dbo.STG_CBE_SectionDetail_premium WHERE source_key = @source_key 

		INSERT  INTO EDW_Staging..STG_CBE_SectionDetail_premium
        ( PolicyCode ,
          SectionCode ,
          SectionDetailCode ,
          SectionDetailName ,
          SectionDetailEndorsementNumber ,
          SectionDetailEndorsementStartDate ,
          SectionDetailEndorsementEndDate ,
          Kalido_TransactionDateTime ,
          TIV ,
          TIV_ExchangeRate ,
          Occurrence_Limit ,
          Occurrence_ExchangeRate ,
          Aggregate_Liability_Limit ,
          Aggregate_Liability_ExchangeRate ,
          Aggregate_Sublimit_Amount ,
          Aggregate_Sublimit_ExchangeRate ,
          ProductCode ,
          LOBCode ,
          Industry_Class ,
          PUCCode,
		  source_key
        )
        SELECT  b.PolicyCode ,
                b.SectionCode ,
                b.SectionDetailCode ,
                b.SectionDetailName ,
                b.SectionDetailEndorsementNumber ,
                b.SectionDetailEndorsementStartDate ,
                b.SectionDetailEndorsementEndDate ,
                b.Kalido_TransactionDateTime ,
                SUM(b.TIV) AS TIV ,
                b.TIV_ExchangeRate ,
                SUM(b.Occurrence_Limit) AS Occurrence_Limit ,
                b.Occurrence_ExchangeRate ,
                SUM(b.Aggregate_Liability_Limit) AS Aggregate_Liability_Limit ,
                b.Aggregate_Liability_ExchangeRate ,
                SUM(b.Aggregate_Sublimit_Amount) AS Aggregate_Sublimit_Amount ,
                b.Aggregate_Sublimit_ExchangeRate ,
                b.ProductCode ,
                b.LOBCode ,
                b.Industry_Class ,
                b.PUCCode,
				@source_key
        FROM    ( SELECT    PolicyCode ,
                            c.SectionCode ,
                            SectionDetailCode ,
                            SectionDetailCode AS SectionDetailName ,
                            CoverageEndorsementNumber AS SectionDetailEndorsementNumber ,
                            CoverageEndorsementStartDate AS SectionDetailEndorsementStartDate ,
                            CoverageEndorsementEndDate AS SectionDetailEndorsementEndDate ,
                            Kalido_TransactionDateTime ,
                            CASE WHEN CoverageType = 'TIV'
                                 THEN SUM(CAST(ISNULL(LimitAmount, 0.00) AS MONEY))
                                 ELSE 0.00
                            END AS TIV ,
                            ExchangeRate AS TIV_ExchangeRate ,
                            CASE WHEN CoverageType = 'OCC'
                                 THEN SUM(CAST(ISNULL(LimitAmount, 0.00) AS MONEY))
                                 ELSE 0.00
                            END AS Occurrence_Limit ,
                            ExchangeRate AS Occurrence_ExchangeRate ,
                            CASE WHEN CoverageType = 'AGL'
                                 THEN SUM(CAST(ISNULL(LimitAmount, 0.00) AS MONEY))
                                 ELSE 0.00
                            END AS Aggregate_Liability_Limit ,
                            ExchangeRate AS Aggregate_Liability_ExchangeRate ,
                            CASE WHEN CoverageType = 'SUBL'
                                 THEN SUM(CAST(ISNULL(LimitAmount, 0.00) AS MONEY))
                                 ELSE 0.00
                            END AS Aggregate_Sublimit_Amount ,
                            ExchangeRate AS Aggregate_Sublimit_ExchangeRate ,
							lob.ProductGroupCode AS ProductCode ,
                            lob.EDWSectionCode AS LOBCode ,
                            lob.SectionCode AS Industry_Class ,
                            '-9999' AS PUCCode
                  FROM      dbo.STG_CBE_Coverage_premium c
                            LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob ON lob.SectionCode = c.class AND lob.source_key = @source_key
							WHERE c.source_key = @source_key
                  GROUP BY  PolicyCode ,
                            c.SectionCode ,
                            SectionDetailCode ,
                            CoverageEndorsementNumber ,
                            CoverageEndorsementStartDate ,
                            CoverageEndorsementEndDate ,
                            COV_ProductCode ,
                            Kalido_TransactionDateTime ,
                            CoverageType ,
                            ExchangeRate ,
                            lob.ProductGroupCode ,
							lob.EDWSectionCode ,
                            lob.SectionCode
                ) AS b
        GROUP BY PolicyCode ,
                SectionCode ,
                SectionDetailCode ,
                SectionDetailName ,
                SectionDetailEndorsementNumber ,
                SectionDetailEndorsementStartDate ,
                SectionDetailEndorsementEndDate ,
                Kalido_TransactionDateTime ,
                TIV_ExchangeRate ,
                Occurrence_ExchangeRate ,
                Aggregate_Liability_ExchangeRate ,
                Aggregate_Sublimit_ExchangeRate ,
                ProductCode ,
                LOBCode ,
                Industry_Class ,
                PUCCode;
						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
		
		UPDATE STATISTICS EDW_Staging..STG_CBE_SectionDetail_premium;
		
		/*risk location update*/

		-- country
        UPDATE  sd
        SET     sd.PLCY_SD_AREA_2_CD = ISNULL(CountryOfOriginCode, '-9999') ,
                sd.PLCY_SD_AREA_3_CD = '-9999'
        FROM    EDW_Staging..STG_CBE_SectionDetail_premium sd
                LEFT JOIN EDW_Staging..STG_CBE_Policy_premium p ON p.PolicyCode = sd.PolicyCode AND p.source_key = sd.source_key
		WHERE 	sd.source_key = @source_key;

		-- region update based on country
        UPDATE  sd
        SET     sd.PLCY_SD_RSK_LOC_CD = r.risk_loc_reg_cd
        FROM    EDW_Staging..STG_CBE_SectionDetail_premium sd
                LEFT JOIN EDW_PREPROD.cognos.att_risk_loc_ctry cc ON 	sd.PLCY_SD_AREA_2_CD = cc.risk_loc_ctry_cd COLLATE DATABASE_DEFAULT
																		AND cc.end_date = '9999-12-31'
                LEFT JOIN EDW_PREPROD..LOOKUP_RISK_LOCATION lrl ON 	cc.be_name = lrl.Risk_Location_Country COLLATE DATABASE_DEFAULT
                LEFT JOIN EDW_PREPROD.cognos.att_risk_loc_reg r ON 	r.be_name = lrl.Risk_Location_Region COLLATE DATABASE_DEFAULT
																	AND r.end_date = '9999-12-31'
		WHERE 	sd.source_key = @source_key; 		
		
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
