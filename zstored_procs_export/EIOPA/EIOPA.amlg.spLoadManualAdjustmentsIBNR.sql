-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadManualAdjustmentsIBNR


CREATE PROCEDURE amlg.spLoadManualAdjustmentsIBNR
	(
		@vchJurisdictionCode VARCHAR(255) = NULL,
		@intAuditKey INT,
		@dtPeriodStart DATETIME,
		@dtPeriodEnd DATETIME,
		@bitMaintainHistory BIT = 1
	)
AS

	/*****************************************************************************
	**		Name:	[amlg].[spLoad*]
	**		Desc:	This proc loads data into
	**          EIOPA.amlg.*
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2019-07-04	Max Hill			Adding to dbo.etl_controller
	**		2021-04-01  Colin Daley         SD-145060: As part of automating adjustment upload, use latest set of data from staging tables
	******************************************************************************/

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
				@TodayDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), GETDATE(), 112)),
				@DataSourceKey INT = 6,
				@stgManualAdjustmentEtlLogId int = (SELECT ISNULL(MAX(stg.[EtlLogId]),0) FROM stg.ManualAdjustment stg WHERE stg.[JurisdictionCode] = @vchJurisdictionCode)

		SELECT	@intAuditKey InsertAuditKey,
				@DataSourceKey DataSourceKey,
				ma.[InternalCessionPercent],
				ma.UnderwritingYear [YearKey],
				ccyOrig.CurrencyKey [OriginalCurrencyKey],
				sc.SolvencyClassKey,
				accdt.DateKey [AccountingDateKey],
				@TodayDateKey [EdwDateKey],
				prt.ParticipantKey,
				loc.LocationKey [SolvencyLocationKey],
				loc.LocationKey [SCRLocationKey],
				ISNULL([rcc].[RiskCodeKey],-1) AS [RiskCodeKey],

				CONVERT(DECIMAL(18,4), ma.GrossIBNRUSD*at.d_c) GrossIBNRUSD,
				CONVERT(DECIMAL(18,4), ma.ExternalCedeIBNRUSD*at.d_c) ExternalCedeIBNRUSD,
				CONVERT(DECIMAL(18,4), ma.InternalCedeIBNRUSD*at.d_c) InternalCedeIBNRUSD,
				CONVERT(DECIMAL(18,4), ma.ULAEReserveUSD*at.d_c) ULAEReserveUSD,
				CONVERT(DECIMAL(18,4), ma.InternalCedeULAEReserveUSD*at.d_c) InternalCedeULAEReserveUSD ,
				pcHashValue = CONVERT(VARCHAR(36), HASHBYTES('SHA1',
														'Manual Adjustment|' +
														ISNULL(CONVERT(VARCHAR(255), loc.[LocationKey]), '') + '|' +
														ISNULL(CONVERT(VARCHAR(255), ma.[InceptionDate], 112), '')
															)),
				lcHashValue = CONVERT(VARCHAR(36), HASHBYTES('SHA1',
														'Manual Adjustment|' +
														ma.[L01]+ '|' +
														ma.[L03]+ '|' +
														ISNULL(CONVERT(VARCHAR(255), ldg.JurisdictionKey), '') 
														)),
				orgHashValue = CONVERT(VARCHAR(36), HASHBYTES('SHA1',
														'Manual Adjustment|'
														+ ISNULL(ma.[ProductGroup], '') + '|' +
														+ ISNULL(ma.[ActuarialLOB], '') 
														))
		INTO	#tmpMA
		FROM	stg.ManualAdjustment ma
		JOIN	
			(
				SELECT 'Reverse' AS AdjType, 0 AS PeriodShift, 1.0 AS d_c
				UNION ALL
				SELECT 'Reverse' AS AdjType, 1 AS PeriodShift, -1.0 AS d_c
				UNION ALL
				SELECT 'Static' AS AdjType, 0 AS PeriodShift, 1.0 AS d_c
			) at ON at.AdjType = ma.ReversingStatic
		JOIN	[amlg].[dimDate] accdt ON DATEADD(month, at.PeriodShift, CONVERT(DATETIME, Period + '/01')) = accdt.Date
		JOIN	[amlg].[dimLedger] ldg ON ma.[L01] = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
		JOIN	[amlg].[dimLocation] loc ON loc.[Location] = ma.[SolvencyLocation] AND loc.[IsCurrent] = 1
		JOIN	[amlg].[dimSolvencyClass] sc ON sc.[src_Code] = ma.[SolvencyClassCode] AND sc.[IsCurrent] = 1
		JOIN	[amlg].[dimParticipant] prt ON prt.ParticipantCode = ma.ParticipantCode	AND prt.[IsCurrent] = 1
		JOIN	[amlg].[dimCurrency] ccyOrig ON ccyOrig.CurrencyCode = ma.OriginalCurrency 
		LEFT JOIN	[amlg].[dimRiskCode] rcc on ma.[RiskCode] = rcc.[RiskCode] AND rcc.[IsCurrent] = 1

		WHERE	ma.[JurisdictionCode] = @vchJurisdictionCode 
		AND		accdt.[DateKey] BETWEEN @StartDateKey AND @EndDateKey
		AND		ma.EtlLogId = @stgManualAdjustmentEtlLogId

		AND NOT (
					ISNULL(ma.GrossIBNRUSD,0) = 0
				AND	ISNULL(ma.ExternalCedeIBNRUSD,0) = 0
				AND	ISNULL(ma.InternalCedeIBNRUSD,0) = 0
				AND	ISNULL(ma.ULAEReserveUSD,0) = 0
				AND	ISNULL(ma.InternalCedeULAEReserveUSD,0) = 0 
				)
		
		SELECT	ma.*,
				pc.[PolicyContractKey],
				org.OrganisationKey,
				lc.LedgerCodeKey
		INTO	#tmpIBNR
		FROM	#tmpMA ma
		JOIN	[amlg].[dimPolicyContract] pc ON pc.[HashValue] = ma.[pcHashValue] AND pc.[IsCurrent] = 1
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[HashValue] = ma.[lcHashValue]
		JOIN	[amlg].[dimOrganisation] org ON org.[HashValue] = ma.[orgHashValue]

		IF @bitMaintainHistory = 1 
		BEGIN
			INSERT INTO #tmpIBNR WITH (TABLOCK)
			( 
				InsertAuditKey,
				DataSourceKey,
				PolicyContractKey,
				YearKey,
				OriginalCurrencyKey,
				OrganisationKey,
				LedgerCodeKey,
				SolvencyClassKey,
				AccountingDateKey,
				EdwDateKey,
				ParticipantKey,
				SolvencyLocationKey,
				SCRLocationKey,
				RiskCodeKey,
				InternalCessionPercent,
				GrossIBNRUSD,
				ExternalCedeIBNRUSD,
				InternalCedeIBNRUSD,
				ULAEReserveUSD,
				InternalCedeULAEReserveUSD
			)
			SELECT 
				@intAuditKey InsertAuditKey,
				ibnr.DataSourceKey,
				ibnr.PolicyContractKey,
				ibnr.YearKey,
				ibnr.OriginalCurrencyKey,
				ibnr.OrganisationKey,
				ibnr.LedgerCodeKey,
				ibnr.SolvencyClassKey,
				ibnr.AccountingDateKey,
				@TodayDateKey,
				ibnr.ParticipantKey,
				ibnr.SolvencyLocationKey,
				ibnr.SCRLocationKey,
				ibnr.RiskCodeKey,
				InternalCessionPercent,
				GrossIBNRUSD *-1,
				ExternalCedeIBNRUSD *-1,
				InternalCedeIBNRUSD *-1,
				ULAEReserveUSD *-1,
				InternalCedeULAEReserveUSD *-1
			FROM	amlg.fctIBNR ibnr
			JOIN	amlg.dimLedgerCode lc ON lc.LedgerCodeKey = ibnr.LedgerCodeKey
			JOIN	amlg.dimJurisdiction jur ON jur.JurisdictionKey = lc.JurisdictionKey AND jur.JurisdictionCode = @vchJurisdictionCode
			WHERE	ibnr.AccountingDateKey BETWEEN @StartDateKey AND @EndDateKey
			AND		ibnr.DataSourceKey = @DataSourceKey
		END
		ELSE
		BEGIN
			DELETE	ibnr 
			FROM	amlg.fctIBNR ibnr
			JOIN	amlg.dimLedgerCode lc ON lc.LedgerCodeKey = ibnr.LedgerCodeKey
			JOIN	amlg.dimJurisdiction jur ON jur.JurisdictionKey = lc.JurisdictionKey AND jur.JurisdictionCode = @vchJurisdictionCode
			WHERE	ibnr.AccountingDateKey BETWEEN @StartDateKey AND @EndDateKey
			AND		ibnr.DataSourceKey = @DataSourceKey
		END

		INSERT INTO amlg.fctIBNR WITH (TABLOCK)
			( 
				InsertAuditKey,
				DataSourceKey,
				PolicyContractKey,
				YearKey,
				OriginalCurrencyKey,
				OrganisationKey,
				LedgerCodeKey,
				SolvencyClassKey,
				AccountingDateKey,
				EdwDateKey,
				ParticipantKey,
				SolvencyLocationKey,
				SCRLocationKey,
				RiskCodeKey,
				InternalCessionPercent,
				GrossIBNRExcMajorLossUSD,
				GrossIBNRUSD,
				ExternalCedeIBNRExcMajorLossUSD,
				ExternalCedeIBNRUSD,
				InternalCedeIBNRExcMajorLossUSD,
				InternalCedeIBNRUSD,
				ULAEReserveUSD,
				InternalCedeULAEReserveUSD
			)
		SELECT	InsertAuditKey,
				DataSourceKey,
				PolicyContractKey,
				YearKey,
				OriginalCurrencyKey,
				OrganisationKey,
				LedgerCodeKey,
				SolvencyClassKey,
				AccountingDateKey,
				EdwDateKey,
				ParticipantKey,
				SolvencyLocationKey,
				SCRLocationKey,
				RiskCodeKey,
				InternalCessionPercent,
				SUM(GrossIBNRUSD) GrossIBNRExcMajorLossUSD,
				SUM(GrossIBNRUSD) GrossIBNRUSD,
				SUM(ExternalCedeIBNRUSD) ExternalCedeIBNRExcMajorLossUSD,
				SUM(ExternalCedeIBNRUSD) ExternalCedeIBNRUSD,
				SUM(InternalCedeIBNRUSD) InternalCedeIBNRExcMajorLossUSD,
				SUM(InternalCedeIBNRUSD) InternalCedeIBNRUSD,
				SUM(ULAEReserveUSD) ULAEReserveUSD,
				SUM(InternalCedeULAEReserveUSD) InternalCedeULAEReserveUSD
		FROM #tmpIBNR
		GROUP BY InsertAuditKey,
				DataSourceKey,
				PolicyContractKey,
				YearKey,
				OriginalCurrencyKey,
				OrganisationKey,
				LedgerCodeKey,
				SolvencyClassKey,
				AccountingDateKey,
				EdwDateKey,
				ParticipantKey,
				SolvencyLocationKey,
				SCRLocationKey,
				RiskCodeKey,
				InternalCessionPercent
		HAVING SUM(GrossIBNRUSD) != 0
			OR SUM(ExternalCedeIBNRUSD) != 0
			OR SUM(InternalCedeIBNRUSD) != 0
			OR SUM(ULAEReserveUSD) != 0
			OR SUM(InternalCedeULAEReserveUSD) != 0
			
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		DROP TABLE #tmpIBNR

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

