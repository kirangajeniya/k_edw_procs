-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_populate_Minimum_Ceded_Net_Premium


CREATE PROCEDURE dbo.usp_populate_Minimum_Ceded_Net_Premium

AS 

	/*****************************************************************************
	**		Name:		dbo.usp_populate_Minimum_Ceded_Net_Premium
	**		Desc:		Creates Minimum_Ceded_Premium adjustment entries for Procede.
	**		Tables:		
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		01/31/2022	Masha Shtaveman		initial verstion --MinimumCededPremium 04/18/2019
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
        @vs_object_name VARCHAR(50),
		@vdtCloseDate DATETIME , 
        @vsAccountingPeriod VARCHAR(10) ,
        @vsProcedeClosed INT=0,
		@vn_ceded_net_prem_max_period  DATETIME,
		@AccountingPeriod_Date DATETIME

	SET @vn_error = 0
	SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
	SET @vn_rows_processed = 0
	SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
    
    DECLARE	@return_value int

	
	
	 BEGIN TRY 

        BEGIN TRANSACTION 
					
		--SELECT top 1 @vdtCloseDate=Closedate,@vsAccountingPeriod=ReportingMonth
		--FROM EDW_PREPROD.dbo.LOOKUP_MONTH_END
		--where CloseDate < (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)
		--order by CloseDate desc

		SELECT TOP 1 @AccountingPeriod_Date = current_partition_date 
			FROM EDW_PREPROD.dbo.partition_manager
			WHERE   table_name = 'ALL'
		
		/******************************************************************************************************************
		Determine if Minimum Ceded Premium has already been processed for the retrieved accounting period, if so do not run
		*******************************************************************************************************************/

		SELECT @vn_ceded_net_prem_max_period=MAX([accounting_period_date])
		FROM [src_procede_db].[dbo].[V_Procede_RI_Layer_MinCededPrem]
		

		IF @vn_ceded_net_prem_max_period>=@AccountingPeriod_Date
		BEGIN
			SET @vs_user_message = 'Minimum Ceded Premium for ' +  CONVERT(VARCHAR(15), @AccountingPeriod_Date, 111) + ' has already been generated'
			GOTO ENDPROC----do not run the proc
		END

		/******************************************************************************************************************
		Determine if the accounting period in Procede has closed by checking for existence of record in ETL.Procede.OutwardBridge_EarningsControl table.
		If record found for accounting period, Procede has been closed for ceded premium, run the proc.
		If no record is found for accounting period, Procede has not closed for ceded premium, do not run the proc
		*******************************************************************************************************************/

		SELECT TOP 1 @vsProcedeClosed=1
		FROM ETL.Procede.OutwardBridge_EarningsControl
		WHERE AccountingPeriodStartDate= @AccountingPeriod_Date

		IF @vsProcedeClosed=0 
		BEGIN
			SET @vs_user_message = 'Procede has not been closed for ' +  CONVERT(VARCHAR(15), @AccountingPeriod_Date, 111) + ' yet, Minimum Ceded Premium not generated'
			GOTO ENDPROC----do not run the proc
		END

		/******************************************************************************************************************
		We have determined that Procede has been closed for the prior month and Minimum Ceded Premium has not been processed yet, so run the proc
		*************************************/
	
        EXEC	src_procede_db.[dbo].usp_Process_Minimum_Ceded_Premium
		
		SET @vs_user_message = 'Minimum Ceded Premium for ' + CONVERT(VARCHAR(15), @AccountingPeriod_Date, 111) + ' has been generated'

		
		ENDPROC:
	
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
			   @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
			   @pn_max_processed_event_id = @vn_max_event_id						
							
			
			COMMIT TRANSACTION 
 
		
		END TRY

		BEGIN CATCH
			
			IF @@TRANCOUNT > 0 
				BEGIN
					ROLLBACK TRANSACTION ;
				END

			SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

			SET @vs_user_message = 'Error: usp_Process_Minimum_Ceded_Premium between '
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


