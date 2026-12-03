-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_tirs_roe



--SELECT TOP 10 * FROM EDW_PREPROD.dbo.EDW_TIRS_ROE 


CREATE PROCEDURE [dbo].[usp_load_tirs_roe]
AS  
/*****************************************************************************
	**		Name:	dbo.[usp_load_tirs_roe]
	**		Desc:	Reformat and populate TIRS data
	**		Tables:  
	**			dbo.edw_tirs_roe
	**	 			describe why tables is used
	**
	**		Date:		Author:		    Description:
	**		----------	------------	    ---------------------------------------
	**		2023-12-06	Robert Mc Gonigle   Adding to source control
	******************************************************************************/
  SET NOCOUNT ON
   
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		
		SELECT TOP 0 * INTO #EDW_TIRS_ROE FROM EDW_PREPROD.dbo.EDW_TIRS_ROE 
		SELECT TOP 0 * INTO #EDW_TIRS_ROE_EXCEPTIONS FROM EDW_PREPROD.dbo.EDW_TIRS_ROE_EXCEPTIONS

        INSERT  INTO #EDW_TIRS_ROE
                ( [TIRS_CURRENCY_CODE] ,
                  [CURRENCY_NAME] ,
                  [K1CURRENCY_CODE] ,
                  [LATEST_RATES_FLG] ,
                  [EXCHANGE_RATE] ,
                  [K1PERIOD_OF_TIME]
                )
                SELECT       
DISTINCT                curr_cd AS TIRS_CURRENCY_CODE ,
                        curr_nm AS CURRENCY_NAME ,
                        curr_iso_cd AS K1CURRENCY_CODE ,
                        LATEST_RATES_FLG ,
                        xch_rt AS EXCHANGE_RATE ,
                        xch_rt_dt AS K1PERIOD_OF_TIME
                FROM    SRC_TIRS_DB.dbo.xrf_curr_cds  
  
  
/********************************
Insert OB exchange rates
added by rmotiani 04/24/2011
********************************/ 

        INSERT  INTO #EDW_TIRS_ROE
                ( TIRS_CURRENCY_CODE ,
                  CURRENCY_NAME ,
                  K1CURRENCY_CODE ,
                  LATEST_RATES_FLG ,
                  EXCHANGE_RATE ,
                  K1PERIOD_OF_TIME
                )
                SELECT  CurrencyCode AS TIRS_CURRENCY_CODE ,
                        CurrencyName AS CURRENCY_NAME ,
                        CurrencyCode AS K1CURRENCY_CODE ,
                        LatestRatesFlag AS LATEST_RATES_FLG ,
                        ExchangeRate AS EXCHANGE_RATE,
                        mt_acctperiod.K1PERIOD_OF_TIME
                FROM    ( SELECT    CONVERT(VARCHAR(200), UPPER(LTRIM(RTRIM(SCCY)))) AS CurrencyCode ,
                                    ch.DROE ,
                                    CONVERT(VARCHAR(200), COALESCE(NULLIF(LTRIM(RTRIM(SDESCRIPTION)),
                                                              ''), 'Uncoded')) AS CurrencyName ,
                                    CONVERT(VARCHAR(200), UPPER(LTRIM(RTRIM(SCCY)))) AS CurrencyISOCode ,
                                    '-9999' AS CountryCode ,
                                    CONVERT(VARCHAR(200), CAST(COALESCE(( CASE ch.DROE
                                                              WHEN 0 THEN 0
                                                              ELSE 1 / ch.DROE
                                                              END ),
                                                              ( CASE c.DROE
                                                              WHEN 0 THEN 0
                                                              ELSE 1 / c.DROE
                                                              END )) AS NUMERIC(18,
                                                              7))) AS ExchangeRate ,
                                    COALESCE(LEFT(CONVERT(VARCHAR, ch.DTACTIVEFROM, 120),
                                                  4) + 'M'
                                             + SUBSTRING(CONVERT(VARCHAR, ch.DTACTIVEFROM, 120),
                                                         6, 2) + 'D01',
                                             '2010M01D01') AS Kalido_Date ,
                                    c.lCurrencyKey ,
                                    CASE ( ROW_NUMBER() OVER ( PARTITION BY c.lCurrencyKey ORDER BY ch.DTACTIVEFROM DESC ) )
                                      WHEN 1 THEN 'Y'
                                      ELSE 'N'
                                    END AS LatestRatesFlag ,
                                    ROW_NUMBER() OVER ( PARTITION BY c.lCurrencyKey,
                                                        COALESCE(LEFT(CONVERT(VARCHAR, ch.DTACTIVEFROM, 120),
                                                              4) + 'M'
                                                              + SUBSTRING(CONVERT(VARCHAR, ch.DTACTIVEFROM, 120),
                                                              6, 2) + 'D01',
                                                              '2010M01D01') ORDER BY ch.DTACTIVEFROM DESC ) AS RowNum ,
                                    ch.LCURRENCYROEHISTORYKEY
                          FROM      SRC_LLOYDS_DB.dbo.Currency c
                                    LEFT JOIN SRC_LLOYDS_DB.dbo.CURRENCYROEHISTORY ch ON c.LCURRENCYKEY = ch.LCURRENCYKEY
                          WHERE     ( ch.DTACTIVEFROM > '2010-05-01' )
                                    AND ( ch.DTACTIVETO >= ch.DTACTIVEFROM )
                        ) v
                        JOIN EDW_PREPROD.dbo.map_time mt_acctperiod ON v.Kalido_Date COLLATE database_default = mt_acctperiod.DAY_CODE
                WHERE   v.Rownum = 1
  
