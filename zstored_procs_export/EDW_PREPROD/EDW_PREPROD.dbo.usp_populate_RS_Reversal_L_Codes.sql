-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_populate_RS_Reversal_L_Codes



CREATE PROCEDURE dbo.usp_populate_RS_Reversal_L_Codes
	@source_key SMALLINT =0, -- default to 0 for all sources
	@load_all_periods_override BIT =0 -- If a 1 is provided it will update all periods of L-codes.
AS 

	/*****************************************************************************
	**		Name:	dbo.usp_populate_RS_Reversal_L_Codes
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**      9/18/2018   Punna Gangasani EDW-1566 Implement reversal of policy and transactions in edw2 - exclude reversal audit numbers from RSDU Update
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP


    BEGIN TRY 

        BEGIN TRANSACTION 

		--DECLARE	@source_key SMALLINT =0 -- default to 0 for all sources
		--declare @load_all_periods_override BIT =0 -- If a 1 is provided it will update all periods of L-codes.
		DECLARE @accounting_period_for_load DATETIME=( SELECT TOP 1 current_partition_date FROM EDW_PREPROD.dbo.partition_manager)
		
		IF @load_all_periods_override=1
			BEGIN
				SET @accounting_period_for_load='1980-01-01'
			END		


--RSU reversals

UPDATE      RSU_r
   SET      RSU_r.L10 = RSU.L10,
            RSU_r.MBU = RSU.MBU,
            RSU_r.RPTCURR1_CD = RSU.RPTCURR1_CD,
            RSU_r.RPTCURR1 = RSU.RPTCURR1,
            RSU_r.RPTCURR2_CD = RSU.RPTCURR2_CD,
            RSU_r.RPTCURR2 = RSU.RPTCURR2,
			RSU_r.L01 = RSU.L01,
            RSU_r.L02 = RSU.L02,
            RSU_r.L03 = RSU.L03,
            RSU_r.L04 = RSU.L04,
            RSU_r.L06 = RSU.L06,
            RSU_r.L07 = RSU.L07,
            RSU_r.GD1 = RSU.GD1,
            RSU_r.GD8 = RSU.GD8,
            RSU_r.ActuarialLOB = RSU.ActuarialLOB,
			RSU_r.RPT_Rate_Period= FORMAT( RSU_r.accounting_period_date , 'yyyy/MM/dd', 'en-US' )
 
  FROM      EDW_PREPROD.[WHSUSR].RS_DIRECT_UNDERWRITING RSU_r
 INNER JOIN EDW_PREPROD.[WHSUSR].RS_DIRECT_UNDERWRITING RSU (NOLOCK)
    ON RSU_r.source_key           = RSU.source_key
   AND RSU_r.AUDIT_NBR            = '-' + RSU.AUDIT_NBR
 WHERE      EXISTS ( -- if source_key is default, select all sources, if not select just specified source key
                       SELECT 1
                         FROM Insight.dbo.sources ISB
                        WHERE ISNULL(RSU_r.source_key, 0) = IIF(@source_key = 0, ISNULL(RSU_r.source_key, 0), @source_key)
                          AND ISNULL(RSU_r.source_key, 0) = IIF(NULLIF(RSU_r.source_key, 0) IS NULL, 0, ISB.source_key))
   -- if source_key is default, select all sources, if not select just specified source key
   AND      RSU_r.accounting_period_date >= @accounting_period_for_load
   --only for Reversal audit numbers
   AND      EXISTS (   SELECT 1
                         FROM EDW_PREPROD.edw2.audit_numbers_to_reverse AS anr
                        WHERE anr.edw_audit_number  = RSU.AUDIT_NBR  
                          AND anr.source_key        = RSU_r.source_key
                          AND anr.reversal_new_flag = 'reversal'
                          AND anr.is_current        = 1
                          AND anr.fact_type         = 'premium');

--RSC reversals

UPDATE      RSC_r
   SET      RSC_r.L10 = RSC.L10,
            RSC_r.MBU = RSC.MBU,
            RSC_r.RPTCURR1_CD = RSC.RPTCURR1_CD,
            RSC_r.RPTCURR1 = RSC.RPTCURR1,
            RSC_r.RPTCURR2_CD = RSC.RPTCURR2_CD,
            RSC_r.RPTCURR2 = RSC.RPTCURR2,
			RSC_r.SETTL_RPTCURR1 = RSC.SETTL_RPTCURR1,
			RSC_r.SETTL_RPTCURR2=  RSC.SETTL_RPTCURR1,
			RSC_r.L01 = RSC.L01,
            RSC_r.L02 = RSC.L02,
            RSC_r.L03 = RSC.L03,
            RSC_r.L04 = RSC.L04,
            RSC_r.L06 = RSC.L06,
            RSC_r.L07 = RSC.L07,
            RSC_r.GD1 = RSC.GD1,
            RSC_r.GD8 = RSC.GD8,
            RSC_r.ActuarialLOB = RSC.ActuarialLOB
  FROM      EDW_PREPROD.[WHSUSR].RS_DIRECT_CLAIM AS  RSC_r
 INNER JOIN EDW_PREPROD.[WHSUSR].RS_DIRECT_CLAIM RSC (NOLOCK)
    ON RSC_r.source_key           = RSC.source_key
   AND RSC_r.audit_number            = '-' + RSC.audit_number
 WHERE      EXISTS ( -- if source_key is default, select all sources, if not select just specified source key
                       SELECT 1
                         FROM Insight.dbo.sources ISB
                        WHERE ISNULL(RSC_r.source_key, 0) = IIF(@source_key = 0, ISNULL(RSC_r.source_key, 0), @source_key)
                          AND ISNULL(RSC_r.source_key, 0) = IIF(NULLIF(RSC_r.source_key, 0) IS NULL, 0, ISB.source_key))
   -- if source_key is default, select all sources, if not select just specified source key
   AND      RSC_r.accounting_period_date >= @accounting_period_for_load
   --only for Reversal audit numbers
   AND      EXISTS (   SELECT 1
                         FROM EDW_PREPROD.edw2.audit_numbers_to_reverse AS anr
                        WHERE anr.edw_audit_number  = RSC.audit_number
                          AND anr.source_key        = RSC_r.source_key
                          AND anr.reversal_new_flag = 'reversal'
                          AND anr.is_current        = 1
                          AND anr.fact_type         = 'claim');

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

