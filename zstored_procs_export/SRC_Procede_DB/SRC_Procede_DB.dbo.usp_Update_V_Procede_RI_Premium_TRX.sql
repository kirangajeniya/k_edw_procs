-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_Update_V_Procede_RI_Premium_TRX


CREATE PROCEDURE [dbo].[usp_Update_V_Procede_RI_Premium_TRX]

AS

	/*****************************************************************************
	**		Name:	dbo.usp_Update_V_Procede_RI_Premium_TRX
	**		Desc:	Updates Procede staging table [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_Premium_TRX]
	**              Code was moved from Procede_Outward_RI_Premium.dtsx
	**		Tables:  [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_Premium_TRX]
	**
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		03/07/2012	Masha Shtaveman		initial verstion
	**      12/22/2015  Masha Shtaveman		temporary code to remove GST sessions
	**      07/31/2023  Masha Shtaveman     REMOVE GST/WHT on contracts with Effective Dates PRIOR of 1/1/2023
	**		11/17/2023  Masha Shtaveman     GST for EPR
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

		--06/01/2020 temp code to remove 6+ mil in and out ceded
		--IF @current_partition_date = '2020-05-01 00:00:00.000'
		--	BEGIN
		--		DELETE  FROM [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX]
		--		where InRiskOriginCode='DRAGON' and AffiliateBookingPeriodStartDate='2020-05-01 00:00:00.000'
		--		AND [AUDIT_NBR] IN (select [AUDIT_NBR] from  Sandbox.Procede.Dragon_0601_ceded_zero)
		--	END

		--06/30/2020 temp code to put back removed ceded  for AON
		--IF @current_partition_date = '2020-07-01 00:00:00.000'
		--	BEGIN
		--		INSERT INTO [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX]
		--		SELECT * FROM [Sandbox].[Procede].[V_Procede_RI_Premium_TRX_AON]
		--	END

		--08/120/2020 temp code to put back rejected EPR for PREMIUM for CP1
		--IF @current_partition_date = '2020-08-01 00:00:00.000'
		--	BEGIN
		--		INSERT INTO [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX]
		--		SELECT * FROM  [Sandbox].[procede].[PREM_EPR_072020]
		--	END


		-- PREMIUM RATE PERCENT
		----------------------------------------------------
		;
		With CTE as
		(      Select
				   ROW_NUMBER() OVER (PARTITION BY TermApplicabilityUID ORDER BY EndorsementChangeDate Desc) as RowNumb
					,TermApplicabilityUID, PremiumRatePercent
					From [SRC_PROCEDE_DB].dbo.V_Procede_RI_Treaty_FULL
					WHERE TermTypeCode = 'PREMM'
		)

		UPDATE [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_Premium_TRX]
		 SET PremiumRatePercent =  CTE.PremiumRatePercent from CTE
		 WHERE [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_Premium_TRX].ContractLayerUID = CTE.TermApplicabilityUID
		 AND CTE.RowNumb = 1  AND AffiliateBookingPeriodEndDate >@current_partition_date
		;


		---------------------------------------------------
		--DUE DATE
		----------------------------------------------------
		--Update [FirstBilledDate] 02/04/2015  from V_Procede_CededTranBillingInvoice

		UPDATE [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_Premium_TRX]
		SET [FirstBilledDate] = CTBI.[FirstBilledDate]
		FROM [SRC_PROCEDE_DB].[dbo].[V_Procede_CededTranBillingInvoice] CTBI
		WHERE
		[SRC_PROCEDE_DB].[dbo].V_Procede_RI_Premium_TRX.ContractLayerParticipantUID = CTBI.ContractLayerParticipantUID
		and  [SRC_PROCEDE_DB].[dbo].V_Procede_RI_Premium_TRX.CededTransactionCode=  CTBI.CededTransactionCode
		and [SRC_PROCEDE_DB].[dbo].V_Procede_RI_Premium_TRX.CededTransactionSubHdrUID =CTBI.CededTransactionSubHdrUID
		AND AffiliateBookingPeriodEndDate >@current_partition_date --10062020
		;

		-- A. Layer was billed before - Use Accounting Term Values for Premium Due Days
		--08/11/2014 - Use FirstBilledDate from the transactional level
		WITH CTE AS (
		SELECT ROW_NUMBER() OVER (PARTITION BY TermApplicabilityUID ORDER BY EndorsementChangeDate Desc) as RowNumb
					,TermApplicabilityUID,PremiumDueDays,PremiumPaymentFrequency, ContractTypeCode
		From [SRC_PROCEDE_DB].dbo.V_Procede_RI_Treaty_FULL
		WHERE TermTypeCode = 'ACCTG')

		 UPDATE TRX
		 SET DueDate =  DateAdd(Day, CTE.PremiumDueDays, TRX.FirstBilledDate )
		 from CTE
		 JOIN [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_Premium_TRX] TRX ON  TRX.ContractLayerUID = CTE.TermApplicabilityUID
		 JOIN [SRC_PROCEDE_DB].[dbo].[V_Procede_CededTranBillingInvoice] CTBI
		ON  TRX.ContractLayerParticipantUID = CTBI.ContractLayerParticipantUID
		AND TRX.CededTransactionCode=  CTBI.CededTransactionCode
		AND TRX.CededTransactionSubHdrUID =CTBI.CededTransactionSubHdrUID
		 WHERE CTE.RowNumb = 1 AND TRX.FirstBilledDate IS NOT NULL
		 AND DueDate IS NULL  --09/16/2025
		 AND AffiliateBookingPeriodEndDate >@current_partition_date --10062020
		;

		--B. Layer was billed before - For Layers without Accounting Term  - Use Affiliate Preferences defaults
		WITH CTE AS
		(SELECT Distinct TermApplicabilityUID, AffPref_PremDueDays, AffPref_PremFrequency, ContractTypeCode
		From [SRC_PROCEDE_DB].dbo.V_Procede_RI_Treaty_FULL)

		 UPDATE TRX
		 SET DueDate = DateAdd(Day, AffPref_PremDueDays, TRX.FirstBilledDate )
		 FROM CTE
		 JOIN [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_Premium_TRX] TRX ON  TRX.ContractLayerUID = CTE.TermApplicabilityUID
		 JOIN [SRC_PROCEDE_DB].[dbo].[V_Procede_CededTranBillingInvoice] CTBI
		ON  TRX.ContractLayerParticipantUID = CTBI.ContractLayerParticipantUID
		AND TRX.CededTransactionCode=  CTBI.CededTransactionCode
		AND TRX.CededTransactionSubHdrUID =CTBI.CededTransactionSubHdrUID
		 WHERE DueDate IS NULL AND TRX.FirstBilledDate IS NOT NULL
		 AND AffiliateBookingPeriodEndDate >@current_partition_date --10062020

		-- C. Layer was not billed - use ProcessingDate +1 year
		UPDATE [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_Premium_TRX]
		 SET DueDate = DateAdd(Year,  1, ProcessingDate)
		 WHERE FirstBilledDate IS NULL AND AffiliateBookingPeriodEndDate >@current_partition_date
		  AND DueDate IS NULL  --09/16/2025
		;

		--------------------------------------------------------------------------
		--LAYER PERCENTAGE
		-------------------------------------------------------------------------
		-- updated logic with effective date 05/28/2014
		With CTE as
		(
			Select distinct
				ROW_NUMBER() OVER (PARTITION BY ContractLayerUID ORDER BY ContractLayerUID, EffectiveDate desc) as RowNumb
				, ContractLayerUID, EffectiveDate, LayerPercentage
				From [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_Layer_Percentage]
				GROUP BY ContractLayerUID, EffectiveDate, LayerPercentage
		)

		UPDATE TRX
		SET LayerPercentage = CTE.LayerPercentage
		FROM [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_Premium_TRX] TRX
		JOIN  CTE ON TRX.ContractLayerUID = CTE.ContractLayerUID and  RowNumb = 1
		WHERE AffiliateBookingPeriodEndDate >@current_partition_date


		;
		-- updated logic with effective date 05/28/2014
		With CTE as
		(
			Select distinct
				ROW_NUMBER() OVER (PARTITION BY ContractLayerUID ORDER BY ContractLayerUID, EffectiveDate desc) as RowNumb
				, ContractLayerUID, EffectiveDate
				From [SRC_PROCEDE_DB].[dbo].V_Procede_RI_Participation
				GROUP BY ContractLayerUID, EffectiveDate
		)
		UPDATE TRX
		SET  ParticipationSharePercent = P.ParticipationSharePercent,
		OrganizationCode_Part = P.OrganizationCode,
		OrganizationCode_Brk = CASE P.ParentOrganizationCode WHEN P.OrganizationCode THEN '-9999' ELSE P.ParentOrganizationCode END
		FROM [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_Premium_TRX] TRX
		JOIN [SRC_PROCEDE_DB].[dbo].V_Procede_RI_Participation P ON TRX.ContractLayerParticipantUID = P.ContractLayerParticipantUID
		JOIN CTE   ON P.ContractLayerUID = CTE.ContractLayerUID AND P.EffectiveDate = CTE.EffectiveDate
		WHERE RowNumb = 1 AND AffiliateBookingPeriodEndDate >@current_partition_date


		-----------------------------------------------------------------------------------
		--Update FXR Based on the Inward transaction Processing Date from direct transactions
		--Needs to be used for transactions that have Processing Date before the Booking Period
		--------------------------------------------------------------------------------------
		--10/28/2014 Starting with 10/2014 Booking Period, update FX rate on all of the ceded transactions using direct transaction Processing date
			-- 06/10/2022 - Use CTE to always use the same rate
		;
		With CTE as
		(
			SELECT ROW_NUMBER() OVER (PARTITION BY [TransactionID], [CededCurrencyCode] ORDER BY [ProcessingDate] ) as RowNumb, *
				From [src_procede_db].[dbo].[V_Procede_Inward_Trx_ProcessingDate_FXR]
				
		)

			UPDATE TRX
			SET ForeignExchangeRate = IT.[ForeignExchangeRate] 
			--FROM [SRC_PROCEDE_DB].[dbo].[V_Procede_Inward_Trx_ProcessingDate_FXR] IT
			FROM CTE IT
			JOIN [SRC_PROCEDE_DB].[dbo].[V_Procede_RI_Premium_TRX] TRX
			ON TRX.[TransactionID] = IT.[TransactionID] and IT.CededCurrencyCode= TRX.CurrencyCode
			AND RowNumb =1
			AND AffiliateBookingPeriodEndDate >@current_partition_date
			
			------------------------------------------------------------------------------------------------------
			------------------------------------------------------------------------------------------------------
			--Update Duplicate Contract layer 0306-3707-2013-01 that was renewed in Procede for 2014 without modifying Contractlayer Code
			--This is creating duplicates in EDW
			UPDATE [SRC_Procede_DB].[dbo].V_Procede_RI_Premium_TRX
			SET ContractLayerCode ='0306-3707-2013-02-OLD'
			where    [ContractLayerUID]=5104



			--12/22/2015 temporary code to remove GST sessions
			--04/072016 -Bypass 'BYP' and GST Special Processing Code
			DELETE FROM [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX]
			WHERE AffiliateBookingPeriodEndDate >@current_partition_date
			and [SpecialProcessingCode] ='BYP'

			
			-- 07/31/2023 REMOVE GST/WHT on contracts with Effective Dates PRIOR of 1/1/2023 for new GST/WHT logic
			;
			with CTE as 
			(SELECT distinct ContractCode, ContractID,  ContractEffDate
			  FROM [SRC_Procede_DB].[dbo].[V_Procede_RI_Treaty_FULL]
			where ContractEffDate < '2023-01-01 00:00:00.000'
			)
			DELETE trx 
			FROM [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX] trx
			JOIN CTE ON CTE.ContractID= [ContractUID]
			WHERE AffiliateBookingPeriodEndDate >@current_partition_date
			and [SpecialProcessingCode] = 'GST'
			
			;
			with CTE as 
			(SELECT distinct ContractCode, ContractID,  ContractEffDate
			  FROM [SRC_Procede_DB].[dbo].[V_Procede_RI_Treaty_FULL]
			where ContractEffDate < '2023-01-01 00:00:00.000'
			)
			DELETE trx 
			FROM [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX] trx
			JOIN CTE ON CTE.ContractID= [ContractUID]
			WHERE AffiliateBookingPeriodEndDate > @current_partition_date
			AND CededTransactionCode='WHT' 

			-- FET is live 07/27/2023
			----Temporary comment the FET logic 05/08/2023
			----FET is being extracted in the extract package
			--DELETE FROM [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX]
			--WHERE AffiliateBookingPeriodEndDate > @current_partition_date
			--AND CededTransactionCode='FET' 

			UPDATE [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX]
			SET CededTransactionCode = 'GSTCED'
			, [AUDIT_NBR] =REPLACE ([AUDIT_NBR],'WP','GSTCED')
			WHERE AffiliateBookingPeriodEndDate >@current_partition_date
			AND CededTransactionCode='WP'   
			and [SpecialProcessingCode] = 'GST'

			UPDATE [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX]
			SET CededTransactionCode = 'GSTCOM'
			, [AUDIT_NBR] =REPLACE ([AUDIT_NBR],'COM','GSTCOM')
			WHERE AffiliateBookingPeriodEndDate >@current_partition_date
			AND CededTransactionCode='COM'   
			and [SpecialProcessingCode] = 'GST'

			--EPR added 11/17/2023
			UPDATE [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX]
			SET CededTransactionCode = 'GSTCED'
			, [AUDIT_NBR] =REPLACE ([AUDIT_NBR],'EPR','GSTCED')
			WHERE AffiliateBookingPeriodEndDate >@current_partition_date
			AND CededTransactionCode='EPR'   
			and [SpecialProcessingCode] = 'GST'

			--11/17/2023 temp code to reverse EPR with GST and convert as GST		
			IF @current_partition_date = '2023-11-01 00:00:00.000'
				BEGIN
				INSERT INTO [SRC_Procede_DB].[dbo].[V_Procede_RI_Premium_TRX]
				SELECT  [ContractLayerParticipantUID]
					  ,[CededTransactionCode]
					  ,[TransactionAmount] = [TransactionAmount]*-1
					  ,[OpenBalanceAmount] = [OpenBalanceAmount]*-1
					  ,[CededTransactionSubHdrUID]
					  ,[DueDate]
					  ,[ForeignExchangeRate]
					  ,[AccountingPeriodStartDate]
					  ,[AccountingPeriodEndDate]
					  ,[ProcessingDate]
					  ,[AffiliateBookingPeriodStartDate]  = '2023-11-01 00:00:00.000'
					  ,[AffiliateBookingPeriodEndDate] ='2023-11-30 00:00:00.000'
					  ,[CurrencyCode]
					  ,[ContractLayerUID]
					  ,[InwardRiskUID]
					  ,[ContractUID]
					  ,[ContractLayerNumber]
					  ,[ContractCode]
					  ,[ContractName]
					  ,[UnderwritingYear]
					  ,[ContractTypeCode]
					  ,[InwardRiskID]
					  ,[EffectiveDate]
					  ,[ExpirationDate]
					  ,[InwardRiskUWYear]
					  ,[SourceCode]
					  ,[InRiskOriginCode]
					  ,[InsuredCompanyCode]
					  ,[OrganizationCode_Part]
					  ,[OrganizationCode_Brk]
					  ,[ParticipationSharePercent]
					  ,[CompanyCode]
					  ,[GeoLocationOfRisk]
					  ,[ProductLineCode]
					  ,[CoverageLineCode]
					  ,[CoverageSubLineCode]
					  ,[LastBillDate]
					  ,[FirstBilledDate]
					  ,[LayerPercentage]
					  ,[PremiumRatePercent]
					  ,[DARWIN_TRX_ID]
					  ,[ContractLayerCode]
					  ,[UserAttachment8]
					  ,[UserAttachment9]
					  ,[TransactionID]
					  ,[UserAttachment10]
					  ,[AUDIT_NBR] = [AUDIT_NBR] +'_R'
					  ,[SpecialProcessingCode]
					  ,[UserAttachment1]
					  ,[UserAttachment15]
					  ,[Tran_Creation_TimeStamp] =  '2023-11-01 00:00:00.000'
				  FROM [SRC_Procede_DB].[dbo].[V_Procede_RI_Premium_TRX]
				  where --ContractLayerCode like '23 OS%XOL%HR%'
				   AffiliateBookingPeriodStartDate='2023-10-01 00:00:00.000'
				  and CededTransactionCode='EPR'  
				  and SpecialProcessingCode='GST'

				  UNION

				  SELECT  [ContractLayerParticipantUID]
					  ,'GSTCED'
					  ,[TransactionAmount] 
					  ,[OpenBalanceAmount] 
					  ,[CededTransactionSubHdrUID]
					  ,[DueDate]
					  ,[ForeignExchangeRate]
					  ,[AccountingPeriodStartDate]
					  ,[AccountingPeriodEndDate]
					  ,[ProcessingDate]
					  ,[AffiliateBookingPeriodStartDate]  = '2023-11-01 00:00:00.000'
					  ,[AffiliateBookingPeriodEndDate] ='2023-11-30 00:00:00.000'
					  ,[CurrencyCode]
					  ,[ContractLayerUID]
					  ,[InwardRiskUID]
					  ,[ContractUID]
					  ,[ContractLayerNumber]
					  ,[ContractCode]
					  ,[ContractName]
					  ,[UnderwritingYear]
					  ,[ContractTypeCode]
					  ,[InwardRiskID]
					  ,[EffectiveDate]
					  ,[ExpirationDate]
					  ,[InwardRiskUWYear]
					  ,[SourceCode]
					  ,[InRiskOriginCode]
					  ,[InsuredCompanyCode]
					  ,[OrganizationCode_Part]
					  ,[OrganizationCode_Brk]
					  ,[ParticipationSharePercent]
					  ,[CompanyCode]
					  ,[GeoLocationOfRisk]
					  ,[ProductLineCode]
					  ,[CoverageLineCode]
					  ,[CoverageSubLineCode]
					  ,[LastBillDate]
					  ,[FirstBilledDate]
					  ,[LayerPercentage]
					  ,[PremiumRatePercent]
					  ,[DARWIN_TRX_ID]
					  ,[ContractLayerCode]
					  ,[UserAttachment8]
					  ,[UserAttachment9]
					  ,[TransactionID]
					  ,[UserAttachment10]
					  ,[AUDIT_NBR] = REPLACE ([AUDIT_NBR],'EPR','GSTCED') 
					  ,[SpecialProcessingCode]
					  ,[UserAttachment1]
					  ,[UserAttachment15]
					  ,[Tran_Creation_TimeStamp] =  '2023-11-01 00:00:00.000'
				  FROM [SRC_Procede_DB].[dbo].[V_Procede_RI_Premium_TRX]
				  where 
				   AffiliateBookingPeriodStartDate='2023-10-01 00:00:00.000'
				  and CededTransactionCode='EPR'  
				  and SpecialProcessingCode='GST'


			END


			--FFWW
			--UPDATE [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX]
			--SET CededTransactionCode = 'BRK'
			--WHERE AffiliateBookingPeriodEndDate >@current_partition_date
			--AND CededTransactionCode='WP'
			--and UserAttachment1 = 'SLB'

			--UPDATE [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX]
			--SET CededTransactionCode = 'IPD'
			--WHERE AffiliateBookingPeriodEndDate >@current_partition_date
			--and CededTransactionCode='WP'
			--and UserAttachment1 = 'SIT'

			--UPDATE [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX]
			--SET CededTransactionCode = 'TAX'--???Premium Tax
			--WHERE AffiliateBookingPeriodEndDate >@current_partition_date
			--and CededTransactionCode='WP'
			--and UserAttachment1 = 'SPT'

			--UPDATE [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX]
			--SET CededTransactionCode = 'FFE' --Fronting Fee
			--WHERE AffiliateBookingPeriodEndDate >@current_partition_date
			--and CededTransactionCode='COM'
			--and UserAttachment15 = 'FFWWS'


			--FFWW Contract Layer
			--UPDATE [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX]
			--SET  ContractLayerCode ='FFWW 2020-01' , ContractLayerUID = 14249
			--where AffiliateBookingPeriodEndDate >@current_partition_date
			--AND ContractLayerCode IN ( 'FFWW 2020-03', 'FFWW 2020-02')




			--------------------------------------------------------------------

			--04/07/2016 - Remove code for Bermuda Retrocessions
			--09/12/2014 Update Bermuda Retrocessions with value specified in the Special Processing Ciode
			--UPDATE [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX]
			--SET CompanyCode = [SpecialProcessingCode]
			--WHERE AffiliateBookingPeriodEndDate >@current_partition_date
			--and [SpecialProcessingCode] IS NOT NULL


			--UPDATE [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX_OpenBox]
			--SET CompanyCode = [SpecialProcessingCode]
			--WHERE  AffiliateBookingPeriodEndDate >@current_partition_date
			--AND [SpecialProcessingCode] IS NOT NULL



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

