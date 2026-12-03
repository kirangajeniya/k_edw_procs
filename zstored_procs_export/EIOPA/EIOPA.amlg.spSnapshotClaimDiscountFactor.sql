-- Database: EIOPA
-- Schema: amlg
-- Procedure: spSnapshotClaimDiscountFactor


CREATE PROCEDURE [amlg].[spSnapshotClaimDiscountFactor]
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
	**		2022-05-30  Colin Daley         SD-193413: integrate dimDiscountFactor to allow selection of discount factors based on EIOPA, Lloyds or PRA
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
				@stgClaimDiscountFactorEtlLogId int = (SELECT ISNULL(MAX(stg.[EtlLogId]),0) FROM stg.ClaimDiscountFactor stg WHERE stg.[JurisdictionCode] = @vchJurisdictionCode)

		EXECUTE [amlg].[spGenerateAuditInfo] @vchAuditType = 'Regular Load', @intEtlLogId=0, @intAuditKey=@intAuditKey OUTPUT

		SELECT	@intPreviousVersion = MAX(snap.[InsertAuditKey])
		FROM	[amlg].[snapClaimDiscountFactor] snap
		JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = snap.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		JOIN	[amlg].[dimAudit] aud ON snap.[InsertAuditKey] = aud.[AuditKey]
		WHERE	snap.[AccountingDateKey] = @intDateKey
		AND		aud.[IsLatest] = 1


		INSERT INTO [amlg].[snapClaimDiscountFactor] WITH (TABLOCK)
			( 
				[InsertAuditKey],
				[JurisdictionKey],
				[AccountingDateKey],
				[SolvencyClassKey],
				[YearKey],
				[ClaimDiscountFactorPremiumProvision],
				[ClaimDiscountFactorClaimProvision],
				[CurrencyKey],
				[DiscountFactorKey]
			)
		SELECT	@intAuditKey [InsertAuditKey],
				jur.[JurisdictionKey],
				@intDateKey [AccountingDateKey],
				sc.[SolvencyClassKey],
				yr.[YearKey],
				cdf.[ClaimDiscountFactorPremiumProvision],
				cdf.[ClaimDiscountFactorClaimProvision],
				cur.[CurrencyKey],
				df.[DiscountFactorKey]
		FROM	[stg].[ClaimDiscountFactor] cdf
		JOIN	[amlg].[dimSolvencyClass] sc ON sc.[SolvencyClassCode] = cdf.[SolvencyClassCode]
		JOIN	[amlg].[dimYear] yr ON yr.[Year] = cdf.[Year]
		JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionCode] = REPLACE(cdf.[JurisdictionCode],'PRA','EIOPA') AND jur.[IsCurrent] = 1
		JOIN	[amlg].[dimCurrency] cur ON cur.[CurrencyCode] = cdf.[CurrencyCode] AND cur.[IsCurrent] = 1
		JOIN	[amlg].[dimDiscountFactor] df ON cdf.JurisdictionCode = df.DiscountFactor AND jur.JurisdictionKey = df.JurisdictionKey AND df.[IsCurrent] = 1
		WHERE	REPLACE(cdf.[JurisdictionCode],'PRA','EIOPA') = @vchJurisdictionCode
		AND		EtlLogId = @stgClaimDiscountFactorEtlLogId
		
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

