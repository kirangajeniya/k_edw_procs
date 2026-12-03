-- Database: Insight
-- Schema: dbo
-- Procedure: usp_load_exchange_rates

--DROP PROCEDURE [dbo].[usp_load_exchange_rates]
CREATE PROCEDURE [dbo].[usp_load_exchange_rates]
    (
      @ps_source_name VARCHAR(10)
    )
AS
 /*****************************************************************************
	**		Name:	dbo.usp_load_exchange_rates
	**		Desc:	This procedure loads the dbo.exchange_rates table
	**              in the Insight database.
	**          IS there only one source of data for exchange_rates?
	**
	**		Tables:  
	**			dbo.exchange_rates - the table being loaded.
  **
	**
	**		Date:		    Author:			       Description:
	**		----------	-----------------  ---------------------------------------
	**		05/20/2014	Robert Mc Gonigle  Initial version.
  **		05/28/2014	Robert Mc Gonigle  Added code to ensure this proc only executes
  **                                   once a month.
	**
	******************************************************************************/

  SET NOCOUNT ON
  SET ANSI_WARNINGS OFF 
  	
  DECLARE @v_process_name VARCHAR(100) ,
    @v_last_processed_event_id BIGINT ,
    @v_max_event_id BIGINT ,
    @v_process_start_datetime DATETIME ,
    @v_process_end_datetime DATETIME ,
    @v_data_datetime DATETIME ,
    @v_rows_processed BIGINT ,
    @v_user_message VARCHAR(8000) ,
    @v_error INT ,
    @v_error_severity INT ,
    @v_error_state INT ,
    @v_object_name VARCHAR(50) ,
    @v_work_to_do BIT = 0 ,
    @v_batch_key INT ,
	  @v_source_key INT ,
	  @insertCount int , 
	  @updateCount int , 
	  @deleteCount INT ,
	  @current_accounting_period_key INT = NULL ,
	  @v_last_run_accounting_period INT = NULL;
  				
  SET @v_error = 0
  SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
      + OBJECT_NAME(@@PROCID)
  SET @v_rows_processed = 0
  SET @v_process_start_datetime = CURRENT_TIMESTAMP

  -- This section of code calls a function (in the etl database)
  -- which will tell us if there is work to do for this stored proc and source (passed in as a parameter).
  -- What this function is checking for is that
  -- any code on which THIS proc is dependent on has executed more recently than this proc.
  -- To force an execution of this proc, we can set the data_datetime to be a date
  -- before that stored for the code on which this proc is dependent.
  -- Note that leaving the data_datetime value NULL for this proc will not work.
  SELECT  @v_work_to_do = work_to_do ,
          @v_data_datetime = data_datetime
  FROM    etl.dbo.check_dependencies(@v_process_name, @ps_source_name)

  EXEC etl.dbo.get_batch_key @v_process_name, @ps_source_name,
      @ps_batch_key = @v_batch_key OUTPUT
   
  -- Execute some dynamic SQL to get the current accounting period ID.
  -- We will use this ID to determine if we should execute or not.
  -- This proc should only run once a month.
  -- Modularise this code block into a function that returns the current accounting period?
  DECLARE @vs_current_ap_query NVARCHAR(MAX) = 'SELECT @x = accounting_period_key     
													    FROM Insight.dbo.accounting_periods
													    WHERE is_current_' + @ps_source_name + '_period = 1'

  EXEC sp_executesql @vs_current_ap_query, N'@x int out', @current_accounting_period_key OUT