/*******************************
USD Amounts
********************************/

        INSERT  INTO #EDW_TIRS_ROE
                ( TIRS_CURRENCY_CODE ,
                  CURRENCY_NAME ,
                  K1CURRENCY_CODE ,
                  LATEST_RATES_FLG ,
                  EXCHANGE_RATE ,
                  K1PERIOD_OF_TIME
                )
                SELECT  'USD' AS TIRS_CURRENCY_CODE ,
                        CURRENCY_NAME ,
                        K1CURRENCY_CODE ,
                        LATEST_RATES_FLG ,
                        EXCHANGE_RATE ,
                        K1PERIOD_OF_TIME
                FROM    #EDW_TIRS_ROE r
                WHERE   K1CURRENCY_CODE = 'USD'
                        AND NOT EXISTS ( SELECT 1
                                         FROM   #EDW_TIRS_ROE r1
                                         WHERE  r1.TIRS_CURRENCY_CODE = r.K1CURRENCY_CODE
                                                AND r1.K1PERIOD_OF_TIME = r.K1PERIOD_OF_TIME )
                UNION ALL---this is for unknown
                SELECT
DISTINCT                '-9999' ,
                        'UNKNOWN' ,
                        '-9999' ,
                        CASE WHEN YEAR(K1PERIOD_OF_TIME) = YEAR(GETDATE())
                                  AND MONTH(K1PERIOD_OF_TIME) = MONTH(GETDATE())
                             THEN 'Y'
                             ELSE 'N'
                        END ,
                        '1.0000000000' ,
                        K1PERIOD_OF_TIME
                FROM    #EDW_TIRS_ROE r
                WHERE   NOT EXISTS ( SELECT 1
                                     FROM   #EDW_TIRS_ROE r1
                                     WHERE  r1.TIRS_CURRENCY_CODE = r.K1CURRENCY_CODE
                                            AND r1.K1PERIOD_OF_TIME = r.K1PERIOD_OF_TIME )
  

