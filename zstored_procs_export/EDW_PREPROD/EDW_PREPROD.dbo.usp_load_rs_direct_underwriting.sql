-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_underwriting


CREATE PROCEDURE dbo.usp_load_rs_direct_underwriting
    (
      @reload_all_sources BIT 
    )
AS /*****************************************************************************
	**		Name:	schemaname.sproc_name
	**		Desc:	add description here
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		01/24/2025  Vl.Savchuk			Get rid of _IN tables
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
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

	/*
	If data is valid and there is something to do... 
	*/

    BEGIN TRY 

		
--        DECLARE @current_accounting_period DATETIME ,
--            @last_accounting_period_loaded DATETIME ,
--            @current_partition INT ,
--            @last_partition_loaded INT ,
--            @max_partition INT 

--        IF ( @reload_all_sources = 1 )
--            BEGIN
		
--                TRUNCATE TABLE WHSUSR.RS_DIRECT_UNDERWRITING_IN
			
--            END

--        TRUNCATE TABLE WHSUSR.RS_DIRECT_UNDERWRITING_OUT
        
--        SELECT  @current_accounting_period = current_partition_date
--        FROM    EDW_PREPROD..partition_manager
--        WHERE   table_name = 'ALL'
--        SET @last_accounting_period_loaded = @current_accounting_period - 30

--        SELECT  @max_partition = MAX(partition_number)
--        FROM    sys.partitions
--        WHERE   object_id = OBJECT_ID('WHSUSR.RS_DIRECT_UNDERWRITING')
--        SELECT  @current_partition = $partition.RS_PART_FN(@current_accounting_period) 
--        SELECT  @last_partition_loaded = $partition.RS_PART_FN(@last_accounting_period_loaded) 

--        IF ( @current_partition != @last_partition_loaded )
--            BEGIN

--                BEGIN

--                    IF EXISTS ( SELECT  1
--                                FROM    sys.check_constraints
--                                WHERE   name = 'RS_DIRECT_UNDERWRITING_IN_stage_swapIn_AP_check' )
--                        BEGIN
--                            ALTER TABLE WHSUSR.RS_DIRECT_UNDERWRITING_IN
--                            DROP CONSTRAINT RS_DIRECT_UNDERWRITING_IN_stage_swapIn_AP_check
--                        END	

--                    DECLARE @create_constraint_sql NVARCHAR(2000) 

--                    SET @create_constraint_sql = 'ALTER TABLE WHSUSR.RS_DIRECT_UNDERWRITING_IN
--													WITH CHECK
--													ADD CONSTRAINT RS_DIRECT_UNDERWRITING_IN_stage_swapIn_AP_check
--													CHECK ( ACCOUNTING_PERIOD_DATE >= '''
--                        + CONVERT(VARCHAR(10), @current_accounting_period, 121)
--                        + ''' AND [accounting_period_date] IS NOT NULL)'

--                    EXEC sys.sp_executesql @create_constraint_sql
--                    --PRINT @create_constraint_sql

--                END
	
--            END

--        IF ( @reload_all_sources = 1 )
--            BEGIN		

--                EXEC EDW_PREPROD.dbo.usp_load_rs_direct_underwriting_genius
--				EXEC EDW_PREPROD.dbo.usp_update_rs_direct_underwriting_genius
--                EXEC EDW_PREPROD.dbo.usp_stage_rs_direct_underwriting_darwin
--                EXEC EDW_PREPROD.dbo.usp_load_rs_direct_underwriting_darwin
--                EXEC EDW_PREPROD.dbo.usp_load_rs_direct_underwriting_openbox
--				EXEC EDW_PREPROD.dbo.usp_load_rs_direct_underwriting_procede_premiums
--				EXEC EDW_PREPROD.dbo.usp_load_rs_direct_underwriting_procede_payments
--				EXEC EDW_PREPROD.dbo.usp_post_build_rs_direct_underwriting

--            END 
			
--		/* Swap out the old partition. */
--        ALTER TABLE WHSUSR.RS_DIRECT_UNDERWRITING
--        SWITCH PARTITION @max_partition TO WHSUSR.RS_DIRECT_UNDERWRITING_OUT

--/* Swap in the new partition. */
--        ALTER TABLE WHSUSR.RS_DIRECT_UNDERWRITING_IN
--        SWITCH TO WHSUSR.RS_DIRECT_UNDERWRITING PARTITION @max_partition
						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id						
						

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

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

