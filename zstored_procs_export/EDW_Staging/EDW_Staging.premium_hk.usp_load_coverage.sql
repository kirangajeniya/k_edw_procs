-- Database: EDW_Staging
-- Schema: premium_hk
-- Procedure: usp_load_coverage


CREATE PROCEDURE premium_hk.usp_load_coverage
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



		/*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'PREMIUM HONG KONG';

	IF EXISTS ( SELECT  1
                FROM    tempdb.dbo.sysobjects
                WHERE   id = OBJECT_ID('tempdb.dbo.#current_endorsement') )
        DROP TABLE #current_endorsement;
			
          
        SELECT    p.policy ,
				p.rencnt ,
				p.endcnt_latest AS endcnt ,
				bus_c.class, 
				SUM(ISNULL(bus_c.prem_r, 0)) AS prem_r ,
				SUM(ISNULL(bus_c.com2_r, 0)) AS com2_r,
				MAX(ISNULL(risk.uom1_v , 0))  AS uom1_v,
				p.policyCodeType
		INTO    #current_endorsement
        FROM      EDW_Staging.premium_hk.policy_postacquisition AS p
                INNER JOIN AW_SRC.premium_hongkong.uwm120_delta AS bus_c ON 
                                                bus_c.policy = p.policy
                                                AND bus_c.rencnt = p.rencnt
                LEFT JOIN AW_SRC.premium_hongkong.uwm130_delta AS risk ON p.policy = risk.policy
                                              AND bus_c.endcnt = risk.endcnt
                                              AND p.rencnt = risk.rencnt
                                              AND bus_c.riskgp = risk.riskgp
                                              AND bus_c.riskno = risk.riskno
											  and risk.archived = 0
											  AND risk.policy != ''
            WHERE    1=1
					AND ISNULL(bus_c.policy, '') != ''
					and bus_c.archived = 0
		GROUP BY  p.policy,
		 		p.rencnt ,
				p.endcnt_latest ,
				bus_c.class,p.policyCodeType 
				
	CREATE INDEX temp ON #current_endorsement (policy,rencnt,endcnt);
	    
	TRUNCATE TABLE EDW_Staging.premium_hk.coverage 

	BEGIN TRANSACTION; 

	

        INSERT  INTO EDW_Staging.premium_hk.coverage 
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
                                    p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_' + RTRIM(bus_c.class)AS SectionCode ,
                                    p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_' + RTRIM(bus_c.class) + '_' + ISNULL(lob.anlyc1,'0') AS SectionDetailCode ,
                                    p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_'+ RTRIM(bus_c.class) + '_' + ISNULL(lob.anlyc1,'0') + '_'+ CAST(01 AS VARCHAR(5)) AS CoverageCode ,
                                    p.endcnt AS CoverageEndorsementNumber,
									p.policy + '_'+ CAST(p.rencnt AS VARCHAR(3)) + '_'+ RTRIM(bus_c.class) + '_' + ISNULL(lob.anlyc1,'0') + '_'+ CAST(01 AS VARCHAR(5)) AS CoverageName ,
									'TIV' AS CoverageCategory ,
                                    'Occurrence_Limit' AS CoverageType ,
                                    ISNULL(p.enddat,p.trndat) AS CoverageEndorsementStartDate,
                                    p.expdat AS CoverageEndorsementEndDate, 
                                    p.trndat AS Kalido_TransactionDateTime,
                                    cur.CurrencyCode AS CoverageOrigCurrency ,
                                    cur.CurrencyCode AS Deductible1Currency ,
                                    cur.CurrencyCode AS Deductible2Currency ,
                                    CAST(   CASE WHEN p.dir_ri = 1 THEN bus_c.prem_r + bus_c.com2_r
									          ELSE bus_c.prem_r 
											  END  
										AS MONEY) AS Premium ,
									CAST(CASE WHEN p.dir_ri = 1 THEN bus_c.prem_r + bus_c.com2_r
									          ELSE bus_c.prem_r  END 
                                    * ( CASE WHEN cur.CurrencyCode = 'USD'
                                             THEN 1.00
                                             ELSE p.curate * ex.ExchangeRate
                                        END ) AS MONEY) AS PremiumUSD ,
                                    CASE WHEN cur.CurrencyCode = 'USD'
                                         THEN 1.00
                                         ELSE p.curate * ex.ExchangeRate
                                    END AS ExchangeRate ,
                                    CAST(bus_c.uom1_v AS MONEY)AS LimitAmount ,
                                    CAST(bus_c.uom1_v
                                    * ( CASE WHEN cur.CurrencyCode = 'USD'
                                             THEN 1.00
                                             ELSE p.curate * ex.ExchangeRate
                                        END )AS MONEY) AS LimitAmountUSD ,
                                   lob_sd.ProductDepartmentCode AS COV_ProductCode ,
                                    NULL AS premium_desc ,
                                    NULL AS PremiumCoverageType ,
                                    NULL AS PremiumCoverageTypeDescription ,
                                    ISNULL(RTRIM(bus_c.class),'0') + '_' + ISNULL(NULLIF(RTRIM(lob.anlyc1),''),'0') AS class 
                             FROM   AW_SRC.premium_hongkong.uwm100_delta AS p
                                    INNER JOIN 	#current_endorsement bus_c ON	bus_c.policy = p.policy
																			AND bus_c.rencnt = p.rencnt
																			AND bus_c.endcnt = p.endcnt
									--LEFT JOIN DM_DataStandard.premium.map_sectiondetail_lob_hk AS lob_sd ON lob_sd.class = bus_c.class
                                    CROSS APPLY EDW_Staging.premium_hk.get_L03_premium_hk(p.poltyp,bus_c.class,p.bs_cd,p.comdat,p.trndat,p.acno1) lob_sd
                                    LEFT JOIN AW_SRC.Premium_hongkong.xmm016 AS lob ON lob.class = bus_c.class --AND lob.archived = 0
									LEFT JOIN DM_DataStandard.premium.CurrencyMap cur		ON p.curbil = cur.PremiumCurrencyCode
																							AND cur.Active = 1
									LEFT JOIN ETL.dbo.day d ON p.trndat = d.sql_date
                                    LEFT JOIN ( SELECT  ExchangeRate,JoinMonth
                                                FROM    EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
                                                WHERE   CurrencyCode = 'HKD'
                                              ) ex ON d.accounting_period_code = ex.JoinMonth COLLATE DATABASE_DEFAULT
                          WHERE   1=1
						  AND p.archived = 0
			                  )a
						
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
                                    'RI_' + p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_' + RTRIM(bus_c.class) + '_' + ISNULL(lob.anlyc1,'0') AS SectionDetailCode ,
                                    'RI_'+p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_'+ RTRIM(bus_c.class) + '_' + ISNULL(lob.anlyc1,'0') + '_'+ CAST(01 AS VARCHAR(5)) AS CoverageCode ,
                                    p.endcnt AS CoverageEndorsementNumber,
                                    p.policy + '_'+ CAST(p.rencnt AS VARCHAR(3)) + '_'+ RTRIM(bus_c.class) + '_' + ISNULL(lob.anlyc1,'0') + '_'+ CAST(01 AS VARCHAR(5)) AS CoverageName ,
									'TIV' AS CoverageCategory ,
                                    'Occurrence_Limit' AS CoverageType ,
                                    ISNULL(p.enddat,p.trndat) AS CoverageEndorsementStartDate,
                                    p.expdat AS CoverageEndorsementEndDate, 
                                    p.trndat AS Kalido_TransactionDateTime,
                                    cur.CurrencyCode AS CoverageOrigCurrency ,
                                    cur.CurrencyCode AS Deductible1Currency ,
                                    cur.CurrencyCode AS Deductible2Currency ,
                                    0.00 AS Premium ,
                                    0.00 AS PremiumUSD ,
                                    0.00 AS ExchangeRate ,
                                    0.00 AS LimitAmount ,
                                    0.00 AS LimitAmountUSD ,
                                    lob_sd.ProductDepartmentCode AS COV_ProductCode ,
                                    NULL AS premium_desc ,
                                    NULL AS PremiumCoverageType ,
                                    NULL AS PremiumCoverageTypeDescription ,
                                    ISNULL(RTRIM(bus_c.class),'0') + '_' + ISNULL(NULLIF(RTRIM(lob.anlyc1),''),'0') AS class 
                          FROM      AW_SRC.premium_hongkong.uwm100_delta AS p
                                    INNER JOIN 	#current_endorsement bus_c ON	bus_c.policy = p.policy
																			AND bus_c.rencnt = p.rencnt
																			AND bus_c.endcnt = p.endcnt
                                    CROSS APPLY EDW_Staging.premium_hk.get_L03_premium_hk(p.poltyp,bus_c.class,p.bs_cd,p.comdat,p.trndat,p.acno1) lob_sd
                                    LEFT JOIN AW_SRC.Premium_hongkong.xmm016 AS lob ON lob.class = bus_c.class --AND lob.archived = 0
									LEFT JOIN DM_DataStandard.premium.CurrencyMap cur		ON p.curbil = cur.PremiumCurrencyCode
																							AND cur.Active = 1
									LEFT JOIN ETL.dbo.day d ON p.trndat = d.sql_date
                                    LEFT JOIN ( SELECT  ExchangeRate,JoinMonth
                                                FROM    EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
                                                WHERE   CurrencyCode = 'HKD'
                                              ) ex ON d.accounting_period_code = ex.JoinMonth COLLATE DATABASE_DEFAULT
                          WHERE     p.archived = 0
									AND bus_c.PolicyCodeType = 'FNP'
						) AS a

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
                FROM    ( SELECT    'PHK' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) AS PolicyCode ,
                                    'PHK' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) + '01' AS SectionCode ,
									'PHK' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) + '01001' AS SectionDetailCode ,
									'PHK' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) + '01001001' AS CoverageCode ,
                                    '001' AS CoverageEndorsementNumber ,
                                    'Premium Treaty: ' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) CoverageName ,
                                    'INT' AS CoverageCategory ,
                                    'Reinsurance' AS CoverageType ,
                                    tty.comdat AS CoverageEndorsementStartDate ,
									tty.terdat AS CoverageEndorsementEndDate ,
                                    tty.comdat AS Kalido_TransactionDateTime ,
                                    'HKD' AS CoverageOrigCurrency , -- Singapore Reporting currency
                                    'HKD' AS Deductible1Currency ,
                                    'HKD' AS Deductible2Currency ,
                                    0 AS Premium ,
                                    0 AS PremiumUSD ,
                                    1 AS ExchangeRate ,
                                    0 AS LimitAmount ,
                                    0 AS LimitAmountUSD ,
                                    '-9999' AS COV_ProductCode ,
                                    NULL AS premium_desc ,
                                    NULL AS PremiumCoverageType ,
                                    NULL AS PremiumCoverageTypeDescription ,
                                    '-9999' AS class 
                            FROM   DM_DataStandard.premium.TreatyParticipantMapStatic AS tty
			 					LEFT JOIN AW_SRC.Premium_hongkong.uwm200_delta AS ri  ON tty.TreatyCode = ri.rico  AND ri.archived = 0
								LEFT JOIN EDW_Staging.premium_hk.policy_postacquisition AS pp ON ri.policy = pp.policy  AND ri.rencnt = pp.rencnt AND pp.endcnt_latest = ri.endcnt
							WHERE tty.source_key = @source_key
									
                        ) AS a				
					;


		/*Gather info for etl_controller*/
	    SET @vn_rows_processed = ROWCOUNT_BIG();
	


	  	UPDATE STATISTICS EDW_Staging.premium_hk.coverage;
		
				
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
