-- Database: EIOPA
-- Schema: amlg
-- Procedure: spSnapshotPrudenceMarginInReserves


CREATE PROCEDURE [amlg].[spSnapshotPrudenceMarginInReserves]
	(
		@vchJurisdictionCode VARCHAR(255),
		@intDateKey INT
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
	**		2021-05-14	Colin Daley			SD-145061: encoding the credit rating bodge for Lloyds - set XA to A Rating 
	**		2022-05-27	ststeedman			SD-192178: Add L01
	**		2022-06-08	ststeedman			SD-185217: TP Change - Bad Debt %s - redirected to class_of_business for Lloyds only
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
		@vdt_data_datetime = CONVERT(DATETIME,CONVERT(VARCHAR(8),@intDateKey),112)

BEGIN TRY 
	BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		DECLARE @intPreviousVersion INT,
				@intAuditKey INT,
				@vchInternalCedeParticipantCode VARCHAR(255),
				@stgPrudenceMarginInReservesEtlLogId int = (SELECT ISNULL(MAX(stg.[EtlLogId]),0) FROM stg.PrudenceMarginInReserves stg WHERE stg.[JurisdictionCode] = @vchJurisdictionCode)

		EXECUTE [amlg].[spGenerateAuditInfo] @vchAuditType = 'Regular Load', @intEtlLogId=0, @intAuditKey=@intAuditKey OUTPUT

		SELECT	@intPreviousVersion = MAX(snap.[InsertAuditKey])
		FROM	[amlg].[snapPrudenceMarginInReserves] snap
		JOIN	[amlg].[dimAudit] aud ON snap.[InsertAuditKey] = aud.[AuditKey]
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = snap.[LedgerCodeKey]
		JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		WHERE	snap.[AccountingDateKey] = @intDateKey
		AND		aud.[IsLatest] = 1


		IF @vchJurisdictionCode = 'EIOPA'
			SET	@vchInternalCedeParticipantCode = 'AWBDA'
		IF @vchJurisdictionCode = 'LLOYDS'
			SET	@vchInternalCedeParticipantCode = 'AWAC'

		INSERT INTO [amlg].[snapPrudenceMarginInReserves] WITH (TABLOCK)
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
				[ParticipantKey],
				[SolvencyLocationKey],
				[SCRLocationKey],
				[riskCodeKey],
				[InternalCessionPercent],
				[GrossPrudenceMarginInReservesUSD],
				[ExternalCedePrudenceMarginInReservesUSD],
				[InternalCedePrudenceMarginInReservesUSD],
				[ExternalBadDebtProvisionPercent],
				[InternalBadDebtProvisionPercent],
				[L01]
			)
		SELECT	@intAuditKey [InsertAuditKey],
				edw.[DataSourceKey],
				edw.[PolicyContractKey],
				edw.[YearKey],
				edw.[OriginalCurrencyKey],
				edw.[OrganisationKey],
				edw.[LedgerCodeKey],
				edw.[SolvencyClassKey],
				@intDateKey [AccountingDateKey],
				edw.[ParticipantKey],
				edw.[SolvencyLocationKey],
				edw.[SCRLocationKey],
				edw.[riskCodeKey],
				edw.[InternalCessionPercent],
				[GrossPrudenceMarginInReservesUSD]*(edw.[1136 Reserved Claims on EP]/NULLIF(edw_agg.[1136 Reserved Claims on EP],0)) [GrossPrudenceMarginInReservesUSD],
				[ExternalCedePrudenceMarginInReservesUSD]*(edw.[1170 Reserves On External Cede Claims On EP]/NULLIF(edw_agg.[1170 Reserves On External Cede Claims On EP],0)) [ExternalCedePrudenceMarginInReservesUSD],
				[InternalCedePrudenceMarginInReservesUSD]*(edw.[1170 Reserves On Internal Cede Claims On EP]/NULLIF(edw_agg.[1170 Reserves On Internal Cede Claims On EP],0)) [InternalCedePrudenceMarginInReservesUSD],
	 			ebdpp.[Bad Debt Provision Percent] [ExternalBadDebtProvisionPercent],
				ibdpp.[Bad Debt Provision Percent] [InternalBadDebtProvisionPercent],
				pmir.[L01]
		FROM	stg.PrudenceMarginInReserves pmir
		JOIN	[amlg].[dimSolvencyClass] sc ON sc.[SolvencyClassCode] = pmir.[SolvencyClassCode]
		JOIN
		(	
			SELECT		tp.[YearKey],
						sc.[SolvencyClassCode],
						lc.[L01],
						CONVERT(DECIMAL(18,4), SUM(ISNULL(tp.[OutstandingClaimsCurrentUSD],0) + ISNULL(tp.[GrossIBNRUSD],0))) [1136 Reserved Claims on EP],
						CONVERT(DECIMAL(18,4), SUM(ISNULL(tp.[ExternalCedeOutstandingClaimsCurrentUSD],0) + ISNULL([ExternalCedeIBNRUSD],0))) [1170 Reserves On External Cede Claims On EP],
						CONVERT(DECIMAL(18,4), SUM(ISNULL(tp.[InternalCedeOutstandingClaimsUSD],0) + ISNULL([InternalCedeIBNRUSD],0))) [1170 Reserves On Internal Cede Claims On EP]
			FROM		[amlg].[TechnicalProvisions] tp
			JOIN		[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = tp.[LedgerCodeKey]
			JOIN		[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			JOIN		[amlg].[dimAudit] aud ON aud.[AuditKey] = tp.[InsertAuditKey] AND aud.[IsLatest] = 1
			JOIN		[amlg].[dimSolvencyClass] sc ON tp.[SolvencyClassKey] = sc.[SolvencyClassKey]
			WHERE		tp.[AccountingDateKey] = @intDateKey
			GROUP BY	tp.[YearKey],
						sc.[SolvencyClassCode],
						lc.[L01]	
			HAVING		SUM(ISNULL(tp.[OutstandingClaimsCurrentUSD],0) + ISNULL(tp.[GrossIBNRUSD],0)) != 0
			OR			SUM(ISNULL(tp.[ExternalCedeOutstandingClaimsCurrentUSD],0) + ISNULL([ExternalCedeIBNRUSD],0)) != 0
			OR			SUM(ISNULL(tp.[InternalCedeOutstandingClaimsUSD],0) + ISNULL([InternalCedeIBNRUSD],0)) != 0	
		) edw_agg ON edw_agg.[YearKey] = pmir.[Year]
				AND	 edw_agg.[SolvencyClassCode] = pmir.[SolvencyClassCode]
				AND  edw_agg.[L01] = pmir.[L01]
		JOIN
		(	
			SELECT		tp.[YearKey],
						sc.[SolvencyClassCode],
						lc.[L01],
						tp.[DataSourceKey],
						tp.[PolicyContractKey],
						tp.[OriginalCurrencyKey],
						tp.[OrganisationKey],
						tp.[LedgerCodeKey],
						tp.[SolvencyClassKey],
						tp.[ParticipantKey],
						tp.[SolvencyLocationKey],
						tp.[SCRLocationKey],
						tp.[RiskCodeKey],
						tp.[InternalCessionPercent],
						CONVERT(DECIMAL(18,4), SUM(ISNULL(tp.[OutstandingClaimsCurrentUSD],0) + ISNULL(tp.[GrossIBNRUSD],0))) [1136 Reserved Claims on EP],
						CONVERT(DECIMAL(18,4), SUM(ISNULL(tp.[ExternalCedeOutstandingClaimsCurrentUSD],0) + ISNULL([ExternalCedeIBNRUSD],0))) [1170 Reserves On External Cede Claims On EP],
						CONVERT(DECIMAL(18,4), SUM(ISNULL(tp.[InternalCedeOutstandingClaimsUSD],0) + ISNULL([InternalCedeIBNRUSD],0))) [1170 Reserves On Internal Cede Claims On EP]
			FROM		[amlg].[TechnicalProvisions] tp
			JOIN		[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = tp.[LedgerCodeKey]
			JOIN		[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			JOIN		[amlg].[dimAudit] aud ON aud.[AuditKey] = tp.[InsertAuditKey] AND aud.[IsLatest] = 1
			JOIN		[amlg].[dimSolvencyClass] sc ON sc.[SolvencyClassKey] = tp.[SolvencyClassKey]
			WHERE		tp.[AccountingDateKey] = @intDateKey
			GROUP BY	tp.[YearKey],
						sc.[SolvencyClassCode],
						lc.[L01],
						tp.[DataSourceKey],
						tp.[PolicyContractKey],
						tp.[OriginalCurrencyKey],
						tp.[OrganisationKey],
						tp.[LedgerCodeKey],
						tp.[SolvencyClassKey],
						tp.[ParticipantKey],
						tp.[SolvencyLocationKey],
						tp.[SCRLocationKey],
						tp.[RiskCodeKey],
						tp.[InternalCessionPercent]
			HAVING		SUM(ISNULL(tp.[OutstandingClaimsCurrentUSD],0) + ISNULL(tp.[GrossIBNRUSD],0)) != 0
			OR			SUM(ISNULL(tp.[ExternalCedeOutstandingClaimsCurrentUSD],0) + ISNULL([ExternalCedeIBNRUSD],0)) != 0
			OR			SUM(ISNULL(tp.[InternalCedeOutstandingClaimsUSD],0) + ISNULL([InternalCedeIBNRUSD],0)) != 0
		) edw ON edw.[YearKey] = pmir.[Year]
				AND	 edw.[SolvencyClassCode] = pmir.[SolvencyClassCode]
				AND  edw.[L01] = pmir.[L01]

		JOIN		[amlg].[dimOrganisation] org ON edw.[OrganisationKey] = org.[OrganisationKey]
        -- SD-185217 Join to one but not both according to @vchJurisdictionCode
		LEFT JOIN	[MDS].[mdm].[Product_Group] pg ON CONVERT(VARCHAR(255), pg.[Name]) COLLATE DATABASE_DEFAULT = ISNULL(NULLIF(org.[ProductGroup],''), '[BLANK]')
		LEFT JOIN	[MDS].[mdm].[Class_Of_Business] cob ON CONVERT(VARCHAR(255), cob.[Code]) COLLATE DATABASE_DEFAULT = ISNULL(NULLIF(org.[LloydsClassOfBusinessCode],''), '[BLANK]')

		LEFT JOIN	[amlg].[dimParticipant] epart ON edw.ParticipantKey = epart.[ParticipantKey] 
		LEFT JOIN	[amlg].[dimCreditQuality] ecq ON epart.[CreditQualityKey] = ecq.[SKey]
		LEFT JOIN	[MDS].[mdm].[Credit_Rating_Sub_Rating] ecrsr ON ecq.[Rating] = CONVERT(VARCHAR(255), ecrsr.[Code]) COLLATE DATABASE_DEFAULT
		LEFT JOIN	[MDS].[mdm].[Bad_Debt_Provision_Percent] ebdpp ON ebdpp.[Tail_Id] = IIF(@vchJurisdictionCode = 'Lloyds', cob.[Tail_Id], pg.[Tail_Id])
																AND CONVERT(VARCHAR(255), ebdpp.[Jurisdiction_Code]) COLLATE DATABASE_DEFAULT = @vchJurisdictionCode
																-- SD-145061: encoding the credit rating bodge for Lloyds - set XA to A Rating 
																AND CONVERT(VARCHAR(255), ebdpp.[Credit Rating_Code]) COLLATE DATABASE_DEFAULT = CONVERT(VARCHAR(255), CASE WHEN ecrsr.[Code] = 'XA' AND @vchJurisdictionCode = 'LLoyds' THEN 'A' ELSE ecrsr.[Credit Rating_Code] END) COLLATE DATABASE_DEFAULT			
		LEFT JOIN	[amlg].[dimParticipant] ipart ON ipart.[ParticipantCode] = @vchInternalCedeParticipantCode AND ipart.[IsCurrent] = 1
		LEFT JOIN	[amlg].[dimCreditQuality] icq ON ipart.[CreditQualityKey] = icq.[SKey]
		LEFT JOIN	[MDS].[mdm].[Credit_Rating_Sub_Rating] icrsr ON icq.[Rating] = CONVERT(VARCHAR(255), icrsr.[Code]) COLLATE DATABASE_DEFAULT
		LEFT JOIN	[MDS].[mdm].[Bad_Debt_Provision_Percent] ibdpp ON ibdpp.[Tail_Id] = IIF(@vchJurisdictionCode = 'Lloyds', cob.[Tail_Id], pg.[Tail_Id])
																AND CONVERT(VARCHAR(255), ibdpp.[Jurisdiction_Code]) COLLATE DATABASE_DEFAULT = @vchJurisdictionCode
																-- SD-145061: encoding the credit rating bodge for Lloyds - set XA to A Rating 
																AND CONVERT(VARCHAR(255), ibdpp.[Credit Rating_Code]) COLLATE DATABASE_DEFAULT = CONVERT(VARCHAR(255), CASE WHEN icrsr.[Code] = 'XA' AND @vchJurisdictionCode = 'LLoyds' THEN 'A' ELSE icrsr.[Credit Rating_Code] END) COLLATE DATABASE_DEFAULT
		WHERE pmir.[JurisdictionCode] = @vchJurisdictionCode
		AND	  pmir.EtlLogId = @stgPrudenceMarginInReservesEtlLogId
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		IF NOT @intPreviousVersion IS NULL
		BEGIN
			UPDATE	[amlg].[dimAudit]
			SET		[IsLatest] = 0
			WHERE	[AuditKey] = @intPreviousVersion
		END

		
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
	SET @vs_user_message = ERROR_MESSAGE();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();
                
	/*Update etl_controller:*/
    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_data_datetime = @vdt_data_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
        @pn_max_processed_event_id = @vn_max_event_id,
		@ps_parameter = @vchJurisdictionCode
            
	/*Log error in error_log table */
    EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name, @user_message = @vs_user_message,
        @status = 0, @remedy = 'Contact EDW team'
			
	/*Raise error to SQL Agent*/
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH	

