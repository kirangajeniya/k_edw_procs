-- Database: EIOPA
-- Schema: amlg
-- Procedure: spSnapshotRIPremiumLODRenewal


CREATE PROCEDURE [amlg].[spSnapshotRIPremiumLODRenewal]
	(
		@vchJurisdictionCode VARCHAR(255),
		@intDateKey INT
	)
AS

	/************************************************************************************************************************************************************
	**		Name:	[amlg].[spLoad*]
	**		Desc:	This proc loads data into
	**          EIOPA.amlg.*
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ----------------------------------------------------------------------------------------------------------------------
	**		2021-04-01  Colin Daley         SD-145060: As part of automating adjustment upload, use latest set of data from staging tables			
	**		2021-05-14	Colin Daley			SD-145061: encoding the credit rating bodge for Lloyds - set XA to A Rating 							   
	*************************************************************************************************************************************************************/

DECLARE @v_process_name VARCHAR(100) ,
    @v_last_processed_event_id BIGINT ,
    @v_max_event_id BIGINT ,
    @v_process_start_datetime DATETIME ,
    @v_process_end_datetime DATETIME ,
    @v_data_datetime DATETIME ,
    @v_rows_processed BIGINT ,
    @v_user_message VARCHAR(8000) ,
    @v_error INT ,
    @v_error_severity INT ,
    @v_error_state INT ,
    @v_object_name VARCHAR(50) 

SELECT	@v_error = 0,
		@v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID),
		@v_rows_processed = 0,
		@v_process_start_datetime = CURRENT_TIMESTAMP,
		@v_data_datetime = CONVERT(DATETIME,CONVERT(VARCHAR(8),@intDateKey),112)

