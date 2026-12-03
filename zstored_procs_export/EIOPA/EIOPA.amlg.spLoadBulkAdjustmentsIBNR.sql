-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadBulkAdjustmentsIBNR


CREATE PROCEDURE [amlg].[spLoadBulkAdjustmentsIBNR]
	(
		@vchJurisdictionCode VARCHAR(255) = NULL,
		@intAuditKey INT,
		@dtPeriodStart DATETIME,
		@dtPeriodEnd DATETIME,
		@bitMaintainHistory BIT = 1
	)
AS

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
	
SELECT	@vn_error = 0,
		@vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID),
		@vn_rows_processed = 0,
		@vdt_process_start_datetime = CURRENT_TIMESTAMP,
		@vdt_data_datetime = @dtPeriodEnd

BEGIN TRY 
	BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		DECLARE @StartDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), @dtPeriodStart, 112)),
				@EndDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), @dtPeriodEnd, 112)),
				@DataSourceKey INT = 3 


		SELECT	@intAuditKey [InsertAuditKey],
				@DataSourceKey [DataSourceKey],
				edw.[PolicyContractKey],
				edw.[YearKey],
				edw.[OriginalCurrencyKey],
				edw.[OrganisationKey],
				edw.[LedgerCodeKey],
				edw.[SolvencyClassKey],
				accdt.[DateKey] [AccountingDateKey],
				edw.[EdwDateKey],
				edw.[ParticipantKey],
				edw.[SolvencyLocationKey],
				edw.[SCRLocationKey],
				edw.[RiskCodeKey],
				CONVERT(DECIMAL(18,4), (ba.[GrossIBNRUSD]*at.d_c*edw.[GrossIBNRUSD])/NULLIF(edw_agg.[GrossIBNRUSD],0)) [GrossIBNRUSD],
				CONVERT(DECIMAL(18,4), (ba.[ExternalCedeIBNRUSD]*at.d_c*edw.[ExternalCedeIBNRUSD])/NULLIF(edw_agg.[ExternalCedeIBNRUSD],0)) [ExternalCedeIBNRUSD],
				CONVERT(DECIMAL(18,4), (ba.[InternalCedeIBNRUSD]*at.d_c*edw.[InternalCedeIBNRUSD])/NULLIF(edw_agg.[InternalCedeIBNRUSD],0)) [InternalCedeIBNRUSD],
				CONVERT(DECIMAL(18,4), (ba.[ULAEReserveUSD]*at.d_c*edw.[ULAEReserveUSD])/NULLIF(edw_agg.[ULAEReserveUSD],0)) [ULAEReserveUSD],
				CONVERT(DECIMAL(18,4), (ba.[InternalCedeULAEReserveUSD]*at.d_c*edw.[InternalCedeULAEReserveUSD])/NULLIF(edw_agg.[InternalCedeULAEReserveUSD],0)) [InternalCedeULAEReserveUSD] 
		INTO	#tmpBulk
		FROM	stg.BulkAdjustment ba
		JOIN	
			(
				SELECT 'Reverse' AS AdjType, 0 AS PeriodShift, 1.0 AS d_c
				UNION ALL
				SELECT 'Reverse' AS AdjType, 1 AS PeriodShift, -1.0 AS d_c
				UNION ALL
				SELECT 'Static' AS AdjType, 0 AS PeriodShift, 1.0 AS d_c
			) at ON at.AdjType = ba.[Reversing Static]
		JOIN [amlg].[dimDate] accdt ON DATEADD(month, at.PeriodShift, CONVERT(DATETIME, [Period] + '/01')) = accdt.[Date]
		JOIN
		(	
			SELECT		lc.[L01],
						lc.[L03],
						accdt.[YearCode],
						SUM(ibnr.[GrossIBNRUSD]) [GrossIBNRUSD],
						SUM(ibnr.[ExternalCedeIBNRUSD]) [ExternalCedeIBNRUSD],
						SUM(ibnr.[InternalCedeIBNRUSD]) [InternalCedeIBNRUSD],
						SUM(ibnr.[ULAEReserveUSD]) [ULAEReserveUSD],
						SUM(ibnr.[InternalCedeULAEReserveUSD]) [InternalCedeULAEReserveUSD]
			FROM		[amlg].[fctIBNR] ibnr
			JOIN		[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = ibnr.[LedgerCodeKey]
			JOIN		[amlg].[dimJurisdiction] jur ON lc.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			JOIN		[amlg].[dimDate] accdt ON accdt.[DateKey] = ibnr.[AccountingDateKey]
			JOIN		[amlg].[dimDataSource] ds ON ds.DataSourceKey = ibnr.DataSourceKey AND ds.[DataSourceName] = 'EDW'
			WHERE		ibnr.[AccountingDateKey] BETWEEN @StartDateKey AND @EndDateKey
			GROUP BY	lc.[L01],
						lc.[L03],
						accdt.[YearCode]
		) edw_agg ON edw_agg.[L01] = ba.[L01]
				AND	 edw_agg.[L03] = ba.[L03]
				AND	 edw_agg.[YearCode] = accdt.[YearCode]
		JOIN
		(	
			SELECT		lc.[L01],
						lc.[L03],
						accdt.[YearCode],
						ibnr.[EdwDateKey],
						ibnr.[PolicyContractKey],
						ibnr.[YearKey],
						ibnr.[OriginalCurrencyKey],
						ibnr.[OrganisationKey],
						ibnr.[LedgerCodeKey],
						ibnr.[SolvencyClassKey],
						ibnr.[ParticipantKey],
						ibnr.[SolvencyLocationKey],
						ibnr.[SCRLocationKey],
						ibnr.[RiskCodeKey],
						SUM(ibnr.[GrossIBNRUSD]) [GrossIBNRUSD],
						SUM(ibnr.[ExternalCedeIBNRUSD]) [ExternalCedeIBNRUSD],
						SUM(ibnr.[InternalCedeIBNRUSD]) [InternalCedeIBNRUSD],
						SUM(ibnr.[ULAEReserveUSD]) [ULAEReserveUSD],
						SUM(ibnr.[InternalCedeULAEReserveUSD]) [InternalCedeULAEReserveUSD]
			FROM		[amlg].[fctIBNR] ibnr
			JOIN		[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = ibnr.[LedgerCodeKey]
			JOIN		[amlg].[dimJurisdiction] jur ON lc.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			JOIN		[amlg].[dimDate] accdt ON accdt.[DateKey] = ibnr.[AccountingDateKey]
			JOIN		[amlg].[dimDataSource] ds ON ds.DataSourceKey = ibnr.DataSourceKey AND ds.[DataSourceName] = 'EDW'
			WHERE		ibnr.[AccountingDateKey] BETWEEN @StartDateKey AND @EndDateKey
			GROUP BY	lc.[L01],
						lc.[L03],
						accdt.[YearCode],
						ibnr.[EdwDateKey],
						ibnr.[PolicyContractKey],
						ibnr.[YearKey],
						ibnr.[OriginalCurrencyKey],
						ibnr.[OrganisationKey],
						ibnr.[LedgerCodeKey],
						ibnr.[SolvencyClassKey],
						ibnr.[ParticipantKey],
						ibnr.[SolvencyLocationKey],
						ibnr.[SCRLocationKey],
						ibnr.[RiskCodeKey]
		) edw ON edw.[L01] = ba.[L01]
			AND	 edw.[L03] = ba.[L03]
			AND	 edw.[YearCode] = accdt.[YearCode]
		WHERE ba.[Jurisdiction] = @vchJurisdictionCode 
		AND accdt.[DateKey] BETWEEN @StartDateKey AND @EndDateKey


		IF @bitMaintainHistory = 1 
		BEGIN
			INSERT INTO #tmpBulk WITH (TABLOCK)
			( 
				[InsertAuditKey],
				[DataSourceKey],
				[PolicyContractKey],
				[YearKey],
				[OriginalCurrencyKey],
				[OrganisationKey],
				[LedgerCodeKey],
				[SolvencyClassKey],
				[AccountingDateKey],
				[EdwDateKey],
				[ParticipantKey],
				[SolvencyLocationKey],
				[RiskCodeKey],
				[SCRLocationKey],
				[GrossIBNRUSD],
				[ExternalCedeIBNRUSD],
				[InternalCedeIBNRUSD],
				[ULAEReserveUSD],
				[InternalCedeULAEReserveUSD]
			)
			SELECT 
				@intAuditKey [InsertAuditKey],
				ibnr.[DataSourceKey],
				ibnr.[PolicyContractKey],
				ibnr.[YearKey],
				ibnr.[OriginalCurrencyKey],
				ibnr.[OrganisationKey],
				ibnr.[LedgerCodeKey],
				ibnr.[SolvencyClassKey],
				ibnr.[AccountingDateKey],
				ibnr.[EdwDateKey],
				ibnr.[ParticipantKey],
				ibnr.[SolvencyLocationKey],
				ibnr.[SCRLocationKey],
				ibnr.[RiskCodeKey],
				[GrossIBNRUSD] *-1,
				[ExternalCedeIBNRUSD] *-1,
				[InternalCedeIBNRUSD] *-1,
				[ULAEReserveUSD] *-1,
				[InternalCedeULAEReserveUSD] *-1
			FROM	[amlg].[fctIBNR] ibnr
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = ibnr.[LedgerCodeKey]
			JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			WHERE	ibnr.[AccountingDateKey] BETWEEN @StartDateKey AND @EndDateKey
			AND		ibnr.[DataSourceKey] = @DataSourceKey
		END
		ELSE
		BEGIN
			DELETE	ibnr 
			FROM	[amlg].[fctIBNR] ibnr
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = ibnr.[LedgerCodeKey]
			JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			WHERE	ibnr.[AccountingDateKey] BETWEEN @StartDateKey AND @EndDateKey
			AND		ibnr.[DataSourceKey] = @DataSourceKey
		END

		INSERT INTO [amlg].[fctIBNR] WITH (TABLOCK)
			( 
				[InsertAuditKey],
				[DataSourceKey],
				[PolicyContractKey],
				[YearKey],
				[OriginalCurrencyKey],
				[OrganisationKey],
				[LedgerCodeKey],
				[SolvencyClassKey],
				[AccountingDateKey],
				[EdwDateKey],
				[ParticipantKey],
				[SolvencyLocationKey],
				[SCRLocationKey],
				[RiskCodeKey],
				[GrossIBNRExcMajorLossUSD],
				[GrossIBNRUSD],
				[ExternalCedeIBNRExcMajorLossUSD],
				[ExternalCedeIBNRUSD],
				[InternalCedeIBNRExcMajorLossUSD],
				[InternalCedeIBNRUSD],
				[ULAEReserveUSD],
				[InternalCedeULAEReserveUSD]
			)
		SELECT	[InsertAuditKey],
				[DataSourceKey],
				[PolicyContractKey],
				[YearKey],
				[OriginalCurrencyKey],
				[OrganisationKey],
				[LedgerCodeKey],
				[SolvencyClassKey],
				[AccountingDateKey],
				[EdwDateKey],
				[ParticipantKey],
				[SolvencyLocationKey],
				[SCRLocationKey],
				[RiskCodeKey],
				SUM([GrossIBNRUSD]) [GrossIBNRExcMajorLossUSD],
				SUM([GrossIBNRUSD]) [GrossIBNRUSD],
				SUM([ExternalCedeIBNRUSD]) [ExternalCedeIBNRExcMajorLossUSD],
				SUM([ExternalCedeIBNRUSD]) [ExternalCedeIBNRUSD],
				SUM([InternalCedeIBNRUSD]) [InternalCedeIBNRExcMajorLossUSD],
				SUM([InternalCedeIBNRUSD]) [InternalCedeIBNRUSD],
				SUM([ULAEReserveUSD]) [ULAEReserveUSD],
				SUM([InternalCedeULAEReserveUSD]) [InternalCedeULAEReserveUSD]
		FROM #tmpBulk
		GROUP BY [InsertAuditKey],
				[DataSourceKey],
				[PolicyContractKey],
				[YearKey],
				[OriginalCurrencyKey],
				[OrganisationKey],
				[LedgerCodeKey],
				[SolvencyClassKey],
				[AccountingDateKey],
				[EdwDateKey],
				[ParticipantKey],
				[SolvencyLocationKey],
				[SCRLocationKey],
				[RiskCodeKey]
		HAVING SUM([GrossIBNRUSD]) != 0
			OR SUM([ExternalCedeIBNRUSD]) != 0
			OR SUM([InternalCedeIBNRUSD]) != 0
			OR SUM([ULAEReserveUSD]) != 0
			OR SUM([InternalCedeULAEReserveUSD]) != 0

		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		DROP TABLE #tmpBulk

		--------------------------------------------------------------------------------------------
		
		SET @vn_last_processed_event_id = SCOPE_IDENTITY()
		SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
		SELECT  @vn_max_event_id =  ETL.dbo.get_day_key(GETDATE()) --ISNULL(@vn_last_processed_event_id, @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
			@pn_rows_processed = @vn_rows_processed,
			@pdt_data_datetime = @vdt_data_datetime,
			@pdt_process_start_datetime = @vdt_process_start_datetime,
			@pdt_process_end_datetime = @vdt_process_end_datetime,
			@pn_error_number = @vn_error, @ps_comment = NULL,
			@pn_max_processed_event_id = @vn_max_event_id,
			@pn_max_external_event_id  = @vn_max_event_id,
			@ps_parameter = @vchJurisdictionCode			
						
    COMMIT TRANSACTION 

END TRY

BEGIN CATCH
        
    IF @@TRANCOUNT > 0 
        BEGIN
            ROLLBACK TRANSACTION ;
        END

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
	SET @vs_user_message = ERROR_MESSAGE() ;
    SET @vn_error_severity = ERROR_SEVERITY() ;
    SET @vn_error_state = ERROR_STATE() ;

	/*Update etl_controller:*/

    EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_data_datetime = @vdt_data_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
        @pn_max_processed_event_id = @vn_max_event_id,
		@ps_parameter = @vchJurisdictionCode
            
	/*Log error in error_log table */

    EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name, @user_message = @vs_user_message,
        @status = 0, @remedy = 'Contact EDW team'

	/*Raise error to SQL Agent*/
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH	

