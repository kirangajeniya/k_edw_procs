-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_TIME_PERIOD


CREATE PROCEDURE dbo.usp_load_LOOKUP_TIME_PERIOD
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_TIME_PERIOD
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_TIME_PERIOD.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		02/09/2016	Kevin Broderick		Create lookup as requested by COT for reporting.
	**		01/26/2018	Chris OToole		Add GENIUS dates/Periods
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

	/* select * from EDW_PREPROD.dbo.LOOKUP_TIME_PERIOD */
	/* exec dbo.usp_load_LOOKUP_TIME_PERIOD */
    BEGIN TRY 

        BEGIN TRANSACTION

		TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_TIME_PERIOD

		;WITH PeriodDatesRange
				AS ( SELECT * ,
							ROW_NUMBER() OVER ( ORDER BY reportingmonth ) counter ,
							DATEADD(hh, -52, GETDATE()) dateadder
					 FROM   [EDW_PREPROD].dbo.LOOKUP_MONTH_END),
			  PeriodDates
				AS ( SELECT 'CorrectPeriod' AS [KEY] ,
							LaterDate.reportingmonth AS Period ,
							DATEADD(dd, 1, EarlierDate.CloseDate) EarlierDate ,
							LaterDate.CloseDate LaterDate ,
							DATEADD(hh, -28, GETDATE()) testingDateTime
					 FROM   PeriodDatesRange LaterDate
					 INNER JOIN PeriodDatesRange EarlierDate
							ON LaterDate.counter = EarlierDate.counter + 1),
			  datesView
				AS ( 
						/* Periods */ SELECT  '9999-12-31 03:00:00.000' AS JoinDate ,
											  K1PERIOD_OF_TIME AS JoinAPDate,
											  00000000 AS JoinDateGenius,
											  REPLACE([MONTH_CODE], 'M', '/') AS JoinPeriod ,
											  REPLACE([MONTH_CODE], 'M', '/') COLLATE SQL_Latin1_General_CP1_CI_AS AS JoinPeriod_CP1_CI_AS ,
											  CASE WHEN [MONTH_CODE] BETWEEN '1901/01'AND '2999/12' THEN CAST(CAST(REPLACE([MONTH_CODE], 'M', '') AS INT)-190000 AS VARCHAR(5)) COLLATE SQL_Latin1_General_CP1_CI_AS ELSE 'NULL'END AS JoinPeriodGenius ,
											  REPLACE([MONTH_CODE], 'M', '0') AS JOINSUNPERIOD_CP1_CI_AS ,
											  REPLACE([MONTH_CODE], 'M', '0') AS SUNPERIOD ,
											  REPLACE([MONTH_CODE], 'M', '/') AS PERIOD ,
														   REPLACE([MONTH_CODE], 'M', '/') AS YEAR_MONTH ,
											  MAP_TIME_ACCOUNTING_PERIOD.*
									  FROM    [EDW_PREPROD].DBO.MAP_TIME AS MAP_TIME_ACCOUNTING_PERIOD
									  WHERE   1 = 1
											  AND DAY_ = '$NOOID'
											  AND MONTH_ <> '$NOOID'
					 UNION ALL
					/* days*/
					 SELECT K2PERIOD_OF_TIME AS JoinDate ,
					 '9999-12-31 03:00:00.000' AS JoinAPDate ,
					 DATEPART(Year,K2PERIOD_OF_TIME)*10000 -19000000 + DATEPART(Month,K2PERIOD_OF_TIME)*100 + DATEPART(DAY,K2PERIOD_OF_TIME) AS JoinDateGenius,
							'-9999' AS JoinPeriod ,
							'-9999'  COLLATE SQL_Latin1_General_CP1_CI_AS AS JoinPeriod_CP1_CI_AS ,
							'-9999'  COLLATE SQL_Latin1_General_CP1_CI_AS AS JoinPeriodGenius ,
							'-9999'   COLLATE SQL_Latin1_General_CP1_CI_AS AS JOINSUNPERIOD_CP1_CI_AS ,
							COALESCE(REPLACE(periodDates.Period, '/', '0'),
									 REPLACE([MONTH_CODE], 'M', '0')) AS SUNPERIOD ,
							COALESCE(periodDates.Period,
									 REPLACE([MONTH_CODE], 'M', '/')) AS PERIOD ,
								   REPLACE([MONTH_CODE], 'M', '/') AS YEAR_MONTH ,
							MAP_TIME_ACCOUNTING_PERIOD.*
                           
					 FROM   [EDW_PREPROD].DBO.MAP_TIME AS MAP_TIME_ACCOUNTING_PERIOD
					 LEFT OUTER JOIN PeriodDates
							ON K2PERIOD_OF_TIME BETWEEN PeriodDates.EarlierDate
												AND     PeriodDates.Laterdate
					 WHERE  1 = 1
							AND DAY_ <> '$NOOID' )
  
		  INSERT INTO [dbo].[LOOKUP_TIME_PERIOD](
[ID_NUM] ,
[JoinDate] ,
[JoinAPDate] ,
[JoinPeriod] ,
[JoinPeriod_CP1_CI_AS] ,
[JOINSUNPERIOD_CP1_CI_AS],
[SUNPERIOD],
[PERIOD] ,
[YEAR_MONTH] ,
[BE_ID] ,
[START_DATE] ,
[END_DATE] ,
[DAY_OF_MONTH],
[DAY_OF_MONTH_NAME] ,
[DAY_OF_MONTH_CODE] ,
[MONTH_OF_YEAR] ,
[MONTH_OF_YEAR_NAME] ,
[MONTH_OF_YEAR_CODE] ,
[QUARTER_OF_YEAR] ,
[QUARTER_OF_YEAR_NAME] ,
[QUARTER_OF_YEAR_CODE],
[YEAR_] ,
[YEAR__NAME] ,
[YEAR_CODE] ,
[K0PERIOD_OF_TIME] ,
[K0PERIOD_OF_TIME_1],
[QUARTER] ,
[QUARTER_NAME],
[QUARTER_CODE] ,
[PERIOD_OF_TIME],
[PERIOD_OF_TIME_1] ,
[MONTH_],
[MONTH__NAME] ,
[MONTH_CODE] ,
[K1PERIOD_OF_TIME] ,
[K1PERIOD_OF_TIME_1],
[DAY_] ,
[DAY__NAME],
[DAY_CODE] ,
[K2PERIOD_OF_TIME] ,
[K2PERIOD_OF_TIME_1] ,
[YTD] ,
[YTD_NAME] ,
[YEAR_TO_DATE_CODE] ,
[DAY_OF_WEEK] ,
[DAY_OF_WEEK_NAME] ,
[DAY_OF_WEEK_CODE] ,
[JoinDateGenius],
[JoinPeriodGenius] )