BEGIN TRY 
	BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		DECLARE @intPreviousVersion INT,
				@intAuditKey INT,
				@vchInternalCedeParticipantCode VARCHAR(255),
				@DataSourceKey INT = 7,
				@stgRIPremiumLODRenewalEtlLogId int = (SELECT ISNULL(MAX(stg.[EtlLogId]),0) FROM stg.RIPremiumLODRenewal stg WHERE stg.[JurisdictionCode] = @vchJurisdictionCode)

		EXECUTE [amlg].[spGenerateAuditInfo] @vchAuditType = 'Regular Load', @intEtlLogId=0, @intAuditKey=@intAuditKey OUTPUT, @vchProcName='spLoadRIPremiumLODRenewalDummyDimensions'

		EXEC [amlg].[spLoadRIPremiumLODRenewalDummyDimensions] @vchJurisdictionCode=@vchJurisdictionCode, @intAuditKey=@intAuditKey

		EXECUTE [amlg].[spGenerateAuditInfo] @vchAuditType = 'Regular Load', @intEtlLogId=0, @intAuditKey=@intAuditKey OUTPUT, @vchProcName='spSnapshotRIPremiumLODRenewal'

		SELECT	@intPreviousVersion = MAX(snap.[InsertAuditKey])
		FROM	[amlg].[snapRIPremiumLODRenewal] snap
		JOIN	[amlg].[dimAudit] aud ON snap.[InsertAuditKey] = aud.[AuditKey]
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = snap.[LedgerCodeKey]
		JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		WHERE	snap.[AccountingDateKey] = @intDateKey
		AND		aud.[IsLatest] = 1

		IF @vchJurisdictionCode = 'EIOPA'
			SET	@vchInternalCedeParticipantCode = 'AWBDA'
		IF @vchJurisdictionCode = 'LLOYDS'
			SET	@vchInternalCedeParticipantCode = 'AWAC'

		INSERT INTO [amlg].[snapRIPremiumLODRenewal] WITH (TABLOCK)
			( 
				[InsertAuditKey],
				[DataSourceKey],
				[AccountingDateKey],
				[LedgerCodeKey],
				[OrganisationKey],
				[OriginalCurrencyKey],
				[SolvencyClassKey],
				[SolvencyLocationKey],
				[YearKey],
				[ParticipantKey],
				[SCRLocationKey],
				[RiskCodeKey],
				[RiPremiumLodRenewalInceptedUSD],
				[RiPremiumLodRenewalBrokerageInceptedUSD],
				[RiReserveLodRenewalInceptedUSD],
				[RiPremiumLodRenewalCommittedUSD],
				[RiPremiumLodRenewalBrokerageCommittedUSD],
				[RiReserveLodRenewalCommittedUSD],
				[ExternalBadDebtProvisionPercent],
				[InternalBadDebtProvisionPercent]
			)
		SELECT 
				@intAuditKey [InsertAuditKey],
				@DataSourceKey [DataSourceKey],
				@intDateKey [AccountingDateKey],
				lc.[LedgerCodeKey],
				org.[OrganisationKey],
				cur.[CurrencyKey] [OriginalCurrencyKey],
				scl.[SolvencyClassKey],
				loc.[LocationKey] [SolvencyLocationKey],
				yr.[YearKey],
				prt.[ParticipantKey],
				loc.[LocationKey] [SCRLocationKey],
				ISNULL(rcc.[RiskCodeKey], -1) [RiskCodeKey],
				rip.[RiPremiumLodRenewalIncepted],
				rip.[RiPremiumLodRenewalBrokerageIncepted],
				rip.[RiReserveLodRenewalIncepted],
				rip.[RiPremiumLodRenewalCommitted],
				rip.[RiPremiumLodRenewalBrokerageCommitted],
				rip.[RiReserveLodRenewalCommitted],
				ebdpp.[Bad Debt Provision Percent],
				ibdpp.[Bad Debt Provision Percent]
		FROM	[stg].[RIPremiumLODRenewal] rip
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[HashValue] = CONVERT(VARCHAR(36), HASHBYTES('SHA1',
																'RI Premium LOD Renewal|' +
																rip.[L01]+ '|' +
																rip.[L03]+ '|' +
																ISNULL(CONVERT(VARCHAR(255), lc.JurisdictionKey), '') 
																))
		JOIN	[amlg].[dimOrganisation] org ON org.[HashValue] = CONVERT(VARCHAR(36), HASHBYTES('SHA1',
																'RI Premium LOD Renewal|'
															   + ISNULL(rip.[ProductGroup], '') + '|' +
															   + ISNULL(rip.[ActuarialLOB], '') 
																))
		JOIN	[amlg].[dimCurrency] cur ON cur.[CurrencyCode] = rip.[OriginalCurrency] AND cur.[IsCurrent] = 1
		JOIN	[amlg].[dimSolvencyClass] scl ON scl.[SolvencyClassCode] = rip.[SolvencyClassCode] AND scl.[IsCurrent] = 1
		JOIN	[amlg].[dimLocation] loc ON loc.[Location] = rip.[SolvencyLocation] AND loc.[IsCurrent] = 1
		JOIN	[amlg].[dimYear] yr ON yr.[Year] = rip.[UnderwritingYear]
		JOIN	[amlg].[dimParticipant] prt ON prt.[ParticipantCode] = rip.[ParticipantCode] AND prt.[IsCurrent] = 1
		JOIN	[amlg].[dimDate] pdt ON rip.[AccountingDate] = pdt.[Date]
		LEFT JOIN	[amlg].[dimRiskCode] rcc ON rcc.[RiskCode] = rip.[RiskCode] AND rcc.[IsCurrent] = 1
		LEFT JOIN	[MDS].[mdm].[Product_Group] pg ON CONVERT(VARCHAR(255), pg.[Name]) COLLATE DATABASE_DEFAULT = ISNULL(NULLIF(org.[ProductGroup],''), '[BLANK]')
		LEFT JOIN	[amlg].[dimCreditQuality] ecq ON prt.[CreditQualityKey] = ecq.[SKey]
		LEFT JOIN	[MDS].[mdm].[Credit_Rating_Sub_Rating] ecrsr ON ecq.[Rating] = CONVERT(VARCHAR(255), ecrsr.[Code]) COLLATE DATABASE_DEFAULT
		LEFT JOIN	[MDS].[mdm].[Bad_Debt_Provision_Percent] ebdpp ON ebdpp.[Tail_Id] = pg.[Tail_Id]
																AND CONVERT(VARCHAR(255), ebdpp.[Jurisdiction_Code]) COLLATE DATABASE_DEFAULT = @vchJurisdictionCode
																-- SD-145061: encoding the credit rating bodge for Lloyds - set XA to A Rating 
																AND CONVERT(VARCHAR(255), ebdpp.[Credit Rating_Code]) COLLATE DATABASE_DEFAULT = CONVERT(VARCHAR(255), CASE WHEN ecrsr.[Code] = 'XA' AND @vchJurisdictionCode = 'LLoyds' THEN 'A' ELSE ecrsr.[Credit Rating_Code] END) COLLATE DATABASE_DEFAULT												
		LEFT JOIN	[amlg].[dimParticipant] ipart ON ipart.[ParticipantCode] = @vchInternalCedeParticipantCode AND ipart.[IsCurrent] = 1
		LEFT JOIN	[amlg].[dimCreditQuality] icq ON ipart.[CreditQualityKey] = icq.[SKey]
		LEFT JOIN	[MDS].[mdm].[Credit_Rating_Sub_Rating] icrsr ON icq.[Rating] = CONVERT(VARCHAR(255), icrsr.[Code]) COLLATE DATABASE_DEFAULT
		LEFT JOIN	[MDS].[mdm].[Bad_Debt_Provision_Percent] ibdpp ON ibdpp.[Tail_Id] = pg.[Tail_Id] 
																AND CONVERT(VARCHAR(255), ibdpp.[Jurisdiction_Code]) COLLATE DATABASE_DEFAULT = @vchJurisdictionCode
																AND CONVERT(VARCHAR(255), ibdpp.[Credit Rating_Code]) COLLATE DATABASE_DEFAULT = CONVERT(VARCHAR(255), icrsr.[Credit Rating_Code]) COLLATE DATABASE_DEFAULT
																-- SD-145061: encoding the credit rating bodge for Lloyds - set XA to A Rating 
																AND CONVERT(VARCHAR(255), ibdpp.[Credit Rating_Code]) COLLATE DATABASE_DEFAULT = CONVERT(VARCHAR(255), CASE WHEN icrsr.[Code] = 'XA' AND @vchJurisdictionCode = 'LLoyds' THEN 'A' ELSE icrsr.[Credit Rating_Code] END) COLLATE DATABASE_DEFAULT
		WHERE	pdt.[DateKey] = @intDateKey
		AND		rip.[JurisdictionCode] = @vchJurisdictionCode
		AND		rip.EtlLogId = @stgRIPremiumLODRenewalEtlLogId

		SET @v_rows_processed = @@ROWCOUNT

		IF NOT @intPreviousVersion IS NULL
		BEGIN
			UPDATE	[amlg].[dimAudit]
			SET		[IsLatest] = 0
			WHERE	[AuditKey] = @intPreviousVersion
		END


		--------------------------------------------------------------------------------------------
		/*Gather info for etl_controller*/
		SET @v_last_processed_event_id = SCOPE_IDENTITY()
		SET @v_process_end_datetime = CURRENT_TIMESTAMP
		SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
											@v_max_event_id)                                                      

		/*Update etl_controller:*/
                       
		EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
			@pn_rows_processed = @v_rows_processed,
			@pdt_data_datetime = @v_data_datetime,
			@pdt_process_start_datetime = @v_process_start_datetime,
			@pdt_process_end_datetime = @v_process_end_datetime,
			@pn_error_number = @v_error, @ps_comment = NULL,
			@pn_max_processed_event_id = @v_max_event_id,
			@ps_parameter = @vchJurisdictionCode
							
	COMMIT TRANSACTION
  
END TRY

BEGIN CATCH
        
    IF @@TRANCOUNT > 0
        BEGIN
            ROLLBACK TRANSACTION;
        END

    SET @v_process_end_datetime = CURRENT_TIMESTAMP
	SET @v_user_message = ERROR_MESSAGE();
    SET @v_error_severity = ERROR_SEVERITY();
    SET @v_error_state = ERROR_STATE();

                
	/*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
        @pn_rows_processed = @v_rows_processed,
        @pdt_process_start_datetime = @v_process_start_datetime,
        @pdt_data_datetime = @v_data_datetime,
        @pdt_process_end_datetime = @v_process_end_datetime,
        @pn_error_number = @v_error, @ps_comment = @v_user_message,
        @pn_max_processed_event_id = @v_max_event_id,
		@ps_parameter = @vchJurisdictionCode
            
	/*Log error in error_log table */

    EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
        @object_name = @v_object_name, @user_message = @v_user_message,
        @status = 0, @remedy = 'Contact EDW team'
			
	/*Raise error to SQL Agent*/
    RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

END CATCH
-- SD-145060