-- 1) get exceptions
		INSERT  INTO #EDW_TIRS_ROE_EXCEPTIONS

        SELECT  CurrencyCode AS TIRS_CURRENCY_CODE ,
                CurrencyName AS CURRENCY_NAME ,
                CurrencyCode AS K1CURRENCY_CODE ,
                LatestRatesFlag AS LATEST_RATES_FLG ,
                ExchangeRate AS EXCHANGE_RATE ,
                DATEADD(mm, 1, mt_acctperiod.K1PERIOD_OF_TIME) AS K1PERIOD_OF_TIME ,
                mt_acctperiod.K1PERIOD_OF_TIME AS K1PERIOD_OF_TIME_PRIOR
        FROM    ( SELECT    DATEADD(dd,
                                    -( DAY(DATEADD(mm, 1, GETDATE())) - 1 ),
                                    DATEADD(mm, 0, GETDATE())) AS fom ,
                            CONVERT(VARCHAR(200), UPPER(LTRIM(RTRIM(SCCY)))) AS CurrencyCode ,
                            ch.DROE ,
                            CONVERT(VARCHAR(200), COALESCE(NULLIF(LTRIM(RTRIM(SDESCRIPTION)),
                                                              ''), 'Uncoded')) AS CurrencyName ,
                            CONVERT(VARCHAR(200), UPPER(LTRIM(RTRIM(SCCY)))) AS CurrencyISOCode ,
                            '-9999' AS CountryCode ,
                            CONVERT(VARCHAR(200), CAST(COALESCE(( CASE ch.DROE
                                                              WHEN 0 THEN 0
                                                              ELSE 1 / ch.DROE
                                                              END ),
                                                              ( CASE c.DROE
                                                              WHEN 0 THEN 0
                                                              ELSE 1 / c.DROE
                                                              END )) AS NUMERIC(18,
                                                              7))) AS ExchangeRate ,
                            COALESCE(LEFT(CONVERT(VARCHAR, ch.DTACTIVEFROM, 120),
                                          4) + 'M'
                                     + SUBSTRING(CONVERT(VARCHAR, ch.DTACTIVEFROM, 120),
                                                 6, 2) + 'D01', '2010M01D01') AS Kalido_Date ,
                            COALESCE(LEFT(CONVERT(VARCHAR, GETDATE(), 120), 4)
                                     + 'M'
                                     + SUBSTRING(CONVERT(VARCHAR, GETDATE(), 120),
                                                 6, 2) + 'D01', '2010M01D01') AS Kalido_Date_Today ,
                            c.lCurrencyKey ,
                            CASE ( ROW_NUMBER() OVER ( PARTITION BY c.lCurrencyKey ORDER BY ch.DTACTIVEFROM DESC ) )
                              WHEN 1 THEN 'Y'
                              ELSE 'N'
                            END AS LatestRatesFlag ,
                            ROW_NUMBER() OVER ( PARTITION BY c.lCurrencyKey,
                                                COALESCE(LEFT(CONVERT(VARCHAR, ch.DTACTIVEFROM, 120),
                                                              4) + 'M'
                                                         + SUBSTRING(CONVERT(VARCHAR, ch.DTACTIVEFROM, 120),
                                                              6, 2) + 'D01',
                                                         '2010M01D01') ORDER BY ch.DTACTIVEFROM DESC ) AS RowNum ,
                            ch.LCURRENCYROEHISTORYKEY ,
                            DTACTIVEFROM ,
                            DTACTIVETO ,
                            DATEDIFF(DAY, DTACTIVEFROM, DTACTIVETO) AS DaysDiff
                  FROM      SRC_LLOYDS_DB.dbo.Currency c
                            LEFT JOIN SRC_LLOYDS_DB.dbo.CURRENCYROEHISTORY ch ON c.LCURRENCYKEY = ch.LCURRENCYKEY
                  WHERE     ( ch.DTACTIVEFROM > '2010-05-01' )
                            AND ( ch.DTACTIVETO >= ch.DTACTIVEFROM )
                            AND DATEDIFF(DAY, DTACTIVEFROM, DTACTIVETO) > 55
                            --AND DTACTIVEFROM < DATEADD(dd, -1,
                            --                           DATEADD(dd,
                            --                                  -( DAY(DATEADD(mm,
                            --                                  1, GETDATE()))
                            --                                  - 1 ),
                            --                                  DATEADD(mm, 0,
                            --                                  GETDATE())))
                            --AND DTACTIVEFROM > DATEADD(mm, -1,
                            --                           DATEADD(dd,
                            --                                  -( DAY(DATEADD(mm,
                            --                                  1, GETDATE()))
                            --                                  - 1 ),
                            --                                  DATEADD(mm, 0,
                            --                                  GETDATE())))
                ) v
                JOIN EDW_PREPROD.dbo.map_time mt_acctperiod ON v.Kalido_Date COLLATE database_default = mt_acctperiod.DAY_CODE
        WHERE   v.Rownum = 1
        ORDER BY 1

