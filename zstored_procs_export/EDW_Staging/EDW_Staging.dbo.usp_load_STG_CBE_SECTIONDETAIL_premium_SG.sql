-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_STG_CBE_SECTIONDETAIL_premium_SG


CREATE PROCEDURE [dbo].[usp_load_STG_CBE_SECTIONDETAIL_premium_SG]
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
		SELECT @source_key = source_key FROM insight.dbo.sources WHERE source_name = 'PREMIUM SINGAPORE'
        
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
                                    MAX(CoverageEndorsementNumber) AS SectionDetailEndorsementNumber ,
                                    MIN(CoverageEndorsementStartDate) AS SectionDetailEndorsementStartDate ,
                                    MAX(CoverageEndorsementEndDate) AS SectionDetailEndorsementEndDate ,
                                    MIN(Kalido_TransactionDateTime) AS Kalido_TransactionDateTime ,
                                    CASE WHEN CoverageType = 'TIV'
                                         THEN SUM(CAST(ISNULL(LimitAmount,
                                                              0.00) AS MONEY))
                      ELSE 0.00
                                    END AS TIV ,
                                    ExchangeRate AS TIV_ExchangeRate ,
                                    CASE WHEN CoverageType = 'OCC'
                                         THEN SUM(CAST(ISNULL(LimitAmount,
                                                              0.00) AS MONEY))
                                         ELSE 0.00
                                    END AS Occurrence_Limit ,
                                    ExchangeRate AS Occurrence_ExchangeRate ,
                                    CASE WHEN CoverageType = 'AGL'
                                         THEN SUM(CAST(ISNULL(LimitAmount,
                                                              0.00) AS MONEY))
                                         ELSE 0.00
                                    END AS Aggregate_Liability_Limit ,
                                    ExchangeRate AS Aggregate_Liability_ExchangeRate ,
                                    CASE WHEN CoverageType = 'SUBL'
                                         THEN SUM(CAST(ISNULL(LimitAmount,
                                                              0.00) AS MONEY))
                                         ELSE 0.00
                                    END AS Aggregate_Sublimit_Amount ,
                                    ExchangeRate AS Aggregate_Sublimit_ExchangeRate ,
									--CASE WHEN CoverageType = 'YY' THEN SUM(CAST(ISNULL(LimitAmount,0.00) AS MONEY)) ELSE 0.00 END AS Occurrence_Limit, CASE WHEN CoverageType = 'YY' THEN ExchangeRate ELSE '0.00' END AS Occurrence_ExchangeRate ,
                                    sd_lob.productgroupcode AS ProductCode ,
                                    sd_lob.class + '_' + sd_lob.profitcenter AS LOBCode ,
                                    sd_lob.class AS Industry_Class ,
                                    '-9999' AS PUCCode
                          FROM      dbo.STG_CBE_Coverage_premium c
									LEFT JOIN DM_DataStandard.premium.map_sectiondetail_lob sd_lob ON sd_lob.class + '_' + sd_lob.profitcenter = c.class --applied for source_key 5
                          WHERE c.source_key = @source_key
						  GROUP BY  PolicyCode ,
                                    c.SectionCode ,
                                    SectionDetailCode ,
                                    --CoverageEndorsementNumber ,
                                    --CoverageEndorsementStartDate ,
                                    --CoverageEndorsementEndDate ,
                                    COV_ProductCode ,
                                    --Kalido_TransactionDateTime ,
                                    CoverageType ,
                                    ExchangeRate ,
                                    sd_lob.productgroupcode ,
									sd_lob.class + '_' + sd_lob.profitcenter,
                                    sd_lob.class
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

		        SET @vn_rows_processed = ROWCOUNT_BIG();

        UPDATE STATISTICS EDW_Staging..STG_CBE_SectionDetail_premium;							

		--EMB risk class for policies incepted before 2016 will be mapped under C&E LOB--
		UPDATE  sd
		SET     sd.LOBCode = RTRIM(LTRIM(sd.Industry_Class)) + '_CENG'
		FROM    EDW_Staging.dbo.STG_CBE_SectionDetail_premium sd
				INNER JOIN EDW_Staging.dbo.STG_CBE_Policy_premium p ON sd.PolicyCode = p.PolicyCode
                                                              AND p.source_key = sd.source_key
		WHERE   sd.source_key = @source_key
				AND sd.Industry_Class IN ( 'EMB', 'EMBR', 'EMBS' )
				AND p.PolicyInceptionDate < '2016-01-01'
				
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
        SET     sd.PLCY_SD_RSK_LOC_CD = ISNULL(rl.RegionCode,'-9999')
        FROM    EDW_Staging..STG_CBE_SectionDetail_premium sd
                LEFT JOIN DM_DataStandard.dbo.RisklocationRegionmap rl ON rl.CountryCode = sd.PLCY_SD_AREA_2_CD COLLATE DATABASE_DEFAULT
		WHERE 	sd.source_key = @source_key; 

		--PSD metrics update
		IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#Sectiondetail_metrics') )
            DROP  TABLE #Sectiondetail_metrics;

		CREATE TABLE #Sectiondetail_metrics
		(
				SectiondetailCode VARCHAR(50),
				Aggregate_Liability_Limit_1 MONEY,
				Occurence_Limit_1 MONEY,
				TIV_1 MONEY,
				Aggregate_Liability_Limit_2 MONEY,
				Occurence_Limit_2 MONEY,
				TIV_2 MONEY,
				Aggregate_Liability_Limit_3 MONEY,
				Occurence_Limit_3 MONEY,
				TIV_3 MONEY,
				Aggregate_Liability_Limit_4 MONEY,
				Occurence_Limit_4 MONEY,
				TIV_4 MONEY,
				SumInsured_1 MONEY,
				SumInsured_2 MONEY,
				SumInsured_3 MONEY,
				SumInsured_4 MONEY,
				sicurr VARCHAR(10),
				siexch DECIMAL(22, 7),
				prfcde VARCHAR(10),
				trndat DATE,
				comdat DATE,
				USD_ExchangeRate DECIMAL(22, 7)
		)
		INSERT INTO #Sectiondetail_metrics
		SELECT	psdm.SectiondetailCode,
                psdm.Aggregate_Liability_Limit_1,
                psdm.Occurence_Limit_1,
                psdm.TIV_1,
                psdm.Aggregate_Liability_Limit_2,
                psdm.Occurence_Limit_2,
                psdm.TIV_2,
                psdm.Aggregate_Liability_Limit_3,
                psdm.Occurence_Limit_3,
                psdm.TIV_3,
                psdm.Aggregate_Liability_Limit_4,
                psdm.Occurence_Limit_4,
                psdm.TIV_4,
                psdm.SumInsured_1,
				psdm.SumInsured_2,
				psdm.SumInsured_3,
				psdm.SumInsured_4,
                psdm.sicurr AS sicurr,
                psdm.siexch,
                psdm.prfcde,
                psdm.trndat,
                psdm.comdat,
				CASE WHEN psdm.sicurr= 'USD' THEN 1.00000 ELSE ex1.ExchangeRate END AS USD_ExchangeRate
        FROM 
		(
		SELECT	
				r.policy + '_' + CAST(r.rencnt AS VARCHAR(3)) + '_' + r.class + '_' + r.prfcde AS SectiondetailCode,
				CASE WHEN i.uom1_c IN ('LM','LL','L1','L2','LA','LB','LC','LD','LE','TI','TS','ZZ','CG','AR','LV','PB') THEN i.uom1_v ELSE 0 END * r.siexch AS Aggregate_Liability_Limit_1 ,
				CASE WHEN i.uom1_c IN ('LG','LI','LP','PC','SF','YY','CY') THEN i.uom1_v ELSE 0 END * r.siexch AS Occurence_Limit_1,
				CASE WHEN i.uom1_c IN ('SI','TA','TI','ES') THEN i.uom1_v END * r.siexch AS TIV_1,

				CASE WHEN i.uom2_c IN ('LM','LL','L1','L2','LA','LB','LC','LD','LE','TI','TS','ZZ','CG','AR','LV','PB') THEN i.uom2_v ELSE 0 END * r.siexch AS Aggregate_Liability_Limit_2 ,
				CASE WHEN i.uom2_c IN ('LG','LI','LP','PC','SF','YY','CY') THEN i.uom2_v ELSE 0 END * r.siexch AS Occurence_Limit_2,
				CASE WHEN i.uom2_c IN ('SI','TA','TI','ES') THEN i.uom2_v END * r.siexch AS TIV_2,

				CASE WHEN i.uom3_c IN ('LM','LL','L1','L2','LA','LB','LC','LD','LE','TI','TS','ZZ','CG','AR','LV') THEN i.uom3_v ELSE 0 END * r.siexch AS Aggregate_Liability_Limit_3 ,
				CASE WHEN i.uom3_c IN ('LG','LI','LP','PC','SF','YY','CY') THEN i.uom3_v ELSE 0 END * r.siexch AS Occurence_Limit_3,
				CASE WHEN i.uom3_c IN ('SI','TA','TI','ES') THEN i.uom3_v END * r.siexch AS TIV_3,

				CASE WHEN i.uom4_c IN ('LM','LL','L1','L2','LA','LB','LC','LD','LE','TI','TS','ZZ','CG','AR','LV') THEN i.uom4_v ELSE 0 END * r.siexch AS Aggregate_Liability_Limit_4 ,
				CASE WHEN i.uom4_c IN ('LG','LI','LP','PC','SF','YY','CY') THEN i.uom4_v ELSE 0 END * r.siexch AS Occurence_Limit_4,
				CASE WHEN i.uom4_c IN ('SI','TA','TI','ES') THEN i.uom4_v END * r.siexch AS TIV_4,
				
				CASE WHEN i.uom1_c IN ('SI','EN','EG') THEN i.uom1_v ELSE 0 END * siexch AS SumInsured_1, 
				CASE WHEN i.uom2_c IN ('SI','EN','EG') THEN i.uom2_v ELSE 0 END * siexch AS SumInsured_2, 
				CASE WHEN i.uom3_c IN ('SI','EN','EG') THEN i.uom3_v ELSE 0 END * siexch AS SumInsured_3, 
				CASE WHEN i.uom4_c IN ('SI','EN','EG') THEN i.uom4_v ELSE 0 END * siexch AS SumInsured_4, 
				'SGD' AS sicurr,
				r.siexch,
				r.prfcde,
				p.trndat,
				CASE WHEN p.poltyp = 'CSV' THEN p.trndat ELSE p.comdat END AS comdat,
				RANK() OVER (PARTITION BY r.policy,r.rencnt,r.class,r.prfcde,r.riskgp,r.riskno,i.itemno ORDER BY r.endcnt DESC ) AS is_latest
		FROM	AW_SRC.premium_singapore.uwm120 r
				INNER JOIN EDW_Staging.premium_sg.policy_postacquisition pa ON pa.policy = r.policy AND pa.rencnt = r.rencnt
				INNER JOIN AW_SRC.premium_singapore.uwm100 p ON p.policy = pa.policy AND p.rencnt = pa.rencnt AND p.endcnt = r.endcnt
				INNER JOIN AW_SRC.premium_singapore.uwm130 i ON i.policy = r.policy AND i.rencnt = r.rencnt AND i.endcnt = r.endcnt AND i.riskgp = r.riskgp AND i.riskno = r.riskno
		WHERE	
				ISNULL(p.releas,0) = 1
				AND ISNULL(p.deleted_flag,0) = 0
				AND ISNULL(r.deleted_flag,0) = 0
				AND ISNULL(i.deleted_flag,0) = 0
				AND p.branch = 'SB'
		) psdm	
				CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (psdm.trndat,'1900-01-01') apd
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON apd.accounting_period_key = ap.accounting_period_key
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON ap.accounting_period_code = ex1.JoinMonth COLLATE DATABASE_DEFAULT AND ex1.CurrencyCode = 'SGD' COLLATE DATABASE_DEFAULT
		WHERE	psdm.is_latest = 1

		CREATE INDEX tmp_Sectiondetail_metrics ON #Sectiondetail_metrics (SectiondetailCode);

		;WITH	psd_metrics
		AS		(
		SELECT	SectiondetailCode,
				SUM( ISNULL(Aggregate_Liability_Limit_1,0) + ISNULL(Aggregate_Liability_Limit_2,0) + ISNULL(Aggregate_Liability_Limit_3,0) + ISNULL(Aggregate_Liability_Limit_4,0) ) AS Aggregate_Liability_Limit,
				SUM( ISNULL(Occurence_Limit_1,0) + ISNULL(Occurence_Limit_2,0) + ISNULL(Occurence_Limit_3,0) + ISNULL(Occurence_Limit_4,0) ) AS Occurence_Limit,
				SUM( ISNULL(TIV_1,0) + ISNULL(TIV_2,0) + ISNULL(TIV_3,0) + ISNULL(TIV_4,0) ) AS TIV,
				SUM( ISNULL(SumInsured_1,0) + ISNULL(SumInsured_2,0) + ISNULL(SumInsured_3,0) + ISNULL(SumInsured_4,0) ) AS SumInsured,
				MAX( sicurr ) AS sicurr,
				MAX( USD_ExchangeRate ) AS USD_ExchangeRate
		FROM	#Sectiondetail_metrics
		GROUP BY
				SectiondetailCode
				)

		UPDATE	sd
		SET		sd.Occurrence_Limit = psd.Occurence_Limit ,
				sd.Aggregate_Liability_Limit = psd.Aggregate_Liability_Limit ,
				sd.TIV = psd.TIV,
				sd.Total_AWAC_G_Lim = psd.SumInsured ,
				sd.OriginalCurrency = psd.sicurr,
				sd.Aggregate_Liability_ExchangeRate = psd.USD_ExchangeRate ,
				sd.Occurrence_ExchangeRate = USD_ExchangeRate,
				sd.TIV_ExchangeRate= USD_ExchangeRate
		FROM	EDW_Staging.dbo.STG_CBE_Sectiondetail_premium sd
				INNER JOIN psd_metrics psd ON psd.SectiondetailCode = sd.SectionDetailCode
		WHERE	sd.source_key = @source_key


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