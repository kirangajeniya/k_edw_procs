-- Database: EDW_Staging
-- Schema: FGEN
-- Procedure: usp_load_COVERAGE_SG



CREATE PROCEDURE FGEN.usp_load_COVERAGE_SG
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
		SELECT @source_key = source_key FROM insight.dbo.sources WHERE source_name = 'FGEN SINGAPORE';

		DELETE  EDW_Staging.FGEN.Coverage
        WHERE   source_key = @source_key 

		INSERT  INTO EDW_Staging.FGEN.Coverage
                ( PolicyCode ,
                  SectionCode ,
                  SectionDetailCode ,
                  CoverageCode ,
                  CoverageEndorsementNumber ,
                  CoverageName ,
                  CoverageType ,
                  CoverageCategory ,
                  CoverageEndorsementStartDate ,
                  CoverageEndorsementEndDate ,
                  Kalido_TransactionDateTime ,
                  CoverageOrigCurrency ,
                  Deductible1Currency ,
                  Deductible2Currency ,
                  Premium ,
                  PremiumUSD ,
                  ExchangeRate ,
                  LimitAmount ,
                  LimitAmountUSD ,
                  COV_ProductCode ,
                  class ,
                  source_key
                )

										--Policy Risk Coverage codes--
					SELECT  
							cov.IUWP3_POL_NO AS PolicyCode ,
                            cov.IUWP3_POL_NO + '_' + sd.IUWP2_ITEM_NO AS SectionCode ,
                            cov.IUWP3_POL_NO + '_' + cov.IUWP3_ITEM_NO + '_' + cov.IUWP3_SECT_NO AS SectionDetailCode ,
                            cov.IUWP3_POL_NO + '_' + cov.IUWP3_ITEM_NO + '_' + cov.IUWP3_SECT_NO + '_' + cov.IUWP3_COVG_CD AS CoverageCode ,
                            MAX(cov.IUWP3_POL_ENDT_NO) OVER (PARTITION BY cov.IUWP3_POL_NO) AS CoverageEndorsementNumber ,
                            cov.IUWP3_POL_NO + '_' + cov.IUWP3_ITEM_NO + '_' + cov.IUWP3_SECT_NO + '_' + ISNULL(cv.IAXCV_DC,'Uncoded') AS CoverageName ,
                            ISNULL(misc.IAXMC_CD_DC,'Uncoded') AS CoverageType ,
							ISNULL(cov.IUWP3_CAT,'Uncoded') AS CoverageCategory ,
							EDW_Staging.FGEN.convert_to_date( pol.IUWP1_EFF_DT ) AS CoverageEndorsementStartDate ,
                            EDW_Staging.FGEN.convert_to_date( pol.IUWP1_EXP_DT ) AS CoverageEndorsementEndDate ,
							EDW_Staging.FGEN.convert_to_date( cov.IUWP3_EFF_DATE ) AS Kalido_TransactionDateTime ,
							cov.IUWP3_SI_CURR  AS CoverageOrigCurrency ,
                            cov.IUWP3_SI_CURR  AS Deductible1Currency ,
                            cov.IUWP3_SI_CURR  AS Deductible2Currency ,
                            cov.IUWP3_INCR_PREM AS Premium ,
                            cov.IUWP3_INCR_PREM * cy.ExchangeRate AS PremiumUSD ,
                            cy.ExchangeRate AS ExchangeRate ,
                            cov.IUWP3_INCR_SI AS LimitAmount ,
                            (cov.IUWP3_INCR_SI * cy.ExchangeRate) AS LimitAmountUSD ,
							pol.IUWP1_PRD_CD AS Cov_ProductCode ,
							sd.IUWP2_SECT_CL AS Class,
                            @source_key AS source_key 
                  FROM      AW_SRC.FGEN_SG.IUMPL3 cov
							INNER JOIN AW_SRC.FGEN_SG.IUMPL3H cov_m ON cov_m.IUWP3_POL_NO = cov.IUWP3_POL_NO
																	   AND cov_m.IUWP3_ITEM_NO = cov.IUWP3_ITEM_NO
																	   AND cov_m.IUWP3_SECT_NO = cov.IUWP3_SECT_NO
																	   AND cov_m.IUWP3_LAST_POL_ENDT_NO = cov.IUWP3_POL_ENDT_NO
																	   AND cov_m.IUWP3_COVG_CD = cov.IUWP3_COVG_CD
							LEFT JOIN AW_SRC.FGEN_SG.IUMPL2I sd ON  sd.IUWP2_POL_NO = cov.IUWP3_POL_NO
																	AND sd.IUWP2_POL_ENDT_NO = cov.IUWP3_POL_ENDT_NO
																	AND sd.IUWP2_ITEM_NO = cov.IUWP3_ITEM_NO
																	AND sd.IUWP2_SECT_NO = cov.IUWP3_SECT_NO
                            LEFT JOIN AW_SRC.FGEN_SG.IUMPL1A pol ON	pol.IUWP1_POL_NO = cov.IUWP3_POL_NO 
																	AND pol.IUWP1_POL_ENDT_NO = cov.IUWP3_POL_ENDT_NO 
							LEFT JOIN AW_SRC.FGEN_SG.IAXMCVCD cv ON cv.IAXCV_CD = RTRIM(LTRIM(cov.IUWP3_COVG_CD)) 
                            LEFT JOIN AW_SRC.FGEN_SG.IAXMMCCD misc ON	misc.IAXMC_TP = 'CVGP' 
																		AND misc.IAXMC_CD = cv.IAXCV_GPCD
							LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES cy 
															ON cy.CurrencyCode = cov.IUWP3_PREM_CURR COLLATE DATABASE_DEFAULT
															AND REPLACE(LEFT(CAST(EDW_Staging.FGEN.convert_to_date(cov.IUWP3_EFF_DATE) AS VARCHAR(10)),7),'-','/')=cy.JoinMonth 

							UNION ALL

					--Non Risk Coverage codes--
					SELECT  
							sd.IUWP2_POL_NO AS PolicyCode ,
							sd.IUWP2_POL_NO + '_' + sd.IUWP2_SECT_CL AS SectionCode ,
                            sd.IUWP2_POL_NO + '_' + sd.IUWP2_ITEM_NO + '_' + sd.IUWP2_SECT_NO AS SectionDetailCode ,
                            sd.IUWP2_POL_NO + '_' + sd.IUWP2_ITEM_NO + '_' + sd.IUWP2_SECT_NO + '_' + cb.IUWP4_COVG_CD AS CoverageCode ,
                            MAX(sd.IUWP2_POL_ENDT_NO) OVER (PARTITION BY sd.IUWP2_POL_NO) AS CoverageEndorsementNumber ,
                            sd.IUWP2_POL_NO + '_' + sd.IUWP2_ITEM_NO + '_' + sd.IUWP2_SECT_NO + '_' + ISNULL(cv.IAXCV_DC,'Uncoded') AS CoverageName ,
                            ISNULL(cv.IAXCV_DC,'Uncoded') AS CoverageType ,
							ISNULL(cb.IUWP4_COVG_CAT,'Uncoded') AS CoverageCategory ,
							EDW_Staging.FGEN.convert_to_date( pol.IUWP1_EFF_DT ) AS CoverageEndorsementStartDate ,
                            EDW_Staging.FGEN.convert_to_date( pol.IUWP1_EXP_DT ) AS CoverageEndorsementEndDate ,
							EDW_Staging.FGEN.convert_to_date( sd.IUWP2_ITEM_EFF_DT ) AS Kalido_TransactionDateTime ,
							sd.IUWP2_SI_CURR  AS CoverageOrigCurrency ,
                            sd.IUWP2_SI_CURR  AS Deductible1Currency ,
                            sd.IUWP2_SI_CURR  AS Deductible2Currency ,
                            sd.IUWP2_INCR_UW_GPREM AS Premium ,
                            (sd.IUWP2_INCR_UW_GPREM * cy.ExchangeRate) AS PremiumUSD ,
                            cy.ExchangeRate AS ExchangeRate ,
                            sd.IUWP2_INCR_SI AS LimitAmount ,
                            (sd.IUWP2_INCR_SI * cy.ExchangeRate) AS LimitAmountUSD ,
							pol.IUWP1_PRD_CD AS Cov_ProductCode ,
							sd.IUWP2_SECT_CL AS Class,
                            @source_key AS source_key

                  FROM      AW_SRC.FGEN_SG.IUMPL2I sd 
							INNER JOIN AW_SRC.FGEN_SG.IUMPL2H sd_m	ON sd_m.IUWP2_POL_NO = sd.IUWP2_POL_NO
																	AND sd_m.IUWP2_LAST_POL_ENDT_NO = sd.IUWP2_POL_ENDT_NO
																	AND sd_m.IUWP2_ITEM_NO = sd.IUWP2_ITEM_NO
																	AND sd_m.IUWP2_SECT_NO = sd.IUWP2_SECT_NO
							INNER JOIN AW_SRC.FGEN_SG.IUMPL4P cb	ON cb.IUWP4_POL_NO = sd.IUWP2_POL_NO
																	AND cb.IUWP4_POL_ENDT_NO = sd.IUWP2_POL_ENDT_NO
                            LEFT JOIN AW_SRC.FGEN_SG.IUMPL1A pol	ON	pol.IUWP1_POL_NO = sd.IUWP2_POL_NO
																	AND pol.IUWP1_POL_ENDT_NO = sd.IUWP2_POL_ENDT_NO
							LEFT JOIN AW_SRC.FGEN_SG.IAXMCVCD cv	ON cv.IAXCV_CD = RTRIM(LTRIM(cb.IUWP4_COVG_CD)) 
							LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES cy 
															ON cy.CurrencyCode = sd.IUWP2_SI_CURR COLLATE DATABASE_DEFAULT
															AND REPLACE(LEFT(CAST(EDW_Staging.FGEN.convert_to_date(sd.IUWP2_ITEM_EFF_DT) AS VARCHAR(10)),7),'-','/')=cy.JoinMonth ;
				  
				
				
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
