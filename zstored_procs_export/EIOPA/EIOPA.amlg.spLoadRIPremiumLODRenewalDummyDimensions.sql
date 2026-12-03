-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadRIPremiumLODRenewalDummyDimensions



CREATE     PROCEDURE [amlg].[spLoadRIPremiumLODRenewalDummyDimensions]
	(
		@vchJurisdictionCode VARCHAR(255) = NULL,
		@intAuditKey INT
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
	**      2025-03-31  Bindu TA            FINBAU-365: The change has been made to overcome performance issue in Cube processing, ensuring that numerical values in the actuarial lob field from old files are not picked up,  while still allowing the system to capture new actuarial lob data.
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
		@v_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY 
	BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		DECLARE @DataSourceKey INT,
				
				--FINBAU-365 - Pulling data from UserAudit table to exclude old numerical data and include new actuarial lob data
				@stgRIPremiumLODRenewalEtlLogId int = (SELECT Max(etllogid) from stg.UserAUDIT
														where JurisdictionCode = @vchJurisdictionCode AND [Procedure]= 'TEMPLATE' AND  Description = 'RI Adjustment' AND Action = 'uploaded' )


		SELECT  @DataSourceKey = DataSourceKey
		FROM    amlg.dimDataSource
		WHERE   DataSourceName = 'RI Premium LOD Renewal'
				AND DataSourceGroup = 'Actuarial Adjustments';

		-- Ledger Code dummy record from RI Premium LOD Renewal

		INSERT INTO [amlg].[dimLedgerCode]
		(
			[InsertAuditKey],
			[L01],
			[L02],
			[L03],
			[L04],
			[L05],
			[L06],
			[L07],
			[L08],
			[L09],
			[L10],
			[L01_Description], 
			[L02_Description], 
			[L03_Description],
			[L04_Description],
			[L05_Description],
			[L06_Description],
			[L07_Description],
			[L08_Description],
			[L09_Description],
			[L10_Description],
			[JurisdictionKey],
			[HashValue]
		)
		SELECT  
			@intAuditKey,
			[L01],
			[L02],
			[L03],
			[L04],
			[L05],
			[L06],
			[L07],
			[L08],
			[L09],
			[L10],
			[L01_Description], 
			[L02_Description], 
			[L03_Description],
			[L04_Description],
			[L05_Description],
			[L06_Description],
			[L07_Description],
			[L08_Description],
			[L09_Description],
			[L10_Description],
			[JurisdictionKey],
			[HashValue]
		FROM 
		(
			SELECT  
				stg.[L01],
				stg.[L02],
				stg.[L03],
				stg.[L04],
				stg.[L05],
				stg.[L06],
				stg.[L07],
				stg.[L08],
				stg.[L09],
				stg.[L10],
				stg.[L01_Description], 
				stg.[L02_Description], 
				stg.[L03_Description],
				stg.[L04_Description],
				stg.[L05_Description],
				stg.[L06_Description],
				stg.[L07_Description],
				stg.[L08_Description],
				stg.[L09_Description],
				stg.[L10_Description],
				ISNULL(ldg.JurisdictionKey, -1) JurisdictionKey,
				CONVERT(VARCHAR(36), HASHBYTES('SHA1',
							'RI Premium LOD Renewal|' +
							stg.[L01]+ '|' +
							stg.[L03]+ '|' +
							ISNULL(CONVERT(VARCHAR(255), ldg.JurisdictionKey), '') 
								)) [HashValue]
			FROM 
			(	
				SELECT  DISTINCT ISNULL([L01], '') COLLATE DATABASE_DEFAULT [L01],
						'RI Premium LOD Renewal' [L02],
						ISNULL([L03], '') COLLATE DATABASE_DEFAULT [L03],
						'RI Premium LOD Renewal' [L04],
						'RI Premium LOD Renewal' [L05],
						'RI Premium LOD Renewal' [L06],
						'RI Premium LOD Renewal' [L07],
						'RI Premium LOD Renewal' [L08],
						'RI Premium LOD Renewal' [L09],
						'RI Premium LOD Renewal' [L10],
						COALESCE(l1.[NAME], [L01], '') COLLATE DATABASE_DEFAULT [L01_Description], 
						'RI Premium LOD Renewal' [L02_Description], 
						COALESCE(l3.[NAME], [L03], '') COLLATE DATABASE_DEFAULT [L03_Description],
						'RI Premium LOD Renewal' [L04_Description],
						'RI Premium LOD Renewal' [L05_Description],
						'RI Premium LOD Renewal' [L06_Description],
						'RI Premium LOD Renewal' [L07_Description],
						'RI Premium LOD Renewal' [L08_Description],
						'RI Premium LOD Renewal' [L09_Description],
						'RI Premium LOD Renewal' [L10_Description]
				FROM    [stg].[RIPremiumLODRenewal] riplod
				LEFT JOIN     [AW_SRC].[sun].[EUC_ANL_CODE] l1 ON l1.[ANL_CODE] = riplod.[L01] AND l1.[ANL_CAT_ID] = '01'
				LEFT JOIN     [AW_SRC].[sun].[EUC_ANL_CODE] l3 ON l3.[ANL_CODE] = riplod.[L03] AND l3.[ANL_CAT_ID] = '03'
				WHERE		  riplod.EtlLogId = @stgRIPremiumLODRenewalEtlLogId
			) stg
			JOIN [amlg].[dimLedger] ldg ON stg.[L01] = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
			JOIN [amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		) src
		WHERE NOT EXISTS
		(
			SELECT	1
			FROM	[amlg].[dimLedgerCode] trg
			WHERE	trg.[HashValue] = src.[HashValue]
		)
		
		-- Organisation dummy record from RI Premium LOD Renewal
		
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
				src.[LloydsClassOfBusinessCode],
				src.[LloydsClassOfBusinessCode],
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
					stg.[LloydsClassOfBusinessCode],
					stg.[LloydsClassOfBusiness],
					stg.[HashValue]

			FROM
			(
				SELECT DISTINCT
						-1 [BusinessTypeKey] ,
						-1 [InsurerKey] ,
						-1 [BranchKey] ,
						-1 [IssuingBranchKey] ,
						-1 [AffiliateBranchKey] ,
						-1 [EdwLineOfBusinessKey] ,
						-1 [LineOfBusinessKey] ,
						'RI Premium LOD Renewal' AS [MasterAffiliateFlag] ,
						'RI Premium LOD Renewal' AS [BranchCode] ,
						'RI Premium LOD Renewal' AS [AffiliateBranchCode] ,
						ISNULL(ProductGroup, '') AS [ProductGroup] ,
						'RI Premium LOD Renewal' AS [Department] ,
						'RI Premium LOD Renewal' AS [PropertyCasualtyFlag] , --[T9Code]
						ISNULL([ActuarialLOB], '') AS [ActuarialLOB] ,
						'RI Premium LOD Renewal' AS [AwwFlag] ,
						'RI Premium LOD Renewal' AS [AffiliateDepartmentCode] ,
						'RI Premium LOD Renewal' AS [USBusinessTypeFlag] ,
						'RI Premium LOD Renewal' AS [MasterRegion] ,
						'RI Premium LOD Renewal' AS [AffiliateRegion] ,
						'RI Premium LOD Renewal' AS [LloydsClassOfBusinessCode] ,
						'RI Premium LOD Renewal' AS [LloydsClassOfBusiness] ,
						CONVERT(VARCHAR(36), HASHBYTES('SHA1',
													   'RI Premium LOD Renewal|'
													   + ISNULL([ProductGroup], '') + '|' +
													   + ISNULL([ActuarialLOB], '') 
													   )) [HashValue]
				FROM    stg.RIPremiumLODRenewal
				
				WHERE	EtlLogId = @stgRIPremiumLODRenewalEtlLogId
			) stg
		) src
		JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionCode] = @vchJurisdictionCode
		WHERE NOT EXISTS
		(
			SELECT	1
			FROM	[amlg].[dimOrganisation] trg
			WHERE	trg.[HashValue] = src.[HashValue]
		)
		
		--------------------------------------------------------------------------------------------
		SET @v_rows_processed = @@ROWCOUNT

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
