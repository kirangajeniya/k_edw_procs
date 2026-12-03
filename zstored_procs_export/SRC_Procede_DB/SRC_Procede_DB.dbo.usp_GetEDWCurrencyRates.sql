-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_GetEDWCurrencyRates

CREATE PROCEDURE [dbo].[usp_GetEDWCurrencyRates]

AS 

	/*****************************************************************************
	**		Name:	[dbo].[usp_GetEDWCurrencyRates]
	**		Desc:	Get Currency rates from EDW to be loaded into Procede
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		04/30/15	mas				Initial version
	**		03/24/25	mas				DOP added
	**		09/24/25	mas				CNH added
	******************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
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
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

	
    BEGIN TRY 

        BEGIN TRANSACTION 

		Declare @dtCloseDate DateTime
		Declare @ClosedPeriodDate varchar(7)
		Declare @NewPeriodDate varchar(7)
		
		;
		with CTE as (
		Select Top 1 [BookingPeriod] BookingPeriod
		From ETL.[Procede].[OutwardBridge_EarningsControl] Order by [AccountingPeriodStartDate] DeSc)
		SELECT @ClosedPeriodDate = BookingPeriod from CTE

		SELECT @NewPeriodDate = Convert(Varchar(4),YEAR(DateAdd(mm,1,(@ClosedPeriodDate + '/01')))) + '/' + RIGHT('0' + Convert(Varchar(2),MONTH(DateAdd(mm,1,(@ClosedPeriodDate + '/01')))),2) 

		SELECT  @dtCloseDate =CloseDate from EDW_PREPROD.dbo.LOOKUP_MONTH_END where ReportingMonth=@ClosedPeriodDate

		;
		with CTE as (
		SELECT DISTINCT
		Convert(Varchar(8),GC.JoinMonth) Period
		,DateAdd(dd,1,@dtCloseDate) EffectiveDate
		--- old logic defults to first of the month
		--,Convert(Varchar(12),SubString(GC.JoinMonth,1,4) + '-' + SubString(GC.JoinMonth,6,2) + '-01') EffectiveDate - old logic 
		,Convert(Varchar(3),GC.ISOCode) CurrencyCode
		,Convert(Varchar(3),'USD') ToCurrencyCode
		,Convert(Numeric(18,9),Round(1/ExchangeRate,5)) Value
		FROM EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC
		WHERE JoinMonth is NOT NULL And JoinMonth = @NewPeriodDate
		And ISOCode In (
			'ADP',
			'AED',
			'AFN',
			'ALL',
			'AMD',
			'ANG',
			'AOA',
			'ARS',
			'AUD',
			'AWG',
			'AZN',
			'BAM',
			'BBD',
			'BDT',
			'BEF',
			'BGN',
			'BHD',
			'BIF',
			'BMD',
			'BND',
			'BOB',
			'BRL',
			'BSD',
			'BTN',
			'BWP',
			'BZD',
			'CAD',
			'CDF',
			'CHF',
			'CLF',
			'CLP',
			'CNY',
			'CNH', --9/24/2025
			'COP',
			'COU',
			'CRC',
			'CYP',
			'CZK',
			'DEM',
			'DJF',
			'DKK',
			'DOM',
			'DOP',--03/24/2025
			'DZD',
			'EEK',
			'EGP',
			'ERN',
			'ESP',
			'ETB',
			'EUR',
			'FJD',
			'FRF',
			'GBP',
			'GEL',
			'GHS',
			'GIP',
			'GRD',
			'GTQ',
			'GYD',
			'HKD',
			'HNL',
			'HRK',
			'HTG',
			'HUF',
			'IDR',
			'IEP',
			'ILS',
			'INR',
			'IQD',
			'IRR',
			'ISK',
			'ITL',
			'JMD',
			'JOD',
			'JPY',
			'KES',
			'KGS',
			'KHR',
			'KMF',
			'KPW',
			'KRW',
			'KWD',
			'KYD',
			'KZT',
			'LAK',
			'LBP',
			'LKR',
			'LRD',
			'LSL',
			'LTL',
			'LVL',
			'LYD',
			'MAD',
			'MDL',
			'MGA',
			'MGF',
			'MKD',
			'MLT',
			'MMK',
			'MNT',
			'MOP',
			'MRO',
			'MTL',
			'MUR',
			'MVR',
			'MWK',
			'MXN',
			'MXV',
			'MYR',
			'MZN',
			'NAD',
			'NGN',
			'NIO',
			'NLG',
			'NOK',
			'NOR',
			'NPR',
			'NZD',
			'OMR',
			'PAB',
			'PEN',
			'PGK',
			'PHP',
			'PKR',
			'PLN',
			'PYG',
			'QAR',
			'RON',
			'RSD',
			'RUB',
			'RWF',
			'SAR',
			'SBD',
			'SCR',
			'SDG',
			'SEK',
			'SGD',
			'SHP',
			'SKK',
			'SLL',
			'SOS',
			'SRD',
			'STD',
			'SYP',
			'THB',
			'TJS',
			'TMT',
			'TND',
			'TOP',
			'TRY',
			'TTD',
			--'TUR',
			'TWD',
			'TZS',
			'UAH',
			'UGX',
			'US ',
			--'USD',
			'UYU',
			'UZS',
			'VEF',
			'VND',
			'VUV',
			'WST',
			'XAF',
			'XCD',
			'XOF',
			'XPF',
			'YER',
			'ZAR',
			'ZMK',
			'ZWL'
			)

		)
		SELECT * from CTE
		UNION
		SELECT DISTINCT 
		Convert(Varchar(8),@NewPeriodDate) Period
		,DateAdd(dd,1,@dtCloseDate) EffectiveDate
		--- old logic defults to first of the month
		--,Convert(Varchar(12),SubString(GC.JoinMonth,1,4) + '-' + SubString(GC.JoinMonth,6,2) + '-01') EffectiveDate - old logic 
		,Convert(Varchar(3),GC.ISOCode) CurrencyCode
		,Convert(Varchar(3),'USD') ToCurrencyCode
		,Convert(Numeric(18,9),Round(1/ExchangeRate,5)) Value
		FROM EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC
		WHERE JoinMonth is NULL And   ExchangeRateDate = '*CURRENT'
		and ISOCode NOT IN (select CurrencyCode from CTE)
		And 
		 ISOCode IN ( 
			'ADP',
			'AED',
			'AFN',
			'ALL',
			'AMD',
			'ANG',
			'AOA',
			'ARS',
			'AUD',
			'AWG',
			'AZN',
			'BAM',
			'BBD',
			'BDT',
			'BEF',
			'BGN',
			'BHD',
			'BIF',
			'BMD',
			'BND',
			'BOB',
			'BRL',
			'BSD',
			'BTN',
			'BWP',
			'BZD',
			'CAD',
			'CDF',
			'CHF',
			'CLF',
			'CLP',
			'CNY',
			'COP',
			'COU',
			'CRC',
			'CYP',
			'CZK',
			'DEM',
			'DJF',
			'DKK',
			'DOM',
			'DOP',--03/24/2025
			'DZD',
			'EEK',
			'EGP',
			'ERN',
			'ESP',
			'ETB',
			'EUR',
			'FJD',
			'FRF',
			'GBP',
			'GEL',
			'GHS',
			'GIP',
			'GRD',
			'GTQ',
			'GYD',
			'HKD',
			'HNL',
			'HRK',
			'HTG',
			'HUF',
			'IDR',
			'IEP',
			'ILS',
			'INR',
			'IQD',
			'IRR',
			'ISK',
			'ITL',
			'JMD',
			'JOD',
			'JPY',
			'KES',
			'KGS',
			'KHR',
			'KMF',
			'KPW',
			'KRW',
			'KWD',
			'KYD',
			'KZT',
			'LAK',
			'LBP',
			'LKR',
			'LRD',
			'LSL',
			'LTL',
			'LVL',
			'LYD',
			'MAD',
			'MDL',
			'MGA',
			'MGF',
			'MKD',
			'MLT',
			'MMK',
			'MNT',
			'MOP',
			'MRO',
			'MTL',
			'MUR',
			'MVR',
			'MWK',
			'MXN',
			'MXV',
			'MYR',
			'MZN',
			'NAD',
			'NGN',
			'NIO',
			'NLG',
			'NOK',
			'NOR',
			'NPR',
			'NZD',
			'OMR',
			'PAB',
			'PEN',
			'PGK',
			'PHP',
			'PKR',
			'PLN',
			'PYG',
			'QAR',
			'RON',
			'RSD',
			'RUB',
			'RWF',
			'SAR',
			'SBD',
			'SCR',
			'SDG',
			'SEK',
			'SGD',
			'SHP',
			'SKK',
			'SLL',
			'SOS',
			'SRD',
			'STD',
			'SYP',
			'THB',
			'TJS',
			'TMT',
			'TND',
			'TOP',
			'TRY',
			'TTD',
			--'TUR',
			'TWD',
			'TZS',
			'UAH',
			'UGX',
			'US ',
			--'USD',
			'UYU',
			'UZS',
			'VEF',
			'VND',
			'VUV',
			'WST',
			'XAF',
			'XCD',
			'XOF',
			'XPF',
			'YER',
			'ZAR',
			'ZMK',
			'ZWL'
			)
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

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

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	




