-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_Process_Procede_OpenBox_Tax_Adjustments


CREATE PROCEDURE dbo.usp_Process_Procede_OpenBox_Tax_Adjustments

AS 

	/*****************************************************************************
	**		Name:		dbo.usp_Process_Procede_OpenBox_Tax_Adjustments
	**		Desc:		Creates tax adjustment entries for Procede OpenBox premiu transactions.
	**		Tables:		Populates table  src_procede_db.[dbo].[V_Procede_RI_Premium_TRX_OpenBox_Tax_Adjustments]  
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		12/16/2012	Masha Shtaveman		initial verstion
	**      06/12/2015  MAS					Added condition [TypeOfDeductionKey] IS NOT NULL
	**      07/07/2015  MAS					Added check if adjustments were already created today, so the process won't create duplicates if re-run for any reasons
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
    
    DECLARE @StartDate datetime,
		@EndDate datetime,
		@BookingDateStart datetime,
		@BookingDateEnd datetime,
		@Source char(5)
	
	SET @Source = 'OBOX'
	
    BEGIN TRY 

        BEGIN TRANSACTION 
        
        IF @Source = 'DUMMY' 
        BEGIN
        SELECT  [ContractLayerParticipantUID] = [ContractLayerParticipantUID]
				  ,[CededTransactionCode] = [CededTransactionCode]  
				  ,TaxAmount = [TransactionAmount]
				  ,[OpenBalanceAmount] = 0.00  
				  ,[CededTransactionSubHdrUID] = [CededTransactionSubHdrUID]
				  ,[DueDate] =[DueDate]
				  ,[ForeignExchangeRate] = [ForeignExchangeRate]
				  ,[AccountingPeriodStartDate] = [AccountingPeriodStartDate]
				  ,[AccountingPeriodEndDate] = [AccountingPeriodEndDate]
				  ,[ProcessingDate] = [ProcessingDate]
				  ,BookingDateStart = AffiliateBookingPeriodStartDate  
				  ,BookingDateEND = AffiliateBookingPeriodEndDate  
				  ,[CurrencyCode] = [CurrencyCode]
				  ,[ContractLayerUID] = [ContractLayerUID]
				  ,[InwardRiskUID] =[InwardRiskUID]
				  ,[ContractUID] =[ContractUID]
				  ,[ContractLayerNumber] = [ContractLayerNumber]
				  ,[ContractCode] = [ContractCode]
				  ,[ContractName] = [ContractName]
				  ,[UnderwritingYear] = [UnderwritingYear]
				  ,[ContractTypeCode] = [ContractTypeCode]
				  ,[InwardRiskID]=[InwardRiskID]
				  ,[EffectiveDate] = [EffectiveDate]
				  ,[ExpirationDate] = [ExpirationDate]
				  ,[InwardRiskUWYear] = [InwardRiskUWYear]
				  ,[SourceCode] = [SourceCode]
				  ,[InRiskOriginCode] = [InRiskOriginCode]
				  ,[InsuredCompanyCode] = [InsuredCompanyCode]
				  ,[OrganizationCode_Part] = [OrganizationCode_Part]
				  ,[OrganizationCode_Brk] = [OrganizationCode_Brk]
				  ,[ParticipationSharePercent] = [ParticipationSharePercent]
				  ,[CompanyCode] = [CompanyCode]
				  ,[GeoLocationOfRisk] = [GeoLocationOfRisk]
				  ,[ProductLineCode] = [ProductLineCode]
				  ,[CoverageLineCode] = [CoverageLineCode]
				  ,[CoverageSubLineCode] = [CoverageSubLineCode]
				  ,[LastBillDate] = [LastBillDate]
				  ,[FirstBilledDate] = [FirstBilledDate]
				  ,[LayerPercentage]  = [LayerPercentage]
				  ,[PremiumRatePercent] = [PremiumRatePercent]
				  ,[DARWIN_TRX_ID] = [DARWIN_TRX_ID]
				  ,[ContractLayerCode] = [ContractLayerCode]
				  ,[UserAttachment8] = [UserAttachment8]
				  ,[UserAttachment9] = [UserAttachment9]
				  ,[TransactionID] = [TransactionID]
				  ,[UserAttachment10] = [UserAttachment10]
				  ,[TypeOfDeductionKey] = [TypeOfDeductionKey]
				  ,Deduction = TaxDeductionPct 
				  ,DateAmended = TaxDeductionEffectiveDate  
				  ,AdjustmentCreationDate = TaxDeductionEffectiveDate
			FROM [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX_OpenBox]
			Where 1 = 2
         END
         ELSE
         BEGIN    
		;
		-- Get the date of the last premium outward bridge run
			With CTE as
			( SELECT [LoadStartDate],
				ROW_NUMBER() OVER (PARTITION BY 1  ORDER BY [LoadStartDate] DeSc ) as RowNumb
				FROM [ETL].[Procede].[OutwardBridge_Control]
				where [BridgeType_ID] = 7
			)
			SELECT 
				@StartDate = [LoadStartDate],
				@EndDate = GETDATE()
			FROM CTE WHERE RowNumb=1
			;
			--SELECT @StartDate, @EndDate

			--check if adjustments were already created
			--script was always deleting the adjustments -  commented out
			--IF EXISTS (SELECT 1 FROM [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX_OpenBox_Tax_Adjustments]
			--			WHERE ISNULL([AdjustmentCreationDate], '1/1/2015') > @StartDate)
			--BEGIN
			--	DELETE FROM [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX_OpenBox_Tax_Adjustments]
			--	WHERE ISNULL([AdjustmentCreationDate], '1/1/2015') > @StartDate
			--END

			--Get current Booking Period
			SELECT 
			@BookingDateStart = max(AffiliateBookingPeriodStartDate), 
			@BookingDateEnd = max(AffiliateBookingPeriodEndDate)
			FROM src_procede_db.dbo.V_Procede_RI_Premium_TRX
			
			;
			
			--Collect all OpenBox Deductions
			WITH CTE as (
				SELECT ah.dtDateAmended, PD.dDeductionPC, sPolicyReference, lTypeOfDeductionKey, bDeferred, bcalculated,
				ROW_NUMBER() OVER ( PARTITION BY sPolicyReference,lTypeOfDeductionKey,  PD.dDeductionPC ORDER BY ah.dtDateAmended, lTypeOfDeductionKey )AS RowNum
				FROM [SRC_LLOYDS_DB].[dbo].AuditHeader ah
				inner join [SRC_LLOYDS_DB].[dbo].AuditRows ar
				on ah.lAuditHeaderKey = ar.lAuditHeaderKey
				inner join [SRC_LLOYDS_DB].[dbo].[PolicyDeduction] PD
				ON ar.lAuditObjectInstanceKey  = PD.[lPolicyDeductionKey]
				JOIN  [SRC_LLOYDS_DB].[dbo].[Policy] P ON P.[lPolicyKey] = PD.[lPolicyKey]
				where ar.lAuditObjectKey = 620 
				and  lTypeOfDeductionKey in ( 35, 21)
				and bCalculated = -1
				)

			SELECT ct0.sPolicyReference, ct0.lTypeOfDeductionKey,
				ct0.dDeductionPC NewDeductionPC, ct0.dtDateAmended NewDateAmended, 
				ct1.dDeductionPC OldDeductionPC, ct1.dtDateAmended OldDateAmended
			INTO #temp
			FROM (
				--New Deductions
				select  dtDateAmended, dDeductionPC, sPolicyReference, lTypeOfDeductionKey,  
				ROW_NUMBER() OVER ( PARTITION BY sPolicyReference ORDER BY dtDateAmended desc )AS RowNum1
				FROM CTE
				WHERE 
				--Deductions that went into effect after the last ran of the premium bridge
				dtDateAmended > @StartDate 
				--Exclude deductions with future effective date
				and  dtDateAmended < @EndDate
				and RowNum = 1 ) ct0
			JOIN(
			--Old Deductions
				select dtDateAmended, dDeductionPC, sPolicyReference, lTypeOfDeductionKey, 
				ROW_NUMBER() OVER ( PARTITION BY sPolicyReference ORDER BY dtDateAmended desc )AS RowNum2
				from CTE
				where 
			--Deductions that were in effect at the time of the last ran of the premium bridge
				dtDateAmended <= @StartDate --'10/15/2013'
				and RowNum = 1) ct1
			ON ct0.sPolicyReference = ct1.sPolicyReference AND ct0.lTypeOfDeductionKey = ct1.lTypeOfDeductionKey
			WHERE RowNum2 =1  and RowNum1 =1



			--1A. Reverse TAX trasactions processed BEFORE last outward bridge ran - use Old tax% for reversals 
			SELECT  [ContractLayerParticipantUID] = [ContractLayerParticipantUID]
				  ,[CededTransactionCode] = CASE TypeOfDeductionKey WHEN 35 THEN 'TAX' WHEN 21 THEN  'IPT' END  
				  ,TaxAmount = cast(round([TransactionAmount]* OldDeductionPC /100 , 2)  as MONEY) *(-1)  
				  ,[OpenBalanceAmount] = 0.00  
				  ,[CededTransactionSubHdrUID] = [CededTransactionSubHdrUID]
				  ,[DueDate] =[DueDate]
				  ,[ForeignExchangeRate] = [ForeignExchangeRate]
				  ,[AccountingPeriodStartDate] = [AccountingPeriodStartDate]
				  ,[AccountingPeriodEndDate] = [AccountingPeriodEndDate]
				  ,[ProcessingDate] = [ProcessingDate]
				  ,BookingDateStart = @BookingDateStart  
				  ,BookingDateEND = @BookingDateEND  
				  ,[CurrencyCode] = [CurrencyCode]
				  ,[ContractLayerUID] = [ContractLayerUID]
				  ,[InwardRiskUID] =[InwardRiskUID]
				  ,[ContractUID] =[ContractUID]
				  ,[ContractLayerNumber] = [ContractLayerNumber]
				  ,[ContractCode] = [ContractCode]
				  ,[ContractName] = [ContractName]
				  ,[UnderwritingYear] = [UnderwritingYear]
				  ,[ContractTypeCode] = [ContractTypeCode]
				  ,[InwardRiskID]=[InwardRiskID]
				  ,[EffectiveDate] = [EffectiveDate]
				  ,[ExpirationDate] = [ExpirationDate]
				  ,[InwardRiskUWYear] = [InwardRiskUWYear]
				  ,[SourceCode] = [SourceCode]
				  ,[InRiskOriginCode] = [InRiskOriginCode]
				  ,[InsuredCompanyCode] = [InsuredCompanyCode]
				  ,[OrganizationCode_Part] = [OrganizationCode_Part]
				  ,[OrganizationCode_Brk] = [OrganizationCode_Brk]
				  ,[ParticipationSharePercent] = [ParticipationSharePercent]
				  ,[CompanyCode] = [CompanyCode]
				  ,[GeoLocationOfRisk] = [GeoLocationOfRisk]
				  ,[ProductLineCode] = [ProductLineCode]
				  ,[CoverageLineCode] = [CoverageLineCode]
				  ,[CoverageSubLineCode] = [CoverageSubLineCode]
				  ,[LastBillDate] = [LastBillDate]
				  ,[FirstBilledDate] = [FirstBilledDate]
				  ,[LayerPercentage]  = [LayerPercentage]
				  ,[PremiumRatePercent] = [PremiumRatePercent]
				  ,[DARWIN_TRX_ID] = [DARWIN_TRX_ID]
				  ,[ContractLayerCode] = [ContractLayerCode]
				  ,[UserAttachment8] = [UserAttachment8]
				  ,[UserAttachment9] = [UserAttachment9]
				  ,[TransactionID] = [TransactionID]
				  ,[UserAttachment10] = [UserAttachment10]
				  ,[TypeOfDeductionKey] = [TypeOfDeductionKey]
				  ,Deduction = OldDeductionPC 
				  ,DateAmended = OldDateAmended  
				  ,AdjustmentCreationDate =@StartDate
			FROM [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX_OpenBox]
			JOIN #temp on [InwardRiskID] = sPolicyReference
			WHERE [ProcessingDate] < @StartDate
		   --do not reverse transactions that already use most current tax rates
			AND   ProcessingDate < NewDateAmended 
			AND [TypeOfDeductionKey] IS NOT NULL
			
			UNION
			--1B. Reverse Commission trasactions processed BEFORE last outward bridge ran - use Old tax% for reversals 
			SELECT  [ContractLayerParticipantUID] =[ContractLayerParticipantUID] 
				  ,CASE TypeOfDeductionKey WHEN 35 THEN 'COMTAX'  WHEN 21 THEN  'COMIPT'  END as [CededTransactionCode]
				  ,cast(round([TransactionAmount]* OldDeductionPC/100, 2) as MONEY) Amount
				  , [OpenBalanceAmount] = 0.00 
				  ,[CededTransactionSubHdrUID]
				  ,[DueDate]
				  ,[ForeignExchangeRate]
				  ,[AccountingPeriodStartDate]
				  ,[AccountingPeriodEndDate]
				  ,[ProcessingDate]
				  ,@BookingDateStart as BookingDateStart
				  ,@BookingDateEND as BookingDateEND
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
				  ,[TypeOfDeductionKey]
				  ,OldDeductionPC
				  ,OldDateAmended 
				  ,AdjustmentCreationDate =@StartDate
			FROM [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX_OpenBox]
			JOIN #temp on [InwardRiskID] = sPolicyReference
			WHERE [ProcessingDate] < @StartDate
			--do not reverse transactions that already use most current tax rates
			AND   ProcessingDate < NewDateAmended
			AND [TypeOfDeductionKey] IS NOT NULL
			
			UNION
			--2A. Reverse TAX trasaction processed AFTER last outward bridge ran - use Current tax % for reversals
				SELECT  [ContractLayerParticipantUID]
				  ,CASE TypeOfDeductionKey WHEN 35 THEN 'TAX' WHEN 21 THEN  'IPT' END as [CededTransactionCode]
				  ,cast(round([TransactionAmount]* TaxDeductionPct  /100 , 2)  as MONEY) *(-1) TaxAmount
				  ,0.00 as [OpenBalanceAmount]
				  ,[CededTransactionSubHdrUID]
				  ,[DueDate]
				  ,[ForeignExchangeRate]
				  ,[AccountingPeriodStartDate]
				  ,[AccountingPeriodEndDate]
				  ,[ProcessingDate]
				  ,@BookingDateStart as BookingDateStart
				  ,@BookingDateEND as BookingDateEND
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
				  ,[TypeOfDeductionKey]
				  ,TaxDeductionPct  as Deduction
				  ,TaxDeductionEffectiveDate as DateAmended
				  ,AdjustmentCreationDate =@StartDate
			FROM [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX_OpenBox]
			JOIN #temp on [InwardRiskID] = sPolicyReference
			WHERE [ProcessingDate] > @StartDate
			--do not reverse transactions that already use most current tax rates
			AND   ProcessingDate < NewDateAmended
			AND [TypeOfDeductionKey] IS NOT NULL
			  
			UNION
			--2B. Reverse commission trasaction processed AFTER last outward bridge ran - use Current tax % for reversals
			SELECT  [ContractLayerParticipantUID]
				  ,CASE TypeOfDeductionKey WHEN 35 THEN 'COMTAX'  WHEN 21 THEN  'COMIPT'  END as [CededTransactionCode]
				  ,cast(round([TransactionAmount]* TaxDeductionPct/100, 2) as MONEY) Amount
				  ,0.00 as [OpenBalanceAmount]
				  ,[CededTransactionSubHdrUID]
				  ,[DueDate]
				  ,[ForeignExchangeRate]
				  ,[AccountingPeriodStartDate]
				  ,[AccountingPeriodEndDate]
				  ,[ProcessingDate]
				  ,@BookingDateStart as BookingDateStart
				  ,@BookingDateEND as BookingDateEND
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
				  ,[TypeOfDeductionKey]
				  ,TaxDeductionPct  as Deduction
				  ,TaxDeductionEffectiveDate as DateAmended
				  ,AdjustmentCreationDate =@StartDate
			FROM [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX_OpenBox]
			JOIN #temp on [InwardRiskID] = sPolicyReference
			WHERE [ProcessingDate] > @StartDate
			--do not reverse transactions that already use most current tax rates
			AND   ProcessingDate < NewDateAmended
			AND [TypeOfDeductionKey] IS NOT NULL
			
			UNION 
			--Create tax adjustment trasaction based on the new tax %
			SELECT  [ContractLayerParticipantUID]
			  ,CASE TypeOfDeductionKey WHEN 35 THEN 'TAX' WHEN 21 THEN  'IPT' END as [CededTransactionCode]
			  ,cast(round([TransactionAmount]* NewDeductionPC/100, 2) as MONEY) TaxAmount
			  ,0.00 as [OpenBalanceAmount]
			  ,[CededTransactionSubHdrUID]
			  ,[DueDate]
			  ,[ForeignExchangeRate]
			  ,[AccountingPeriodStartDate]
			  ,[AccountingPeriodEndDate]
			  ,[ProcessingDate]
			  ,@BookingDateStart as BookingDateStart
			  ,@BookingDateEND as BookingDateEND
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
			  ,[TypeOfDeductionKey]
			  , NewDeductionPC
			  , NewDateAmended 
			  ,AdjustmentCreationDate =@StartDate
			FROM [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX_OpenBox]
			JOIN #temp on [InwardRiskID] = sPolicyReference
			--do not process transactions that already use most current tax rates
			WHERE ProcessingDate < NewDateAmended
			AND [TypeOfDeductionKey] IS NOT NULL

			UNION  
			--Create comissions adjustment trasaction based on the new tax %
			SELECT  [ContractLayerParticipantUID]
				  ,CASE TypeOfDeductionKey WHEN 35 THEN 'COMTAX'  WHEN 21 THEN  'COMIPT'  END as [CededTransactionCode]
				  ,cast(round([TransactionAmount]* NewDeductionPC/100, 2) as MONEY)*-1 Amount
				  ,0.00 as [OpenBalanceAmount]
				  ,[CededTransactionSubHdrUID]
				  ,[DueDate]
				  ,[ForeignExchangeRate]
				  ,[AccountingPeriodStartDate]
				  ,[AccountingPeriodEndDate]
				  ,[ProcessingDate]
				  ,@BookingDateStart as BookingDateStart
				  ,@BookingDateEND as BookingDateEND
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
				  ,[TypeOfDeductionKey]
				  , NewDeductionPC
				  , NewDateAmended 
				  ,AdjustmentCreationDate =@StartDate
			FROM [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX_OpenBox]
			JOIN #temp on [InwardRiskID] = sPolicyReference
		   --do not process transactions that already use most current tax rates
			WHERE ProcessingDate < NewDateAmended
			AND [TypeOfDeductionKey] IS NOT NULL;
 
			DROP TABLE #temp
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

			SET @vs_user_message = 'Error: Updating Procede.STG_TDS_Financials_Procede_RI between '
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


