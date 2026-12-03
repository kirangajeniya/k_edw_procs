-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadCountry


CREATE PROCEDURE [amlg].[spLoadCountry]
	(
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

		INSERT INTO [amlg].[dimCountry]
		(
			[InsertAuditKey],
			[IsCurrent],
			[src_Code],
			[IsIsoStandard],
			[IsoAlpha2Code],
			[IsoAlpha3Code],
			[IsoNumeric],
			[IsoEnglishShort],
			[IsoFrenchShort],
			[IsLloydsMaterial],
			[LloydsCountryCode],
			[IsEuropeanEconomicArea],
			[IsAWTargeted],
			[SolvencyRegionKey],
			[HashValue]
		)
		SELECT	@intAuditKey,
				1,
				src.[src_Code],
				[IsIsoStandard],
				[IsoAlpha2Code],
				[IsoAlpha3Code],
				[IsoNumeric],
				[IsoEnglishShort],
				[IsoFrenchShort],
				[IsLloydsMaterial],
				[LloydsCountryCode],
				[IsEuropeanEconomicArea],
				[IsAWTargeted],
				ISNULL([SolvencyRegionKey], -1) [SolvencyRegionKey],
				src.[HashValue]
		FROM
			(
			SELECT	CONVERT(VARCHAR(255), [Code]) [src_Code],
					[ISO Standard_Code] [IsIsoStandard],
					CONVERT(VARCHAR(255), [ISO Alpha-2 Code]) [IsoAlpha2Code],
					CONVERT(VARCHAR(255), [ISO Alpha-3 Code]) [IsoAlpha3Code],
					ISNULL([ISO Numeric], -1) [IsoNumeric],
					CONVERT(VARCHAR(255), [ISO English Short Name]) [IsoEnglishShort],
					CONVERT(VARCHAR(255), [ISO French Short Name]) [IsoFrenchShort],
					[Lloyds Materiality_Code] [IsLloydsMaterial],
					[Eiopa Materiality_Code] [IsEiopaMaterial],
					CONVERT(VARCHAR(255), [Lloyds Country Code]) [LloydsCountryCode],
					[European Economic Area Member_Code] [IsEuropeanEconomicArea],
					[AW Targeted_Code] [IsAWTargeted],
					[Solvency Region_Code],
					CONVERT(VARCHAR(36), HASHBYTES('SHA1',
						ISNULL([Code], '') + '|' +
						ISNULL(CONVERT(VARCHAR(255), [ISO Standard_Code]), '') + '|' +
						ISNULL([ISO Alpha-2 Code], '') + '|' +
						ISNULL([ISO Alpha-3 Code], '') + '|' +
						ISNULL(CONVERT(VARCHAR(255), [ISO Numeric]), '') + '|' +
						ISNULL([ISO English Short Name], '') + '|' +
						ISNULL([ISO French Short Name], '') + '|' +
						ISNULL(CONVERT(VARCHAR(255), [Lloyds Materiality_Code]), '') + '|' +
						ISNULL(CONVERT(VARCHAR(255), [Eiopa Materiality_Code]), '') + '|' +
						ISNULL([Lloyds Country Code], '') + '|' +
						ISNULL(CONVERT(VARCHAR(255), [European Economic Area Member_Code]), '') + '|' +
						ISNULL(CONVERT(VARCHAR(255), [AW Targeted_Code]), '')  + '|' +
						ISNULL(CONVERT(VARCHAR(255), [Solvency Region_Code]), '') 
							)) [HashValue]
			FROM	[MDS].[mdm].[Country]
			WHERE	[ISO Standard_Code] = 1
			AND		(EnterDateTime BETWEEN @dtPeriodStart AND @dtPeriodEnd
			OR		LastChgDateTime BETWEEN @dtPeriodStart AND @dtPeriodEnd)
		) src
		LEFT JOIN	[amlg].[dimSolvencyRegion] sr ON sr.[src_Code] = src.[Solvency Region_Code] and sr.IsCurrent = 1
		WHERE NOT EXISTS
		(
			SELECT	1
			FROM	[amlg].[dimCountry] trg
			WHERE	trg.[src_Code] = src.[src_Code]
			AND		trg.[HashValue] = src.[HashValue]
			AND		trg.IsCurrent = 1
		)
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		UPDATE	old
		SET		IsCurrent = 0,
				UpdateAuditKey = @intAuditKey
		FROM	[amlg].[dimCountry] old
		JOIN	[amlg].[dimCountry] new ON old.[IsoAlpha3Code] = new.[IsoAlpha3Code] AND new.[InsertAuditKey] = @intAuditKey AND NOT old.[InsertAuditKey] = @intAuditKey

		-- type 1 updates
		UPDATE a
		SET [a].[Country] = ISNULL(b.[Name],a.[IsoEnglishShort])
		FROM [amlg].[dimCountry] a 
		LEFT JOIN [MDS].mdm.[Country] b	ON a.[src_Code] = b.[Code]		
		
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
			@pn_max_external_event_id  = @vn_max_event_id				
						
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
        @pn_max_processed_event_id = @vn_max_event_id
            
	/*Log error in error_log table */

    EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name, @user_message = @vs_user_message,
        @status = 0, @remedy = 'Contact EDW team'

	/*Raise error to SQL Agent*/
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH	

