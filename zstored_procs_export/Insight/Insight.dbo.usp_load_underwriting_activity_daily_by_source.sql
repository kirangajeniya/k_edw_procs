-- Database: Insight
-- Schema: dbo
-- Procedure: usp_load_underwriting_activity_daily_by_source

--DROP PROCEDURE [dbo].[usp_load_underwriting_activity_daily_by_source]
CREATE PROCEDURE [dbo].[usp_load_underwriting_activity_daily_by_source]
    (
      @ps_source_name VARCHAR(10)
    )
AS
 /*****************************************************************************
	**		Name:	dbo.usp_load_underwriting_activity_daily_by_source
	**		Desc:	This procedure loads the dbo.underwriting_activity_daily table
	**              in the Insight database.
	**              Currently this SP only handles OPENBOX data as that is all that
	**              is available.
	**
	**		Tables:  
	**			dbo.underwriting_activity_daily - the table being loaded.
  **
	**
	**		Date:		Author:			   Description:
	**		----------	-----------------  ---------------------------------------
	**		04/10/2014	Robert Mc Gonigle  Initial version.
  **		04/14/2014	Robert Mc Gonigle  Added policy_section_key.
  **		04/16/2014	Robert Mc Gonigle  Corrected structure of MergeOutput table.
	**		05/01/2014	Robert Mc Gonigle  Changed adjusted_accounting_period_key to
	**                                   adjusted_transaction_day_key to reflect its usage.
  **		06/03/2014	Robert Mc Gonigle  Renamed and removed debug code.
  **                                   Added transaction_type_mapping_key. Kanban #993.
  **		06/04/2014	Robert Mc Gonigle  Revised MERGE so that only new or modified
  **                                   mapping rows are present as 'source' records.
	**		06/17/2014	Robert Mc Gonigle  Putting accounting_period_key and adjusted_accounting_period_key
	**                                   back in, taking adjusted_transaction_day_key out.
	**                                   Kanban #1079. AccuRev 734. INC0158496, CCB #3655.  
	**                                   Also removed the 'actual' part of the brokerage_amount column names.	
	**		06/18/2014	Robert Mc Gonigle  Added commission_amount_original and commission_amount_USD columns.
	**                                   Replaced the 'actual' part of the ceded_miscellaneous_actual_USD column
	**                                   with 'amount' to be consistent with ceded_miscellaneous_amount_original.	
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
	  @deleteCount int;
  				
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

  IF ( @v_work_to_do = 1 ) 
  BEGIN

    BEGIN TRY 

      BEGIN TRANSACTION 		
  		
        --DECLARE @vn_source_key INT 

		  --SELECT  @vn_source_key = source_key
          --FROM    INSIGHT..sources
          --WHERE   source_name = @ps_source_name;

      DECLARE @ExistingRowCount INT = 0
      DECLARE @Runtime datetime = GETDATE()

      -- Get the number of rows in the existing table.
      SELECT @ExistingRowCount = COUNT(*) FROM dbo.underwriting_activity_daily 
      
      -- If the table is currently empty, we'll get all the records from the mapping layer
      -- by setting the data_datetime to 1900
      IF (@ExistingRowCount = 0)
        SET @v_data_datetime = '1900-01-01 00:00:01'

      IF EXISTS ( SELECT * 
                  FROM tempdb.dbo.sysobjects 
                  WHERE id = object_id('tempdb.dbo.#totals') )
        DROP TABLE #totals
        
      --DECLARE @totals TABLE
      CREATE TABLE #totals
      (
        raw_underwriting_transaction_key BIGINT NOT NULL,
        transaction_day_key int NULL,
        exchange_rate decimal(10, 6) NULL,
        gross_premium_ORIG money NULL,
        tax_ORIG money NULL,
        brokerage_ORIG money NULL,
        commission_ORIG money NULL,
        miscellaneous_ORIG money NULL,
        net_premium_ORIG money NULL,
        gross_premium_USD money NULL,
        tax_USD money NULL,
        brokerage_USD money NULL,
        commission_USD money NULL,
        miscellaneous_USD money NULL,
        net_premium_USD money NULL,
        is_original BIT NOT NULL,
        is_reversal BIT NOT NULL
      )

      /* We create and populate a temporary table (totals) for/with the monetary policy values*/
     INSERT INTO #totals
     SELECT raw_underwriting_transaction_key
     , transaction_day_key
     , exchange_rate
     --pivoted columns - note calculations (transforms, business rules)
     , ISNULL([PREMIUM],0) AS gross_premium_ORIG
     , ISNULL([TAX],0) AS tax_ORIG
     , ISNULL([BROKERAGE],0) AS brokerage_ORIG
     , ISNULL([COMMISSION],0) AS commission_ORIG
     , ISNULL([MISCELLANEOUS],0) AS miscellaneous_ORIG
     , (ISNULL([PREMIUM],0) + ISNULL([TAX],0) + ISNULL([BROKERAGE],0) + ISNULL([COMMISSION],0) + ISNULL([MISCELLANEOUS],0)) AS net_premium_ORIG
     , ISNULL([PREMIUM],0)/exchange_rate AS gross_premium_USD
     , ISNULL([TAX],0)/exchange_rate AS tax_USD
     , ISNULL([BROKERAGE],0)/exchange_rate AS brokerage_USD
     , ISNULL([COMMISSION],0)/exchange_rate AS commission_USD
     , ISNULL([MISCELLANEOUS],0)/exchange_rate AS miscellaneous_USD
     , (ISNULL([PREMIUM],0) + ISNULL([TAX],0) + ISNULL([BROKERAGE],0) + ISNULL([COMMISSION],0) + ISNULL([MISCELLANEOUS],0))/exchange_rate AS net_premium_USD
     , is_original
     , is_reversal
     FROM 
     -- pivot the transaction values into columns based on the transaction type
     (SELECT t.raw_underwriting_transaction_key
           , t.transaction_day_key
           , t.exchange_rate
           , t.transaction_amount
           , tt.transaction_type_group
           , t.is_original
           , t.is_reversal
      FROM mapping.openbox_underwriting_transactions t
      INNER JOIN mapping.transaction_types tt
       ON t.transaction_type_mapping_key = tt.transaction_type_mapping_key
     ) as s
     PIVOT
     (SUM (transaction_amount) FOR transaction_type_group IN ([PREMIUM], [TAX], [BROKERAGE], [COMMISSION], [MISCELLANEOUS])) AS t


     IF EXISTS ( SELECT * 
                 FROM tempdb.dbo.sysobjects 
                 WHERE id = object_id('tempdb.dbo.#MergeOutput') )
       DROP TABLE #MergeOutput
          
     --Create a temporary table to hold the output of our MERGE.
     CREATE TABLE #MergeOutput
     --DECLARE @MergeOutput TABLE
     (
       mergeAction varchar(10) NULL,
       raw_underwriting_transaction_key BIGINT NOT NULL,
       source_key TINYINT NOT NULL, 
       transaction_day_key int NULL,
       transaction_date datetime NULL,
       accounting_period_key int NULL,
       adjusted_accounting_period_key int NULL,
       policy_key int NULL,
       policy_mapping_key int NULL,
       policy_section_key int NULL,
       policy_section_mapping_key int NULL,
       policy_section_detail_key int NOT NULL,  
       policy_section_detail_mapping_key int NULL,
       coverage_key INT NULL,
       coverage_mapping_key INT NULL, 
       ceded_policy_mapping_key int NULL,
       ceded_policy_participant_links_key int NULL,
       audit_number INT NULL,
       transaction_reference VARCHAR(50) NULL,
       is_actual BIT NOT NULL,
       is_estimate BIT NOT NULL,
       is_original BIT NOT NULL,
       is_reversal BIT NOT NULL, 
       transaction_type_key INT NULL,
       transaction_type_mapping_key SMALLINT NULL,
       premium_amount_original money NULL,
       premium_amount_USD money NULL,
       net_premium_amount_original money NULL,
       net_premium_amount_USD money NULL,
       tax_amount_original money NULL,
       tax_amount_USD money NULL,
       brokerage_amount_original money NULL,
       brokerage_amount_USD money NULL,
       miscellaneous_amount_original money NULL,
       miscellaneous_amount_USD money NULL,
       estimated_signed_line_percentage numeric(18, 8) NULL,
       actual_signed_line_percentage decimal(15, 8) NULL,
       premium_100_amount_original money NULL,
       premium_100_amount_USD money NULL,
       net_premium_100_amount_original money NULL,
       net_premium_100_amount_USD money NULL,
       net_premium_amount_CNV money NULL,
       premium_amount_CNV money NULL,
       iso_currency_key int NULL,
       exchange_rate decimal(10, 6) NULL,
       underwriting_year smallint NULL,
       ceded_premium_amount_original money NULL,
       ceded_premium_amount_USD money NULL,
       ceded_tax_amount_original money NULL,
       ceded_tax_amount_USD money NULL,
       ceded_brokerage_amount_original money NULL,
       ceded_brokerage_amount_USD money NULL,
       ceded_miscellaneous_amount_original money NULL,
       ceded_miscellaneous_amount_USD money NULL,
       commission_amount_original money NULL,
       commission_amount_USD money NULL,
       insert_datetime DATETIME NOT NULL, 
       start_datetime DATETIME NOT NULL,
       end_datetime DATETIME NOT NULL,
       start_day_key INT NOT NULL,
       end_day_key INT NULL
     );


     -- Start of the MERGE proper
     MERGE dbo.underwriting_activity_daily AS dest
       USING 
       ( 
         SELECT DISTINCT t.raw_underwriting_transaction_key
         , t.source_key
         , t.transaction_day_key
         , d.sql_date AS transaction_date
         , t.accounting_period_key AS accounting_period_key
         , t.adjusted_accounting_period_key AS adjusted_accounting_period_key
         , pol.policy_key
         , t.policy_mapping_key
         , psec.policy_section_key
         , t.policy_section_mapping_key
         , pdet.policy_section_detail_key
         , t.policy_section_detail_mapping_key
         , ISNULL(NULL, -4) coverage_key
         , t.coverage_mapping_key
         , 0 AS ceded_policy_mapping_key                                         -- TBD
         , 0 AS ceded_policy_participant_links_key                         -- TBD
         , 0 AS audit_number                                                                   -- Genius only???
         , 'SOURCE FOR THIS COLUMN TBD' AS transaction_reference
         , ISNULL(t.is_actual, 0) AS is_actual  -- destination column does not accept NULLs...
         , ISNULL(t.is_estimate, 0) AS is_estimate  -- destination column does not accept NULLs...
         , ISNULL(t.is_original, 0) AS is_original  -- destination column does not accept NULLs...
         , ISNULL(t.is_reversal, 0) AS is_reversal  -- destination column does not accept NULLs...
         , ISNULL(tt2.transaction_type_key, -4) AS transaction_type_key
         , t.transaction_type_mapping_key AS transaction_type_mapping_key
         , tot.gross_premium_orig AS premium_amount_original
         , tot.gross_premium_USD AS premium_amount_USD
         , tot.net_premium_orig AS net_premium_amount_original
         , tot.net_premium_USD AS net_premium_amount_USD
         , tot.tax_ORIG AS tax_amount_original
         , tot.tax_USD AS tax_amount_USD
         , tot.brokerage_ORIG AS brokerage_amount_original
         , tot.brokerage_USD AS brokerage_amount_USD
         , tot.miscellaneous_ORIG AS miscellaneous_amount_original
         , tot.miscellaneous_USD AS miscellaneous_amount_USD
         , tot.commission_ORIG AS commission_amount_original
         , tot.commission_USD AS commission_amount_USD
         , t.estimated_signed_line_percentage
         , 0 AS actual_signed_line_percentage
         , 0 AS premium_100_amount_original
         , 0 AS premium_100_amount_USD
         , 0 AS net_premium_100_amount_original
         , 0 AS net_premium_100_amount_USD
         , 0 AS net_premium_amount_CNV
         , 0 AS premium_amount_CNV
         , ISNULL(cc.iso_currency_key, -4) iso_currency_key
         , t.exchange_rate
         , pol.underwriting_year
         , 0 AS ceded_premium_amount_original
         , 0 AS ceded_premium_amount_USD
         , 0 AS ceded_tax_amount_original
         , 0 AS ceded_tax_amount_USD
         , 0 AS ceded_brokerage_amount_original
         , 0 AS ceded_brokerage_amount_USD
         , 0 AS ceded_miscellaneous_amount_original
         , 0 AS ceded_miscellaneous_amount_USD
         , t.insert_datetime
         , t.start_datetime
         , ISNULL(t.end_datetime, CONVERT(datetime, '9999-12-31 23:59:59.997')) AS end_datetime
         , t.start_day_key
         , t.end_day_key
         FROM mapping.openbox_underwriting_transactions t
         INNER JOIN dbo.policies pol ON t.policy_mapping_key = pol.policy_mapping_key
         INNER JOIN dbo.policy_sections psec ON t.policy_section_mapping_key = psec.policy_section_mapping_key
         INNER JOIN dbo.policy_section_details pdet ON t.policy_section_detail_mapping_key = pdet.policy_section_detail_mapping_key
         INNER JOIN mapping.transaction_types tt1 ON t.transaction_type_mapping_key = tt1.transaction_type_mapping_key
         LEFT JOIN mapping.transaction_types tt2 ON tt1.transaction_type_key = tt2.transaction_type_key
         INNER JOIN mapping.currencies cc ON t.currency_mapping_key = cc.currency_mapping_key
         INNER JOIN #totals tot ON t.raw_underwriting_transaction_key = tot.raw_underwriting_transaction_key
         INNER JOIN dbo.day d ON d.day_key = t.transaction_day_key
         WHERE t.insert_datetime >= @v_data_datetime OR t.modify_datetime >= @v_data_datetime
       ) AS src
     
     ON dest.raw_underwriting_transaction_key = src.raw_underwriting_transaction_key   
     WHEN MATCHED
     THEN UPDATE SET [end_datetime] = @Runtime
     WHEN NOT MATCHED BY TARGET   -- row exists in source but not in target
     THEN INSERT (raw_underwriting_transaction_key
       , source_key
       , transaction_day_key
       , transaction_date
       , accounting_period_key
       , adjusted_accounting_period_key
       , policy_key
       , policy_mapping_key
       , policy_section_key
       , policy_section_mapping_key
       , policy_section_detail_key
       , policy_section_detail_mapping_key
       , coverage_key
       , coverage_mapping_key
       , ceded_policy_mapping_key
       , ceded_policy_participant_links_key
       , audit_number
       , transaction_reference
       , is_actual
       , is_estimate
       , is_original
       , is_reversal
       , transaction_type_key
       , transaction_type_mapping_key
       , premium_amount_original
       , premium_amount_USD
       , net_premium_amount_original
       , net_premium_amount_USD
       , tax_amount_original
       , tax_amount_USD
       , brokerage_amount_original
       , brokerage_amount_USD
       , miscellaneous_amount_original
       , miscellaneous_amount_USD
       , estimated_signed_line_percentage
       , actual_signed_line_percentage
       , premium_100_amount_original
       , premium_100_amount_USD
       , net_premium_100_amount_original
       , net_premium_100_amount_USD
       , net_premium_amount_CNV
       , premium_amount_CNV
       , iso_currency_key
       , exchange_rate
       , underwriting_year
       , ceded_premium_amount_original
       , ceded_premium_amount_USD
       , ceded_tax_amount_original
       , ceded_tax_amount_USD
       , ceded_brokerage_amount_original
       , ceded_brokerage_amount_USD
       , ceded_miscellaneous_amount_original
       , ceded_miscellaneous_amount_USD
       , commission_amount_original
       , commission_amount_USD
       , insert_datetime
       , start_datetime
       , end_datetime
       , start_day_key
       , end_day_key)
       VALUES ( src.raw_underwriting_transaction_key
       , src.source_key
       , src.transaction_day_key
       , src.transaction_date
       , src.accounting_period_key
       , src.adjusted_accounting_period_key       
       , src.policy_key
       , src.policy_mapping_key
       , src.policy_section_key
       , src.policy_section_mapping_key
       , src.policy_section_detail_key
       , src.policy_section_detail_mapping_key
       , src.coverage_key
       , src.coverage_mapping_key
       , src.ceded_policy_mapping_key
       , src.ceded_policy_participant_links_key
       , src.audit_number
       , src.transaction_reference
       , src.is_actual
       , src.is_estimate
       , src.is_original
       , src.is_reversal
       , src.transaction_type_key
       , src.transaction_type_mapping_key
       , src.premium_amount_original
       , src.premium_amount_USD
       , src.net_premium_amount_original
       , src.net_premium_amount_USD
       , src.tax_amount_original
       , src.tax_amount_USD
       , src.brokerage_amount_original
       , src.brokerage_amount_USD
       , src.miscellaneous_amount_original
       , src.miscellaneous_amount_USD
       , src.estimated_signed_line_percentage
       , src.actual_signed_line_percentage
       , src.premium_100_amount_original
       , src.premium_100_amount_USD
       , src.net_premium_100_amount_original
       , src.net_premium_100_amount_USD
       , src.net_premium_amount_CNV
       , src.premium_amount_CNV
       , src.iso_currency_key
       , src.exchange_rate
       , src.underwriting_year
       , src.ceded_premium_amount_original
       , src.ceded_premium_amount_USD
       , src.ceded_tax_amount_original
       , src.ceded_tax_amount_USD
       , src.ceded_brokerage_amount_original
       , src.ceded_brokerage_amount_USD
       , src.ceded_miscellaneous_amount_original
       , src.ceded_miscellaneous_amount_USD
       , src.commission_amount_original
       , src.commission_amount_USD       
       , src.insert_datetime
       , src.start_datetime
       , src.end_datetime
       , src.start_day_key
       , src.end_day_key)

     --Output of the MERGE.  
     OUTPUT $Action AS MergeAction,
       src.raw_underwriting_transaction_key
     , src.source_key
     , src.transaction_day_key
     , src.transaction_date
     , src.accounting_period_key
     , src.adjusted_accounting_period_key
     , src.policy_key
     , src.policy_mapping_key
     , src.policy_section_key
     , src.policy_section_mapping_key
     , src.policy_section_detail_key
     , src.policy_section_detail_mapping_key
     , src.coverage_key
     , src.coverage_mapping_key
     , src.ceded_policy_mapping_key
     , src.ceded_policy_participant_links_key
     , src.audit_number
     , src.transaction_reference
     , src.is_actual
     , src.is_estimate
     , src.is_original
     , src.is_reversal
     , src.transaction_type_key
     , src.transaction_type_mapping_key
     , src.premium_amount_original
     , src.premium_amount_USD
     , src.net_premium_amount_original
     , src.net_premium_amount_USD
     , src.tax_amount_original
     , src.tax_amount_USD
     , src.brokerage_amount_original
     , src.brokerage_amount_USD
     , src.miscellaneous_amount_original
     , src.miscellaneous_amount_USD
     , src.estimated_signed_line_percentage
     , src.actual_signed_line_percentage
     , src.premium_100_amount_original
     , src.premium_100_amount_USD
     , src.net_premium_100_amount_original
     , src.net_premium_100_amount_USD
     , src.net_premium_amount_CNV
     , src.premium_amount_CNV
     , src.iso_currency_key
     , src.exchange_rate
     , src.underwriting_year
     , src.ceded_premium_amount_original
     , src.ceded_premium_amount_USD
     , src.ceded_tax_amount_original
     , src.ceded_tax_amount_USD
     , src.ceded_brokerage_amount_original
     , src.ceded_brokerage_amount_USD
     , src.ceded_miscellaneous_amount_original
     , src.ceded_miscellaneous_amount_USD
     , src.commission_amount_original
     , src.commission_amount_USD
     , src.insert_datetime
     , src.start_datetime
     , src.end_datetime
     , src.start_day_key
     , src.end_day_key
     INTO #MergeOutput;

     -- INSERT any record that have changed, these will have been marked as expired in the MERGE proper
     INSERT INTO dbo.underwriting_activity_daily (raw_underwriting_transaction_key
       , source_key
       , transaction_day_key
       , transaction_date
       , accounting_period_key
       , adjusted_accounting_period_key
       , policy_key
       , policy_mapping_key
       , policy_section_key
       , policy_section_mapping_key
       , policy_section_detail_key
       , policy_section_detail_mapping_key
       , coverage_key
       , coverage_mapping_key
       , ceded_policy_mapping_key
       , ceded_policy_participant_links_key
       , audit_number
       , transaction_reference
       , is_actual
       , is_estimate
       , is_original
       , is_reversal
       , transaction_type_key
       , transaction_type_mapping_key
       , premium_amount_original
       , premium_amount_USD
       , net_premium_amount_original
       , net_premium_amount_USD
       , tax_amount_original
       , tax_amount_USD
       , brokerage_amount_original
       , brokerage_amount_USD
       , miscellaneous_amount_original
       , miscellaneous_amount_USD
       , estimated_signed_line_percentage
       , actual_signed_line_percentage
       , premium_100_amount_original
       , premium_100_amount_USD
       , net_premium_100_amount_original
       , net_premium_100_amount_USD
       , net_premium_amount_CNV
       , premium_amount_CNV
       , iso_currency_key
       , exchange_rate
       , underwriting_year
       , ceded_premium_amount_original
       , ceded_premium_amount_USD
       , ceded_tax_amount_original
       , ceded_tax_amount_USD
       , ceded_brokerage_amount_original
       , ceded_brokerage_amount_USD
       , ceded_miscellaneous_amount_original
       , ceded_miscellaneous_amount_USD
       , commission_amount_original
       , commission_amount_USD
       , insert_datetime
       , start_datetime
       , end_datetime
       , start_day_key
       , end_day_key)
     SELECT src.raw_underwriting_transaction_key
       , src.source_key
       , src.transaction_day_key
       , src.transaction_date
       , src.accounting_period_key
       , src.adjusted_accounting_period_key
       , src.policy_key
       , src.policy_mapping_key
       , src.policy_section_key
       , src.policy_section_mapping_key
       , src.policy_section_detail_key
       , src.policy_section_detail_mapping_key
       , src.coverage_key
       , src.coverage_mapping_key
       , src.ceded_policy_mapping_key
       , src.ceded_policy_participant_links_key
       , src.audit_number
       , src.transaction_reference
       , src.is_actual
       , src.is_estimate
       , src.is_original
       , src.is_reversal
       , src.transaction_type_key
       , src.transaction_type_mapping_key
       , src.premium_amount_original
       , src.premium_amount_USD
       , src.net_premium_amount_original
       , src.net_premium_amount_USD
       , src.tax_amount_original
       , src.tax_amount_USD
       , src.brokerage_amount_original
       , src.brokerage_amount_USD
       , src.miscellaneous_amount_original
       , src.miscellaneous_amount_USD
       , src.estimated_signed_line_percentage
       , src.actual_signed_line_percentage
       , src.premium_100_amount_original
       , src.premium_100_amount_USD
       , src.net_premium_100_amount_original
       , src.net_premium_100_amount_USD
       , src.net_premium_amount_CNV
       , src.premium_amount_CNV
       , src.iso_currency_key
       , src.exchange_rate
       , src.underwriting_year
       , src.ceded_premium_amount_original
       , src.ceded_premium_amount_USD
       , src.ceded_tax_amount_original
       , src.ceded_tax_amount_USD
       , src.ceded_brokerage_amount_original
       , src.ceded_brokerage_amount_USD
       , src.ceded_miscellaneous_amount_original
       , src.ceded_miscellaneous_amount_USD
       , src.commission_amount_original
       , src.commission_amount_USD
       , src.insert_datetime
       , src.start_datetime
       , src.end_datetime
       , src.start_day_key
       , src.end_day_key                    
     FROM #MergeOutput src
     WHERE MergeAction = 'UPDATE'
     AND raw_underwriting_transaction_key IS NOT NULL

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
    SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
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

