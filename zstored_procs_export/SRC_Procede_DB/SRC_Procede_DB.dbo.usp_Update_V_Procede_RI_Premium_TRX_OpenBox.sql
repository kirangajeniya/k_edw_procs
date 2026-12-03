-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_Update_V_Procede_RI_Premium_TRX_OpenBox


CREATE PROCEDURE dbo.usp_Update_V_Procede_RI_Premium_TRX_OpenBox

AS 

	/*****************************************************************************
	**		Name:	dbo.usp_Update_V_Procede_RI_Premium_TRX_OpenBox 
	**		Desc:	Updates Procede staging table [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_Premium_TRX_OpenBox]
	**              Code was moved from Procede_Outward_RI_Premium.dtsx
	**		Tables:  [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_Premium_TRX_OpenBox]
	**
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		03/22/2015	Masha Shtaveman		initial verstion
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
	
	Declare @current_partition_date datetime

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

       BEGIN TRANSACTION 
		
		
		SELECT  @current_partition_date = current_partition_date 
        FROM    EDW_PREPROD..partition_manager
        WHERE   table_name = 'ALL'

		
		-- Remove transactions for XOL contracts - they're no applicable for Tax creation
		DELETE trx 
		FROM [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX_OpenBox] trx
			join src_procede_db.dbo.V_Procede_RI_Treaty_FULL treaty on treaty.ContractLayerUID = trx.ContractLayerUID
			where treaty.ContractLayerTypeCode <> 'XL'
			AND AffiliateBookingPeriodEndDate >@current_partition_date

		
		select ah.dtDateAmended, PD.dDeductionPC, sPolicyReference, lTypeOfDeductionKey, bDeferred, bcalculated,
		ROW_NUMBER() OVER ( PARTITION BY sPolicyReference,lTypeOfDeductionKey,  PD.dDeductionPC ORDER BY ah.dtDateAmended, lTypeOfDeductionKey )AS RowNum
		into #temp
		from [SRC_LLOYDS_DB].[dbo].AuditHeader ah
		inner join [SRC_LLOYDS_DB].[dbo].AuditRows ar
		on ah.lAuditHeaderKey = ar.lAuditHeaderKey
		inner join [SRC_LLOYDS_DB].[dbo].[PolicyDeduction] PD
		ON ar.lAuditObjectInstanceKey  = PD.[lPolicyDeductionKey]
		JOIN  [SRC_LLOYDS_DB].[dbo].[Policy] P ON P.[lPolicyKey] = PD.[lPolicyKey]
		where ar.lAuditObjectKey = 620 
		and  lTypeOfDeductionKey in ( 35) --Tax, ITP --01/30/2014 - removed 21 - IPT
		and bCalculated = -1 -- True
		

		UPDATE V
			SET TaxDeductionPct = dDeductionPC,
					TypeOfDeductionKey = lTypeOfDeductionKey,
					TaxDeductionEffectiveDate = dtDateAmended
		FROM [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX_OpenBox] V
		JOIN   #temp CTE
		ON CTE.sPolicyReference = V.InwardRiskID and CTE.dtDateAmended <= V.ProcessingDate
		WHERE RowNum = 1
		AND CTE.dtDateAmended = ( 
			select MAX(T.dtDateAmended )
			FROM #temp T
			WHERE T.sPolicyReference = V.InwardRiskID 
			and T.dtDateAmended <= V.ProcessingDate
			and RowNum = 1)
		
			drop table #temp
		
		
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

			SET @vs_user_message = 'Error: Updating Procede.usp_Update_V_Procede_RI_Premium_TRX between '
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


