-- Database: Insight
-- Schema: mapping
-- Procedure: usp_load_openbox_underwriting_reversals


CREATE PROCEDURE [mapping].[usp_load_openbox_underwriting_reversals]
AS

 /*****************************************************************************
	**		Name:	mapping.usp_load_openbox_underwriting_reversals
	**		Desc:	This proc loads data from Insight.mapping.catastrophe_types into
	**          INSIGHT.mapping.openbox_underwriting_transactions.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		?         	?                  Initial version.
	**		01/30/2015  Robert Mc Gonigle  Noticed performance was slow while
	**                                   testing the insight load so attempted a fix.
	**                                   AccuRev 1309, INC0192800, CCB #4878.
	**		11/27/2018  Tom Pickrell  Create index on #ExistingReversals for performance
	******************************************************************************/
	
    SET NOCOUNT ON
    SET ANSI_WARNINGS ON 
	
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
        @last_run_time DATETIME 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    SELECT  @v_work_to_do = work_to_do ,
            @v_data_datetime = data_datetime
    FROM    etl.dbo.check_dependencies(@v_process_name, 'OPENBOX')

    EXEC etl.dbo.get_batch_key @v_process_name, 'OPENBOX',
        @ps_batch_key = @v_batch_key OUTPUT
    
	--IF (@v_work_to_do = 1)
    BEGIN

       BEGIN TRY 

            BEGIN TRANSACTION 

            SELECT  @last_run_time = process_start_datetime
            FROM    etl.dbo.etl_controller
            WHERE   group_name = 'underwriting_fact_load'
                    AND process_name = 'mapping.usp_load_openbox_underwriting_reversals'

            IF EXISTS ( SELECT * 
                        FROM tempdb.dbo.sysobjects 
                        WHERE id = object_id('tempdb.dbo.#ExistingReversals') )
              DROP TABLE #ExistingReversals;

            CREATE TABLE #ExistingReversals
            (
               reversal_of    int   NULL
             );

            --First get a list of reversals, we want to exclude these from our insert
            INSERT INTO #ExistingReversals         
            SELECT  reversal_of
            FROM    Insight.mapping.openbox_underwriting_transactions t
            WHERE   is_reversal = 1
            AND modify_datetime IS NULL
            
            CREATE NONCLUSTERED INDEX idx_ExistingReversals ON #ExistingReversals (reversal_of)

            IF EXISTS ( SELECT * 
                        FROM tempdb.dbo.sysobjects 
                        WHERE id = object_id('tempdb.dbo.#TransDetails') )
              DROP TABLE #TransDetails;

            CREATE TABLE #TransDetails
            (
               transaction_day_key int NOT NULL,
	             accounting_period_key smallint NOT NULL,
	             adjusted_accounting_period_key smallint NOT NULL,
	             source_key tinyint NOT NULL,
	             external_key int NOT NULL,
	             deduction_external_key int NOT NULL,
	             policy_mapping_key int NULL,
	             policy_section_mapping_key int NULL,
	             policy_section_detail_key int NOT NULL,
	             policy_section_detail_mapping_key int NOT NULL,
	             coverage_mapping_key int NULL,
	             transaction_amount money NULL,
	             estimated_transaction_amount money NULL,
	             currency_mapping_key smallint NULL,
	             exchange_rate decimal(18, 10) NULL,
	             signed_line_percentage numeric(18, 8) NULL,
	             estimated_signed_line_percentage numeric(18, 8) NULL,
	             section_status_mapping_key smallint NULL,
	             transaction_type_mapping_key smallint NULL,
	             include_in_rs int NULL,
	             is_estimate bit NULL,
	             is_actual bit NULL,
	             is_original bit NULL,
	             is_reversal bit NULL,
	             risk_code_mapping_key SMALLINT NULL,
	             risk_code_split_percentage numeric(18, 8) NULL,
	             reversal_of int NULL,
	             reversal_date date NULL,
	             insert_datetime datetime NULL,
	             modify_datetime datetime NULL,
	             start_datetime datetime NULL ,
	             end_datetime datetime NULL ,
	             start_day_key int NOT NULL,
	             end_day_key int NULL,
	             insert_batch_key INT,
	             hash_value nvarchar(32) NULL,
	             earnings_start_date DATE NULL,
	             earnings_end_date DATE NULL,
	             internal_cession_percentage decimal(11,8) NULL,
	             RecentTransactionFlag INT NOT NULL,
			         RecentPolicyChangeFlag INT NOT NULL
             );
            
        	
            --Populate a temporary table with our fact data
            INSERT INTO #TransDetails
            SELECT d.new_transaction_day_key AS transaction_day_key,
                   d.accounting_period_key ,
                   d.accounting_period_key AS adjusted_accounting_period_key,
                   source_key , -- source_key - tinyint
                   external_key , -- external_key - int
                   deduction_external_key , -- deduction_external_key - int
                   t.policy_mapping_key , -- policy_mapping_key - int
                   t.policy_section_mapping_key , -- policy_section_mapping_key - int
                   t.policy_section_detail_key ,
                   t.policy_section_detail_mapping_key , -- policy_section_detail_mapping_key - int
                   t.coverage_mapping_key , -- coverage_mapping_key - int
                   -transaction_amount AS transaction_amount, -- transaction_amount - money
                   -estimated_transaction_amount AS estimated_transaction_amount, -- estimated_transaction_amount - money
                   currency_mapping_key , -- currency_mapping_key - smallint
                   exchange_rate , -- exchange_rate - decimal
                   signed_line_percentage , -- signed_line_percentage - numeric
                   estimated_signed_line_percentage , -- estimated_signed_line_percentage - numeric
                   section_status_mapping_key , -- section_status_mapping_key - smallint
                   transaction_type_mapping_key , -- transaction_type_mapping_key - smallint
                   include_in_rs , -- include_in_rs - int
                   is_estimate , -- is_estimate - bit
                   is_actual , -- is_actual - bit
                   0 AS is_original, -- is_original - bit
                   1 AS is_reversal, -- is_reversal - bit
                   risk_code_mapping_key ,
                   risk_code_split_percentage ,
                   t.raw_underwriting_transaction_key AS reversal_of, -- reversal_of - int
                   t.end_datetime AS reversal_date, -- reversal_date - date
                   GETDATE() AS insert_datetime, -- insert_datetime - datetime
                   NULL AS modify_datetime, -- modify_datetime - datetime
                   t.end_datetime AS start_datetime, -- start_datetime - datetime
                   t.end_datetime , -- end_datetime - datetime
                   t.start_day_key AS start_day_key, -- start_day_key - int
                   t.end_day_key , -- end_day_key - int
                   COALESCE(t.modify_batch_key, p.modify_batch_key) AS insert_batch_key,
                   hash_value , -- hash_value - nvarchar(32)
                   earnings_start_date ,
                   earnings_end_date,
                   internal_cession_percentage,
			             CASE WHEN t.modify_datetime > GETDATE() - 8 THEN 1 ELSE 0 END AS RecentTransactionFlag,
			             CASE WHEN p.policy_section_detail_mapping_key IS NULL THEN 0 ELSE 1 END AS RecentPolicyChangeFlag
            FROM mapping.openbox_underwriting_transactions t
            CROSS APPLY AW_STG.dbo.get_transaction_date(GETDATE(),earnings_start_date) d
            LEFT JOIN INSIGHT.dbo.policy_bridges p
            ON p.modify_datetime >= (GETDATE() - 8)
            AND p.policy_mapping_key = t.policy_mapping_key
            AND p.policy_section_mapping_key = t.policy_section_mapping_key
            AND p.policy_section_detail_mapping_key = t.policy_section_detail_mapping_key
            WHERE t.is_original = 1
            AND t.raw_underwriting_transaction_key NOT IN (SELECT DISTINCT reversal_of FROM #ExistingReversals)


--DELETE insight.mapping.openbox_underwriting_transactions WHERE is_reversal = 1 AND insert_datetime > @last_run_time
            --Insert our refined fact data into the destination table
            INSERT  INTO INSIGHT.mapping.openbox_underwriting_transactions
                    ( transaction_day_key ,
                      accounting_period_key ,
                      adjusted_accounting_period_key ,
                      source_key ,
                      external_key ,
                      deduction_external_key ,
                      policy_mapping_key ,
                      policy_section_mapping_key ,
                      policy_section_detail_key ,
                      policy_section_detail_mapping_key ,
                      coverage_mapping_key ,
                      transaction_amount ,
                      estimated_transaction_amount ,
                      currency_mapping_key ,
                      exchange_rate ,
                      signed_line_percentage ,
                      estimated_signed_line_percentage ,
                      section_status_mapping_key ,
                      transaction_type_mapping_key ,
                      include_in_rs ,
                      is_estimate ,
                      is_actual ,
                      is_original ,
                      is_reversal ,
                      risk_code_mapping_key ,
                      risk_code_split_percentage ,
                      reversal_of ,
                      reversal_date ,
                      insert_datetime ,
                      modify_datetime ,
                      start_datetime ,
                      end_datetime ,
                      start_day_key ,
                      end_day_key ,
                      hash_value ,
                      insert_batch_key ,
                      earnings_start_date ,
                      earnings_end_date,
					            internal_cession_percentage
                    )
            SELECT transaction_day_key, accounting_period_key, adjusted_accounting_period_key, source_key,  external_key, deduction_external_key
            , policy_mapping_key, policy_section_mapping_key, policy_section_detail_key, policy_section_detail_mapping_key, coverage_mapping_key
            , transaction_amount, estimated_transaction_amount, currency_mapping_key,  exchange_rate,  signed_line_percentage
            , estimated_signed_line_percentage, section_status_mapping_key, transaction_type_mapping_key, include_in_rs, is_estimate, is_actual
            , is_original, is_reversal, risk_code_mapping_key, risk_code_split_percentage, reversal_of, reversal_date
            , insert_datetime, modify_datetime, start_datetime, end_datetime, start_day_key, end_day_key, hash_value, insert_batch_key
            , earnings_start_date, earnings_end_date,	internal_cession_percentage
            FROM #TransDetails
            WHERE 1 = 1 
            AND (RecentTransactionFlag = 1 OR RecentPolicyChangeFlag = 1)
						
		/*Gather info for etl_controller*/
			
            SET @v_rows_processed = ROWCOUNT_BIG()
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
                @ps_parameter = 'OPENBOX'										
						
            COMMIT TRANSACTION 

        END TRY

        BEGIN CATCH
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END

            SET @v_process_end_datetime = CURRENT_TIMESTAMP

            SET @v_user_message = 'Error: Loading mapping.openbox_underwriting_transactions (reversals) between '
                + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
                + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

            EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = NULL,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id,
                @ps_parameter = 'OPENBOX'				
            
		/*Log error in error_log table */

            EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team'

		/* Log failed batch group to [ETL].[dbo].[etl_group_batches] */
            EXEC [ETL].[dbo].[etl_batch_close] @ps_process_name = @v_process_name,
                @ps_group_name = NULL, @ps_batch_group_name = NULL, @ps_parameter = NULL
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

        END CATCH	
  
    END   
