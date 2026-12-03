-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadExchangeRate


CREATE PROCEDURE [amlg].[spLoadExchangeRate]
	(
		@intAuditKey INT,
		@dtPeriodStart DATETIME,
		@dtPeriodEnd DATETIME,
		@bitMaintainHistory BIT = 1
	)
AS

	/*****************************************************************************
	**		Name:	[amlg].[spLoad*]
	**		Desc:	This proc loads data into
	**          EIOPA.amlg.*
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2019-07-04	Max Hill			Adding to dbo.etl_controller
	**		2020-09-01	Colin Daley			EDW-5508: Adding update for March rates
	******************************************************************************/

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
	
SELECT	@vn_error = 0,
		@vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID),
		@vn_rows_processed = 0,
		@vdt_process_start_datetime = CURRENT_TIMESTAMP,
		@vdt_data_datetime = @dtPeriodEnd

BEGIN TRY 
	BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		DECLARE @PeriodStartDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), @dtPeriodStart, 112)),
				@PeriodEndDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), @dtPeriodEnd, 112)),
				@TodayDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), GETDATE(), 112))
	
		SELECT	@intAuditKey [InsertAuditKey],
				ISNULL(cur.[CurrencyKey], -1) [CurrencyKey],
				ISNULL(accdt.[DateKey], 19000100) [AccountingDateKey],
				@TodayDateKey [EdwDateKey],
				src.[ExchangeRate]
		INTO	#tmpExchangeRates
		FROM
		(
			SELECT 
					cur.[BE_ID] COLLATE DATABASE_DEFAULT [Currency_src_Code],
					mt.BE_ID COLLATE DATABASE_DEFAULT [AccountingDate_src_Code],
					CONVERT(DECIMAL(18,8), (Roe.ExchangeRate)) ExchangeRate
			FROM [EDW_PREPROD].[dbo].[LOOKUP_GENIUS_CURRENCYRATES] Roe
			JOIN [EDW_PREPROD].[dbo].[MAP_TIME] mt ON CONVERT(DATETIME, ExchangeRateDate+'/01') = mt.K2PERIOD_OF_TIME
			JOIN [EDW_PREPROD].[dbo].[MAP_ORIGINAL_CURRENCY_KAL] cur ON Roe.ISOCode COLLATE DATABASE_DEFAULT = cur.ORIG_CURR_CD COLLATE DATABASE_DEFAULT --AND cur.END_DATE = '9999-12-31'
			WHERE NOT ExchangeRateDate = '*CURRENT'
		) src
		JOIN [amlg].[dimCurrency] cur ON  cur.[src_Code] = src.[Currency_src_Code] AND cur.IsCurrent = 1
		JOIN [amlg].[dimDate] accdt ON  accdt.[src_Code] = src.[AccountingDate_src_Code]
		WHERE accdt.[DateKey] BETWEEN @PeriodStartDateKey AND	@PeriodEndDateKey

		/*
		--Fill in missing rates

		INSERT INTO #tmpExchangeRates
		( 
			[InsertAuditKey],
			[CurrencyKey],
			[AccountingDateKey],
			[EdwDateKey],
			[ExchangeRate]
		)
		SELECT	@intAuditKey,--will worry about creating a specific audit type if we see a significant increase in performance over smearing data in view 
				new.[CurrencyKey],
				new.[AccountingDateKey],
				@TodayDateKey, --new.[EdwDateKey],
				new.[ExchangeRate]
		FROM
		(
			SELECT	t.CurrencyKey,
					t.[DateKey] [AccountingDateKey],
					MAX([EdwDateKey]) OVER (PARTITION BY CurrencyKey, c ORDER BY DateKey DESC) [EdwDateKey],
					MAX([ExchangeRate]) OVER (PARTITION BY CurrencyKey, c ORDER BY DateKey DESC) [ExchangeRate]
			FROM
			(--Group missing months with the next populated month
				SELECT	xrdt.CurrencyKey,
						dt.[DateKey],
						xr.[ExchangeRate], 
						xr.[EdwDateKey],
						COUNT(xr.[ExchangeRate]) OVER (PARTITION BY xrdt.[CurrencyKey] ORDER BY dt.[DateKey] DESC) c
				FROM	[amlg].[dimDate] dt
				JOIN
					(--Find all months between first and last for each currency
						SELECT	[CurrencyKey], 
							MIN([AccountingDateKey]) [MinAccountingDateKey],
							MAX([AccountingDateKey]) [MaxAccountingDateKey]
						FROM	#tmpExchangeRates
						GROUP BY [CurrencyKey]
					) xrdt ON dt.[DateKey] BETWEEN xrdt.[MinAccountingDateKey] AND xrdt.[MaxAccountingDateKey] AND dt.[DayOfMonthCode] = '1'
				LEFT JOIN #tmpExchangeRates xr ON xr.[AccountingDateKey] = dt.[DateKey] AND xrdt.[CurrencyKey] = xr.[CurrencyKey]
			) t
		) new
		WHERE NOT EXISTS 
			(
				SELECT	[CurrencyKey], 
						[AccountingDateKey]
				FROM	#tmpExchangeRates pre
				WHERE	pre.[CurrencyKey] = new.[CurrencyKey]
				AND		pre.[AccountingDateKey] = new.[AccountingDateKey]
			)
			*/


		-- This would need some consideration elsewhere to avoid duplication
		/*IF @bitMaintainHistory = 1 
		BEGIN
			INSERT INTO #tmpExchangeRates
			(
				[InsertAuditKey],
				[CurrencyKey],
				[AccountingDateKey],
				[EdwDateKey],
				[ExchangeRate]
			)
			SELECT 
				@intAuditKey [InsertAuditKey],
				[CurrencyKey],
				[AccountingDateKey],
				@TodayDateKey,
				[ExchangeRate]*-1
			FROM	[amlg].[fctExchangeRate] xr
			WHERE	[AccountingDateKey] BETWEEN @PeriodStartDateKey AND @PeriodEndDateKey
		END
		ELSE*/
		BEGIN
			DELETE	xr
			FROM	[amlg].[fctExchangeRate] xr
			WHERE	[AccountingDateKey] BETWEEN @PeriodStartDateKey AND @PeriodEndDateKey
		END

		INSERT INTO [amlg].[fctExchangeRate]
		( 
			[InsertAuditKey],
			[CurrencyKey],
			[AccountingDateKey],
			[EdwDateKey],
			[ExchangeRate]
		)
		SELECT 		[InsertAuditKey],
					[CurrencyKey],
					[AccountingDateKey],
					[EdwDateKey],
					SUM([ExchangeRate]) [ExchangeRate]
		FROM		#tmpExchangeRates
		GROUP BY	[InsertAuditKey],
					[CurrencyKey],
					[AccountingDateKey],
					[EdwDateKey]
		HAVING		SUM([ExchangeRate]) != 0
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		DROP TABLE #tmpExchangeRates;
		
		-- EDW-5508: Adding update for March rates 
		WITH Marchrates AS (
						SELECT 'AED' AS CurrencyCode,	0.27225700 AS Exratetousd UNION
						SELECT 'AMD',	0.00199820 UNION
						SELECT 'ANG',	0.55784890 UNION
						SELECT 'ARS',	0.01552740 UNION
						SELECT 'AUD',	0.61310000 UNION
						SELECT 'AZN',	0.58823530 UNION
						SELECT 'BBD',	0.49465770 UNION
						SELECT 'BDT',	0.01177340 UNION
						SELECT 'BEF',	0.02734550 UNION
						SELECT 'BHD',	2.63852240 UNION
						SELECT 'BMD',	1.00000000 UNION
						SELECT 'BND',	0.70333380 UNION
						SELECT 'BOB',	0.14487710 UNION
						SELECT 'BRL',	0.19211190 UNION
						SELECT 'BSD',	1.00000000 UNION
						SELECT 'BTN',	0.01322270 UNION
						SELECT 'BWP',	0.08420000 UNION
						SELECT 'BZD',	0.50000000 UNION
						SELECT 'CAD',	0.71113640 UNION
						SELECT 'CHF',	1.04047450 UNION
						SELECT 'CLF',	33.49472350 UNION
						SELECT 'CLP',	0.00117120 UNION
						SELECT 'CNY',	0.14119910 UNION
						SELECT 'COP',	0.00024600 UNION
						SELECT 'CRC',	0.00172700 UNION
						SELECT 'CYP',	1.88465890 UNION
						SELECT 'CZK',	0.04032260 UNION
						SELECT 'DKK',	0.14775630 UNION
						SELECT 'DOP',	0.01828150 UNION
						SELECT 'DZD',	0.00801870 UNION
						SELECT 'EGP',	0.06349210 UNION
						SELECT 'EUR',	1.10310000 UNION
						SELECT 'FJD',	0.43840000 UNION
						SELECT 'GBP',	1.24200000 UNION
						SELECT 'GEL',	0.30412700 UNION
						SELECT 'GRD',	0.00323730 UNION
						SELECT 'GTQ',	0.13012920 UNION
						SELECT 'GYD',	0.00478470 UNION
						SELECT 'HKD',	0.12901390 UNION
						SELECT 'HNL',	0.04038040 UNION
						SELECT 'HUF',	0.00305860 UNION
						SELECT 'IDR',	0.00006130 UNION
						SELECT 'ILS',	0.28183300 UNION
						SELECT 'INR',	0.01322270 UNION
						SELECT 'ISK',	0.00705420 UNION
						SELECT 'JMD',	0.00740680 UNION
						SELECT 'JOD',	1.40864910 UNION
						SELECT 'JPY',	0.00929890 UNION
						SELECT 'KES',	0.00952380 UNION
						SELECT 'KHR',	0.00024570 UNION
						SELECT 'KRW',	0.00082070 UNION
						SELECT 'KWD',	3.19203270 UNION
						SELECT 'KYD',	1.21950000 UNION
						SELECT 'KZT',	0.00223090 UNION
						SELECT 'LKR',	0.00528400 UNION
						SELECT 'MAD',	0.09896090 UNION
						SELECT 'MMK',	0.00071890 UNION
						SELECT 'MNT',	0.00036130 UNION
						SELECT 'MOP',	0.12520500 UNION
						SELECT 'MTL',	2.56960000 UNION
						SELECT 'MUR',	0.02547710 UNION
						SELECT 'MXN',	0.04224350 UNION
						SELECT 'MYR',	0.23141720 UNION
						SELECT 'MZN',	0.01499140 UNION
						SELECT 'NAD',	0.05606040 UNION
						SELECT 'NIO',	0.02938580 UNION
						SELECT 'NLG',	0.50057570 UNION
						SELECT 'NOK',	0.09612800 UNION
						SELECT 'NPR',	0.00826580 UNION
						SELECT 'NZD',	0.59560000 UNION
						SELECT 'OMR',	2.59645840 UNION
						SELECT 'PEN',	0.29137530 UNION
						SELECT 'PGK',	0.28820000 UNION
						SELECT 'PHP',	0.01972620 UNION
						SELECT 'PKR',	0.00602710 UNION
						SELECT 'PLN',	0.24218940 UNION
						SELECT 'PYG',	0.00015240 UNION
						SELECT 'QAR',	0.27218290 UNION
						SELECT 'RUB',	0.01272640 UNION
						SELECT 'SAR',	0.26562540 UNION
						SELECT 'SEK',	0.10095710 UNION
						SELECT 'SGD',	0.70323490 UNION
						SELECT 'SKK',	0.03661660 UNION
						SELECT 'SRD',	0.13384550 UNION
						SELECT 'SYP',	0.00676130 UNION
						SELECT 'THB',	0.03053440 UNION
						SELECT 'TND',	0.34837140 UNION
						SELECT 'TRY',	0.15116700 UNION
						SELECT 'TTD',	0.14792240 UNION
						SELECT 'TWD',	0.03305240 UNION
						SELECT 'UAH',	0.03625160 UNION
						SELECT 'USD',	1.00000000 UNION
						SELECT 'UYU',	0.02307000 UNION
						SELECT 'VEF',	0.01000000 UNION
						SELECT 'VND',	0.00004230 UNION
						SELECT 'WST',	0.36060000 UNION
						SELECT 'XAF',	0.00167800 UNION
						SELECT 'XCD',	0.37037040 UNION
						SELECT 'XOF',	0.00168360 UNION
						SELECT 'XPF',	0.00920460 UNION
						SELECT 'ZAR',	0.05606040 UNION
						SELECT 'ZMW',	0.05503580 
		)	
		UPDATE fx
		SET exchangerate = Marchrates.Exratetousd
		FROM [EIOPA].[amlg].[fctExchangeRate] fx
		INNER JOIN [EIOPA].[amlg].[dimCurrency] CUR on fx.[CurrencyKey] = CUR.[CurrencyKey]
		INNER JOIN marchrates ON cur.CurrencyCode = Marchrates.CurrencyCode
		WHERE 1=1
		AND AccountingDateKey = 20200301;

		--------------------------------------------------------------------------------------------
		
		SET @vn_last_processed_event_id = SCOPE_IDENTITY()
		SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
		SELECT  @vn_max_event_id =  ETL.dbo.get_day_key(GETDATE()) --ISNULL(@vn_last_processed_event_id, @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
			@pn_rows_processed = @vn_rows_processed,
			@pdt_data_datetime = @vdt_data_datetime,
			@pdt_process_start_datetime = @vdt_process_start_datetime,
			@pdt_process_end_datetime = @vdt_process_end_datetime,
			@pn_error_number = @vn_error, @ps_comment = NULL,
			@pn_max_processed_event_id = @vn_max_event_id,
			@pn_max_external_event_id  = @vn_max_event_id	
						
    COMMIT TRANSACTION 

END TRY

BEGIN CATCH
        
    IF @@TRANCOUNT > 0 
        BEGIN
            ROLLBACK TRANSACTION ;
        END

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
	SET @vs_user_message = ERROR_MESSAGE() ;
    SET @vn_error_severity = ERROR_SEVERITY() ;
    SET @vn_error_state = ERROR_STATE() ;

	/*Update etl_controller:*/

    EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_data_datetime = @vdt_data_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
        @pn_max_processed_event_id = @vn_max_event_id
            
	/*Log error in error_log table */

    EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name, @user_message = @vs_user_message,
        @status = 0, @remedy = 'Contact EDW team'

	/*Raise error to SQL Agent*/
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH	

