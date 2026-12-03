-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_Update_V_Procede_RI_Claim_TRX


CREATE PROCEDURE [dbo].[usp_Update_V_Procede_RI_Claim_TRX]
AS 

	/*****************************************************************************
	**		Name:	dbo.usp_Update_V_Procede_RI_DueDate 
	**		Desc:	Updates Procede staging tables:
	**		Tables:   [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_Claim_TRX]
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		11/12/2015	Masha Shtaveman		initial verstion
	**		11/21/2024	Tom Pickrell		update transaction aslob 090 to 091
	**      09/16/2025  Shyamala G          Modified Due date Logic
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

		UPDATE [SRC_PROCEDE_DB].[dbo].V_Procede_RI_Claim_TRX
		SET TypeOfInwardCoverage ='091' 
		WHERE TypeOfInwardCoverage ='090'  AND AffiliateBookingPeriodEndDate >@current_partition_date;

		
			UPDATE [SRC_PROCEDE_DB].[dbo].V_Procede_RI_Claim_TRX
			SET [FirstBilledDate] = CTBI.[FirstBilledDate]
			FROM [SRC_PROCEDE_DB].[dbo].[V_Procede_CededTranBillingInvoice] CTBI
			WHERE  
			[SRC_PROCEDE_DB].[dbo].V_Procede_RI_Claim_TRX.ContractLayerParticipantUID = CTBI.ContractLayerParticipantUID 
			and  [SRC_PROCEDE_DB].[dbo].V_Procede_RI_Claim_TRX.CededTransactionCode=  CTBI.CededTransactionCode   
			and [SRC_PROCEDE_DB].[dbo].V_Procede_RI_Claim_TRX.CededTransactionSubHdrUID =CTBI.CededTransactionSubHdrUID
			AND AffiliateBookingPeriodEndDate >@current_partition_date
			;

			-- A. Layer was billed before - Use Accounting Term Values for Loss Due Days -Use FirstBilledDate from the transactional level
			WITH CTE AS (
			SELECT ROW_NUMBER() OVER (PARTITION BY TermApplicabilityUID ORDER BY EndorsementChangeDate Desc) as RowNumb
						,TermApplicabilityUID,LossDueDays,LossBillingFrequency, ContractTypeCode
			From [SRC_PROCEDE_DB].dbo.V_Procede_RI_Treaty_FULL
			WHERE TermTypeCode = 'ACCTG')

			 UPDATE [SRC_PROCEDE_DB].[dbo].V_Procede_RI_Claim_TRX
			 SET DueDate = DateAdd(Day, CTE.LossDueDays, FirstBilledDate )
			 from CTE
			 WHERE [SRC_PROCEDE_DB].[dbo].V_Procede_RI_Claim_TRX.ContractLayerUID = CTE.TermApplicabilityUID
			 AND CTE.RowNumb = 1 AND FirstBilledDate IS NOT NULL
			  AND DueDate IS NULL  --09/16/2025
			 AND AffiliateBookingPeriodEndDate >@current_partition_date
			;
    
			--2. For Layers without Accounting Term  - Use Affiliate Preferences defaults
			WITH CTE AS (
			SELECT Distinct TermApplicabilityUID, [AffPref_LossDueDays],[AffPref_LossFrequency], ContractTypeCode
			From [SRC_PROCEDE_DB].dbo.V_Procede_RI_Treaty_FULL)

			 UPDATE [SRC_PROCEDE_DB].[dbo].V_Procede_RI_Claim_TRX
			 SET DueDate = DateAdd(Day, AffPref_LossDueDays, FirstBilledDate)
			 FROM CTE
			 WHERE [SRC_PROCEDE_DB].[dbo].V_Procede_RI_Claim_TRX.ContractLayerUID = CTE.TermApplicabilityUID
			 AND DueDate IS NULL  AND FirstBilledDate IS NOT NULL
			 AND AffiliateBookingPeriodEndDate >@current_partition_date
			;

			 -- C. Layer was not billed - use ProcessingDate +1 year
			UPDATE [SRC_PROCEDE_DB].[dbo].V_Procede_RI_Claim_TRX
			 SET DueDate = DateAdd(Year,  1, ProcessingDate)  
			 WHERE FirstBilledDate IS NULL AND AffiliateBookingPeriodEndDate >@current_partition_date
			  AND DueDate IS NULL  --09/16/2025
			;
 
			--Update Participants
			;UPDATE [SRC_PROCEDE_DB].[dbo].V_Procede_RI_Claim_TRX
			SET 
			OrganizationCode_Part = P.OrganizationCode,
			OrganizationCode_Brk = CASE P.ParentOrganizationCode WHEN P.OrganizationCode THEN '-9999' ELSE P.ParentOrganizationCode END
			FROM [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_Participation] P
			WHERE [SRC_PROCEDE_DB].[dbo].V_Procede_RI_Claim_TRX.ContractLayerParticipantUID = P.ContractLayerParticipantUID 
			AND AffiliateBookingPeriodEndDate >@current_partition_date

			
			--04/072016 -Bypass 'BYP' Special Processing Code
			DELETE FROM [src_procede_db].[dbo].V_Procede_RI_Claim_TRX
			WHERE AffiliateBookingPeriodEndDate >@current_partition_date
			and [SpecialProcessingCode] ='BYP'
			
			--04/07/2016 - Remove code for Bermuda Retrocessions
			--09/12/2014 Update Bermuda Retrocessions with the value specified in the Special Processing Ciode
			--UPDATE [src_procede_db].[dbo].V_Procede_RI_Claim_TRX
			--  SET CompanyCode = [SpecialProcessingCode]
			--WHERE [SpecialProcessingCode] IS NOT NULL
			--AND AffiliateBookingPeriodEndDate >@current_partition_date

			--07/16/2019 - Temporary code to process  deleted OB claim section 
			IF @current_partition_date = '2020-06-01 00:00:00.000'  
			BEGIN
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#V_Temp') AND Type = 'U') 
					BEGIN
						DROP TABLE #V_Temp
					END

					SELECT [ContractLayerParticipantUID]
						  ,[CededTransactionCode]
						  ,[TransactionAmount]
						  ,[OpenBalanceAmount]
						  ,[CededTransactionSubHdrUID]
						  ,[DueDate]
						  ,[ForeignExchangeRate]
						  ,[AccountingPeriodStartDate]
						  ,[AccountingPeriodEndDate]
						  ,'2020-06-01 00:00:00.000' as [ProcessingDate]
						  ,'2020-06-01 00:00:00.000' as [AffiliateBookingPeriodStartDate]
						  ,'2020-06-30 23:59:59.000' as [AffiliateBookingPeriodEndDate]
						  ,[CurrencyCode]
						  ,[ClaimUID]
						  ,[ClaimID]
						  ,[ClaimantID]
						  ,[ContractUID]
						  ,[ContractLayerUID]
						  ,[ContractLayerNumber]
						  ,[ContractCode]
						  ,[ContractName]
						  ,[UnderwritingYear]
						  ,[ContractTypeCode]
						  ,[InwardRiskID]
						  ,[EffectiveDate]
						  ,[ExpirationDate]
						  ,[SourceCode]
						  ,[InsuredCompanyCode]
						  ,[OrganizationCode_Part]
						  ,[OrganizationCode_Brk]
						  ,[CompanyCode]
						  ,[GeoLocationOfRisk]
						  ,[ProductLineCode]
						  ,[CoverageLineCode]
						  ,[CoverageSubLineCode]
						  ,[PaidReserveFlag]
						  ,[ClaimPremiumTypeCode]
						  ,[TransactionSubTypeCode]
						  ,[LastBillDate]
						  ,[FirstBilledDate]
						  ,[ContractLayerCode]
						  ,[UserAttachment8]
						  ,[UserAttachment9]
						  ,[UserAttachment10]
						  ,[InRiskOriginCode]
						  ,[TypeOfInwardCoverage]
						  ,[UserAttachment22]
						  ,[SpecialProcessingCode]
						  ,[Medical_Transaction]
				INTO #V_Temp
					FROM [src_procede_db].[dbo].V_Procede_RI_Claim_TRX  WITH(NOLOCK)
					 where [AffiliateBookingPeriodStartDate] = '2020-05-01 00:00:00.000'
					and InRiskOriginCode ='OBOX' 
					and [UserAttachment22]='LCLS33898'
				 
			
				  INSERT INTO [src_procede_db].[dbo].V_Procede_RI_Claim_TRX
				  select * from #V_Temp
			END 
			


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


