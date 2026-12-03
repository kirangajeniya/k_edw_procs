-- Database: EDW_Staging
-- Schema: premium_sg
-- Procedure: usp_load_coverage


CREATE PROCEDURE premium_sg.usp_load_coverage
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

		/*--Set Source key--*/
		DECLARE @source_key TINYINT
		SELECT @source_key = source_key FROM insight.dbo.sources WHERE source_name = 'PREMIUM SINGAPORE' ;
        
		TRUNCATE TABLE EDW_Staging.premium_sg.coverage ;

		/*--Delta load - Number of days to stage--*/
		DECLARE @days_tostage INT;
		SELECT  @days_tostage = control_value_int
		FROM    EDW_PREPROD.edw2.build_control
		WHERE   control_name = 'premium_days_to_stage';

	
		IF EXISTS ( SELECT  1
                            FROM    tempdb.dbo.sysobjects
                            WHERE   id = OBJECT_ID('tempdb.dbo.#ri_policies') )
                    DROP  TABLE #ri_policies;
			
                SELECT  DISTINCT
                        a.policy ,
                        a.rencnt ,
                        a.PolicyCodeType ,
                        rico = CASE WHEN PolicyCodeType = 'FNP' THEN NULL
                                    ELSE a.rico
                               END
                INTO    #ri_policies
                FROM    ( SELECT    ri.policy ,
                                    ri.rencnt ,
                                    CASE WHEN tty.treaty IS NULL
                                         THEN 'FNP'
                                         ELSE 'TTY'
                                    END AS PolicyCodeType ,
                                    rp.rico
                          FROM      AW_SRC.premium_singapore.uwm200 ri
                                    INNER JOIN EDW_Staging.premium_sg.policy_postacquisition pa ON pa.policy = ri.policy AND pa.rencnt = ri.rencnt
									INNER JOIN AW_SRC.premium_singapore.uwm100 p ON p.policy = ri.policy AND p.rencnt = ri.rencnt AND p.endcnt = ri.endcnt
                                    INNER JOIN AW_SRC.premium_singapore.uwd200 rp ON rp.policy = ri.policy AND rp.rencnt = ri.rencnt AND rp.endcnt = ri.endcnt
									LEFT JOIN AW_SRC.premium_singapore.xmm025 tty ON tty.treaty = ri.rico
                          WHERE     p.branch = 'SB'
                                    AND ( rp.ripr != 0
                                          OR ( rp.ric1 + rp.ric2 ) != 0
                                        )
                                    AND ISNULL(ri.deleted_flag, 0) != 1
                                    AND ISNULL(p.deleted_flag, 0) != 1
                                    AND ISNULL(rp.deleted_flag, 0) != 1
                        ) AS a
                WHERE   rico IS NOT NULL;

	
				INSERT  INTO EDW_Staging.premium_sg.coverage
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
                  class,
				  source_key
                )
                SELECT  DISTINCT
						REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        REPLACE(SectionCode, ' ', '') AS SectionCode ,
                        REPLACE(SectionDetailCode, ' ', '') AS SectionDetailCode ,
                        REPLACE(CoverageCode, ' ', '') AS CoverageCode ,
                        CoverageEndorsementNumber ,
                        CoverageName ,
                        CoverageCategory ,
                        CoverageType ,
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
                        class,
						@source_key
                FROM    ( SELECT    DISTINCT
									p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_' + ISNULL(RTRIM(bus_c.class),'0')	AS SectionCode ,
                                    p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_' + ISNULL(RTRIM(bus_c.class),'0') + '_' + ISNULL(NULLIF(RTRIM(bus_c.prfcde),''),'0') AS SectionDetailCode ,
                                    p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(RTRIM(bus_c.class),'0') + '_' + ISNULL(NULLIF(RTRIM(bus_c.prfcde),''),'0') + '_'
                                    + ISNULL(CAST(bus_c.riskgp AS VARCHAR(5)),'0') + '_'
                                    + ISNULL(CAST(bus_c.riskno AS VARCHAR(5)),'0')
                                    AS CoverageCode ,
                                    MAX(p.endcnt) OVER (PARTITION BY p.policy,p.rencnt,bus_c.riskgp,bus_c.riskno,bus_c.class,bus_c.prfcde) CoverageEndorsementNumber ,
									p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(bus_c.class AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(bus_c.riskgp AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(bus_c.riskno AS VARCHAR(5)),0)
                                    AS CoverageName ,
									'TIV' AS CoverageCategory ,
                                    'Occurrence_Limit' AS CoverageType ,
                                    MIN(p.enddat) OVER (PARTITION BY p.policy,p.rencnt,bus_c.riskgp,bus_c.riskno,bus_c.class,bus_c.prfcde) AS CoverageEndorsementStartDate ,
                                    MAX(p.expdat) OVER (PARTITION BY p.policy,p.rencnt,bus_c.riskgp,bus_c.riskno,bus_c.class,bus_c.prfcde) AS CoverageEndorsementEndDate ,
                                    MAX(p.trndat) OVER (PARTITION BY p.policy,p.rencnt,bus_c.riskgp,bus_c.riskno,bus_c.class,bus_c.prfcde) AS Kalido_TransactionDateTime ,
                                    cur.CurrencyCode AS CoverageOrigCurrency ,
                                    cur.CurrencyCode AS Deductible1Currency ,
                                    cur.CurrencyCode AS Deductible2Currency ,
                                    CAST(SUM(CASE WHEN p.dir_ri = 1 THEN bus_c.prem_r + bus_c.com2_r ELSE bus_c.prem_r END ) 
												OVER (PARTITION BY p.policy,p.rencnt,bus_c.riskgp,bus_c.riskno,bus_c.class,bus_c.prfcde) AS MONEY) AS Premium ,
                                    0.00 AS PremiumUSD ,
                                    0.00 AS ExchangeRate ,
									0.00 AS LimitAmount ,
									0.00 AS LimitAmountUSD ,
                                    lob.ProductDepartmentCode AS COV_ProductCode ,
                                    NULL AS premium_desc ,
                                    NULL AS PremiumCoverageType ,
                                    NULL AS PremiumCoverageTypeDescription ,
                                    ISNULL(RTRIM(bus_c.class),'0') + '_' + ISNULL(NULLIF(RTRIM(bus_c.prfcde),''),'0') AS class ,
									RANK() OVER (PARTITION BY p.policy,p.rencnt,bus_c.riskgp,bus_c.riskno,bus_c.class,bus_c.prfcde ORDER BY p.endcnt DESC) AS RnkofCoveragetype_NULL
                          FROM      AW_SRC.premium_singapore.uwm100 p
									INNER JOIN EDW_Staging.premium_sg.policy_postacquisition pa ON pa.policy = p.policy AND pa.rencnt = p.rencnt
                                    LEFT JOIN AW_SRC.premium_singapore.uwm120 bus_c ON	bus_c.policy = p.policy
																						AND bus_c.rencnt = p.rencnt
																						AND bus_c.endcnt = p.endcnt
                                    LEFT JOIN DM_DataStandard.premium.map_sectiondetail_lob lob	ON lob.class = bus_c.class AND lob.profitcenter = bus_c.prfcde
                                    LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON bus_c.sicurr = cur.PremiumCurrencyCode	AND cur.Active = 1
									LEFT JOIN ETL.dbo.day d ON p.trndat = d.sql_date
                                    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ex.CurrencyCode = 'SGD' AND d.accounting_period_code = ex.JoinMonth COLLATE DATABASE_DEFAULT
                          WHERE     1 = 1
									AND ISNULL(p.deleted_flag, 0) != 1
									AND ISNULL(bus_c.deleted_flag, 0) != 1
                        ) AS a
						WHERE
									a.RnkofCoveragetype_NULL = 1
				
						UNION ALL				
				
						/* RI Coverage Code for Facultative Policy, Premium & Limits are yet to be adjusted */
						SELECT  DISTINCT
								REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
								REPLACE(SectionCode, ' ', '') AS SectionCode ,
								REPLACE(SectionDetailCode, ' ', '') AS SectionDetailCode ,
								REPLACE(CoverageCode, ' ', '') AS CoverageCode ,
								CoverageEndorsementNumber ,
								CoverageName ,
								CoverageCategory ,
								CoverageType ,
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
								class,
								@source_key
						FROM    ( SELECT    'RI_' + p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    'RI_' + p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_' + ISNULL(RTRIM(bus_c.class),'0') AS SectionCode ,
                                    'RI_' + p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_' + ISNULL(RTRIM(bus_c.class),'0') + '_' + ISNULL(NULLIF(RTRIM(bus_c.prfcde),''),'0') AS SectionDetailCode ,
                                    'RI_' 
									+ p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(RTRIM(bus_c.class),'0') + '_' + ISNULL(NULLIF(RTRIM(bus_c.prfcde),''),'0') + '_'
                                    + ISNULL(CAST(bus_c.riskgp AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(bus_c.riskno AS VARCHAR(5)),0)
									AS CoverageCode ,
                                    MAX(p.endcnt) OVER (PARTITION BY p.policy,p.rencnt,bus_c.riskgp,bus_c.riskno,bus_c.class,bus_c.prfcde) AS CoverageEndorsementNumber ,
                                    p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(bus_c.class AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(bus_c.riskgp AS VARCHAR(5)),0) + '_'
                                    + ISNULL(CAST(bus_c.riskno AS VARCHAR(5)),0)
                                    AS CoverageName ,
									'TIV' AS CoverageCategory ,
                                    'Occurrence_Limit' AS CoverageType ,
                                    MIN(p.enddat) OVER (PARTITION BY p.policy,p.rencnt,bus_c.riskgp,bus_c.riskno,bus_c.class,bus_c.prfcde) AS CoverageEndorsementStartDate ,
                                    MAX(p.expdat) OVER (PARTITION BY p.policy,p.rencnt,bus_c.riskgp,bus_c.riskno,bus_c.class,bus_c.prfcde) AS CoverageEndorsementEndDate ,
                                    MAX(p.trndat) OVER (PARTITION BY p.policy,p.rencnt,bus_c.riskgp,bus_c.riskno,bus_c.class,bus_c.prfcde) AS Kalido_TransactionDateTime ,
                                    cur.CurrencyCode AS CoverageOrigCurrency ,
                                    cur.CurrencyCode AS Deductible1Currency ,
                                    cur.CurrencyCode AS Deductible2Currency ,
                                    0.00 AS Premium ,
                                    0.00 AS PremiumUSD ,
                                    0.00 AS ExchangeRate ,
                                    0.00 AS LimitAmount ,
                                    0.00 AS LimitAmountUSD ,
                                    lob.ProductGroupCode AS COV_ProductCode ,
                                    NULL AS premium_desc ,
                                    NULL AS PremiumCoverageType ,
                                    NULL AS PremiumCoverageTypeDescription ,
                                    ISNULL(RTRIM(bus_c.class),'0') + '_' + ISNULL(NULLIF(RTRIM(bus_c.prfcde),''),'0') AS class ,
									RANK() OVER (PARTITION BY p.policy,p.rencnt,bus_c.riskgp,bus_c.riskno,bus_c.class,bus_c.prfcde ORDER BY p.endcnt DESC) AS RnkofCoveragetype_NULL
                          FROM      #ri_policies ri
									INNER JOIN AW_SRC.premium_singapore.uwm100 p ON p.policy = ri.policy
																					AND p.rencnt = ri.rencnt
									LEFT JOIN AW_SRC.premium_singapore.uwm120 bus_c ON	bus_c.policy = p.policy
																						AND bus_c.rencnt = p.rencnt
																						AND bus_c.endcnt = p.endcnt
                                    LEFT JOIN DM_DataStandard.premium.map_sectiondetail_lob lob	ON  lob.class = bus_c.class 
																									AND lob.profitcenter = bus_c.prfcde
                                    LEFT JOIN DM_DataStandard.premium.CurrencyMap cur		ON bus_c.sicurr = cur.PremiumCurrencyCode
																							AND cur.Active = 1
									LEFT JOIN ETL.dbo.day d ON p.trndat = d.sql_date
                                    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ex.CurrencyCode = 'SGD'AND d.accounting_period_code = ex.JoinMonth COLLATE DATABASE_DEFAULT
                          WHERE     1 = 1
									AND ri.PolicyCodeType = 'FNP'
									AND ISNULL(p.deleted_flag, 0) != 1
									AND ISNULL(bus_c.deleted_flag, 0) != 1
						) AS a
						WHERE
									a.RnkofCoveragetype_NULL = 1

						UNION ALL

				/* RI Coverage Code for Treaty Policy ,	Premium & Limits are yet to be adjusted	*/
                SELECT  DISTINCT
						REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        REPLACE(SectionCode, ' ', '') AS SectionCode ,
                        REPLACE(SectionDetailCode, ' ', '') AS SectionDetailCode ,
                        REPLACE(CoverageCode, ' ', '') AS CoverageCode ,
                        CoverageEndorsementNumber ,
                        CoverageName ,
                        CoverageCategory ,
                        CoverageType ,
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
                        class,
						@source_key
                FROM    ( SELECT    'PSG' + UPPER(CAST(ri.rico AS VARCHAR(20))) AS PolicyCode ,
                                    'PSG' + UPPER(CAST(ri.rico AS VARCHAR(20))) + '01' AS SectionCode ,
									'PSG' + UPPER(CAST(ri.rico AS VARCHAR(20))) + '01001' AS SectionDetailCode ,
									'PSG' + UPPER(CAST(ri.rico AS VARCHAR(20))) + '01001001' AS CoverageCode ,
                                    '001' AS CoverageEndorsementNumber ,
                                    'Premium Treaty: ' + UPPER(CAST(ri.rico AS VARCHAR(20))) CoverageName ,
                                    'INT' AS CoverageCategory ,
                                    'Reinsurance' AS CoverageType ,
                                    tty.comdat AS CoverageEndorsementStartDate ,
									tty.terdat AS CoverageEndorsementEndDate ,
                                    tty.comdat AS Kalido_TransactionDateTime ,
                                    'SGD' AS CoverageOrigCurrency , -- Singapore Reporting currency
                                    'SGD' AS Deductible1Currency ,
                                    'SGD' AS Deductible2Currency ,
                                    0 AS Premium ,
                                    0 AS PremiumUSD ,
                                    1 AS ExchangeRate ,
                                    0 AS LimitAmount ,
                                    0 AS LimitAmountUSD ,
                                    '-9999' AS COV_ProductCode ,
                                    NULL AS premium_desc ,
                                    NULL AS PremiumCoverageType ,
                                    NULL AS PremiumCoverageTypeDescription ,
                                    '-9999' AS class ,
									RANK() OVER (PARTITION BY p.policy, p.rencnt ORDER BY p.policy ) AS RnkofCoveragetype_NULL
                          FROM      #ri_policies ri
									INNER JOIN AW_SRC.premium_singapore.uwm100 p ON p.policy = ri.policy AND p.rencnt = ri.rencnt
									INNER JOIN AW_SRC.premium_singapore.xmm025 tty ON ri.rico = tty.treaty
                          WHERE     1 = 1
                                    AND ri.PolicyCodeType = 'TTY'
									AND ISNULL(p.deleted_flag, 0) != 1
									
                        ) AS a
						WHERE
						a.RnkofCoveragetype_NULL = 1

		/*Gather info for etl_controller*/

        SET @vn_rows_processed = ROWCOUNT_BIG();

		UPDATE STATISTICS EDW_Staging.premium_sg.coverage;

		/*
		--EMB risk class for policies incepted before 2016 will be mapped under C&E LOB--
		UPDATE  cov
		SET     cov.COV_ProductCode = 'CAS'
		FROM    EDW_Staging.premium_sg.coverage cov
				INNER JOIN EDW_Staging.dbo.STG_CBE_Policy_premium p ON cov.PolicyCode = p.PolicyCode
																	  AND p.source_key = cov.source_key
		WHERE   cov.source_key = @source_key
				AND cov.class IN ( 'EMB', 'EMBR', 'EMBS' )
				AND p.PolicyInceptionDate < '2016-01-01';
				
			/* Update Premium & LimitAmounts for Treaty Policy*/
			UPDATE  cov
			SET     cov.LimitAmount = tty.LimitAmount ,
					--cov.LimitAmountUSD = cov.ExchangeRate * tty.LimitAmount ,
					cov.Premium = tty.Premium --,
					--cov.PremiumUSD = cov.ExchangeRate * tty.Premium
			FROM    EDW_Staging.premium_sg.coverage cov
					INNER JOIN ( SELECT 'PSG'+t.rico AS PolicyCode ,
										CAST(t.LimitAmount AS MONEY) AS LimitAmount ,
										CAST(t.Premium AS MONEY) AS Premium
								 FROM   ( SELECT    p.policy ,
													p.rencnt ,
													ri.rico ,
													SUM(p.risi) OVER ( PARTITION BY p.policy,
																	   p.rencnt, p.endcnt ) AS LimitAmount ,
													SUM(p.ripr) OVER ( PARTITION BY p.policy,
																	   p.rencnt ) AS Premium ,
													RANK() OVER ( PARTITION BY p.policy,
																  p.rencnt ORDER BY p.endcnt DESC ) AS is_current
										  FROM      AW_SRC.premium_singapore.uwd200 p
													INNER JOIN #ri_policies ri ON ri.policy = p.policy
																		  AND ri.rencnt = p.rencnt
										  WHERE     ri.PolicyCodeType = 'TTY'
													AND p.csftq IN ( 'T', 'W' )
													AND ISNULL(p.deleted_flag, 0) != 1
										) AS t
								 WHERE  t.is_current = 1
							   ) tty ON tty.PolicyCode = cov.PolicyCode
			WHERE   cov.source_key = @source_key

		/* Update Premium & LimitAmounts for Facultative Policy*/
			UPDATE  cov
			SET     cov.LimitAmount = tty.LimitAmount ,
					cov.LimitAmountUSD = cov.ExchangeRate * tty.LimitAmount ,
					cov.Premium = tty.Premium ,
					cov.PremiumUSD = cov.ExchangeRate * tty.Premium
			FROM    EDW_Staging.premium_sg.coverage cov
					INNER JOIN ( SELECT 'RI_' + t.policy + '_'
										+ CAST(t.rencnt AS VARCHAR(3)) AS PolicyCode ,
										CAST(t.LimitAmount AS MONEY) AS LimitAmount ,
										CAST(t.Premium AS MONEY) AS Premium
								 FROM   ( SELECT    p.policy ,
													p.rencnt ,
													SUM(p.risi) OVER ( PARTITION BY p.policy,
																	   p.rencnt, p.endcnt ) AS LimitAmount ,
													SUM(p.ripr) OVER ( PARTITION BY p.policy,
																	   p.rencnt ) AS Premium ,
													RANK() OVER ( PARTITION BY p.policy,
																  p.rencnt ORDER BY p.endcnt DESC ) AS is_current
										  FROM      AW_SRC.premium_singapore.uwd200 p
													INNER JOIN #ri_policies ri ON ri.policy = p.policy
																		  AND ri.rencnt = p.rencnt
										  WHERE     ri.PolicyCodeType = 'FNP'
													AND p.csftq IN ( 'C', 'D', 'F', '' )
													AND ISNULL(p.deleted_flag, 0) != 1
										) AS t
								 WHERE  t.is_current = 1
							   ) tty ON tty.PolicyCode = cov.PolicyCode
			WHERE   cov.source_key = @source_key
			
			*/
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

		EXEC EDW_Staging.premium_sg.usp_load_sectiondetail ;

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
