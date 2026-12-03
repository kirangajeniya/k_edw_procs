-- Database: EDW_PREPROD
-- Schema: lloyds
-- Procedure: usp_update_reinsurance_designation_codes


-- EXEC EDW_PREPROD.lloyds.usp_update_reinsurance_designation_codes

CREATE PROCEDURE lloyds.usp_update_reinsurance_designation_codes
AS 

	/*****************************************************************************	
	**  Temp reinsurance designation fix
	**  11/18/2023 Tom Pickrell Add current partition filter
	**  12/14/2023 Tom Pickrell run usp_load_LOOKUP_OB_RD2CODES proc before update
	**  01/03/2024 Robert McGonigle Comment to initiate UAT deployment.
	**  2025-05-09	Vl.Savchuk		DENG-59 Updating of RS_DIRECT_* records created by current build only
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

        BEGIN TRANSACTION 

        DECLARE @vdt_partition_date DATETIME

        EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_OB_RD2CODES

        SELECT  @vdt_partition_date = current_partition_date
        FROM    EDW_PREPROD.dbo.partition_manager
        WHERE   table_name = 'ALL'

		DECLARE @build_start_datetime DATETIME = ETL.build.GetCurrentBuildStartDateTime()
		DECLARE @builds_count INT = ETL.build.GetBuildsCountForPeriod(CAST(@vdt_partition_date AS DATE))

        UPDATE  rs
        SET     REINSDESIGNATIONCODE2 = rd.RD2Code
        FROM    EDW_PREPROD.dbo.map_policy_direct mpd
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_OB_RD2CODES rd ON rd.PolicyNumber = mpd.plcy_nbr
                INNER JOIN EDW_PREPROD.whsusr.rs_direct_underwriting rs ON rs.direct_mstr_plcy_oid = mpd.be_id
        where rs.accounting_period_date = @vdt_partition_date
			AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
		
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

        SET @vs_user_message = 'Error: Updating rs_direct_underwriting rd codes between '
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
	