-- 2) insert the exceptions
        INSERT  INTO #EDW_TIRS_ROE
                SELECT  TIRS_CURRENCY_CODE ,
                        CURRENCY_NAME ,
                        K1CURRENCY_CODE ,
                        LATEST_RATES_FLG ,
                        EXCHANGE_RATE ,
                        K1PERIOD_OF_TIME
                FROM    #EDW_TIRS_ROE_EXCEPTIONS
	-- Tom Quinn 08/31/2013
                WHERE   TIRS_CURRENCY_CODE + K1CURRENCY_CODE
                        + CONVERT(VARCHAR(20), K1PERIOD_OF_TIME) COLLATE database_default NOT IN (
                        SELECT  TIRS_CURRENCY_CODE + K1CURRENCY_CODE
                                + CONVERT(VARCHAR(20), K1PERIOD_OF_TIME)
                        FROM    #EDW_TIRS_ROE )
 
 -- 3) update old records so they are not latest
        UPDATE  rr
        SET     LATEST_RATES_FLG = 'N'
        FROM    #EDW_TIRS_ROE rr
                INNER JOIN #EDW_TIRS_ROE_EXCEPTIONS re ON re.TIRS_CURRENCY_CODE = rr.TIRS_CURRENCY_CODE COLLATE database_default
                                                              AND re.K1PERIOD_OF_TIME_PRIOR = rr.K1PERIOD_OF_TIME
	
	-- add 2012/05 records
        INSERT  INTO #EDW_TIRS_ROE
                ( [TIRS_CURRENCY_CODE] ,
                  [CURRENCY_NAME] ,
                  [K1CURRENCY_CODE] ,
                  [LATEST_RATES_FLG] ,
                  [EXCHANGE_RATE] ,
                  [K1PERIOD_OF_TIME]
                )
                SELECT  *
                FROM    EDW_TIRS_ROE_DEV;

