-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadOrganisation


CREATE PROCEDURE [amlg].[spLoadOrganisation]
	(
		@vchJurisdictionCode VARCHAR(255),
		@intAuditKey INT,
		@dtPeriodStart DATETIME,
		@dtPeriodEnd DATETIME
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
	**		2021-12-15  Colin Daley			SD-175410 exclude new MINIMUM CEDED NET PREMIUM source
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
	--BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		INSERT INTO [amlg].[dimOrganisation] WITH (TABLOCK)
		(
			[InsertAuditKey],
			[BusinessTypeKey],
			[InsurerKey],
			[BranchKey],
			[IssuingBranchKey],
			[JurisdictionKey],
			[AffiliateBranchKey],
			[EdwLineOfBusinessKey],
			[LineOfBusinessKey],
			[MasterAffiliateFlag],
			[BranchCode],
			[AffiliateBranchCode],
			[ProductGroup],
			[Department],
			[PropertyCasualtyFlag], --[T9Code]
			[ActuarialLOB],
			[AwwFlag],
			[AffiliateDepartmentCode],
			[USBusinessTypeFlag],
			[MasterRegion],
			[AffiliateRegion],
			[PolicyLineOfBusiness],
			[PolicyLineOfBusinessCode],
			[LloydsClassOfBusinessCode],
			[LloydsClassOfBusiness],
			[HashValue]
		)
		SELECT	@intAuditKey,
				src.[BusinessTypeKey],
				src.[InsurerKey],
				src.[BranchKey],
				src.[IssuingBranchKey],
				jur.[JurisdictionKey],
				src.[AffiliateBranchKey],
				src.[EdwLineOfBusinessKey],
				src.[LineOfBusinessKey],
				src.[MasterAffiliateFlag],
				src.[BranchCode],
				src.[AffiliateBranchCode],
				src.[ProductGroup],
				src.[Department],
				src.[PropertyCasualtyFlag], --[T9Code]
				src.[ActuarialLOB],
				src.[AwwFlag],
				src.[AffiliateDepartmentCode],
				src.[USBusinessTypeFlag],
				src.[MasterRegion],
				src.[AffiliateRegion],
				src.[PolicyLineOfBusiness],
				src.[PolicyLineOfBusinessCode],
				src.[LloydsClassOfBusinessCode],
				src.[LloydsClassOfBusiness],
				src.[HashValue]
		FROM
		(
			SELECT	stg.[BusinessTypeKey],
					stg.[InsurerKey],
					stg.[BranchKey],
					stg.[IssuingBranchKey],
					stg.[AffiliateBranchKey],
					stg.[EdwLineOfBusinessKey],
					stg.[LineOfBusinessKey],
					stg.[MasterAffiliateFlag],
					stg.[BranchCode],
					stg.[AffiliateBranchCode],
					stg.[ProductGroup],
					stg.[Department],
					stg.[PropertyCasualtyFlag], --[T9Code]
					stg.[ActuarialLOB],
					stg.[AwwFlag],
					stg.[AffiliateDepartmentCode],
					stg.[USBusinessTypeFlag],
					stg.[MasterRegion],
					stg.[AffiliateRegion],
					stg.[PolicyLineOfBusiness],
					stg.[PolicyLineOfBusinessCode],
					stg.[LloydsClassOfBusinessCode],
					stg.[LloydsClassOfBusiness],
					stg.[HashValue]

			FROM
			(
				SELECT DISTINCT
						ISNULL(pco.[BusinessTypeKey], 0) [BusinessTypeKey],
						ISNULL(pco.[InsurerKey], 0) [InsurerKey],
						ISNULL(pco.[BranchKey], 0) [BranchKey],
						ISNULL(pco.[IssuingBranchKey], 0) [IssuingBranchKey],
						ISNULL(pco.[AffiliateBranchKey], 0) [AffiliateBranchKey],
						ISNULL(pco.[EdwLineOfBusinessKey], 0) [EdwLineOfBusinessKey],
						ISNULL(pco.[LineOfBusinessKey], 0) [LineOfBusinessKey],
						pco.[MasterAffiliateFlag],
						pco.[BranchCode],
						pco.[AffiliateBranchCode],
						pco.[ProductGroup],
						pco.[Department],
						pco.[PropertyCasualtyFlag], --[T9Code]
						pco.[ActuarialLOB],
						pco.[AwwFlag],
						pco.[AffiliateDepartmentCode],
						pco.[USBusinessTypeFlag],
						pco.[MasterRegion],
						pco.[AffiliateRegion],
						pco.[PolicyLineOfBusiness],
						pco.[PolicyLineOfBusinessCode],
						pco.[LloydsClassOfBusinessCode],
						pco.[LloydsClassOfBusiness],
						pco.[HashValue]
				FROM	[amlg].[vwPolicyContractOrganisation] pco
				WHERE	pco.[src_Code] IN 
					(
						SELECT	pol.[BE_ID] COLLATE DATABASE_DEFAULT
						FROM	[EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] uw
						JOIN	[EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] mpd ON uw.[DIRECT_MSTR_PLCY_OID] = mpd.[BE_ID] 
						JOIN	[EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] pol ON pol.[PLCY_NBR] = mpd.[PLCY_NBR]
						JOIN	[amlg].[dimLedger] ldg ON uw.[L01] COLLATE DATABASE_DEFAULT = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
						JOIN	[amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
						WHERE   uw.source_key <> 16 -- SD-175410
						UNION			
						SELECT	mc.[BE_ID] COLLATE DATABASE_DEFAULT
						FROM	[EDW_PREPROD].[dbo].[RS_TIRS_UNDERWRITING] uw
						JOIN	[EDW_PREPROD].[dbo].[MAP_CONTRACT_EDW] mc ON uw.[CONTRACT_NBR] = ISNULL(mc.[CONTRACT_NBR], mc.[CONTRACT_REFERENCE]) AND mc.[CNTRCT_SEC] = '$NOOID' AND mc.[END_DATE] = '9999-12-31' AND NOT mc.[BE_ID] = '-9999'
						JOIN	[amlg].[dimLedger] ldg ON uw.[L01] COLLATE DATABASE_DEFAULT = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
						JOIN	[amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
					)
			) stg
		) src
		JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionCode] = @vchJurisdictionCode
		WHERE NOT EXISTS
		(
			SELECT	1
			FROM	[amlg].[dimOrganisation] trg
			WHERE	trg.[HashValue] = src.[HashValue]
		)

		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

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
						
    --COMMIT TRANSACTION 

END TRY

BEGIN CATCH
        
    /*IF @@TRANCOUNT > 0 
        BEGIN
            ROLLBACK TRANSACTION ;
        END
	*/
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

