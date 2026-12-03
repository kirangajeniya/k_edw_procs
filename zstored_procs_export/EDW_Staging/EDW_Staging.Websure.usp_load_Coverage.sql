-- Database: EDW_Staging
-- Schema: Websure
-- Procedure: usp_load_Coverage


--EXEC [Websure].[usp_load_Coverage]
--SELECT * FROM edw_staging.Websure.Coverage

CREATE PROCEDURE [Websure].[usp_load_Coverage]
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

		/*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources WITH (NOLOCK)
        WHERE   source_name = 'Websure';
        
		/*Get the max available currency exchange rate date*/
		DECLARE @max_available_rate_date VARCHAR(10); 
		SELECT  @max_available_rate_date = MAX(JoinMonth)
		FROM    EDW_PREPROD..LOOKUP_GENIUS_CURRENCYRATES;

        /*delete table before load*/
		DELETE  EDW_Staging.Websure.Coverage
        WHERE   source_key = @source_key;
		
        INSERT INTO [EDW_Staging].[Websure].[Coverage]
                   ([PolicyCode]
                   ,[SectionCode]
                   ,[SectionDetailCode]
                   ,[CoverageCode]
                   ,[CoverageEndorsementNumber]
                   ,[CoverageName]
                   ,[CoverageCategory]
                   ,[CoverageType]
                   ,[CoverageEndorsementStartDate]
                   ,[CoverageEndorsementEndDate]
                   ,[Kalido_TransactionDateTime]
                   ,[CoverageOrigCurrency]
                   ,[Deductible1Currency]
                   ,[Deductible2Currency]
                   ,[PremiumRate]
                   ,[Premium]
                   ,[PremiumUSD]
                   ,[ExchangeRate]
                   ,[RatingBasisAmount]
                   ,[LimitAmount]
                   ,[LimitAmountUSD]
                   ,[Deductible1]
                   ,[Deductible1USD]
                   ,[Deductible2]
                   ,[Deductible2USD]
                   ,[COV_FLG_1]
                   ,[COV_FLG_2]
                   ,[COV_FLG_3]
                   ,[COV_NBR_1]
                   ,[COV_EXT_CD_1]
                   ,[COV_EXT_CD_2]
                   ,[COV_EXT_DT_1]
                   ,[COV_EXT_DT_2]
                   ,[COV_EXT_DT_3]
                   ,[COV_EXT_DT_4]
                   ,[COV_EXT_NBR_1]
                   ,[COV_EXT_NBR_2]
                   ,[COV_EXT_NBR_3]
                   ,[COV_EXT_NBR_4]
                   ,[COV_EXT_NBR_5]
                   ,[COV_EXT_NBR_6]
                   ,[COV_NARTVE]
                   ,[COV_EXT_REF_1]
                   ,[COV_EXT_REF_2]
                   ,[COV_ProductCode]
                   ,[COV_POLL_CD]
                   ,[COV_IND_CLASS]
                   ,[NJ_SURPLUS]
                   ,[AUDITABLE]
                   ,[ADMITTED]
                   ,[EXEMPT]
                   ,[SUB_PROD_COMM_PCT]
                   ,[Limit2]
                   ,[Limit3]
                   ,[class]
                   ,[source_key])
        SELECT LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(wpolicy.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(wpolicy.PolicyCode AS VARCHAR(10)) AS PolicyCode
				
              ,LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(wpolicy.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(wpolicy.PolicyCode AS VARCHAR(10))
                + '_' + SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END) AS SectionCode
              ,LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(wpolicy.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(wpolicy.PolicyCode AS VARCHAR(10))
               + '_' + SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END)
               + '_' + CAST(qEnt.LocationCode AS VARCHAR(10)) AS SectionDetailCode

              ,LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(wpolicy.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(wpolicy.PolicyCode AS VARCHAR(10))
               + '_' + SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END)
               + '_' + CAST(qEnt.LocationCode AS VARCHAR(10)) + '_' + CAST(qItem.LineNumber AS VARCHAR(10)) AS CoverageCode
              ,('00' + CAST(wpolicy.PolicyEndorsementNumber AS VARCHAR(1))) AS CoverageEndorsementNumber
              ,ISNULL(qItem.InsuredName, 'Uncoded') AS CoverageName
              ,'INT' AS [CoverageCategory]  -- default for Websure
              ,ISNULL(qItem.InsuredName, 'Uncoded') AS CoverageType
              , CONVERT(VARCHAR(10), qItem.CoverFrom, 101) AS [CoverageEndorsementStartDate]
              , CONVERT(VARCHAR(10), qItem.CoverTo, 101) AS [CoverageEndorsementStartDate]
              , CONVERT(VARCHAR(10), qItem.CoverFrom, 101) + ' 00:00:00' AS [Kalido_TransactionDateTime]
              ,ISNULL(wpolicy.OriginalCurrency, 'Uncoded') AS [CoverageOrigCurrency] 
              ,ISNULL(wpolicy.OriginalCurrency, 'Uncoded') AS [Deductible1Currency] 
              ,ISNULL(wpolicy.OriginalCurrency, 'Uncoded') AS [Deductible2Currency] 
              , qItem.Rate AS [PremiumRate]
--              , ISNULL(wpolicy.Premium, '.00') AS [Premium]  -- gross premium with a coverage code of premium. How to calc this? Estimated premium. SUM of premium tranactions at time of coverage insert
              , qItem.Premium AS Premium
--              , ISNULL(wpolicy.PremiumUSD, '.00') AS [PremiumUSD]
              , (qItem.Premium * x.ExchangeRate)  AS PremiumUSD  -- need Websure to make this available
              , x.ExchangeRate AS [ExchangeRate]  -- Exchange rate of what? Premium?
              , 0 AS [RatingBasisAmount]
              , qItem.SumInsured AS [LimitAmount]  -- To come from Websure - limit - could be occurence or aggregate
              , (qItem.SumInsured * x.ExchangeRate) AS [LimitAmountUSD]
              , 0 AS [Deductible1]  -- attachment - where do we attach  -- To come from Websure
              , 0 AS [Deductible1USD]
              , 0 AS [Deductible2] -- part of -   -- To come from Websure
              , 0 AS [Deductible2USD]
              , '' AS [COV_FLG_1]
              , '' AS [COV_FLG_2]
              , '' AS [COV_FLG_3]
              , '-9999' AS [COV_NBR_1]
              , 'Uncoded' AS [COV_EXT_CD_1]
              , 'Uncoded' AS [COV_EXT_CD_2]
              , '01/01/1900' AS [COV_EXT_DT_1]
              , '01/01/1900' AS [COV_EXT_DT_2]
              , '01/01/1900' AS [COV_EXT_DT_3]
              , '01/01/1900' AS [COV_EXT_DT_4]
              , '01/01/1900' AS [COV_EXT_NBR_1]
              , .00000000 AS [COV_EXT_NBR_2]
              , .00000000 AS [COV_EXT_NBR_3]
              , .00000000 AS [COV_EXT_NBR_4]
              , .00000000 AS [COV_EXT_NBR_5]
              , .00000000 AS [COV_EXT_NBR_6]
              , NULL AS [COV_NARTVE]
              , 'Uncoded' AS [COV_EXT_REF_1]
              , 'Uncoded' AS [COV_EXT_REF_2]
              , 'Uncoded' AS [COV_ProductCode]
              , '-9999' AS [COV_POLL_CD]
              , '-9999' AS [COV_IND_CLASS]
              , NULL AS [NJ_SURPLUS]
              , NULL AS [AUDITABLE]
              , NULL AS [ADMITTED]
              , NULL AS [EXEMPT]
              , .00000000 AS [SUB_PROD_COMM_PCT]
              , NULL AS [Limit2]
              , NULL AS [Limit3]
              , NULL AS [class]
              ,@source_key AS [source_key]
            FROM aw_stg.websure.qryEDW_Policy wpolicy
            JOIN aw_stg.websure.qryEDW_PolicyInsuredItem qItem
            ON qItem.PolicyCode = wpolicy.PolicyCode
            AND qitem.Premium != 0
            --AND qItem.LocationCode = qEnt.LocationCode
            LEFT JOIN aw_stg.websure.qryEDW_PolicyInsuredEntity qEnt
            ON qEnt.PolicyCode = wpolicy.PolicyCode
            JOIN aw_stg.websure.qryEDW_SchemeDefinition schemeDefSection
            ON schemeDefSection.SchemeCode IN (612, 672, 692) -- 2024-02-01 Brent Dej  SD-270955 Include new Scheme 692 (GM Commericial UKC)
            AND schemeDefSection.Position = 1
            AND LTRIM(RTRIM(SUBSTRING(qItem.PremiumID, 1, 4)))  = schemeDefSection.Character
            JOIN aw_stg.websure.qryEDW_SchemeDefinition schemeDefItem
            ON schemeDefItem.SchemeCode IN (612, 672, 692) 
            AND schemeDefItem.Position = 5
            AND LTRIM(RTRIM(SUBSTRING(qItem.PremiumID, 5, 4)))  = schemeDefItem.Character
            LEFT JOIN aw_stg.websure.qryEDW_SchemeDefinition schemeDefSubCat
            ON schemeDefSubCat.SchemeCode IN (612, 672, 692) 
            AND schemeDefSubCat.Position = 10
            AND LTRIM(RTRIM(SUBSTRING(qItem.PremiumID, 10, 4)))  = schemeDefSubCat.Character
            LEFT JOIN aw_stg.websure.qryEDW_SchemeDefinition schemeDefTradeCode
            ON schemeDefTradeCode.SchemeCode IN (612, 672, 692)
            AND schemeDefTradeCode.Position = 15
            AND LTRIM(RTRIM(SUBSTRING(qItem.PremiumID, 15, 2)))  = schemeDefTradeCode.Character
            LEFT JOIN aw_stg.websure.qryEDW_SchemeDefinition schemeDefTheft
            ON schemeDefTheft.SchemeCode IN (612, 672, 692)
            AND schemeDefTheft.Position = 17
            AND LTRIM(RTRIM(SUBSTRING(qItem.PremiumID, 17, 2)))  = schemeDefTheft.Character
            LEFT JOIN aw_stg.websure.qryEDW_SchemeDefinitionCodes schemeDefCodes
            ON schemeDefCodes.SchemeCode IN (612, 672, 692)
            AND schemeDefCodes.UniquePremiumCode = qItem.UniquePremiumCode
            
			OUTER APPLY AW_STG.dbo.get_transaction_date (qItem.CoverFrom, qItem.CoverTo) movementdate
			LEFT OUTER JOIN ETL.dbo.day mov_ap ON movementdate.new_transaction_date = mov_ap.sql_date
			LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES AS x
			 ON wpolicy.OriginalCurrency COLLATE DATABASE_DEFAULT = x.CurrencyCode COLLATE DATABASE_DEFAULT 
			AND x.JoinMonth = (CASE WHEN mov_ap.accounting_period_code > @max_available_rate_date THEN @max_available_rate_date ELSE mov_ap.accounting_period_code END )

			WHERE 1 = 1
            --AND wpolicy.PolicyCode = 117512
            --AND wpolicy.PolicyCode = 118162
            AND wpolicy.SchemeCode IN (612, 672, 692) -- 2024-02-01 BDej  SD-270955 Include new Scheme 692 (GM Commericial UKC)

		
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