-- Neil Reilly Fix for missing currencies
        WITH    latestisos
                  AS ( SELECT   a.TIRS_CURRENCY_CODE ,
                                a.K1CURRENCY_CODE
                       FROM     #EDW_TIRS_ROE a
                                INNER JOIN ( SELECT TIRS_CURRENCY_CODE ,
                                                    MAX(K1PERIOD_OF_TIME) AS max_date
                                             FROM   #EDW_TIRS_ROE
                                             GROUP BY TIRS_CURRENCY_CODE
                                           ) ccys ON ccys.TIRS_CURRENCY_CODE = a.TIRS_CURRENCY_CODE
                                                     AND ccys.max_date = a.K1PERIOD_OF_TIME
                       WHERE    a.tirs_currency_code IN (
                                SELECT  TIRS_CURRENCY_CODE
                                FROM    #EDW_TIRS_ROE
                                GROUP BY TIRS_CURRENCY_CODE
                                HAVING  COUNT(DISTINCT K1CURRENCY_CODE) > 1 )
                     )
            UPDATE  #EDW_TIRS_ROE
            SET     K1CURRENCY_CODE = latestisos.k1currency_code
            FROM    latestisos
            WHERE   #EDW_TIRS_ROE.TIRS_CURRENCY_CODE = latestisos.tirs_currency_code;

        UPDATE  #EDW_TIRS_ROE
        SET     latest_rates_flg = 'N'
        WHERE   K1PERIOD_OF_TIME = '01-may-2012'
                AND TIRS_CURRENCY_CODE IN ( 'AED', 'BZD', 'DOP', 'IDR', 'JMD',
                                            'KRW' );

        INSERT  INTO #EDW_TIRS_ROE
                SELECT  tirs_currency_code ,
                        currency_name ,
                        k1currency_code ,
                        'N' ,
                        exchange_rate ,
                        '01-jun-2012'
                FROM    #EDW_TIRS_ROE
                WHERE   K1PERIOD_OF_TIME = '01-may-2012'
                        AND tirs_currency_code = 'TTD';

        INSERT  INTO #EDW_TIRS_ROE
                SELECT  tirs_currency_code ,
                        currency_name ,
                        k1currency_code ,
                        'N' ,
                        exchange_rate ,
                        '01-jul-2012'
                FROM    #EDW_TIRS_ROE
                WHERE   K1PERIOD_OF_TIME = '01-jun-2012'
                        AND tirs_currency_code IN ( 'HNL', 'VEF' );

        UPDATE  #EDW_TIRS_ROE
        SET     LATEST_RATES_FLG = 'N'
        WHERE   ( K1PERIOD_OF_TIME = '01-jun-2012'
                  OR K1PERIOD_OF_TIME = '01-may-2012'
                )
                AND tirs_currency_code IN ( 'HNL', 'VEF', 'TTD' );
            
            -- tq fix for usd
        UPDATE  #EDW_TIRS_ROE
        SET     LATEST_RATES_FLG = 'N'
        WHERE   TIRS_CURRENCY_CODE = 'USD'
                AND CURRENCY_NAME = 'US Dollars';

		MERGE dbo.EDW_TIRS_ROE t USING
		(SELECT TIRS_CURRENCY_CODE ,
               CURRENCY_NAME ,
               K1CURRENCY_CODE ,
               LATEST_RATES_FLG ,
               EXCHANGE_RATE ,
               K1PERIOD_OF_TIME FROM #EDW_TIRS_ROE WHERE K1PERIOD_OF_TIME > GETDATE() -15) AS s
			   ON (s.TIRS_CURRENCY_CODE = t.TIRS_CURRENCY_CODE AND s.K1PERIOD_OF_TIME = t.K1PERIOD_OF_TIME )
				WHEN MATCHED THEN UPDATE SET
				CURRENCY_NAME = s.CURRENCY_NAME ,
               K1CURRENCY_CODE = s.K1CURRENCY_CODE ,
               LATEST_RATES_FLG = s.LATEST_RATES_FLG ,
               EXCHANGE_RATE = s.EXCHANGE_RATE 
               WHEN NOT MATCHED THEN INSERT
			   (TIRS_CURRENCY_CODE ,
               CURRENCY_NAME ,
               K1CURRENCY_CODE ,
               LATEST_RATES_FLG ,
               EXCHANGE_RATE ,
               K1PERIOD_OF_TIME )
			   VALUES
			   (s.TIRS_CURRENCY_CODE ,
               s.CURRENCY_NAME ,
               s.K1CURRENCY_CODE ,
               s.LATEST_RATES_FLG ,
               s.EXCHANGE_RATE ,
               s.K1PERIOD_OF_TIME );	
						
                UPDATE  t
                SET     LATEST_RATES_FLG = 'N'
                FROM    EDW_TIRS_ROE t
                        JOIN #EDW_TIRS_ROE s ON s.TIRS_CURRENCY_CODE = t.TIRS_CURRENCY_CODE
                                                AND s.K1PERIOD_OF_TIME = t.K1PERIOD_OF_TIME; 

                UPDATE  t
                SET     LATEST_RATES_FLG = 'Y'
                FROM    EDW_TIRS_ROE t
                        JOIN ( SELECT   MAX(K1PERIOD_OF_TIME) AS K1PERIOD_OF_TIME ,
                                        TIRS_CURRENCY_CODE
                               FROM     dbo.EDW_TIRS_ROE
                               WHERE    K1PERIOD_OF_TIME < GETDATE() + 5
                               GROUP BY TIRS_CURRENCY_CODE
                             ) AS s ON s.TIRS_CURRENCY_CODE = t.TIRS_CURRENCY_CODE
                                       AND s.K1PERIOD_OF_TIME = t.K1PERIOD_OF_TIME; 
				
				
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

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
                ROLLBACK TRANSACTION;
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

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

