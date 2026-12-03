-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_FX_RATES


CREATE PROCEDURE [dbo].[usp_load_LOOKUP_FX_RATES]
AS
BEGIN

	SET NOCOUNT ON;

	
    TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_FX_RATES;

    INSERT  INTO EDW_PREPROD.dbo.LOOKUP_FX_RATES
            ( [DATE_OID] ,
              [JoinDate] ,
              [CURR_OID] ,
              [ExchangeRateDate] ,
              [CurrencyCode] ,
              [ExchangeRate] ,
              [CurrencyDescription] ,
              [ISOCode] ,
              [FXPeriod] ,
              [JoinMonth] ,
              [JoinMonth_AS] ,
              [JoinMonthAsAt] ,
              [JOIN_CCY_CODE] ,
              [JOIN_CCY_CODE_AS] ,
              [DAY_] 
            )
            SELECT  MAP_TIME.BE_ID AS DATE_OID ,
                    MAP_TIME.K2PERIOD_OF_TIME AS JoinDate ,
                    MAP_ORIGINAL_CURRENCY.BE_ID AS CURR_OID ,
                    CASE WHEN LOOKUP_GENIUS_CURRENCYRATES.ExchangeRateDate = '*CURRENT'
                         THEN ( SELECT  MAX(ExchangeRateDate) COLLATE SQL_Latin1_General_CP1_CI_AS
                                FROM    [EDW_PREPROD].dbo.LOOKUP_GENIUS_CURRENCYRATES )
                         ELSE LOOKUP_GENIUS_CURRENCYRATES.ExchangeRateDate
                    END AS ExchangeRateDate ,
                    LOOKUP_GENIUS_CURRENCYRATES.CurrencyCode AS CurrencyCode ,
                    LOOKUP_GENIUS_CURRENCYRATES.ExchangeRate AS ExchangeRate ,
                    LOOKUP_GENIUS_CURRENCYRATES.CurrencyDescription AS CurrencyDescription ,
                    LOOKUP_GENIUS_CURRENCYRATES.ISOCode AS ISOCode ,
                    LOOKUP_GENIUS_CURRENCYRATES.JoinMonth AS FXPeriod ,
                    CASE WHEN MAP_TIME.DAY_ = '$NOOID'
                         THEN LOOKUP_GENIUS_CURRENCYRATES.JoinMonth
                         ELSE 'xxx'
                    END AS JoinMonth ,
                    CASE WHEN MAP_TIME.DAY_ = '$NOOID'
                         THEN LOOKUP_GENIUS_CURRENCYRATES.JoinMonth COLLATE SQL_Latin1_General_CP1_CI_AS
                         ELSE 'xxx'
                    END AS JoinMonth_AS ,
                    CASE WHEN MAP_TIME.DAY_ = '$NOOID'
                         THEN SUBSTRING(LOOKUP_GENIUS_CURRENCYRATES.ExchangeRateDate,
                                        1, 10)
                         WHEN LOOKUP_GENIUS_CURRENCYRATES.ExchangeRateDate = '*CURRENT'
                         THEN ( SELECT  MAX(JoinMonth) COLLATE SQL_Latin1_General_CP1_CI_AS
                                FROM    [EDW_PREPROD].dbo.LOOKUP_GENIUS_CURRENCYRATES )
                         ELSE 'xxx'
                    END AS JoinMonthAsAt ,
                    MAP_ORIGINAL_CURRENCY.OLD_ORIG_CURR_CD AS JOIN_CCY_CODE ,
                    MAP_ORIGINAL_CURRENCY.OLD_ORIG_CURR_CD COLLATE SQL_Latin1_General_CP1_CI_AS AS JOIN_CCY_CODE_AS ,
                    COALESCE(MAP_TIME.DAY_, '$NOOID') AS DAY_
            FROM    [EDW_PREPROD].dbo.LOOKUP_GENIUS_CURRENCYRATES AS LOOKUP_GENIUS_CURRENCYRATES
            LEFT OUTER JOIN [EDW_PREPROD].dbo.MAP_TIME MAP_TIME
                    ON REPLACE([MAP_TIME].[MONTH_CODE], 'M', '/') COLLATE Latin1_General_CI_AI = JoinMonth
            LEFT OUTER JOIN [EDW_PREPROD].dbo.MAP_ORIGINAL_CURRENCY
                    ON MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD = LOOKUP_GENIUS_CURRENCYRATES.ISOCode
            WHERE   1 = 1 
	        --( ExchangeRateDate = '*CURRENT' used to create extra row for FX As At = Current)
                    AND MAP_ORIGINAL_CURRENCY.END_DATE = '12/31/9999';
    
END