SELECT  ROW_NUMBER() OVER ( ORDER BY joinPeriod, JoinDate ) AS ID_NUM ,
				   [JoinDate] ,
[JoinAPDate] ,
[JoinPeriod] ,
[JoinPeriod_CP1_CI_AS] ,
[JOINSUNPERIOD_CP1_CI_AS],
[SUNPERIOD],
[PERIOD] ,
[YEAR_MONTH] ,
[BE_ID] ,
[START_DATE] ,
[END_DATE] ,
[DAY_OF_MONTH],
[DAY_OF_MONTH_NAME] ,
[DAY_OF_MONTH_CODE] ,
[MONTH_OF_YEAR] ,
[MONTH_OF_YEAR_NAME] ,
[MONTH_OF_YEAR_CODE] ,
[QUARTER_OF_YEAR] ,
[QUARTER_OF_YEAR_NAME] ,
[QUARTER_OF_YEAR_CODE],
[YEAR_] ,
[YEAR__NAME] ,
[YEAR_CODE] ,
[K0PERIOD_OF_TIME] ,
[K0PERIOD_OF_TIME_1],
[QUARTER] ,
[QUARTER_NAME],
[QUARTER_CODE] ,
[PERIOD_OF_TIME],
[PERIOD_OF_TIME_1] ,
[MONTH_],
[MONTH__NAME] ,
[MONTH_CODE] ,
[K1PERIOD_OF_TIME] ,
[K1PERIOD_OF_TIME_1],
[DAY_] ,
[DAY__NAME],
[DAY_CODE] ,
[K2PERIOD_OF_TIME] ,
[K2PERIOD_OF_TIME_1] ,
[YTD] ,
[YTD_NAME] ,
[YEAR_TO_DATE_CODE] ,
[DAY_OF_WEEK] ,
[DAY_OF_WEEK_NAME] ,
[DAY_OF_WEEK_CODE] ,
[JoinDateGenius]  ,
[JoinPeriodGenius] 
		  FROM    datesView  ORDER BY joinPeriod,Joindate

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

