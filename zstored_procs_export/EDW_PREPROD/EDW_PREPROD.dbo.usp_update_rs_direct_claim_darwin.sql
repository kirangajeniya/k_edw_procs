-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_update_rs_direct_claim_darwin



CREATE PROCEDURE [dbo].[usp_update_rs_direct_claim_darwin]
AS /*****************************************************************************
	**		Name:	dbo.usp_update_rs_direct_claim_darwin
	**		Desc:	updates to RS_DIRECT_CLAIM_IN
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		09/06/2012	Neil Reilly		Initial verstion
	**		01/30/2013	Tom Pickrell	Performance tune
	**		02/07/2013	Gray Eastaugh	Update to use ORIG fields for Original currency amounts (instead of USD)
	**		02/13/2013	Tom Pickrell	Remove stat creation as RS_DIRECT_CLAIM_IN is now truncated, so they already exist
	**		02/15/2013	Tom Pickrell	truncate MAP_MISSING_POL_CLAIMS & MAP_MISSING_POL_CLAIMS_PREMS tables
	**		05/07/2015	Gray Eastaugh	Update proc to optimze performance
  **		09/02/2015  Robert Mc Gonigle  This proc was formerly SRC_DRW_DB.dbo.usp_update_rs_direct_claim_darwin.
  **                                   Moved it to edw_preprod to be consistent with similar procs.
  **                                   Updated to take advantage of partitioning of edw_preprod.whsusr.rs_direct_claim.
  **                                   AccuRev #1658. INC0229633, CCB #5552.	
	**		06/03/2020	Tom Pickrell	Remove dragon updates, as dragon is now EDW2
	**		          	            	change where clause to WHSUSR.RS_DIRECT_CLAIM_IN update to not update Openbox and dragon
	**		07-22-2022	MAS				PAYMENTMETHOD for Genius/Websure		
	**		01/24/2025  Vl.Savchuk			Get rid of _IN tables
	**		04/08/2025  Sonal Pathak	Exclude eBao NA source system frm updates to RS_DIRECT_CLAIM
	******************************************************************************/

    SET NOCOUNT ON;
    -- SET ANSI_WARNINGS OFF    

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

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY

        BEGIN TRANSACTION;

        DECLARE @vdt_partition_date DATETIME;
        SELECT  @vdt_partition_date = current_partition_date
        FROM    EDW_PREPROD.dbo.partition_manager
        WHERE   table_name = 'ALL';

        UPDATE EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
        SET DEF_DED_PD = 0,
            IND_DED_PD = 0,
            DEF_DED_RES = 0,
            IND_DED_RES = 0,
            IND_DED_RECOVERED = 0,
            DEF_DED_RECOVERED = 0,
            LAE_RECOVERED = 0,
            IND_OTHER_RECOVERED = 0,
            DEF_DED_PD_ORIG = 0,
            IND_DED_PD_ORIG = 0,
            DEF_DED_RES_ORIG = 0,
            IND_DED_RES_ORIG = 0,
            IND_DED_RECOVERED_ORIG = 0,
            DEF_DED_RECOVERED_ORIG = 0,
            LAE_RECOVERED_ORIG = 0,
            IND_OTHER_RECOVERED_ORIG = 0,
            INVOICE_NUMBER = '',
            MEDICAL_1099 = '0',
            ATTORNEY_1099 = '0',
            CLAIMANT_OTHER_INCOME_1099 = '0',
			PAYMENTMETHOD = IsNULL(PAYMENTMETHOD, '')
          --  PAYMENTMETHOD = ''
        WHERE accounting_period_date >= @vdt_partition_date AND source_key not in (1,3,19)

        /*Gather info for etl_controller*/

        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                            @vn_max_event_id
                                        );

        SELECT @vdt_data_datetime =
        (
            SELECT sql_date FROM ETL.dbo.day WHERE today = 1
        );

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message
            = 'Error: Loading RS_DIRECT_CLAIM_IN between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
              + CAST(@vn_max_event_id AS VARCHAR) + '.';

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;

        /*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name,
            @user_message = @vs_user_message,
            @status = 0,
            @remedy = 'Contact EDW team';

        /*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

    END CATCH;