-- Get the ID of the last accounting period in which this proc executed from the etl controller table.	
	SELECT @v_last_run_accounting_period = ISNULL(max_processed_event_id, 0)
	FROM etl.dbo.etl_controller
	WHERE process_name = @v_process_name
	
  -- Evaluate if the proc should run	
	-- We only want to execute if the current accounting period is greater than the accounting period
	-- in which this proc last executed.  
  IF ( @v_work_to_do = 1 AND (@current_accounting_period_key > @v_last_run_accounting_period))
  BEGIN

    BEGIN TRY 

      BEGIN TRANSACTION 		


      DECLARE @Runtime datetime = GETDATE()
      DECLARE @USDCurrencyKey smallint

      --SELECT * FROM insight.dbo.iso_currencies

      -- All exchange rates will have USD as the 'to' currency
      SELECT @USDCurrencyKey = MAX(iso_currency_key) FROM insight.dbo.iso_currencies WHERE iso_currency_code = 'USD' COLLATE database_default

      --PRINT @USDCurrencyKey

      IF EXISTS ( SELECT * FROM tempdb.dbo.sysobjects WHERE id = object_id('tempdb.dbo.#MergeOutput') )
        DROP TABLE #MergeOutput

      --Create a temporary table to hold the output of our MERGE.
      CREATE TABLE #MergeOutput
      --DECLARE @MergeOutput TABLE
      (
        mergeAction varchar(10) NULL,
        accounting_period_key smallint NOT NULL,
        from_iso_currency_key smallint NOT NULL,
        to_iso_currency_key smallint NOT NULL,
        exchange_rate decimal (15,8) NOT NULL
      --insert_datetime DATETIME DEFAULT GETDATE() ,
      --start_datetime datetime NULL,
      --end_datetime datetime NULL,
      --modify_datetime DATETIME ,
      --inserted_by VARCHAR(50) NULL
      );

      -- Use a common table expression to limit the target table to just the current rows
      WITH targetCTE (accounting_period_key, from_iso_currency_key, to_iso_currency_key, exchange_rate
      , insert_datetime, start_datetime, end_datetime, modify_datetime, inserted_by)
      AS (SELECT accounting_period_key, from_iso_currency_key, to_iso_currency_key, exchange_rate
      , insert_datetime, start_datetime, end_datetime, modify_datetime, inserted_by
      FROM dbo.exchange_rates
      WHERE end_datetime IS NULL
      )
             
     -- Start of the MERGE proper
     MERGE targetCTE AS dest
       USING 
       ( 
         SELECT DISTINCT 
           a.accounting_period_key, c.iso_currency_key AS from_iso_currency_key
         , @USDCurrencyKey AS to_iso_currency_key
         , edw_Ex.EXCHANGE_RATE AS exchange_rate
         FROM EDW_PREPROD.dbo.EDW_TIRS_ROE edw_Ex with (nolock)
         INNER JOIN insight.dbo.iso_currencies c ON c.iso_currency_code = edw_Ex.tirs_currency_code COLLATE database_default
         INNER JOIN insight.dbo.accounting_periods a ON edw_Ex.k1period_of_time = a.accounting_period_start_date
         WHERE 1 = 1
         AND edw_Ex.K1PERIOD_OF_TIME > '2010-01-01'             -- unsure of the reason why this start date is used - lack of prior data?
       ) AS src
     ON dest.accounting_period_key = src.accounting_period_key  -- time
     AND dest.from_iso_currency_key = src.from_iso_currency_key  -- currency
     WHEN MATCHED                                                -- time and currency match
       AND (dest.exchange_rate != src.exchange_rate)             -- but exchange rate doesn't...
     THEN UPDATE SET end_datetime = @Runtime, modify_datetime = @Runtime   -- mark this record as expired, we'll insert a new one later
     WHEN NOT MATCHED BY TARGET   -- row exists in source but not in target
     THEN INSERT (accounting_period_key
       , from_iso_currency_key
       , to_iso_currency_key
       , exchange_rate
       , insert_datetime
       , start_datetime
       , end_datetime
       , modify_datetime
       , inserted_by)
       VALUES ( src.accounting_period_key
       , src.from_iso_currency_key
       , src.to_iso_currency_key
       , src.exchange_rate
       , @Runtime
       , @Runtime
       , NULL
       , @Runtime 
       , CAST(CURRENT_USER AS VARCHAR(50)))
       
      --WHEN NOT MATCHED BY SOURCE   -- row exists in target but not in source
      --THEN UPDATE SET end_datetime = @Runtime, modify_datetime = @Runtime   -- mark this record as expired, we'll insert a new one later

     --Output of the MERGE.  
     OUTPUT $Action AS MergeAction,
       src.accounting_period_key
     , src.from_iso_currency_key
     , src.to_iso_currency_key
     , src.exchange_rate
     INTO #MergeOutput;

     -- INSERT any records that have changed, these will have been marked as expired in the MERGE proper
     INSERT INTO dbo.exchange_rates
             ( accounting_period_key,
               from_iso_currency_key,
               to_iso_currency_key,
               exchange_rate,
               insert_datetime,
               start_datetime,
               end_datetime,
               modify_datetime,
               inserted_by
             )
     SELECT accounting_period_key
       , from_iso_currency_key
       , to_iso_currency_key
       , exchange_rate
       , @Runtime AS insert_datetime
       , @Runtime AS start_datetime
       , NULL AS end_datetime
       , @Runtime AS modify_datetime
       , CAST(CURRENT_USER AS VARCHAR(50)) AS inserted_by            
     FROM #MergeOutput src
     WHERE MergeAction = 'UPDATE'
     AND accounting_period_key IS NOT NULL
     AND from_iso_currency_key IS NOT NULL

    --SELECT * FROM #MergeOutput src
              
      -- Get counts
     SELECT    @insertcount=[INSERT]
     ,        @updatecount=[UPDATE]
     ,        @deletecount=[DELETE]
     FROM    (
		     SELECT    mergeAction,1 rows
		     FROM      #MergeOutput
		     )p
     pivot
     (
	     count(rows)
     FOR    mergeAction IN 
     (    [INSERT], [UPDATE], [DELETE])
     ) as pvt
     ; 

    /*Gather info for etl_controller*/
    	
    SELECT  @v_rows_processed = @insertcount + @updatecount + @deletecount

    SET @v_last_processed_event_id = SCOPE_IDENTITY()
    SET @v_process_end_datetime = CURRENT_TIMESTAMP
    --
    --After a successful execution of this proc, we'll want to log the accounting period in
    -- which we ran to the etl_controller table. The accounting period will be logged in the
    -- max_processed_event_id column.
    -- 
    -- When this proc is next called, we will check this value and only execute if we are in
    -- accounting period greater than that logged in the etl_controller table.
    --
    -- Here, we are setting the @v_max_event_id to @pi_accounting_period_key. This variable
    -- gets written to the log in the next step.
    SELECT  @v_max_event_id = ISNULL(@current_accounting_period_key,
                                         @v_max_event_id)
                                        

/*Update etl_controller:*/
           
    EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
        @pn_rows_processed = @v_rows_processed,
        @pdt_data_datetime = @v_data_datetime,
        @pdt_process_start_datetime = @v_process_start_datetime,
        @pdt_process_end_datetime = @v_process_end_datetime,
        @pn_error_number = @v_error, @ps_comment = NULL,
        @pn_max_processed_event_id = @v_max_event_id,
        @ps_parameter = @ps_source_name										
			

      COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH

        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading dbo.underwriting_activity_daily between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR)
            + ' and ' + CAST(@v_max_event_id AS VARCHAR) + '.'

/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id,
            @ps_parameter = @ps_source_name	
    
/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name,
            @user_message = @v_user_message, @status = 0,
            @remedy = 'Contact EDW team'

/* Log failed batch group to [ETL].[dbo].[etl_group_batches] */
        EXEC [ETL].[dbo].[etl_batch_close] @ps_process_name = @v_process_name,
            @ps_group_name = NULL, 
	    @ps_batch_group_name = NULL, 
	    @ps_parameter = @ps_source_name
	
/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE();
        SET @v_error_severity = ERROR_SEVERITY();
        SET @v_error_state = ERROR_STATE();

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH

  END

