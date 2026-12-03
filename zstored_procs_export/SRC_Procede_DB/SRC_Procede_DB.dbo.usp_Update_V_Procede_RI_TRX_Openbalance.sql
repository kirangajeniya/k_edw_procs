-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_Update_V_Procede_RI_TRX_Openbalance


CREATE PROCEDURE dbo.usp_Update_V_Procede_RI_TRX_Openbalance
AS



	/*****************************************************************************
	**		Name:	dbo.usp_Update_V_Procede_RI_TRX_Openbalance 
	**		Desc:	Updates Procede staging tables:
	**		Tables:    [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_TRX_Openbalance]
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		11/12/2015	Masha Shtaveman		initial verstion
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
			--DUE DATE UPDATES
			----------------------------------------------------
			--10/22/2014 - NOTE:
			--LastBilledDate column in [V_Procede_RI_TRX_OpenBalance] now has FirstBilledDate value on the transactional level

			-- A. PREMIUM --
			-- 1. Layer was billed before  - Use Accounting Term Values for Premium Due Days 
			;
			WITH CTE AS (
			SELECT ROW_NUMBER() OVER (PARTITION BY TermApplicabilityUID ORDER BY EndorsementChangeDate Desc) as RowNumb
						,TermApplicabilityUID,PremiumDueDays,PremiumPaymentFrequency, ContractTypeCode
			From [SRC_PROCEDE_DB].dbo.V_Procede_RI_Treaty_FULL
			WHERE TermTypeCode = 'ACCTG')

			UPDATE [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_TRX_OpenBalance]
			SET DueDate =  DateAdd(Day, CTE.PremiumDueDays, LastBillDate )
			from CTE
			WHERE [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_TRX_OpenBalance].ContractLayerUID = CTE.TermApplicabilityUID
			AND CTE.RowNumb = 1 AND LastBillDate IS NOT NULL
			AND PremiumLossFlag = 'P'
			;

			--2. Layer was billed before - For Layers without Accounting Term  - Use Affiliate Preferences defaults
			WITH CTE AS 
			(SELECT Distinct TermApplicabilityUID, AffPref_PremDueDays, AffPref_PremFrequency, ContractTypeCode
			From [SRC_PROCEDE_DB].dbo.V_Procede_RI_Treaty_FULL)

			UPDATE [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_TRX_OpenBalance]
			SET DueDate = DateAdd(Day, AffPref_PremDueDays, LastBillDate ) 
			FROM CTE
			WHERE [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_TRX_OpenBalance].ContractLayerUID = CTE.TermApplicabilityUID
			AND DueDate IS NULL AND LastBillDate IS NOT NULL
			AND PremiumLossFlag = 'P'
			;

			--B.  LOSS  --
			--1. Layer was billed before - Use Accounting Term Values for Loss Due Days 
			WITH CTE AS (
			SELECT ROW_NUMBER() OVER (PARTITION BY TermApplicabilityUID ORDER BY EndorsementChangeDate Desc) as RowNumb
						,TermApplicabilityUID,LossDueDays,LossBillingFrequency, ContractTypeCode
			From [SRC_PROCEDE_DB].dbo.V_Procede_RI_Treaty_FULL
			WHERE TermTypeCode = 'ACCTG')

			UPDATE [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_TRX_OpenBalance]
			SET DueDate = DateAdd(Day, CTE.LossDueDays, LastBillDate )
			from CTE
			WHERE [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_TRX_OpenBalance].ContractLayerUID = CTE.TermApplicabilityUID
			AND CTE.RowNumb = 1 AND LastBillDate IS NOT NULL
			AND PremiumLossFlag = 'L'
			;
    
			--2. Layer was billed before - For Layers without Accounting Term  - Use Affiliate Preferences defaults
			WITH CTE AS (
			SELECT Distinct TermApplicabilityUID, [AffPref_LossDueDays],[AffPref_LossFrequency], ContractTypeCode
			From [SRC_PROCEDE_DB].dbo.V_Procede_RI_Treaty_FULL)

			
			UPDATE [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_TRX_OpenBalance]
			SET DueDate = DateAdd(Day, AffPref_LossDueDays, LastBillDate)
			FROM CTE
			WHERE [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_TRX_OpenBalance].ContractLayerUID = CTE.TermApplicabilityUID
			AND DueDate IS NULL  AND LastBillDate IS NOT NULL
			AND PremiumLossFlag = 'L'
			;

			
			-- C. Layer was not billed - use ProcessingDate +1 year for Premium and Losses
			UPDATE [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_TRX_OpenBalance]
			SET DueDate = DateAdd(Year,  1, ProcessingDate)  
			WHERE LastBillDate IS NULL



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


